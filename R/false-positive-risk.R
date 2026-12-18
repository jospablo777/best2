#' Chance that a significant win is a false positive
#'
#' A test that comes out significant is not right 95% of the time. How often
#' it is wrong depends on how many of the ideas tested have a real effect.
#' `best_false_positive_risk()` turns the significance level, the power and
#' the share of ideas that work (the success rate of your experimentation
#' program) into the probability that a significant win has no real effect
#' (Kohavi et al., 2022, sec. 2). With a success rate of 10%, as reported
#' for Booking.com, Google Ads and Netflix, about 22% of significant wins
#' are false positives at the usual 5% level and 80% power.
#'
#' Use it with classical rules, such as the plans of [best_plan()] and
#' [best_looks()], whose error rates are stated as `alpha` and power. For a
#' Bayesian answer to the same question, put the success rate into the
#' prior: [best_shrink()] estimates the distribution of effects from past
#' experiments, and [as_prior()] turns it into a prior for the next one.
#'
#' @section Formulas:
#' With \eqn{\pi}{pi} the success rate, \eqn{1 - \beta}{1 - beta} the power
#' and \eqn{a} the level for one direction (\eqn{\alpha/2}{alpha/2} for a
#' two-sided test, since only wins are counted, and \eqn{\alpha}{alpha} for
#' a one-sided one), Bayes' rule gives
#' \deqn{\mathrm{FPR} = P(H_0 \mid \text{significant win}) = \frac{a(1 -
#'   \pi)}{a(1 - \pi) + (1 - \beta)\pi}}{FPR = P(H0 | significant win) =
#'   a (1 - pi) / (a (1 - pi) + (1 - beta) pi)}
#' (Kohavi et al., 2022, sec. 2, table 2; Wacholder et al., 2004).
#'
#' @param success_rate Share of tested ideas with a real effect in the
#'   desired direction, between 0 and 1. One number or a vector.
#' @param alpha Significance level of the test. Default 0.05.
#' @param power Probability of a significant result when the effect is
#'   real. Default 0.8.
#' @param sided `"two"` (default) counts only the wins of a two-sided test,
#'   at level `alpha / 2`; `"one"` uses `alpha` for a one-sided test.
#' @returns A tibble with `success_rate`, `alpha`, `power` and
#'   `false_positive_risk`, one row per success rate.
#' @references
#' Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
#' busters: Common misunderstandings in online controlled experiments. In
#' *Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery and
#' Data Mining* (pp. 3168-3177). \doi{10.1145/3534678.3539160}
#'
#' Wacholder, S., Chanock, S., Garcia-Closas, M., El Ghormli, L., &
#' Rothman, N. (2004). Assessing the probability that a positive report is
#' false: An approach for molecular epidemiology studies. *Journal of the
#' National Cancer Institute, 96*(6), 434-442. \doi{10.1093/jnci/djh075}
#' @family planning
#' @export
#' @examples
#' # Success rates reported in Kohavi et al. (2022, table 2)
#' best_false_positive_risk(c(0.33, 0.20, 0.15, 0.10, 0.08))
#'
#' # A stricter level for a program where few ideas work
#' best_false_positive_risk(0.10, alpha = 0.01)
best_false_positive_risk <- function(success_rate,
                                     alpha = 0.05,
                                     power = 0.8,
                                     sided = c("two", "one")) {
  sided <- rlang::arg_match(sided)
  ok <- is.numeric(success_rate) && length(success_rate) >= 1 &&
    !anyNA(success_rate) && all(success_rate > 0 & success_rate < 1)
  if (!ok) {
    best2_abort(
      c(
        "{.arg success_rate} must hold numbers between 0 and 1.",
        "i" = "It is the share of tested ideas with a real effect, such as
               0.1 when one test in ten finds one."
      ),
      class = "best2_error_bad_argument"
    )
  }
  check_mass(alpha, "alpha")
  check_mass(power, "power")
  a <- if (sided == "two") alpha / 2 else alpha
  false_wins <- a * (1 - success_rate)
  tibble::tibble(
    success_rate = success_rate,
    alpha = alpha,
    power = power,
    false_positive_risk = false_wins / (false_wins + power * success_rate)
  )
}
