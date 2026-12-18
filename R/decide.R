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
#' default threshold of 0.95 is `cost_ratio = 19`.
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
#' 2026). The probabilities are
#' summaries of the posterior under a stated rule, not evidence that an effect
#' is exactly zero (Rouder et al., 2018).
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
#'   `cost_ratio / (1 + cost_ratio)`; give one or the other.
#' @param mass Probability of the highest density interval with
#'   `rule = "hdi_rope"`.
#' @returns A tibble of class `best2_decision` with one row per contrast: the
#'   ROPE, the probability below, inside and above it, the decision
#'   (`"better"`, `"worse"`, `"equivalent"` or `"undecided"`, from the side of
#'   the treatment, using `better` from [best_fit()]), a sentence stating it,
#'   and the expected loss of choosing each arm in outcome units.
#' @references
#' Kruschke, J. K. (2018). Rejecting or accepting parameter values in Bayesian
#' estimation. *Advances in Methods and Practices in Psychological Science,
#' 1*(2), 270-280. \doi{10.1177/2515245918771304}
#'
#' Spotify Engineering (2026). Why Spotify is not using Bayesian A/B
#' testing. <https://engineering.atspotify.com/2026/9/why-spotify-is-not-using-bayesian-a-b-testing/>
#'
#' Schwaferts, P., & Augustin, T. (2020). *Bayesian decisions using regions of
#' practical equivalence (ROPE): Foundations* (Technical Report No. 235).
#' Department of Statistics, LMU Munich.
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
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' best_decide(fit)
#' best_decide(fit, rope = 0.5)
#' # A wrong launch costs 4 times as much as waiting: threshold 0.8.
#' best_decide(fit, cost_ratio = 4)
#' }
best_decide <- function(fit, rope = fit$rope, rule = c("rope", "hdi_rope"),
                        threshold = defaults$decision_threshold,
                        mass = 0.95, cost_ratio = NULL) {
  check_fit(fit)
  if (!is.null(cost_ratio)) {
    if (!missing(threshold)) {
      best2_abort(
        "Give {.arg threshold} or {.arg cost_ratio}, not both.",
        class = "best2_error_bad_argument"
      )
    }
    check_number(cost_ratio, "cost_ratio", min = 0)
    if (cost_ratio < 1) {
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
  check_mass(threshold, "threshold")
  check_mass(mass)
  labels <- contrast_labels(fit)
  rows <- lapply(seq_along(labels), function(k) {
    difference <- contrast_draws(fit, k)$difference
    decide_contrast(fit, difference, labels[k], k, rope, rule, threshold, mass)
  })
  out <- dplyr::bind_rows(rows)
  attr(out, "threshold") <- threshold
  attr(out, "mass") <- mass
  class(out) <- c("best2_decision", class(out))
  out
}

decide_contrast <- function(fit, difference, label, k, rope, rule, threshold,
                            mass) {
  p_lower <- mean(difference < rope[1])
  p_inside <- mean(difference >= rope[1] & difference <= rope[2])
  p_higher <- mean(difference > rope[2])
  zone <- if (rule == "rope") {
    probabilities <- c(lower = p_lower, inside = p_inside, higher = p_higher)
    above <- names(probabilities)[probabilities > threshold]
    warn_unstable(
      difference, rope, probabilities, threshold, label,
      posterior::nchains(fit$draws)
    )
    if (length(above) == 1) above else "undecided"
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
  decision <- switch(zone,
    inside = "equivalent",
    undecided = "undecided",
    higher = if (fit$better == "higher") "better" else "worse",
    lower = if (fit$better == "higher") "worse" else "better"
  )
  if (decision == "undecided") {
    inform_unreachable(fit, difference, rope, k, label)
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
      p = c(lower = p_lower, inside = p_inside, higher = p_higher)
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
    }))
  )
}

decision_statement <- function(fit, k, zone, rope, rule, threshold, mass, p) {
  arms <- fit$arms
  treatment <- fit$contrasts$treatment[k]
  reference <- fit$contrasts$reference[k]
  if (nrow(arms) == 1) {
    treatment <- "The center"
  }
  how <- if (zone == "undecided") {
    ""
  } else if (rule == "rope") {
    paste0("probability ", format_percent(p[[zone]]))
  } else {
    paste0(round(100 * mass), "% HDI")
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
        "Undecided: no zone reaches ", round(100 * threshold), "% (below ",
        format_percent(p[["lower"]]), ", inside ",
        format_percent(p[["inside"]]),
        ", above ", format_percent(p[["higher"]]), ")."
      )
    } else {
      paste0(
        "Undecided: the ", round(100 * mass),
        "% HDI crosses a limit of the ROPE."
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
    # Chains as columns, so the standard error accounts for each chain.
    values <- as.numeric(indicators[[zone]])
    if (n_chains > 1 && length(values) %% n_chains == 0) {
      values <- matrix(values, ncol = n_chains)
    }
    mcse <- posterior::mcse_mean(values)
    near <- abs(p - threshold) < defaults$decision_mcse_band * mcse
    if (is.finite(mcse) && mcse > 0 && near) {
      best2_inform(
        c(
          "For {label}, P({zone}) is {round(p, 3)}, within Monte Carlo error
           of the {threshold} threshold (MCSE {signif(mcse, 2)}).",
          "i" = "Refit with {.code sampler = best_sampler(\"precise\")} before
                 deciding?"
        ),
        class = "best2_message_decision_unstable"
      )
    }
  }
}

# Equivalence needs the 95% credible interval inside the ROPE. Interval width
# falls with the square root of the sample size (Linde et al., 2023).
inform_unreachable <- function(fit, difference, rope, k, label) {
  limits <- posterior_interval(difference)
  half_width <- diff(limits) / 2
  rope_half <- diff(rope) / 2
  if (half_width <= rope_half) {
    return(invisible())
  }
  arms <- fit$arms
  n_now <- if (nrow(arms) == 1) arms$n else arms$n[c(1, k + 1)]
  needed <- ceiling(max(n_now) * (half_width / rope_half)^2)
  best2_inform(
    c(
      "For {label}, practical equivalence can't be shown with this much data.",
      "i" = "The {interval_label()} is wider than the ROPE. It would need about
             {format(needed, big.mark = ',')} rows per arm at this spread;
             there are {format(max(n_now), big.mark = ',')}."
    ),
    class = "best2_message_equivalence_unreachable"
  )
}

#' @export
print.best2_decision <- function(x, ...) {
  marked <- vapply(seq_len(nrow(x)), function(i) {
    s <- x$statement[i]
    switch(x$decision[i],
      better = ui_good(paste(cli::symbol$tick, s)),
      worse = ui_bad(paste(cli::symbol$cross, s)),
      equivalent = ui_strong(paste("=", s)),
      ui_warn(paste("!", s))
    )
  }, character(1))
  cat(paste0(marked, collapse = "\n"), "\n\n", sep = "")
  print(tibble::as_tibble(unclass(x)[setdiff(names(x), "statement")]), ...)
  invisible(x)
}
