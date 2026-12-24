#' Look at a running experiment
#'
#' Applies a plan from [best_plan()] to the data collected so far and returns
#' what to do: continue, ship, stop as equivalent, stop for harm, stop
#' because the arm sizes don't match the planned allocation, or retry because
#' the fit can't be trusted. Run it on a schedule with all rows so far; the
#' same plan, data and previous status always give the same answer.
#'
#' The rule at each look comes from the plan's spending function and the
#' fraction of the planned rows that has arrived, so looks may be early, late
#' or skipped without raising the error rate (Lan & DeMets, 1983). A plan with
#' one look refuses earlier looks, and Pocock's constant boundary refuses
#' looks it did not plan. The scale of the priors stays the one fixed by the
#' plan, or by the first look, so the prior does not move with the data.
#'
#' The sample ratio is checked before any effect is read: a broken assignment
#' biases every estimate (Larsen et al., 2024). The status records the plan it
#' followed by its hash.
#'
#' With a plan for several `treatments`, each one is judged against the
#' reference with its share of the error rate. The test ships the best of those
#' that pass, and stops without one only when every treatment is worse or
#' equivalent, or at the last look. `status$arms` holds the numbers of every
#' treatment; the estimate, the probabilities and the timeline are those of
#' the leading one.
#'
#' A plan with Bayes factor looks (`best_looks(type = "bayes_factor")`) also
#' gives `status$always_valid`, an interval that holds the true difference at
#' every look at once with probability `1 - alpha`, whatever the schedule and
#' the reason to stop. It collects the differences that the mixture sequential
#' probability ratio test of Johari et al. (2017, eqs. 10 and 11) does not
#' reject. The posterior interval has no such guarantee: it is narrower, and it
#' answers for one analysis. With \eqn{d} and \eqn{v} the estimate and its
#' variance, \eqn{\tau}{tau} the SD of the prior of the plan and
#' \eqn{\alpha}{alpha} its error rate, the limits are
#' \deqn{d \pm \sqrt{\frac{v (v + \tau^2)}{\tau^2}
#'   \left(2 \log\frac{1}{\alpha} + \log\frac{v + \tau^2}{v}\right)}.}{
#'   d +/- sqrt(v (v + tau^2) / tau^2 (2 log(1 / alpha) +
#'   log((v + tau^2) / v))).}
#'
#' @param plan A plan from [best_plan()].
#' @param data All rows collected so far, with the plan's outcome, group and
#'   guardrail columns.
#' @param previous The status of the previous look, or `NULL` at the first.
#' @param at Time of the look, recorded in the status.
#' @param sampler Sampler settings for this look. `NULL` uses the plan's, and
#'   repeats the look by itself with `best_sampler("precise")` when the first
#'   fit did not converge, or when a probability is so close to the rule that
#'   another run of the sampler could give another action. If that is still so
#'   with 40,000 draws, the action is `"retry"` before the last look. At the
#'   last look the rule decides, and `close_call` is `TRUE`. The sampler changes
#'   only the precision of the fit and leaves the plan as it is.
#' @returns An object of class `best2_status`, a list with `action`, `look`,
#'   `fraction`, `threshold`, the probabilities, the estimate, the guardrails,
#'   `close_call`, the `history` of all looks, the fit and an `explanation` in
#'   words.
#'   `autoplot()` draws the timeline of the looks.
#' @references
#' Johari, R., Koomen, P., Pekelis, L., & Walsh, D. (2017). Peeking at A/B
#' tests: Why it matters, and what to do about it. In *Proceedings of the 23rd
#' ACM SIGKDD International Conference on Knowledge Discovery and Data Mining*
#' (pp. 1517-1525). \doi{10.1145/3097983.3097992}
#'
#' Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries for
#' clinical trials. *Biometrika, 70*(3), 659-663.
#' \doi{10.1093/biomet/70.3.659}
#'
#' Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., & Stevens,
#' N. T. (2024). Statistical challenges in online controlled experiments: A
#' review of A/B testing methodology. *The American Statistician, 78*(2),
#' 135-149. \doi{10.1080/00031305.2023.2257237}
#' @family planning
#' @export
#' @examples
#' \donttest{
#' plan <- best_plan(
#'   minutes, arm,
#'   reference = "old", rope = 0.25, n = 800, better = "lower",
#'   looks = best_looks(4), baseline = checkout$minutes_before
#' )
#' first <- checkout[c(1:200, 801:1000), ]
#' status <- best_monitor(plan, first)
#' status
#' status <- best_monitor(plan, checkout[c(1:400, 801:1200), ], status)
#' autoplot(status)
#' }
best_monitor <- function(plan, data, previous = NULL, at = Sys.time(),
                         sampler = NULL) {
  check_plan(plan)
  check_data_frame(data)
  check_previous(previous, plan)
  columns <- c(
    plan$outcome, plan$group, plan$covariates,
    vapply(plan$guardrails, `[[`, character(1), "outcome")
  )
  missing <- setdiff(columns, names(data))
  if (length(missing) > 0) {
    best2_abort(
      c(
        "{.arg data} lacks the plan's column{?s} {.var {missing}}.",
        "i" = "The plan expects {.var {columns}}."
      ),
      class = "best2_error_missing_column"
    )
  }
  counts <- table(as.character(data[[plan$group]]))
  treatments <- plan$treatments %||% 1
  if (length(counts) != treatments + 1 && plan$reference %in% names(counts)) {
    best2_abort(
      c(
        "The plan is for {treatments} treatment{?s} and {.arg data} has
         {length(counts) - 1}.",
        "i" = "Arms found: {.val {names(counts)}}. The rule of each look
               depends on the number of treatments, so it is fixed in the
               plan: {.code best_plan(treatments = )}."
      ),
      class = "best2_error_plan_mismatch"
    )
  }
  look <- look_rule(plan, counts, previous)
  scaling <- plan$scaling %||% previous$scaling
  status <- list(
    plan_hash = plan$hash, look = look$look, fraction = look$fraction,
    final = look$final, threshold = look$threshold, sided = look$sided,
    n = c(counts), at = at, scaling = scaling,
    version = as.character(utils::packageVersion("best2"))
  )

  srm_p <- if (!is.null(plan$allocation)) {
    srm_test(as.numeric(counts), plan$allocation)
  } else {
    NA_real_
  }
  status$srm_p <- srm_p
  if (!is.na(srm_p) && srm_p < defaults$srm_p) {
    return(finish_status(status, "stop_srm", previous, plan))
  }

  if (!is.null(plan$cap)) {
    data[[plan$outcome]] <- apply_cap(data[[plan$outcome]], plan$cap)
  }
  fit <- best_fit(
    data, !!rlang::sym(plan$outcome), !!rlang::sym(plan$group),
    reference = plan$reference, rope = plan$rope, better = plan$better,
    family = plan$family %||% "student",
    covariates = if (is.null(plan$covariates)) {
      NULL
    } else {
      tidyselect::all_of(plan$covariates)
    },
    priors = plan$priors, sampler = sampler %||% plan$sampler,
    seed = plan$seed, scaling = scaling
  )
  status$scaling <- fit$scaling
  status$fit <- fit
  rope <- plan$rope
  sign <- if (plan$better == "lower") -1 else 1
  judged <- lapply(seq_len(treatments), function(k) {
    judge_arm(fit, k, look, plan)
  })
  status$guardrails <- check_guardrails(plan, data, look$threshold)
  each <- vapply(judged, `[[`, character(1), "action")
  harmed <- vapply(seq_len(treatments), function(k) {
    any(status$guardrails$harmed[status$guardrails$contrast == k])
  }, logical(1))
  # A harmed guardrail overrides every other answer of that treatment.
  each[harmed] <- "stop_harm"
  medians <- vapply(judged, function(a) a$estimate[["median"]], numeric(1))
  together <- combine_actions(
    matrix(each, nrow = 1), matrix(sign * medians, nrow = 1), look$final
  )
  lead <- if (is.na(together$arm)) {
    which.max(ifelse(each == "stop_harm" & !all(each == "stop_harm"),
      -Inf, sign * medians
    ))
  } else {
    together$arm
  }
  failed <- !isTRUE(fit$diagnostics$converged)
  close <- any(vapply(judged, `[[`, logical(1), "close"))
  # A probability on the edge of the rule, or chains that did not converge, get
  # ten times the draws before anybody is asked to do anything.
  if ((failed || close) && is.null(sampler)) {
    return(best_monitor(plan, data, previous, at,
      sampler = best_sampler("precise", cores = plan$sampler$cores)
    ))
  }
  # Nothing comes after the last look, so there the rule decides, and the text
  # says that it was close.
  waits <- close && !(look$final && took_many_draws(fit$sampler))
  status$close_call <- close
  action <- if (failed || waits) "retry" else together$action
  leader <- judged[[lead]]
  status$probabilities <- leader$probabilities
  status$estimate <- leader$estimate
  status$bayes_factor <- leader$bayes_factor
  status$always_valid <- leader$always_valid
  status$arm <- fit$contrasts$treatment[lead]
  if (treatments > 1) {
    status$arms <- tibble::tibble(
      arm = fit$contrasts$treatment,
      median = medians,
      lower = vapply(judged, function(a) a$estimate[["lower"]], numeric(1)),
      upper = vapply(judged, function(a) a$estimate[["upper"]], numeric(1)),
      p_above = vapply(
        judged, function(a) a$probabilities[["above"]], numeric(1)
      ),
      p_below = vapply(
        judged, function(a) a$probabilities[["below"]], numeric(1)
      ),
      action = each
    )
  }
  # How the test is likely to end at the planned size, under the rule of
  # the last look (Zaidi et al., 2025). Bayes factor plans end on another
  # rule, so they are left out.
  predictable <- !look$final && is.null(look$bayes_factor) &&
    max(fit$arms$n) < plan$n
  if (predictable) {
    final_rule <- plan$rule$threshold[nrow(plan$rule)]
    status$predictive <- best_predictive_success(
      fit,
      n = plan$n, threshold = final_rule, rope = rope
    )[lead, ]
  }
  finish_status(status, action, previous, plan)
}

# The numbers of one treatment at a look and the action they call for.
judge_arm <- function(fit, contrast, look, plan) {
  difference <- contrast_draws(fit, contrast)$difference
  rope <- plan$rope
  above <- mean(difference > rope[2])
  below <- mean(difference < rope[1])
  # Where another run of the sampler could leave the numbers of the rule. The
  # first row is what this run gave.
  move <- function(x) {
    defaults$decision_mcse_band * chain_mcse(fit, x) * c(0, -1, 1)
  }
  moved <- expand.grid(
    above = above + move(difference > rope[2]),
    below = below + move(difference < rope[1]),
    estimate = move(difference)
  )
  limits <- posterior_interval(difference)
  inner50 <- posterior_interval(difference, 0.5)
  inner80 <- posterior_interval(difference, 0.8)
  out <- list(
    probabilities = c(above = above, below = below, inside = 1 - above - below),
    estimate = c(
      median = stats::median(difference),
      lower = limits[1], upper = limits[2],
      lower50 = inner50[1], upper50 = inner50[2],
      lower80 = inner80[1], upper80 = inner80[2]
    )
  )
  if (is.null(look$bayes_factor)) {
    actions <- look_action(
      moved$above, moved$below, look$threshold, look$sided, plan$better,
      final = look$final, equivalence = diff(rope) > 0
    )
    out$action <- actions[1]
    out$close <- length(unique(actions)) > 1
    return(out)
  }
  likelihood <- monitor_likelihood(fit, difference)
  log_bf <- bf_at_limits(
    likelihood$estimate + moved$estimate, likelihood$variance,
    attr(plan$looks, "prior")$sd, rope, plan$better
  )
  out$always_valid <- always_valid_interval(
    likelihood$estimate, likelihood$variance, attr(plan$looks, "prior")$sd,
    attr(plan$looks, "alpha")
  )
  out$bayes_factor <- c(ship = exp(log_bf$ship[1]), harm = exp(log_bf$harm[1]))
  actions <- look_action_bf(
    log_bf, look$bayes_factor, look$sided, moved$above, moved$below,
    look$threshold,
    final = look$final, equivalence = diff(rope) > 0
  )
  out$action <- actions[1]
  out$close <- length(unique(actions)) > 1
  out
}

# The differences whose mixture likelihood ratio has not passed 1 / alpha
# (Johari et al., 2017, eqs. 10 and 11, p. 1521), solved for the limits.
always_valid_interval <- function(estimate, variance, tau, alpha) {
  total <- variance + tau^2
  evidence <- 2 * log(1 / alpha) + log(total / variance)
  half <- sqrt(variance * total / tau^2 * evidence)
  c(lower = estimate - half, upper = estimate + half)
}

# Normal approximation of the likelihood of the difference from the fit's
# draws. For the t model the fit's effect prior is divided out; for
# conversions and counts, whose priors are on the log odds or log rate
# ratio, the draws are used as they are, which the data dominate at the
# sizes of A/B tests.
monitor_likelihood <- function(fit, difference) {
  fitted <- if (identical(fit$family %||% "student", "student")) {
    fit_effect_prior(fit)
  }
  suppressWarnings(likelihood_from_draws(difference, fitted))
}

check_plan <- function(plan, call = rlang::caller_env()) {
  if (!inherits(plan, "best2_plan")) {
    best2_abort(
      "{.arg plan} must come from {.fn best_plan}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

check_previous <- function(previous, plan, call = rlang::caller_env()) {
  if (is.null(previous)) {
    return(invisible())
  }
  if (!inherits(previous, "best2_status")) {
    best2_abort(
      "{.arg previous} must be the status of the previous look.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  if (!identical(previous$plan_hash, plan$hash)) {
    best2_abort(
      c(
        "{.arg previous} followed another plan.",
        "i" = "A status can only continue the plan it was made with."
      ),
      class = "best2_error_plan_mismatch",
      call = call
    )
  }
  if (!previous$action %in% c("continue", "retry")) {
    best2_abort(
      c(
        "The experiment already stopped at look {previous$look}
         ({action_label(previous$action)}).",
        "i" = "Start a new plan to test again."
      ),
      class = "best2_error_plan_mismatch",
      call = call
    )
  }
}

# Look number, fraction of the planned rows, rule and whether it is the last
# look.
look_rule <- function(plan, counts, previous, call = rlang::caller_env()) {
  fraction <- information_fraction(counts, plan, call = call)
  history <- past_looks(previous, fraction)
  past <- history$fraction %||% numeric()
  if (length(past) > 0 && fraction <= past[length(past)] + 1e-9) {
    best2_abort(
      c(
        "No new rows since look {length(past)}.",
        "i" = "The data hold {percent_of_plan(fraction)} of the planned
               information, as at the last look."
      ),
      class = "best2_error_no_new_data",
      call = call
    )
  }
  final <- fraction >= 1 - 1e-9
  rule <- plan$rule
  looks <- plan$looks
  if (is.null(looks)) {
    if (!final) {
      best2_abort(
        c(
          "This plan has one look, at {count_text(plan$n)} rows
           per arm; the smallest arm has {min(counts)}.",
          "i" = "Looking early and stopping on a good result raises false
                 positives. Plan interim looks with {.fn best_looks} to look
                 before the end."
        ),
        class = "best2_error_unplanned_look",
        call = call
      )
    }
    return(list(
      look = 1L, fraction = 1, final = TRUE,
      threshold = rule$threshold, sided = rule$sided
    ))
  }
  sided <- attr(looks, "sided")
  alpha <- attr(looks, "alpha")
  type <- attr(looks, "type")
  fractions <- c(past, fraction)
  if (type == "bayes_factor") {
    # Any schedule keeps the guarantee, so a look may come at any time.
    return(list(
      look = length(fractions), fraction = fraction, final = final,
      threshold = rule$threshold[1], sided = sided,
      bayes_factor = rule$bayes_factor[1]
    ))
  }
  if (type == "constant") {
    planned <- rule$fraction[length(fractions)]
    off <- is.na(planned) || abs(fraction - planned) > 0.05
    if (off) {
      best2_abort(
        c(
          "Look {length(fractions)} comes at {percent_of_plan(fraction)} of
           the rows; Pocock's constant boundary planned it at
           {percent_of_plan(planned)}.",
          "i" = "Plan with a spending function, such as
                 {.code best_looks(type = \"pocock\")}, to look at other
                 times."
        ),
        class = "best2_error_unplanned_look",
        call = call
      )
    }
    z <- looks$z[length(fractions)]
  } else {
    side_alpha <- if (sided == "two") alpha / 2 else alpha
    spent <- spending(type, fractions, side_alpha)
    z <- spending_boundaries(fractions, diff(c(0, spent)), sided)
    z <- z[length(z)]
  }
  list(
    look = length(fractions), fraction = fraction, final = final,
    threshold = stats::pnorm(z), sided = sided
  )
}

# Share of the planned information. For a difference of means the
# information is proportional to 1 / (1 / n_reference + 1 / n_treatment),
# which is n / 2 for n rows in each arm; the boundaries are set on this time
# scale (Lan & DeMets, 1983). With more than two arms the least informed
# contrast sets the pace.
information_fraction <- function(counts, plan, call = rlang::caller_env()) {
  reference <- plan$reference
  if (!reference %in% names(counts) || length(counts) < 2) {
    best2_abort(
      c(
        "{.arg data} must have rows in the reference arm {.val {reference}}
         and in at least one other arm.",
        "i" = "Arms found: {.val {names(counts)}}."
      ),
      class = "best2_error_group_levels",
      call = call
    )
  }
  n_ref <- counts[[reference]]
  others <- counts[names(counts) != reference]
  information <- 1 / (1 / n_ref + 1 / as.numeric(others))
  min(1, min(information) / (plan$n / 2))
}

# Monte Carlo standard error of the mean of `x` over the draws, with the chains
# apart (Vehtari et al., 2021). Zero when `x` never changes.
chain_mcse <- function(fit, x) {
  chains <- posterior::nchains(fit$draws)
  mcse <- posterior::mcse_mean(matrix(as.numeric(x), ncol = chains))
  if (is.finite(mcse)) mcse else 0
}

check_guardrails <- function(plan, data, threshold) {
  if (length(plan$guardrails) == 0) {
    return(tibble::tibble(
      outcome = character(), contrast = integer(), harm = numeric(),
      probability = numeric(), harmed = logical()
    ))
  }
  rows <- lapply(plan$guardrails, function(g) {
    binary <- all(as.numeric(data[[g$outcome]]) %in% c(0, 1))
    # The priors of the plan are in the units of its outcome, so the guardrail
    # takes the default ones.
    fit <- suppressMessages(best_fit(
      data, !!rlang::sym(g$outcome), !!rlang::sym(plan$group),
      reference = plan$reference, better = g$better,
      family = g$family %||% if (binary) "binomial" else "student",
      sampler = plan$sampler, seed = plan$seed
    ))
    dplyr::bind_rows(lapply(seq_len(nrow(fit$contrasts)), function(k) {
      d <- contrast_draws(fit, k)$difference
      p <- if (g$better == "higher") mean(d < -g$harm) else mean(d > g$harm)
      tibble::tibble(
        outcome = g$outcome, contrast = k, harm = g$harm, probability = p,
        harmed = p > threshold
      )
    }))
  })
  dplyr::bind_rows(rows)
}

# Looks before this one. A look that ended in "retry" is replaced when it is
# run again on the same data, and stays as a past look once new rows arrive:
# its data were seen, so the spending function counts it.
past_looks <- function(previous, fraction) {
  history <- previous$history
  if (is.null(history) || nrow(history) == 0) {
    return(history)
  }
  same_data <- abs(fraction - history$fraction[nrow(history)]) < 1e-9
  if (previous$action == "retry" && same_data) {
    history <- history[-nrow(history), ]
  }
  history
}

finish_status <- function(status, action, previous, plan) {
  status$action <- action
  history <- past_looks(previous, status$fraction)
  row <- tibble::tibble(
    look = status$look, fraction = status$fraction,
    threshold = status$threshold, arm = status$arm %||% NA_character_,
    median = status$estimate[["median"]] %||% NA_real_,
    lower = status$estimate[["lower"]] %||% NA_real_,
    upper = status$estimate[["upper"]] %||% NA_real_,
    lower50 = status$estimate[["lower50"]] %||% NA_real_,
    upper50 = status$estimate[["upper50"]] %||% NA_real_,
    lower80 = status$estimate[["lower80"]] %||% NA_real_,
    upper80 = status$estimate[["upper80"]] %||% NA_real_,
    action = action, at = status$at
  )
  status$history <- dplyr::bind_rows(history, row)
  status$rope <- plan$rope
  status$better <- plan$better
  status$names <- list(
    outcome = plan$outcome, group = plan$group,
    reference = plan$reference
  )
  status$explanation <- explain_status(status, plan)
  warn_trend(status$history, plan)
  structure(status, class = "best2_status")
}

action_label <- function(action) {
  c(
    continue = "continue",
    ship = "ship",
    stop_equivalent = "stop: practically equivalent",
    stop_harm = "stop: harm",
    stop_srm = "stop: sample ratio mismatch",
    stop_undecided = "stop: undecided",
    retry = "retry"
  )[[action]]
}

explain_status <- function(status, plan) {
  treatment <- status$arm %||% "the treatment"
  several <- !is.null(status$arms)
  where <- paste0(
    "Look ", status$look, " at ", percent_of_plan(status$fraction),
    " of the planned rows (", count_text(min(status$n)),
    " in the smallest arm)."
  )
  rule <- paste0(
    "A decision at this look needs a probability above ",
    sprintf("%.2f%%", 100 * min(status$threshold, 0.9999)), "."
  )
  if (!is.null(status$bayes_factor)) {
    rule <- paste0(
      "Shipping needs a Bayes factor above ",
      format(plan$rule$bayes_factor[1]), " for an effect beyond the ROPE ",
      "limit against one exactly at it (now ",
      format_ratio(status$bayes_factor[["ship"]]), ")."
    )
  }
  p <- status$probabilities
  rope <- plan$rope
  better_side <- if (plan$better == "higher") "above" else "below"
  favour <- if (plan$better == "higher") p[["above"]] else p[["below"]]
  limit <- if (plan$better == "higher") rope[2] else rope[1]
  sentence <- switch(status$action,
    stop_srm = paste0(
      "The arm sizes don't match the planned allocation (p = ",
      signif(status$srm_p, 2), "). The assignment is suspect, so no effect ",
      "was read. Find the cause before trusting this experiment."
    ),
    retry = if (isTRUE(status$close_call)) {
      paste(
        "No decision yet: the probability is on the edge of the rule, closer",
        "than the sampler can tell. Look again when more rows arrive."
      )
    } else {
      paste(
        "No decision yet: the sampler did not converge, so its numbers can't",
        "be used. Look again when more rows arrive."
      )
    },
    ship = paste0(
      "Ship ", treatment, if (several) ", the best of those that pass",
      ": the difference is ", better_side, " ",
      format_limit(limit), " with probability ", format_probability(favour), "."
    ),
    stop_harm = if (any(status$guardrails$harmed)) {
      paste0(
        "Stop: guardrail ",
        paste(status$guardrails$outcome[status$guardrails$harmed],
          collapse = ", "
        ),
        " got worse by more than its harm limit."
      )
    } else if (several) {
      paste0(
        "Stop: every treatment is worse than ", plan$reference,
        " by more than the ROPE."
      )
    } else {
      paste0(
        "Stop: ", treatment, " is worse than ", plan$reference,
        " by more than the ROPE."
      )
    },
    stop_equivalent = if (several) {
      paste0(
        "Stop: no treatment is better than ", plan$reference, " by more than ",
        "the ROPE, and each one is either equivalent or worse."
      )
    } else {
      paste0(
        "Stop: the difference is within ", format_limit(rope[1]), " and ",
        format_limit(rope[2]), ", too small to matter, with probability ",
        format_probability(p[["inside"]]), "."
      )
    },
    stop_undecided = paste0(
      "Stop at the last look without a decision: the probability that ",
      treatment, " is better by more than the ROPE is ",
      format_probability(favour), "."
    ),
    continue = paste0(
      "Continue: the probability that ", treatment, " is better by more ",
      "than the ROPE is ", format_probability(favour), ".",
      next_look(plan, status$fraction)
    )
  )
  running <- !is.null(status$predictive) && status$action == "continue"
  ending <- if (running) {
    p <- status$predictive
    paste0(
      " If it runs to the planned size, the test is likely to end better ",
      "with probability ", format_probability(p$better), ", worse ",
      format_probability(p$worse), ", equivalent ",
      format_probability(p$equivalent), " and undecided ",
      format_probability(p$undecided), " (Zaidi et al., 2025).",
      if (p$better + p$worse + p$equivalent < 0.1) {
        paste(
          " A decision is unlikely: stopping now for futility adds no",
          "false positives."
        )
      } else {
        ""
      }
    )
  } else {
    ""
  }
  if (isTRUE(status$close_call) && status$action != "retry") {
    ending <- paste(
      " A close call: more draws than these could still give the other answer,",
      "so report the probability next to the decision."
    )
  }
  paste0(paste(where, rule, sentence), ending)
}

# Probabilities next to rules need more digits than format_percent() gives.
format_probability <- function(p) {
  ifelse(p >= 0.99995, ">99.99%",
    ifelse(p < 0.00005, "<0.01%", sprintf("%.2f%%", 100 * p))
  )
}

# Percent of the planned rows, 100% only when they are all there.
percent_of_plan <- function(fraction) {
  percent <- round(100 * fraction)
  percent[which(percent == 100 & fraction < 1 - 1e-9)] <- 99
  paste0(percent, "%")
}

next_look <- function(plan, fraction) {
  upcoming <- plan$rule$fraction[plan$rule$fraction > fraction + 1e-9]
  if (length(upcoming) == 0) {
    return("")
  }
  paste0(
    " Next planned look at ", percent_of_plan(upcoming[1]), " (",
    count_text(ceiling(upcoming[1] * plan$n)),
    " rows per arm)."
  )
}

# Novelty and primacy effects make the effect change with time (Larsen et al.,
# 2024, p. 141). The estimates of the looks share their rows, so they wander
# in one direction by chance: the last three do in half of the tests with a
# constant effect. The rows that arrived between two looks are new, and their
# own estimate comes from the two: with information I_k = 1 / SE_k^2,
#
#   e_k = (I_k d_k - I_(k-1) d_(k-1)) / (I_k - I_(k-1)),
#
# with variance 1 / (I_k - I_(k-1)). These are independent, and a constant
# effect gives them no slope over time, which is tested with weights.
look_drift <- function(history) {
  h <- history[!is.na(history$median), ]
  # With several treatments the leading one can change, and then the
  # estimates belong to different arms.
  arm <- ifelse(is.na(h$arm), "", h$arm)
  run <- rev(cumprod(rev(arm == utils::tail(arm, 1)))) == 1
  h <- h[run, ]
  information <- (2 * stats::qnorm(0.975) / (h$upper - h$lower))^2
  added <- diff(c(0, information))
  if (nrow(h) < 2 || any(!is.finite(added)) || any(added <= 0)) {
    return(NULL)
  }
  estimate <- diff(c(0, information * h$median)) / added
  time <- h$fraction - diff(c(0, h$fraction)) / 2
  centred <- time - sum(added * time) / sum(added)
  slope <- sum(added * centred * estimate) / sum(added * centred^2)
  z <- slope * sqrt(sum(added * centred^2))
  list(
    estimate = estimate, se = 1 / sqrt(added), looks = nrow(h),
    p = 2 * stats::pnorm(-abs(z))
  )
}

describe_drift <- function(drift) {
  value <- format_limit(signif(drift$estimate, 3))
  paste0(
    "The effect was ", value[1], " in the rows of the first look and ",
    value[drift$looks],
    " in those that arrived since the last one"
  )
}

warn_trend <- function(history, plan) {
  drift <- look_drift(history)
  if (is.null(drift) || drift$p >= 0.01) {
    return(invisible())
  }
  text <- describe_drift(drift)
  best2_warn(
    c(
      "The effect changes with time (p = {signif(drift$p, 2)}). {text}.",
      "i" = "Novelty or learning effects do this, and so do events on one
             day. Check the timeline with {.code autoplot(status)} before
             acting."
    ),
    class = "best2_warning_trend"
  )
}

#' @export
print.best2_status <- function(x, ...) {
  cat("Action: ", ui_action(x$action), "\n\n", sep = "")
  lines <- strwrap(x$explanation, width = getOption("width"))
  cat(lines, sep = "\n")
  if (!is.null(x$fit)) cat_estimand(x$fit)
  if (!is.null(x$always_valid)) {
    cat("\n")
    cat_wrapped(paste0(
      "Valid at every look: ", format_limit(signif(x$always_valid[[1]], 3)),
      " to ", format_limit(signif(x$always_valid[[2]], 3)), ". This interval ",
      "holds the difference however often you look and whenever you stop."
    ))
  }
  if (!is.null(x$arms)) {
    cat("\nTreatments:\n")
    number <- function(v) format_limit(signif(v, 3))
    favour <- if (x$better == "lower") x$arms$p_below else x$arms$p_above
    shown <- data.frame(
      arm = x$arms$arm,
      estimate = paste0(
        number(x$arms$median), " ",
        brackets(number(x$arms$lower), number(x$arms$upper))
      ),
      `P(better)` = format_probability(favour),
      alone = vapply(x$arms$action, action_label, character(1)),
      check.names = FALSE
    )
    print(shown, row.names = FALSE)
  }
  if (nrow(x$guardrails %||% tibble::tibble()) > 0) {
    cat("\nGuardrails:\n")
    g <- x$guardrails
    harm_mark <- ui_bad(paste0("  ", cli::symbol$cross, " harm"))
    for (i in seq_len(nrow(g))) {
      cat("  ", g$outcome[i], ": P(worse by more than ",
        format_limit(g$harm[i]), ") = ", format_probability(g$probability[i]),
        if (g$harmed[i]) harm_mark else "", "\n",
        sep = ""
      )
    }
  }
  if (nrow(x$history) > 1) {
    cat("\nLooks so far:\n")
    h <- x$history
    shown <- data.frame(
      look = h$look,
      rows = percent_of_plan(h$fraction),
      rule = format_threshold(h$threshold),
      estimate = ifelse(is.na(h$median), "",
        paste0(
          number_text(h$median), " ",
          brackets(number_text(h$lower), number_text(h$upper))
        )
      ),
      action = vapply(h$action, action_label, character(1))
    )
    print(shown, row.names = FALSE)
  }
  invisible(x)
}

# References ----------------------------------------------------------------
#
# Johari, R., Koomen, P., Pekelis, L., & Walsh, D. (2017). Peeking at A/B tests:
# Why it matters, and what to do about it. In Proceedings of the 23rd ACM SIGKDD
# International Conference on Knowledge Discovery and Data Mining (pp.
# 1517-1525). https://doi.org/10.1145/3097983.3097992
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Buerkner, P.-C.
# (2021). Rank-normalization, folding, and localization: An improved R-hat for
# assessing convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
#
# Zaidi, A., Friedberg, R., Khan, S., Leow, Y.-Y., Soneji, M., Nassif, H., &
# Mudd, R. (2025). Bayesian predictive probabilities for online
# experimentation. arXiv. https://doi.org/10.48550/arXiv.2511.06320
