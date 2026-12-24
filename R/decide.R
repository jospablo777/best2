#' Decide whether the difference matters
#'
#' Compares each treatment with the reference against the region of practical
#' equivalence (ROPE), the differences too small to matter.
#'
#' Two rules are available:
#'
#' * `"rope"` (default) decides when more than `threshold` of the posterior lies
#'   in one zone: below the ROPE, inside it, or above it. With a threshold of
#'   0.95 it acts only when the same action has the smaller expected loss for
#'   every ratio of the costs of the two errors between 1/19 and 19, and
#'   withholds the decision otherwise (Schwaferts & Augustin, 2020, section
#'   3.3, where the zones are inside and outside the ROPE; best2 applies the
#'   rule to each of the three zones). The probabilities do not depend on the
#'   scale of the effect (Etz et al., 2024).
#' * `"hdi_rope"` is the rule of Kruschke (2018): decide when the highest
#'   density interval with probability `mass` lies entirely in one zone. Its
#'   answer can change with the scale on which the interval is computed.
#'
#' `cost_ratio` states the stakes directly: how many times worse a wrong
#' decision is than no decision. A decision then needs a posterior
#' probability of `cost_ratio / (1 + cost_ratio)`, the Bayes rule for two
#' actions with those costs (Koenker & Gu, 2026, sec. 7.1, p. 119). The
#' default threshold of 0.95 is `cost_ratio = 19`. Schwaferts and Augustin
#' (2020, p. 16) criticize that number as arbitrary and ask for the range of
#' cost ratios of the real decision. Two ratios give it: `cost_ratio = c(19,
#' 4)` asks 95% to say that the treatment differs and 80% to say that it is
#' equivalent (their eqs. 11 and 12).
#'
#' The column `skeptical` gives the decision of a reader whose prior on the
#' difference is normal around 0 with the limit of the ROPE as its SD, the
#' skeptical prior of [best_prior_guide()]. When a treatment is better or worse
#' under the prior of the fit and this reader would not decide so, the print
#' says it: the conclusion then rests on the prior, and Kruschke (2021, p. 1288)
#' asks to report it. The skeptical posterior is computed from the normal
#' approximation of the likelihood of the difference, with `rule = "rope"`. A
#' prior that you chose for the fit has no part in it.
#'
#' With a small ROPE that prior is narrow, and the data can contradict it. The
#' column `skeptical_p` is the prior predictive p-value of Box (1980): how often
#' an estimate would fall as far from 0 as yours if the skeptical prior were
#' right. Held (2019, sec. 3) judges a skeptical prior with it. Below 0.01 the
#' print says that the data contradict that reader's prior.
#'
#' Neither rule controls the false positive rate when the data are checked
#' repeatedly; use a plan from `best_looks()` for that. Deciding again each
#' time new data arrive, and stopping at the first decision, is peeking: a
#' posterior probability keeps its meaning under such stopping only when the
#' prior is the true distribution of effects (Deng, Lu & Chen, 2016), and
#' with the default or other convenient priors the guarantee breaks down
#' (de Heide & Grunwald, 2021). The plans of [best_plan()] fix the looks and
#' their rules in advance and have measured error rates.
#'
#' The expected losses are reported to compare the arms, not to stop on:
#' stopping as soon as the expected loss of shipping is small ships changes
#' with no effect about half the time under a flat prior, which is a good
#' rule only if a launch with no effect costs nothing (Spotify Engineering,
#' 2026). In the simulations of Schultzberg and `r "Fr\u00e5nberg"`
#' (2026, table 2), with a check after every pair of rows up to 5,000 per
#' arm and no effect, a flat-prior rule P(B > A) > 0.95 declared B the
#' winner 45% of the time and expected-loss stopping 50%; stopping on a
#' Bayes factor with a proper prior kept the rate at 3.9%. A call of
#' `best_decide()` on an experiment decided before with fewer rows warns
#' about it.
#'
#' @section Large samples:
#' With enough rows the posterior sits on one side of every limit, and three
#' questions are left.
#'
#' How far from the limit is the effect? `rope_distance` is the distance between
#' the interval and the nearer limit of the ROPE, in widths of the ROPE, and 0
#' when the interval crosses a limit. `at_edge` marks a decision whose whole
#' interval lies within a tenth of a width of one limit, on either side. The
#' rule is sure of it, and the effect is still about as large as the smallest
#' one that you said matters.
#'
#' Does it pay? With `cost`, the smallest gain per row that pays for the change,
#' the decision gains the action with the larger expected value: act when the
#' expected gain is larger than the cost. Each effect counts for its size, so
#' an effect on the limit has no jump: either action gives nearly the same, and
#' the print says it. This rule has no error rate. With a cost of 0 and no
#' effect it acts half the time, so set the cost of the launch and its upkeep.
#' It gains more than the rule of the ROPE when the prior is that of the real
#' effects ([as_prior()] takes it from past tests). The default prior is almost
#' flat, and with small tests it acts on luck: in
#' `validation/expected-value.R`, with 100 rows per arm, it gained less than the
#' rule of the ROPE. The print warns when that can matter.
#'
#' Is the estimate itself right? More rows reduce the sampling error and leave
#' the bias of the assignment, the logging and the analysis as it was (Schuemie
#' et al., 2018). `bias` adds it to the uncertainty of the difference.
#'
#' The probabilities are summaries of the posterior under a stated rule,
#' not evidence that an effect is exactly zero (Rouder et al., 2018).
#'
#' @section Formulas:
#' Write \eqn{\Delta}{Delta} for the difference (treatment minus reference)
#' and \eqn{[L, U]} for the ROPE. From the posterior draws,
#' \deqn{p_{\mathrm{lower}} = P(\Delta < L \mid y), \quad
#'   p_{\mathrm{inside}} = P(L \le \Delta \le U \mid y), \quad
#'   p_{\mathrm{higher}} = P(\Delta > U \mid y).}{p_lower = P(Delta < L | y),
#'   p_inside = P(L <= Delta <= U | y),  p_higher = P(Delta > U | y).}
#' The `"rope"` rule decides for the zone whose probability exceeds
#' `threshold` (Schwaferts & Augustin, 2020). With `cost_ratio` \eqn{k},
#' `threshold` is \eqn{k/(1 + k)}, where acting wrongly costs \eqn{k} and
#' waiting costs 1 (Koenker & Gu, 2026, sec. 7.1, p. 119). The
#' `"hdi_rope"` rule decides when the HDI of mass `mass` lies inside one
#' zone (Kruschke, 2018). When higher is better, the expected losses are
#' \deqn{\mathrm{loss}_{\mathrm{treatment}} = E[\max(0, -\Delta) \mid y],
#'   \quad \mathrm{loss}_{\mathrm{reference}} = E[\max(0, \Delta) \mid
#'   y],}{loss_treatment = E[max(0, -Delta) | y],  loss_reference =
#'   E[max(0, Delta) | y],}
#' the expected shortfall of choosing each arm, in outcome units; the signs
#' swap when lower is better.
#'
#' @param fit An object returned by [best_fit()].
#' @param rope Region of practical equivalence in outcome units, one positive
#'   number or two limits. Defaults to the ROPE given to [best_fit()]. Set it
#'   before looking at the results.
#' @param rule `"rope"` or `"hdi_rope"`, described above.
#' @param threshold Probability a zone must exceed for a decision with
#'   `rule = "rope"`.
#' @param cost_ratio Optional. How many times worse a wrong decision is than
#'   no decision, a number of at least 1. It sets `threshold` to
#'   `cost_ratio / (1 + cost_ratio)`; give one or the other. Two numbers set
#'   apart the cost of a wrong difference and that of a wrong equivalence.
#' @param mass Probability of the highest density interval with
#'   `rule = "hdi_rope"`.
#' @param planned_n Optional planned rows per arm. When the smaller arm
#'   holds less than 90% of it, the decision warns that this is an early
#'   look, where a rule meant for one analysis at the planned size has no
#'   error rate (Schultzberg & `r "Fr\u00e5nberg"`, 2026).
#' @param history Optional result of [best_shrink()] from past tests of the
#'   same metric, in the units of the difference. The decision then gains
#'   `p_as_large`, the share of the effects of new tests, as the past ones
#'   predict them, at least as large as this estimate; below 1% the print
#'   asks to check the implementation, the logging and the sample ratio
#'   before acting, since surprising results need stronger evidence
#'   (Kohavi et al., 2022, sec. 3).
#' @param ignore_srm If `FALSE` (default), a fit whose arm sizes failed the
#'   sample ratio check (`allocation` in [best_fit()], p below 0.001) gets
#'   the decision `"invalid"`. A broken assignment biases every estimate, so
#'   the cause comes first (Fabijan et al., 2019). Set `TRUE` only once the
#'   cause is known and harmless.
#' @param cost Optional. The smallest gain per row that pays for the change, in
#'   outcome units, as in [best_more_data()] and [best_shrink()]. The decision
#'   then gains `net_gain`, `action` and `expected_regret`.
#' @param bias Optional. The bias that more rows don't remove: the result of
#'   [best_bias()], or its SD in outcome units. Every probability, interval and
#'   loss of the decision then includes it.
#' @returns A tibble of class `best2_decision` with one row per contrast: the
#'   ROPE, the probability below, inside and above it, the decision
#'   (`"better"`, `"worse"`, `"equivalent"`, `"undecided"` or `"invalid"`,
#'   from the side of the treatment, using `better` from [best_fit()]), a
#'   sentence stating it, the expected loss of choosing each arm in outcome
#'   units, `skeptical`, the decision under a skeptical prior, `skeptical_p`,
#'   the p-value of the data under that prior, the limits of the highest
#'   density interval of the difference (`lower`, `upper`),
#'   `rope_distance` and `at_edge`. With `cost`, also the expected gain less
#'   the cost (`net_gain`), the `action` with the larger expected value
#'   (`"act"` or `"keep"`), `expected_regret`, what that action is expected to
#'   lose against the best one, per row, and `break_even`, `TRUE` when the whole
#'   interval of the net gain lies within a tenth of the ROPE's width of zero.
#'   The attribute
#'   `looks` counts earlier decisions on the same experiment with fewer rows in
#'   this session.
#' @references
#' Box, G. E. P. (1980). Sampling and Bayes' inference in scientific modelling
#' and robustness. *Journal of the Royal Statistical Society: Series A,
#' 143*(4), 383-430. \doi{10.2307/2982063}
#'
#' Held, L. (2019). The assessment of intrinsic credibility and a new argument
#' for p < 0.005. *Royal Society Open Science, 6*(3), 181534.
#' \doi{10.1098/rsos.181534}
#'
#' Kruschke, J. K. (2018). Rejecting or accepting parameter values in Bayesian
#' estimation. *Advances in Methods and Practices in Psychological Science,
#' 1*(2), 270-280. \doi{10.1177/2515245918771304}
#'
#' Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
#' Human Behaviour, 5*, 1282-1291. \doi{10.1038/s41562-021-01177-7}
#'
#' Spotify Engineering (2026). Why Spotify is not using Bayesian A/B
#' testing. <https://engineering.atspotify.com/2026/9/why-spotify-is-not-using-bayesian-a-b-testing/>
#'
#' Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
#' busters: Common misunderstandings in online controlled experiments. In
#' *Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery and
#' Data Mining* (pp. 3168-3177). \doi{10.1145/3534678.3539160}
#'
#' Schultzberg, M., & `r "Fr\u00e5nberg"`, M. (2026). Bayesian inference
#' procedures for A/B testing: An overview. *arXiv*.
#' \doi{10.48550/arXiv.2608.12949}
#'
#' Fabijan, A., Gupchup, J., Gupta, S., Omhover, J., Qin, W., Vermeer, L., &
#' Dmitriev, P. (2019). Diagnosing sample ratio mismatch in online
#' controlled experiments: A taxonomy and rules of thumb for practitioners.
#' In *Proceedings of the 25th ACM SIGKDD International Conference on
#' Knowledge Discovery & Data Mining* (pp. 2156-2164).
#' \doi{10.1145/3292500.3330722}
#'
#' Schuemie, M. J., Hripcsak, G., Ryan, P. B., Madigan, D., & Suchard, M. A.
#' (2018). Empirical confidence interval calibration for population-level effect
#' estimation studies in observational healthcare data. *Proceedings of the
#' National Academy of Sciences, 115*(11), 2571-2577.
#' \doi{10.1073/pnas.1708282114}
#'
#' Schwaferts, P., & Augustin, T. (2020). *Bayesian decisions using regions of
#' practical equivalence (ROPE): Foundations* (Technical Report No. 235).
#' Department of Statistics, LMU Munich.
#' <https://epub.ub.uni-muenchen.de/74222/>
#'
#' de Heide, R., & Grunwald, P. D. (2021). Why optional stopping can be a
#' problem for Bayesians. *Psychonomic Bulletin & Review, 28*(3), 795-812.
#' \doi{10.3758/s13423-020-01803-x}
#'
#' Deng, A., Lu, J., & Chen, S. (2016). Continuous monitoring of A/B tests
#' without pain: Optional stopping in Bayesian testing. In *2016 IEEE
#' International Conference on Data Science and Advanced Analytics* (pp.
#' 243-252). \doi{10.1109/DSAA.2016.33}
#'
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#'
#' Rouder, J. N., Haaf, J. M., & Vandekerckhove, J. (2018). Bayesian inference
#' for psychology, part IV: Parameter estimation and Bayes factors.
#' *Psychonomic Bulletin & Review, 25*(1), 102-113.
#' \doi{10.3758/s13423-017-1420-7}
#'
#' Etz, A., `r "Ch\u00e1vez"` de la `r "Pe\u00f1a"`, A. F., Baroja, L.,
#' Medriano, K., &
#' Vandekerckhove, J. (2024). The HDI + ROPE decision rule is logically
#' incoherent but we can fix it. *Psychological Methods*.
#' \doi{10.1037/met0000660}
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' best_decide(fit)
#' best_decide(fit, rope = 0.5)
#' # A wrong launch costs 4 times as much as waiting: threshold 0.8.
#' best_decide(fit, cost_ratio = 4)
#' # The drug pays for itself from a gain of 0.8 points per person.
#' best_decide(fit, cost = 0.8)
#' }
best_decide <- function(fit, rope = fit$rope, rule = c("rope", "hdi_rope"),
                        threshold = defaults$decision_threshold,
                        mass = 0.95, cost_ratio = NULL, ignore_srm = FALSE,
                        history = NULL, planned_n = NULL, cost = NULL,
                        bias = NULL) {
  check_result(fit)
  if (!is.null(cost)) check_number(cost, "cost")
  bias <- check_bias(bias)
  if (!is.null(cost_ratio)) {
    if (!missing(threshold)) {
      best2_abort(
        "Give {.arg threshold} or {.arg cost_ratio}, not both.",
        class = "best2_error_bad_argument"
      )
    }
    if (length(cost_ratio) == 2) {
      for (one in cost_ratio) check_number(one, "cost_ratio", min = 0)
    } else {
      check_number(cost_ratio, "cost_ratio", min = 0)
    }
    if (any(cost_ratio < 1)) {
      best2_abort(
        c(
          "{.arg cost_ratio} must be at least 1.",
          "i" = "Below 1, a wrong decision would cost less than waiting, and
                 two zones could both pass the threshold."
        ),
        class = "best2_error_bad_argument"
      )
    }
    threshold <- cost_ratio / (1 + cost_ratio)
  }
  for (one in threshold) check_mass(one, "threshold")
  # One for the differences and one for the equivalence.
  threshold <- rep_len(threshold, 2)
  rule <- rlang::arg_match(rule)
  rope <- check_rope(rope)
  if (is.null(rope)) {
    best2_abort(
      c(
        "{.fn best_decide} needs a ROPE.",
        "i" = "Set it in {.fn best_fit} before looking at the results, or pass
               {.arg rope}, for example {.code rope = 0.5}."
      ),
      class = "best2_error_no_rope"
    )
  }
  check_mass(mass)
  labels <- contrast_labels(fit)
  rows <- lapply(seq_along(labels), function(k) {
    difference <- add_bias(contrast_draws(fit, k)$difference, bias, k)
    decision <- decide_contrast(
      fit, difference, labels[k], k, rope, rule, threshold, mass, bias
    )
    dplyr::bind_cols(
      decision,
      edge_of_rope(difference, rope, mass, decision$decision),
      if (!is.null(cost)) expected_value(fit, difference, cost, rope, mass)
    )
  })
  out <- dplyr::bind_rows(rows)
  if (!is.null(planned_n)) {
    check_count(planned_n, "planned_n")
    reached <- min(fit$arms$n)
    if (reached < 0.9 * planned_n) {
      best2_warn(
        c(
          "This is an early look: {count_text(reached)} rows in
           the smaller arm of the {count_text(planned_n)}
           planned.",
          "i" = "A rule meant for one analysis at the planned size has no
                 error rate before it; plan looks with {.fn best_looks}."
        ),
        class = "best2_warning_early_look"
      )
    }
  }
  if (!is.null(history)) {
    check_class(history, "best2_shrink", "best_shrink")
    out$p_as_large <- vapply(seq_along(labels), function(k) {
      surprise_share(contrast_draws(fit, k)$difference, history)
    }, numeric(1))
  }
  if (!isTRUE(ignore_srm) && srm_failed(fit)) {
    out$decision <- "invalid"
    out$skeptical <- NA_character_
    out$skeptical_p <- NA_real_
    out$at_edge <- FALSE
    if (!is.null(cost)) out$action <- NA_character_
    out$statement <- paste0(
      "Invalid: the arm sizes don't match the planned allocation (p = ",
      signif(fit$srm_p, 2), "), so the assignment is suspect and no effect ",
      "can be trusted. Find the cause before reading the result."
    )
  }
  attr(out, "threshold") <- unique(threshold)
  attr(out, "mass") <- mass
  attr(out, "cost") <- cost
  attr(out, "side") <- if (fit$better == "higher") 1 else -1
  attr(out, "default_prior") <- is.null(fit$priors$effect) ||
    identical(fit$priors, best_priors())
  attr(out, "bias") <- if (!is.null(bias)) bias_floor(bias)
  attr(out, "looks") <- record_look(fit)
  attr(out, "estimand") <- estimand_of(fit)
  out <- result_table(out, "best2_decision")
  out
}

# Where the interval lies from the nearer limit of the ROPE, in widths of the
# ROPE: the gap to its closest end, 0 when it crosses a limit. A decision is at
# the edge when both ends are near one limit, on either side of it.
edge_of_rope <- function(difference, rope, mass, decision) {
  interval <- compute_interval(difference, mass, "hdi")
  width <- diff(rope)
  gap <- if (interval[1] > rope[2]) {
    interval[1] - rope[2]
  } else if (interval[2] < rope[1]) {
    rope[1] - interval[2]
  } else {
    max(0, min(interval[1] - rope[1], rope[2] - interval[2]))
  }
  near <- vapply(rope, function(limit) max(abs(interval - limit)), numeric(1))
  decided <- decision %in% c("better", "worse", "equivalent")
  tibble::tibble(
    lower = interval[[1]], upper = interval[[2]],
    rope_distance = gap / width,
    at_edge = decided && min(near) <= defaults$decision_edge * width
  )
}

# The action with the larger expected value when the change costs `cost` per
# row, and what it is expected to lose against the best action. `break_even`
# when the whole interval of the net gain lies within a tenth of the ROPE's
# width of zero.
expected_value <- function(fit, difference, cost, rope, mass) {
  net <- (if (fit$better == "higher") difference else -difference) - cost
  act <- mean(net) > 0
  ends <- compute_interval(net, mass, "hdi")
  tibble::tibble(
    net_gain = mean(net),
    action = if (act) "act" else "keep",
    expected_regret = mean(pmax(0, if (act) -net else net)),
    break_even = max(abs(ends)) <= defaults$decision_edge * diff(rope)
  )
}

# Share of the effects of new tests, as the past tests of `history`
# predict them, at least as far from zero as this estimate in its
# direction (Kohavi et al., 2022, sec. 3: surprising results need stronger
# evidence).
surprise_share <- function(difference, history) {
  estimate <- stats::median(difference)
  past <- new_effects(history)
  if (estimate >= 0) mean(past >= estimate) else mean(past <= estimate)
}

srm_failed <- function(fit) {
  p <- fit$srm_p %||% NA_real_
  !is.na(p) && p < defaults$srm_p
}

# Decisions made in this session, by experiment: the outcome, group, arms,
# family and covariates name an experiment, and the rows per arm tell a later
# look from a repeat of the same one.
look_log <- new.env(parent = emptyenv())

#' Record a decision and warn when the same experiment was decided before
#' with fewer rows, which is peeking (Deng et al., 2016; de Heide &
#' Grunwald, 2021). Returns the number of earlier looks with fewer rows.
#' @noRd
record_look <- function(fit) {
  if (!isTRUE(getOption("best2.peeking", TRUE))) {
    return(0L)
  }
  key <- rlang::hash(list(
    fit$names$outcome, fit$names$group, fit$arms$name, fit$family,
    fit$names$covariates
  ))
  n <- fit$arms$n
  seen <- look_log[[key]] %||% list()
  earlier <- Filter(function(m) {
    length(m) == length(n) && all(m <= n) && any(m < n)
  }, seen)
  if (!any(vapply(seen, identical, logical(1), n))) {
    look_log[[key]] <- c(seen, list(n))
  }
  if (length(earlier) > 0) {
    previous <- max(vapply(earlier, sum, numeric(1)))
    best2_warn(
      c(
        "This experiment was decided before with
         {count_text(previous)} rows; it now has
         {count_text(sum(n))}.",
        "i" = "Deciding again as data arrive inflates false positives: under
               a flat prior, P(B > A) > 0.95 checked after every pair of rows
               declared 45% of changes with no effect as wins (Schultzberg &
               Fr\u00e5nberg, 2026, table 2).",
        "i" = "Plan the looks with {.fn best_plan} and {.fn best_looks}, and
               follow them with {.fn best_monitor}.",
        "i" = "Turn this check off with {.code options(best2.peeking =
               FALSE)}."
      ),
      class = "best2_warning_peeking"
    )
  }
  length(earlier)
}

decide_contrast <- function(fit, difference, label, k, rope, rule, threshold,
                            mass, bias = NULL) {
  p_lower <- mean(difference < rope[1])
  p_inside <- mean(difference >= rope[1] & difference <= rope[2])
  p_higher <- mean(difference > rope[2])
  probabilities <- c(lower = p_lower, inside = p_inside, higher = p_higher)
  zone <- if (rule == "rope") {
    warn_unstable(
      difference, rope, probabilities, threshold[c(1, 2, 1)], label,
      posterior::nchains(fit$draws)
    )
    decided_zone(probabilities, threshold)
  } else {
    hdi <- compute_interval(difference, mass, "hdi")
    if (hdi[1] > rope[2]) {
      "higher"
    } else if (hdi[2] < rope[1]) {
      "lower"
    } else if (hdi[1] >= rope[1] && hdi[2] <= rope[2]) {
      "inside"
    } else {
      "undecided"
    }
  }
  name_zone <- function(zone) {
    switch(zone,
      inside = "equivalent",
      undecided = "undecided",
      higher = if (fit$better == "higher") "better" else "worse",
      lower = if (fit$better == "higher") "worse" else "better"
    )
  }
  decision <- name_zone(zone)
  skeptic <- if (rule == "rope") {
    skeptical_reader(fit, difference, rope, k)
  }
  if (decision == "undecided") {
    inform_unreachable(fit, difference, rope, k, label, bias)
  }
  tibble::tibble(
    contrast = label,
    rule = rule,
    rope_lower = rope[1],
    rope_upper = rope[2],
    p_lower = p_lower,
    p_inside = p_inside,
    p_higher = p_higher,
    decision = decision,
    statement = decision_statement(fit, k, zone, rope, rule, threshold, mass,
      p = probabilities
    ),
    loss_treatment = mean(pmax(0, if (fit$better == "higher") {
      -difference
    } else {
      difference
    })),
    loss_reference = mean(pmax(0, if (fit$better == "higher") {
      difference
    } else {
      -difference
    })),
    skeptical = if (is.null(skeptic)) {
      NA_character_
    } else {
      name_zone(decided_zone(skeptic$probabilities, threshold))
    },
    skeptical_p = skeptic$p %||% NA_real_
  )
}

# The zone whose probability passes its threshold: the first one for a
# difference and the second one for equivalence.
decided_zone <- function(probabilities, threshold) {
  above <- names(probabilities)[probabilities > threshold[c(1, 2, 1)]]
  if (length(above) == 1) above else "undecided"
}

# A reader with a normal prior around 0 whose SD is the limit of the ROPE: the
# probabilities of the zones, from the normal approximation of the likelihood,
# and the p-value of the estimate under that prior (Box, 1980). None without a
# ROPE, or when the draws don't vary. The reader takes the data alone: the
# prior of the fit is not theirs.
skeptical_reader <- function(fit, difference, rope, k) {
  sd <- max(abs(rope))
  if (sd == 0 || stats::sd(difference) == 0) {
    return(NULL)
  }
  likelihood <- difference_of_data(fit, difference, k)
  variance <- 1 / (1 / likelihood$variance + 1 / sd^2)
  mean <- variance * likelihood$estimate / likelihood$variance
  below <- stats::pnorm(rope, mean, sqrt(variance))
  away <- abs(likelihood$estimate) / sqrt(likelihood$variance + sd^2)
  list(
    probabilities = c(
      lower = below[1], inside = below[2] - below[1], higher = 1 - below[2]
    ),
    p = 2 * stats::pnorm(-away)
  )
}

decision_statement <- function(fit, k, zone, rope, rule, threshold, mass, p) {
  arms <- fit$arms
  treatment <- fit$contrasts$treatment[k]
  reference <- fit$contrasts$reference[k]
  if (nrow(arms) == 1 && !is_paired(fit)) {
    treatment <- paste("The", center_name(fit))
  }
  # Each probability beside the threshold of its zone.
  zones <- c("lower", "inside", "higher")
  shown <- format_beside(p[zones], threshold[c(1, 2, 1)])
  names(shown) <- zones
  # The other sentences name the arms.
  undecided <- if (nrow(arms) > 2) {
    paste0("Undecided for ", contrast_labels(fit)[k], ": ")
  } else {
    "Undecided: "
  }
  how <- if (zone == "undecided") {
    ""
  } else if (rule == "rope") {
    paste0("probability ", shown[[zone]])
  } else {
    paste0(format_level(mass), " HDI")
  }
  switch(zone,
    higher = paste0(
      treatment, " is higher than ", reference, " by more than ",
      format_limit(rope[2]), " (", how, ")."
    ),
    lower = paste0(
      treatment, " is lower than ", reference, " by more than ",
      format_limit(-rope[1]), " (", how, ")."
    ),
    inside = paste0(
      treatment, " and ", reference, " are practically equivalent: ",
      "the difference is within ", format_limit(rope[1]), " and ",
      format_limit(rope[2]), " (", how, ")."
    ),
    undecided = if (rule == "rope") {
      paste0(
        undecided, "no zone holds more than ",
        paste0(format_level(unique(threshold)), collapse = " or "),
        " (below ", shown[["lower"]], ", inside ", shown[["inside"]],
        ", above ", shown[["higher"]], ")."
      )
    } else {
      paste0(
        undecided, "the ", format_level(mass),
        " HDI crosses a limit of the ROPE."
      )
    }
  )
}

# A probability within two Monte Carlo standard errors of the threshold could
# fall on the other side with another seed (Vehtari et al., 2021).
warn_unstable <- function(difference, rope, probabilities, threshold, label,
                          n_chains = 1) {
  indicators <- list(
    lower = difference < rope[1],
    inside = difference >= rope[1] & difference <= rope[2],
    higher = difference > rope[2]
  )
  for (zone in names(probabilities)) {
    p <- probabilities[[zone]]
    limit <- threshold[[match(zone, names(probabilities))]]
    # Chains as columns, so the standard error accounts for each chain.
    values <- as.numeric(indicators[[zone]])
    if (n_chains > 1 && length(values) %% n_chains == 0) {
      values <- matrix(values, ncol = n_chains)
    }
    mcse <- posterior::mcse_mean(values)
    near <- abs(p - limit) < defaults$decision_mcse_band * mcse
    if (is.finite(mcse) && mcse > 0 && near) {
      many <- length(difference) >= 4e4
      best2_inform(
        c(
          "For {label}, P({zone}) is {round(p, 3)}, within Monte Carlo error
           of the {signif(limit, 3)} threshold (MCSE {signif(mcse, 2)}).",
          "i" = if (many) {
            "The fit has {commas(length(difference))} draws already, so this
             is a close call: report the probability next to the decision."
          } else {
            "Refit with {.code sampler = best_sampler(\"precise\")} before
             deciding?"
          }
        ),
        class = "best2_message_decision_unstable"
      )
    }
  }
}

# Equivalence needs the 95% credible interval inside the ROPE. Interval width
# falls with the square root of the sample size (Linde et al., 2023).
inform_unreachable <- function(fit, difference, rope, k, label, bias = NULL) {
  limits <- posterior_interval(difference)
  half_width <- diff(limits) / 2
  rope_half <- diff(rope) / 2
  if (half_width <= rope_half) {
    return(invisible())
  }
  # More rows shrink the part of the width that is not bias.
  floor <- if (is.null(bias)) 0 else bias_floor(bias)
  if (floor >= rope_half) {
    best2_inform(
      c(
        "For {label}, no number of rows can show practical equivalence.",
        "i" = "The bias alone gives an interval of \u00b1{signif(floor, 3)},
               wider than the ROPE. Reduce the bias, or widen the ROPE if
               smaller differences don't matter."
      ),
      class = "best2_message_equivalence_unreachable"
    )
    return(invisible())
  }
  ratio <- max(1, (half_width^2 - floor^2) / (rope_half^2 - floor^2))
  arms <- fit$arms
  n_now <- if (nrow(arms) == 1) arms$n else arms$n[c(1, k + 1)]
  needed <- ceiling(equal_arm_size(fit, n_now, k) * ratio)
  rows <- if (nrow(arms) == 1) "rows" else "rows per arm"
  best2_inform(
    c(
      "For {label}, practical equivalence can't be shown with this much data.",
      "i" = "The {interval_label()} is wider than the ROPE. It would need about
             {count_text(needed)} {rows} at this spread;
             there are {format_arm_sizes(n_now)}."
    ),
    class = "best2_message_equivalence_unreachable"
  )
}

# The rows per arm of two equal arms that give the difference the variance it
# has now, sigma_1^2 / n_1 + sigma_2^2 / n_2. Without spreads, as for
# proportions, the harmonic mean of the two sizes.
equal_arm_size <- function(fit, n_now, k) {
  if (length(n_now) == 1) {
    return(n_now)
  }
  names <- variable_names(nrow(fit$arms))$sigma[c(1, k + 1)]
  sigma <- if (all(names %in% names(fit$draws))) {
    vapply(names, function(v) stats::median(fit$draws[[v]]), numeric(1))
  }
  if (length(sigma) != 2 || !all(is.finite(sigma) & sigma > 0)) {
    sigma <- c(1, 1)
  }
  sum(sigma^2) / sum(sigma^2 / n_now)
}

format_arm_sizes <- function(n_now) {
  n_now <- commas(n_now)
  if (length(n_now) == 1 || n_now[1] == n_now[2]) {
    return(n_now[1])
  }
  paste(n_now, collapse = " and ")
}

# Some columns of a decision are a plain table: the print needs all of them.
#' @export
`[.best2_decision` <- function(x, ...) {
  out <- NextMethod()
  if (is.data.frame(out) && !all(names(x) %in% names(out))) {
    class(out) <- setdiff(class(out), "best2_decision")
  }
  out
}

#' @export
print.best2_decision <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  marked <- vapply(seq_len(nrow(x)), function(i) {
    s <- x$statement[i]
    switch(x$decision[i],
      better = ui_good(paste(cli::symbol$tick, s)),
      worse = ui_bad(paste(cli::symbol$cross, s)),
      equivalent = ui_strong(paste("=", s)),
      invalid = ui_bad(paste("!", s)),
      ui_warn(paste("!", s))
    )
  }, character(1))
  cat_wrapped(marked, exdent = 2)
  print_edge(x)
  print_value(x)
  if (!is.null(attr(x, "bias", exact = TRUE))) {
    cat_wrapped(ui_muted(paste0(
      "Includes a bias that more rows don't remove, \u00b1",
      format(signif(attr(x, "bias", exact = TRUE), 3)), " at 95%."
    )))
  }
  cat_estimand(x)
  if ("p_as_large" %in% names(x)) {
    rare <- which(x$p_as_large < 0.01)
    for (i in rare) {
      cat_wrapped(ui_warn(paste0(
        "! Surprising: ", format_percent(x$p_as_large[i]), " of the effects ",
        "past tests predict are this large (", x$contrast[i], "). Check the ",
        "implementation, the logging and the sample ratio before acting."
      )), exdent = 2)
    }
  }
  decided <- x$decision %in% c("better", "worse")
  moved <- which(decided & x$skeptical != x$decision)
  for (i in moved) {
    if (x$skeptical_p[i] < defaults$prior_conflict_p) {
      cat_wrapped(ui_muted(paste0(
        "With the skeptical prior of best_prior_guide(), around 0 and as wide ",
        "as the ROPE, the answer for ", x$contrast[i], " is ", x$skeptical[i],
        ". The data contradict that prior: an estimate this far from 0 is ",
        "rare under it (", format_p(x$skeptical_p[i], "p"), ")."
      )))
      next
    }
    cat_wrapped(ui_warn(paste0(
      "! A skeptical reader would not say so yet (", x$contrast[i], "). With ",
      "the prior of best_prior_guide() for skeptics, around 0 and as wide as ",
      "the ROPE, the answer is ", x$skeptical[i],
      ". More data would settle it."
    )), exdent = 2)
  }
  looks <- attr(x, "looks", exact = TRUE) %||% 0L
  cat_wrapped(ui_muted(if (looks > 0) {
    paste0(
      "Decided ", looks + 1, " times on growing data: the error rates of a ",
      "single analysis no longer hold. Plan looks with best_plan()."
    )
  } else {
    paste0(
      "A single analysis at the planned size. Deciding again as data ",
      "arrive needs a plan: best_plan() and best_monitor()."
    )
  }))
  cat("\n")
  print(tibble::as_tibble(unclass(x)[setdiff(names(x), "statement")]), ...)
  invisible(x)
}

# One line per decided contrast on how far the interval is from the ROPE limit.
print_edge <- function(x) {
  if (!"at_edge" %in% names(x)) {
    return(invisible())
  }
  mass <- format_level(attr(x, "mass", exact = TRUE) %||% 0.95)
  for (i in which(x$decision %in% c("better", "worse", "equivalent"))) {
    if (isTRUE(x$at_edge[i])) {
      cat_wrapped(ui_warn(paste0(
        "! Right at the limit (", x$contrast[i], "): the whole ", mass,
        " HDI is within ", 100 * defaults$decision_edge, "% of the width of ",
        "the ROPE from its limit. The effect is about as large as the ",
        "smallest one that you said matters."
      )), exdent = 2)
    } else if (isTRUE(x$rope_distance[i] > 0)) {
      cat_wrapped(ui_muted(paste0(
        "The ", mass, " HDI is ", format(signif(x$rope_distance[i], 2)),
        " ROPE widths ",
        if (x$decision[i] == "equivalent") "inside" else "beyond",
        " the limit (", x$contrast[i], ")."
      )))
    }
  }
}

print_value <- function(x) {
  if (!"action" %in% names(x)) {
    return(invisible())
  }
  number <- function(v) format(signif(v, 3), trim = TRUE)
  cost <- attr(x, "cost", exact = TRUE)
  width <- x$rope_upper - x$rope_lower
  default_prior <- isTRUE(attr(x, "default_prior", exact = TRUE))
  # A gain is a rise or a fall, by the sign that `net_gain` used.
  side <- attr(x, "side", exact = TRUE) %||% 1
  for (i in which(!is.na(x$action))) {
    cat_wrapped(paste0(
      "Expected value (", x$contrast[i], "): ",
      if (x$action[i] == "act") "act" else "keep things as they are",
      ". The expected gain is ", number(x$net_gain[i] + cost), " per row and ",
      "the cost ", number(cost), "; this choice is expected to lose ",
      if (x$expected_regret[i] < 0.001 * width[i]) {
        "almost nothing"
      } else {
        number(x$expected_regret[i])
      }, " against the best one."
    ), exdent = 2)
    uncertain <- x$lower[i] < cost * side && x$upper[i] > cost * side
    if (x$action[i] == "act" && uncertain && default_prior) {
      cat_wrapped(ui_warn(paste0(
        "! The default prior expects large effects, so with few rows this ",
        "rule acts on luck (", x$contrast[i], "). Take the prior from past ",
        "tests: best_shrink() and as_prior()."
      )), exdent = 2)
    }
    if (x$break_even[i]) {
      cat_wrapped(ui_muted(paste0(
        "It barely matters (", x$contrast[i], "): the net gain is within ",
        100 * defaults$decision_edge, "% of the width of the ROPE from zero."
      )), exdent = 2)
    }
  }
}

# References ----------------------------------------------------------------
#
# Linde, M., Tendeiro, J. N., Selker, R., Wagenmakers, E.-J., & van
# Ravenzwaaij, D. (2023). Decisions about equivalence: A comparison of TOST,
# HDI-ROPE, and the Bayes factor. Psychological Methods, 28(3), 740-755.
# https://doi.org/10.1037/met0000402
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Buerkner, P.-C.
# (2021). Rank-normalization, folding, and localization: An improved R-hat for
# assessing convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
