#' Candidate regions of practical equivalence
#'
#' The ROPE is the range of differences too small to matter. It must come
#' from the consequences of the decision and be fixed before the data are
#' seen (Kruschke, 2018). `best_rope()` turns what you know into candidates,
#' each with the sentence that explains it, so the choice and its origin can
#' go into the plan and the report.
#'
#' * `cost`: a change that costs `cost` per unit, in outcome units, is worth
#'   shipping only when it gains more than that (Azevedo et al., 2019).
#' * `margin`: a relative margin, such as 0.01 for 1% of the baseline mean.
#' * `past`: earlier experiments on the same metric. The candidate is the
#'   middle half of the distribution of true effects fitted by
#'   [best_shrink()], so half of past ideas moved the metric by less.
#' * The fallback, 0.1 baseline SD, is a convention for when nothing else is
#'   known (Kruschke, 2018, p. 276).
#'
#' Each candidate gets the smallest number of rows per arm at which a 95%
#' interval centred on zero fits inside it, n = 2 (1.96 s / m)^2 for a
#' half-width m and baseline SD s. Below it, equivalence can't be decided at
#' all, as Linde et al. (2023) found for small samples; with a true difference
#' other than zero, more rows are needed. With `n`, a ROPE the experiment
#' can't decide is flagged; the ROPE is never derived from n.
#'
#' @param baseline Outcome values from before the experiment, for the mean
#'   and SD.
#' @param cost Cost of the change per unit, in outcome units.
#' @param margin Relative margin, a proportion of the baseline mean.
#' @param past A data frame of earlier experiments with columns `estimate`
#'   and `std.error`, in outcome units.
#' @param n Planned rows per arm.
#' @returns A tibble of class `best2_rope_candidates` with `source`, `lower`,
#'   `upper`, `n_needed` and `meaning`.
#' @references
#' Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
#' Empirical Bayes estimation of treatment effects with many A/B tests: An
#' overview. *AEA Papers and Proceedings, 109*, 43-47.
#' \doi{10.1257/pandp.20191003}
#'
#' Kruschke, J. K. (2018). Rejecting or accepting parameter values in Bayesian
#' estimation. *Advances in Methods and Practices in Psychological Science,
#' 1*(2), 270-280. \doi{10.1177/2515245918771304}
#'
#' Linde, M., Tendeiro, J. N., Selker, R., Wagenmakers, E.-J., & van
#' Ravenzwaaij, D. (2023). Decisions about equivalence: A comparison of TOST,
#' HDI-ROPE, and the Bayes factor. *Psychological Methods, 28*(3), 740-755.
#' \doi{10.1037/met0000402}
#' @family planning
#' @export
#' @examples
#' baseline <- checkout$minutes_before
#' best_rope(baseline, cost = 0.2, margin = 0.05, n = 800)
best_rope <- function(baseline = NULL,
                      cost = NULL,
                      margin = NULL,
                      past = NULL,
                      n = NULL) {
  if (!is.null(baseline)) {
    check_outcome(baseline, "baseline")
    baseline <- as.numeric(baseline)
  }
  if (!is.null(cost)) check_number(cost, "cost", min = 0)
  if (!is.null(margin)) check_number(margin, "margin", min = 0)
  if (!is.null(n)) check_count(n, "n")
  if (is.null(baseline) && is.null(cost) && is.null(past)) {
    best2_abort(
      c(
        "{.fn best_rope} needs {.arg baseline}, {.arg cost} or {.arg past}.",
        "i" = "Give the outcome before the experiment as {.arg baseline}, the
               cost of the change per user as {.arg cost}, or earlier
               experiments as {.arg past}?"
      ),
      class = "best2_error_bad_argument"
    )
  }
  rows <- list()
  if (!is.null(cost)) {
    rows$cost <- list(cost, paste0(
      "A gain below ", format_limit(cost), " doesn't pay for the change."
    ))
  }
  if (!is.null(margin)) {
    if (is.null(baseline)) {
      best2_abort(
        "{.arg margin} needs {.arg baseline} for the mean.",
        class = "best2_error_bad_argument"
      )
    }
    width <- signif(abs(margin * mean(baseline)), 2)
    rows$margin <- list(width, paste0(
      "Changes within ", format(100 * margin), "% of the baseline mean (",
      signif(mean(baseline), 3), ") are too small to matter."
    ))
  }
  if (!is.null(past)) {
    shrink <- best_shrink(
      past, !!rlang::sym("estimate"), !!rlang::sym("std.error")
    )
    width <- signif(effect_quantile(shrink, 0.5), 2)
    rows$past <- list(width, paste0(
      "Half of the true effects of the ", nrow(past), " earlier experiments ",
      "were smaller than ", format_limit(width), "."
    ))
  }
  if (!is.null(baseline)) {
    width <- signif(0.1 * stats::sd(baseline), 2)
    rows$fallback <- list(width, paste0(
      "A tenth of the baseline SD: a convention, for when nothing else is ",
      "known."
    ))
  }
  width <- vapply(rows, `[[`, numeric(1), 1, USE.NAMES = FALSE)
  spread <- if (is.null(baseline)) NA_real_ else stats::sd(baseline)
  out <- tibble::tibble(
    source = names(rows),
    lower = -width,
    upper = width,
    n_needed = ceiling(2 * (stats::qnorm(0.975) * spread / width)^2),
    meaning = vapply(rows, `[[`, character(1), 2)
  )
  attr(out, "planned_rows") <- n
  out <- result_table(out, "best2_rope_candidates")
  out
}

#' @export
print.best2_rope_candidates <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  n <- attr(x, "planned_rows", exact = TRUE)
  cat(ui_strong("Candidate ROPEs"), "\n\n", sep = "")
  for (i in seq_len(nrow(x))) {
    cat(
      ui_strong(sprintf("%-9s +/-%s", x$source[i], format_limit(x$upper[i]))),
      "  ", x$meaning[i], "\n",
      sep = ""
    )
    if (!is.na(x$n_needed[i])) {
      enough <- !is.null(n) && n >= x$n_needed[i]
      needs <- paste0(
        "Deciding equivalence needs at least ",
        count_text(x$n_needed[i]), " rows per arm"
      )
      line <- if (is.null(n)) {
        ui_muted(paste0(needs, "."))
      } else if (enough) {
        ui_good(paste0(
          cli::symbol$tick, " ", needs, "; the plan has ",
          count_text(n), "."
        ))
      } else {
        ui_warn(paste0(
          "! ", needs, "; the plan has ", count_text(n),
          ", so only a difference beyond the ROPE can be decided."
        ))
      }
      cat(strrep(" ", 10), line, "\n", sep = "")
    }
  }
  cat(ui_muted(paste(
    "\nChoose one before the data arrive and give it to best_plan()."
  )), "\n", sep = "")
  invisible(x)
}

# Plans ------------------------------------------------------------------------

#' Plan an experiment before it starts
#'
#' Fixes in advance everything that decides the result: the outcome and the
#' arms, the ROPE and where it came from, the planned size, the looks and
#' their rules, the guardrails, the priors and the scale they are set on, and
#' the seed. Decisions fixed before the data keep their error rates
#' (Kruschke, 2018), and [best_monitor()] applies the plan at each look.
#'
#' The plan reports its operating characteristics: for differences of 0, at
#' each ROPE limit and at twice the upper limit, the probability that the
#' experiment ships, stops for harm, stops as equivalent or ends undecided,
#' and the expected rows per arm. They come from 20,000 simulated experiments
#' under the normal approximation, so they need the outcome SD, from
#' `baseline` or `sd`.
#'
#' At each look the actions are:
#'
#' * ship: the treatment is better by more than the ROPE, with posterior
#'   probability above the rule of the look;
#' * stop for harm (two-sided plans): worse by more than the ROPE;
#' * stop as equivalent: above the lower limit and below the upper one, each
#'   with probability above the rule (two one-sided rules);
#' * undecided: the last look decided nothing.
#'
#' @section Formulas:
#' With outcome SD \eqn{\sigma}{sigma}, correlation \eqn{\rho}{rho} with the
#' covariates (0 without them) and \eqn{n_k} rows per arm at look \eqn{k},
#' the plan uses
#' \deqn{\sigma_{\mathrm{adj}} = \sigma\sqrt{1 - \rho^2}, \qquad SE_k =
#'   \sigma_{\mathrm{adj}}\sqrt{2/n_k}}{sigma_adj = sigma sqrt(1 - rho^2),
#'   SE_k = sigma_adj sqrt(2 / n_k)}
#' (Deng et al., 2013, sec. 3.2). For a true difference \eqn{\Delta}{Delta}
#' each simulated experiment draws the estimates at the looks as running
#' means of independent increments, so they are correlated as in one
#' experiment:
#' \deqn{\hat\Delta_k = \Delta + \sigma_{\mathrm{adj}}\sqrt{2}\,
#'   \frac{S_k}{n_k}, \qquad S_k - S_{k-1} \sim N(0, n_k - n_{k-1}).}{
#'   estimate_k = Delta + sigma_adj sqrt(2) S_k / n_k,  S_k - S_(k-1) ~
#'   N(0, n_k - n_(k-1)).}
#' With the ROPE \eqn{[L, U]} the probabilities at each look are those of a
#' normal posterior under a flat prior,
#' \deqn{P(\Delta > U \mid y) = \Phi\!\left(\frac{\hat\Delta_k - U}{SE_k}
#'   \right), \qquad P(\Delta < L \mid y) = \Phi\!\left(\frac{L -
#'   \hat\Delta_k}{SE_k}\right),}{P(Delta > U | y) = Phi((estimate_k - U) /
#'   SE_k),  P(Delta < L | y) = Phi((L - estimate_k) / SE_k),}
#' and the actions above compare them with the threshold of the look. The
#' operating characteristics are the shares of 20,000 experiments ending in
#' each action, and the expected rows per arm is the mean of \eqn{n_k} at
#' the look where each stopped.
#'
#' @param outcome,group Names of the outcome and group columns.
#' @param reference The reference arm.
#' @param rope Region of practical equivalence: one positive number or two
#'   limits, in outcome units. A [best_rope()] row also records its origin.
#' @param n Planned rows per arm at the last look.
#' @param better `"higher"` or `"lower"`: which direction is an improvement.
#' @param family `"student"`, `"mean"` for the means of values of any shape,
#'   such as revenue, `"binomial"` for conversion rates, or `"count"` for
#'   counts of events per unit, as in [best_fit()]. For
#'   conversion rates, `baseline` holds 0/1 outcomes from before the
#'   experiment and the ROPE is in proportions. For counts, `baseline` holds
#'   counts from before the experiment: their SD sets the operating
#'   characteristics, and their mean fixes the centre of the prior on the
#'   log rate for every look.
#' @param looks Interim looks from [best_looks()]. `NULL` plans one look at
#'   the end, with rule `threshold`.
#' @param threshold Posterior probability a decision needs in a plan without
#'   interim looks.
#' @param baseline Outcome values from before the experiment. Their mean and
#'   SD fix the scale of the priors for every look, and the SD sets the
#'   operating characteristics.
#' @param sd Outcome SD, when `baseline` is not available.
#' @param covariates Names of columns measured before assignment, such as the
#'   outcome in the weeks before the test, to adjust every look for, as in
#'   [best_fit()] (CUPED). They are fixed in the plan, since covariates chosen
#'   after seeing the data can bias the result.
#' @param correlation Expected correlation between the outcome and the
#'   covariates, from 0 up to 1, for example the correlation between two
#'   past weeks of the outcome for the same users. Adjustment shrinks the SD
#'   of the outcome by `sqrt(1 - correlation^2)` (Deng et al., 2013), and
#'   the operating characteristics use that SD. `NULL` (default) counts no
#'   gain.
#' @param allocation Planned share of each arm, for the sample ratio check.
#' @param guardrails Metrics that must not get worse, from
#'   [best_guardrail()].
#' @param priors,sampler As in [best_fit()].
#' @param seed Seed for every fit of the plan.
#' @param cap Limits fixed before the test that every value of the outcome
#'   is capped at in each look: one number (the upper limit), two numbers
#'   (lower and upper, `NA` for none), or the result of [best_metric()],
#'   whose recommended version is used. `baseline` is capped the same way.
#'   Fixed in the plan, the cap can't be chosen after seeing the result,
#'   which raised false positives to 43% when done arm by arm
#'   (`r "Andr\u00e9"`, 2022).
#' @param treatments Number of treatments compared with the reference. With
#'   more than one, the error rate of the plan is split evenly among them, so
#'   the chance that any useless treatment ships stays at that rate.
#' @returns An object of class `best2_plan`.
#' @references
#' Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
#' sensitivity of online controlled experiments by utilizing pre-experiment
#' data. In *Proceedings of the Sixth ACM International Conference on Web
#' Search and Data Mining* (pp. 123-132). \doi{10.1145/2433396.2433413}
#'
#' `r "Andr\u00e9"`, Q. (2022). Outlier exclusion procedures must be blind to
#' the researcher's hypothesis. *Journal of Experimental Psychology:
#' General, 151*(1), 213-223. \doi{10.1037/xge0001069}
#'
#' Kruschke, J. K. (2018). Rejecting or accepting parameter values in Bayesian
#' estimation. *Advances in Methods and Practices in Psychological Science,
#' 1*(2), 270-280. \doi{10.1177/2515245918771304}
#' @family planning
#' @export
#' @examples
#' plan <- best_plan(
#'   minutes, arm,
#'   reference = "old", rope = 0.25, n = 800, better = "lower",
#'   looks = best_looks(4), baseline = checkout$minutes_before
#' )
#' plan
best_plan <- function(outcome,
                      group,
                      reference,
                      rope,
                      n,
                      better = c("higher", "lower"),
                      family = c("student", "mean", "binomial", "count"),
                      looks = NULL,
                      threshold = defaults$decision_threshold,
                      baseline = NULL,
                      sd = NULL,
                      covariates = NULL,
                      correlation = NULL,
                      allocation = NULL,
                      guardrails = NULL,
                      priors = best_priors(),
                      sampler = best_sampler(),
                      seed = 1,
                      cap = NULL,
                      treatments = 1) {
  outcome <- planned_column(rlang::enquo(outcome), "outcome")
  cap <- check_cap(cap)
  check_count(treatments, "treatments")
  group <- planned_column(rlang::enquo(group), "group")
  better <- rlang::arg_match(better)
  family <- rlang::arg_match(family)
  origin <- NULL
  if (inherits(rope, "best2_rope_candidates")) {
    if (nrow(rope) != 1) {
      best2_abort(
        c(
          "{.arg rope} must be one candidate, not {nrow(rope)}.",
          "i" = "Pick a row, such as {.code candidates[1, ]}?"
        ),
        class = "best2_error_bad_argument"
      )
    }
    origin <- rope$meaning
    rope <- c(rope$lower, rope$upper)
  }
  rope <- check_rope(rope)
  if (is.null(rope)) {
    best2_abort(
      c(
        "A plan needs a {.arg rope}.",
        "i" = "The ROPE decides when to ship and when to stop as
               equivalent. {.fn best_rope} suggests candidates."
      ),
      class = "best2_error_bad_argument"
    )
  }
  check_count(n, "n")
  check_mass(threshold, "threshold")
  if (!is.null(looks) && !inherits(looks, "best2_looks")) {
    best2_abort(
      "{.arg looks} must come from {.fn best_looks}.",
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(baseline)) {
    check_outcome(baseline, "baseline")
    baseline <- apply_cap(as.numeric(baseline), cap)
  }
  measured <- family %in% c("student", "mean")
  scaling <- if (!is.null(baseline) && measured) {
    list(center = mean(baseline), scale = stats::sd(baseline))
  }
  # Conversions: the SD of a 0/1 outcome at the baseline rate.
  if (family == "binomial" && !is.null(baseline)) {
    if (!all(baseline %in% c(0, 1))) {
      best2_abort(
        c(
          "{.arg baseline} must hold one 0 or 1 per unit for conversion
           rates.",
          "i" = "With only the rate at hand, give
                 {.code sd = sqrt(rate * (1 - rate))}."
        ),
        class = "best2_error_bad_argument"
      )
    }
    rate <- mean(baseline)
    sd <- sd %||% sqrt(rate * (1 - rate))
    # Centred at the baseline rate, so the prior does not move between looks.
    if (is.null(priors$center) && priors$preset == "default") {
      rate <- (sum(baseline) + 0.5) / (length(baseline) + 1)
      priors$center <- prior_normal(stats::qlogis(rate), 2)
    }
  }
  # Counts: the SD of the baseline counts, and the prior on the mean log
  # rate centred at their rate, so it does not move between looks.
  if (family == "count" && !is.null(baseline)) {
    sd <- sd %||% stats::sd(baseline)
    if (is.null(priors$center) && mean(baseline) > 0) {
      priors$center <- prior_normal(log(mean(baseline)), 2)
    }
  }
  sd <- sd %||% scaling$scale
  if (!is.null(sd)) check_number(sd, "sd", min = 0)
  check_plan_covariates(covariates, correlation, family)
  for (g in guardrails %||% list()) {
    if (!inherits(g, "best2_guardrail")) {
      best2_abort(
        "{.arg guardrails} must be a list of {.fn best_guardrail} objects.",
        class = "best2_error_bad_argument"
      )
    }
  }
  seed <- check_seed(seed)
  needs_prior <- identical(attr(looks, "type"), "bayes_factor") &&
    is.null(attr(looks, "prior"))
  if (needs_prior) {
    # Effects that matter start at the ROPE; the prior spreads the
    # alternative over effects up to a few times that size.
    attr(looks, "prior") <- prior_normal(0, 2 * max(abs(rope)))
  }
  # Several treatments share the error rate (Bonferroni), whatever the
  # correlation that the common reference gives their estimates.
  family_alpha <- attr(looks, "alpha") %||% (1 - threshold)
  if (treatments > 1) {
    looks <- split_alpha(looks, treatments)
    threshold <- 1 - (1 - threshold) / treatments
  }
  rule <- plan_rule(looks, threshold)
  plan <- list(
    schema = 1L,
    outcome = outcome, group = group, reference = reference,
    family = family,
    rope = rope, origin = origin, better = better, n = n,
    looks = looks, rule = rule, threshold = threshold,
    scaling = scaling, sd = sd, covariates = covariates,
    correlation = correlation, allocation = allocation,
    guardrails = guardrails, priors = priors, sampler = sampler,
    seed = seed, cap = cap, treatments = treatments,
    family_alpha = family_alpha,
    version = as.character(utils::packageVersion("best2")),
    created = format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")
  )
  plan$hash <- rlang::hash(plan[setdiff(names(plan), "created")])
  plan$operating <- if (!is.null(sd)) operating_characteristics(plan)
  if (is.null(scaling) && nrow(rule) > 1 && measured) {
    best2_inform(
      c(
        "No {.arg baseline}: the scale of the priors is taken at the first
         look and kept for the others.",
        "i" = "Give the outcome from before the experiment as
               {.arg baseline} to fix it now."
      ),
      class = "best2_message_scaling_first_look"
    )
  }
  structure(plan, class = "best2_plan")
}

# The same looks with the error rate of one treatment out of several.
split_alpha <- function(looks, treatments) {
  if (is.null(looks)) {
    return(NULL)
  }
  best_looks(
    n_looks = nrow(looks), timing = looks$fraction,
    type = attr(looks, "type"), alpha = attr(looks, "alpha") / treatments,
    sided = attr(looks, "sided"), prior = attr(looks, "prior")
  )
}

#' Guardrail metrics
#'
#' A guardrail is a metric that must not get worse while the experiment runs,
#' such as errors or page load time. [best_monitor()] fits it at each look and
#' stops the experiment when it is worse by more than `harm` with posterior
#' probability above the rule of the look.
#'
#' @param outcome Name of the guardrail column.
#' @param harm Smallest worsening that matters, in the guardrail's units.
#' @param better `"higher"` or `"lower"`: which direction is an improvement.
#' @param family The model of the metric, as in [best_fit()]. `NULL`
#'   (default) takes `"binomial"` for 0/1 and logical values and `"student"`
#'   for the others. The t model of `"student"` pays little attention to rare
#'   large values; give `"mean"` when those are the harm you fear, such as a
#'   few very slow pages.
#' @returns An object of class `best2_guardrail`.
#' @family planning
#' @export
#' @examples
#' best_guardrail(errors, harm = 0.5, better = "lower")
best_guardrail <- function(outcome, harm, better = c("higher", "lower"),
                           family = NULL) {
  outcome <- planned_column(rlang::enquo(outcome), "outcome")
  check_number(harm, "harm", min = 0)
  better <- rlang::arg_match(better)
  if (!is.null(family)) {
    family <- rlang::arg_match0(
      family, c("student", "mean", "binomial", "count")
    )
  }
  structure(
    list(outcome = outcome, harm = harm, better = better, family = family),
    class = "best2_guardrail"
  )
}

# The rule of each planned look: fraction, threshold and sides.
plan_rule <- function(looks, threshold) {
  if (is.null(looks)) {
    return(tibble::tibble(
      look = 1L, fraction = 1, threshold = threshold,
      sided = "two", bayes_factor = NA_real_
    ))
  }
  tibble::tibble(
    look = looks$look, fraction = looks$fraction,
    threshold = looks$threshold, sided = attr(looks, "sided"),
    bayes_factor = if ("bayes_factor" %in% names(looks)) {
      looks$bayes_factor
    } else {
      NA_real_
    }
  )
}

#' @export
print.best2_plan <- function(x, ...) {
  unit <- x$outcome
  cat(ui_strong(paste0(
    "Plan for ", unit, ": ", x$group, " against ", x$reference
  )), "\n", sep = "")
  cat("  ROPE: ", format_limit(x$rope[1]), " to ", format_limit(x$rope[2]),
    " (", x$better, " is better)", if (!is.null(x$origin)) {
      paste0("; ", x$origin)
    }, "\n",
    sep = ""
  )
  cat("  Rows per arm at the last look: ", count_text(x$n), "\n",
    sep = ""
  )
  if ((x$treatments %||% 1) > 1) {
    cat("  ", x$treatments, " treatments, which share the error rate of ",
      format(x$family_alpha), "\n",
      sep = ""
    )
  }
  if (!is.null(x$covariates)) {
    cat("  Adjusted for ", paste(x$covariates, collapse = ", "),
      if (!is.null(x$correlation)) {
        paste0(
          "; a correlation of ", format(x$correlation), " cuts the SD to ",
          format_percent(sqrt(1 - x$correlation^2)), " (Deng et al., 2013)"
        )
      } else {
        "; no correlation given, so the operating characteristics count no gain"
      },
      "\n",
      sep = ""
    )
  }
  if (!is.null(x$cap)) {
    cat("  Outcome capped",
      if (!is.na(x$cap[1])) paste0(" below at ", format(x$cap[1])),
      if (!is.na(x$cap[2])) paste0(" above at ", format(x$cap[2])),
      " in every look\n",
      sep = ""
    )
  }
  rule <- x$rule
  if (nrow(rule) == 1) {
    cat("  One look at the end, rule P > ", format(rule$threshold), "\n",
      sep = ""
    )
  } else if (identical(attr(x$looks, "type"), "bayes_factor")) {
    cat("  Bayes factor looks, ", rule$sided[1], "-sided, alpha ",
      attr(x$looks, "alpha"), ": ship when the Bayes factor of an effect ",
      "beyond the ROPE limit against one at it passes ",
      format(rule$bayes_factor[1]), " (excess beyond the limit: half of ",
      format(attr(x$looks, "prior")), "); ", nrow(rule),
      " looks planned, more allowed\n",
      sep = ""
    )
  } else {
    cat("  ", nrow(rule), " looks (", looks_name(attr(x$looks, "type")), ", ",
      rule$sided[1], "-sided, alpha ",
      format(signif(attr(x$looks, "alpha"), 3)),
      if ((x$treatments %||% 1) > 1) " for each treatment", "): rules ",
      paste(format_threshold(rule$threshold), collapse = list_mark()), "\n",
      sep = ""
    )
  }
  if (length(x$guardrails) > 0) {
    cat("  Guardrails: ", paste(vapply(x$guardrails, function(g) {
      paste0(g$outcome, " (harm ", format_limit(g$harm), ")")
    }, character(1)), collapse = ", "), "\n", sep = "")
  }
  prior <- if ((x$family %||% "student") %in% c("binomial", "count")) {
    effect <- resolve_prior(x$priors$effect %||% prior_normal(0, 1), 1, 1)
    limits <- exp(prior_quantile(effect, c(0.025, 0.975)))
    kind <- if (x$family == "binomial") "odds" else "rate"
    paste0(
      "log ", kind, " ratio ", format(effect), ": 95% of ", kind,
      " ratios between ", signif(limits[1], 2), " and ",
      signif(limits[2], 2), "."
    )
  } else {
    describe_priors(x$priors, x$scaling$scale %||% x$sd)[["difference"]]
  }
  cat("  Prior on the difference: ", prior, "\n", sep = "")
  cat(ui_muted(paste0(
    "  Seed ", x$seed, ", plan ", substr(x$hash, 1, 8), "\n"
  )))
  if (!is.null(x$operating)) {
    cat("\nWhat the plan does, from 20,000 simulated experiments",
      if ((x$treatments %||% 1) > 1) {
        " where one treatment has\nthe difference and the others have none"
      }, ":\n",
      sep = ""
    )
    o <- x$operating
    percent <- function(p) paste0(fixed_text(100 * p, 1), "%")
    shown <- data.frame(
      difference = format_limit(o$difference),
      ship = percent(o$ship),
      harm = percent(o$harm),
      equivalent = percent(o$equivalent),
      undecided = percent(o$undecided),
      `rows per arm` = count_text(round(o$expected_n)),
      check.names = FALSE
    )
    if ("ship_other" %in% names(o)) {
      shown <- tibble::add_column(shown,
        `ship another` = percent(o$ship_other), .after = "ship"
      )
    }
    print(shown, row.names = FALSE)
  }
  cat(ui_muted(paste(
    "\nbest_assumptions(plan) lists what the plan assumes;",
    "best_power(plan = plan) checks it with the plan's model.\n"
  )))
  invisible(x)
}

# Operating characteristics ----------------------------------------------------

# Decision at one look from the posterior probabilities beyond each ROPE
# limit. `above` = P(difference > upper limit), `below` = P(difference <
# lower limit). Ship and harm follow `better`.
look_action <- function(above, below, threshold, sided, better, final,
                        equivalence) {
  favour <- if (better == "higher") above else below
  against <- if (better == "higher") below else above
  ifelse(
    favour > threshold, "ship",
    ifelse(
      sided == "two" & against > threshold, "stop_harm",
      ifelse(
        equivalence & (1 - below) > threshold & (1 - above) > threshold,
        "stop_equivalent",
        ifelse(final, "stop_undecided", "continue")
      )
    )
  )
}

# Bayes factors of a Bayes factor plan at one look. To ship, the effect
# beyond the ROPE limit on the better side (half-normal prior with SD tau on
# the excess) is weighed against an effect exactly at that limit; to stop
# for harm, the same on the worse side. Each is a likelihood ratio
# martingale when the effect sits on its limit, so by Ville's inequality a
# false ship at the limit, the worst case for a ship, has probability at
# most 1 / bf (Schultzberg & Franberg, 2026, sec. 3.2.1).
bf_at_limits <- function(estimate, variance, tau, rope, better) {
  ship_limit <- if (better == "higher") rope[2] else rope[1]
  harm_limit <- if (better == "higher") rope[1] else rope[2]
  ship_side <- if (better == "higher") 1 else -1
  list(
    ship = log_bf10_normal(estimate - ship_limit, variance, tau, ship_side),
    harm = log_bf10_normal(estimate - harm_limit, variance, tau, -ship_side)
  )
}

# Decision at one look of a Bayes factor plan, from the log Bayes factors
# of bf_at_limits(). Equivalence is judged at the last look, with the
# posterior probabilities of the other plans.
look_action_bf <- function(log_bf, bf, sided, above, below, threshold,
                           final, equivalence) {
  ifelse(
    log_bf$ship > log(bf), "ship",
    ifelse(
      sided == "two" & log_bf$harm > log(bf), "stop_harm",
      ifelse(
        final & equivalence & (1 - below) > threshold &
          (1 - above) > threshold,
        "stop_equivalent",
        ifelse(final, "stop_undecided", "continue")
      )
    )
  )
}

# Plans saved before Bayes factor looks have no such column.
rule_bayes_factor <- function(rule, k) {
  if ("bayes_factor" %in% names(rule)) rule$bayes_factor[k] else NA_real_
}

operating_characteristics <- function(plan, n_paths = 20000) {
  if ((plan$treatments %||% 1) > 1) {
    return(operating_characteristics_arms(plan, n_paths))
  }
  rope <- plan$rope
  effects <- unique(c(0, rope, 2 * rope[2], 2 * rope[1]))
  effects <- sort(effects)
  rule <- plan$rule
  fractions <- rule$fraction
  n_look <- pmax(2, round(plan$n * fractions))
  se <- plan_sd(plan) * sqrt(2 / n_look)
  equivalence <- diff(rope) > 0
  rows <- with_package_seed(plan$seed, lapply(effects, function(delta) {
    # Cumulative estimates at each look: running means of independent
    # increments, so the estimates are correlated as in one experiment.
    added <- diff(c(0, n_look))
    sums <- matrix(stats::rnorm(n_paths * length(n_look)), n_paths)
    sums <- sweep(sums, 2, sqrt(added), "*")
    for (k in seq_along(n_look)[-1]) {
      sums[, k] <- sums[, k - 1] + sums[, k]
    }
    estimate <- delta + plan_sd(plan) * sqrt(2) *
      sweep(sums, 2, n_look, "/")
    action <- rep("continue", n_paths)
    stopped_at <- rep(NA_integer_, n_paths)
    tau <- attr(plan$looks, "prior")$sd
    for (k in seq_along(n_look)) {
      open <- action == "continue"
      if (!any(open)) break
      above <- stats::pnorm((estimate[open, k] - rope[2]) / se[k])
      below <- stats::pnorm((rope[1] - estimate[open, k]) / se[k])
      action[open] <- if (is.na(rule_bayes_factor(rule, k))) {
        look_action(
          above, below, rule$threshold[k], rule$sided[k], plan$better,
          final = k == length(n_look), equivalence = equivalence
        )
      } else {
        look_action_bf(
          bf_at_limits(estimate[open, k], se[k]^2, tau, rope, plan$better),
          rule_bayes_factor(rule, k), rule$sided[k], above, below,
          rule$threshold[k],
          final = k == length(n_look), equivalence = equivalence
        )
      }
      stopped_at[open & action != "continue"] <- k
    }
    tibble::tibble(
      difference = delta,
      ship = mean(action == "ship"),
      harm = mean(action == "stop_harm"),
      equivalent = mean(action == "stop_equivalent"),
      undecided = mean(action == "stop_undecided"),
      expected_n = mean(n_look[stopped_at])
    )
  }))
  dplyr::bind_rows(rows)
}

# The same for several treatments: the first has the difference and the others
# none, and all share the reference, so their estimates are correlated.
operating_characteristics_arms <- function(plan, n_paths) {
  rope <- plan$rope
  effects <- sort(unique(c(0, rope, 2 * rope[2], 2 * rope[1])))
  rule <- plan$rule
  n_look <- pmax(2, round(plan$n * rule$fraction))
  se <- plan_sd(plan) * sqrt(2 / n_look)
  k <- plan$treatments
  sign <- if (plan$better == "lower") -1 else 1
  tau <- attr(plan$looks, "prior")$sd
  arm_means <- function() {
    added <- diff(c(0, n_look))
    steps <- matrix(stats::rnorm(n_paths * length(n_look)), n_paths)
    sums <- sweep(steps, 2, sqrt(added), "*")
    for (j in seq_along(n_look)[-1]) sums[, j] <- sums[, j - 1] + sums[, j]
    plan_sd(plan) * sweep(sums, 2, n_look, "/")
  }
  rows <- with_package_seed(plan$seed, lapply(effects, function(delta) {
    reference <- arm_means()
    estimates <- lapply(seq_len(k), function(j) {
      arm_means() - reference + if (j == 1) delta else 0
    })
    action <- rep("continue", n_paths)
    shipped <- rep(NA_integer_, n_paths)
    stopped_at <- rep(NA_integer_, n_paths)
    for (l in seq_along(n_look)) {
      open <- which(action == "continue")
      if (length(open) == 0) break
      estimate <- vapply(
        estimates, function(e) e[open, l], numeric(length(open))
      )
      estimate <- matrix(estimate, ncol = k)
      above <- stats::pnorm((estimate - rope[2]) / se[l])
      below <- stats::pnorm((rope[1] - estimate) / se[l])
      final <- l == length(n_look)
      each <- if (is.na(rule_bayes_factor(rule, l))) {
        look_action(
          above, below, rule$threshold[l], rule$sided[l], plan$better,
          final = final, equivalence = diff(rope) > 0
        )
      } else {
        look_action_bf(
          bf_at_limits(estimate, se[l]^2, tau, rope, plan$better),
          rule_bayes_factor(rule, l), rule$sided[l], above, below,
          rule$threshold[l],
          final = final, equivalence = diff(rope) > 0
        )
      }
      together <- combine_actions(
        matrix(each, ncol = k), sign * estimate, final
      )
      action[open] <- together$action
      shipped[open] <- together$arm
      stopped_at[open[together$action != "continue"]] <- l
    }
    tibble::tibble(
      difference = delta,
      ship = mean(action == "ship" & shipped == 1),
      ship_other = mean(action == "ship" & shipped != 1),
      harm = mean(action == "stop_harm"),
      equivalent = mean(action == "stop_equivalent"),
      undecided = mean(action == "stop_undecided"),
      expected_n = mean(n_look[stopped_at])
    )
  }))
  dplyr::bind_rows(rows)
}

# One action for a test from the actions of its treatments, one row per test
# and one column per treatment. `gain` is the estimate, higher is better. The
# best treatment that may ship ships; the test stops early without one only
# when every treatment is done.
combine_actions <- function(each, gain, final) {
  ships <- each == "ship"
  gain[!ships] <- -Inf
  any_ship <- rowSums(ships) > 0
  done <- rowSums(each == "stop_harm" | each == "stop_equivalent")
  harm <- rowSums(each == "stop_harm")
  k <- ncol(each)
  action <- ifelse(
    any_ship, "ship",
    ifelse(
      harm == k, "stop_harm",
      ifelse(
        done == k, "stop_equivalent",
        if (final) "stop_undecided" else "continue"
      )
    )
  )
  arm <- max.col(gain, ties.method = "first")
  list(action = action, arm = ifelse(any_ship, arm, NA_integer_))
}

#' SD the plan expects at the looks: the outcome SD, reduced by
#' sqrt(1 - correlation^2) when the looks adjust for covariates (Deng et
#' al., 2013).
#' @noRd
plan_sd <- function(plan) {
  if (is.null(plan$sd)) {
    return(NULL)
  }
  plan$sd * sqrt(1 - (plan$correlation %||% 0)^2)
}

check_plan_covariates <- function(covariates, correlation,
                                  family, call = rlang::caller_env()) {
  if (!is.null(covariates)) {
    ok <- is.character(covariates) && length(covariates) > 0 &&
      !anyNA(covariates)
    if (!ok) {
      best2_abort(
        c(
          "{.arg covariates} must be column names.",
          "i" = "For example {.code covariates = \"minutes_before\"}."
        ),
        class = "best2_error_bad_argument",
        call = call
      )
    }
    if (!family %in% c("student", "mean", "binomial", "count")) {
      best2_abort(
        "Covariates are not available yet for the {family} family.",
        class = "best2_error_bad_argument",
        call = call
      )
    }
  }
  if (!is.null(correlation)) {
    ok <- is.numeric(correlation) && length(correlation) == 1 &&
      !is.na(correlation) && correlation >= 0 && correlation < 1
    if (!ok) {
      best2_abort(
        "{.arg correlation} must be a number from 0 up to, but not
         including, 1.",
        class = "best2_error_bad_argument",
        call = call
      )
    }
    if (is.null(covariates)) {
      best2_abort(
        c(
          "{.arg correlation} needs {.arg covariates}.",
          "i" = "The gain from the correlation comes from adjusting each
                 look for the covariates."
        ),
        class = "best2_error_bad_argument",
        call = call
      )
    }
  }
  invisible()
}

#' Limits to cap an outcome at, from numbers or a best_metric() result
#' @noRd
check_cap <- function(cap, call = rlang::caller_env()) {
  if (is.null(cap)) {
    return(NULL)
  }
  if (inherits(cap, "best2_metric")) {
    chosen <- cap[cap$recommended, ]
    if (nrow(chosen) == 0) {
      best2_abort(
        "No version of the metric passed in {.arg cap}, so none can be used.",
        class = "best2_error_bad_argument",
        call = call
      )
    }
    if (is.na(chosen$upper) && is.na(chosen$lower)) {
      return(NULL)
    }
    return(c(chosen$lower, chosen$upper))
  }
  if (is.numeric(cap) && length(cap) == 1) {
    cap <- c(NA_real_, cap)
  }
  ok <- is.numeric(cap) && length(cap) == 2 && !all(is.na(cap)) &&
    (anyNA(cap) || cap[1] < cap[2])
  if (!ok) {
    best2_abort(
      c(
        "{.arg cap} must be an upper limit, two limits, or a
         {.fn best_metric} result.",
        "i" = "For example {.code cap = 640} or {.code cap = c(-50, 50)}."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  cap
}

apply_cap <- function(y, cap) {
  if (is.null(cap)) {
    return(y)
  }
  if (!is.na(cap[2])) y <- pmin(y, cap[2])
  if (!is.na(cap[1])) y <- pmax(y, cap[1])
  y
}

# References ----------------------------------------------------------------
#
# Schultzberg, M., & Franberg, M. (2026). Bayesian inference procedures for
# A/B testing: An overview. arXiv. https://doi.org/10.48550/arXiv.2608.12949
