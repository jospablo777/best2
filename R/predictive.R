#' Chance that the test ends with each decision
#'
#' Halfway through a test, the useful question is often how it will end.
#' `best_predictive_success()` gives the probability that the analysis at
#' the planned size will decide better, worse, equivalent, or nothing,
#' given the data so far: the predictive probability of success that Meta
#' uses to monitor experiments (Zaidi et al., 2025). A low chance of any
#' decision is a reason to stop for futility, which never adds false
#' positives; a high chance of "better" is not a reason to stop for
#' success, since stopping on it is a look the plan did not count.
#'
#' The calculation uses the normal approximation of Zaidi et al. (2025,
#' sec. 2.4), with the posterior of the difference from the fit and the
#' final rule of [best_decide()] with `rule = "rope"` on a fit with the same
#' priors.
#' The prediction is calibrated, across many tests, when the true effects
#' of those tests vary widely next to the interim uncertainty. When they
#' cluster near zero, as in programs where most ideas do little, a weak
#' prior makes interim leads look more durable than they are: in a check
#' with true effects as spread as the interim noise, tests predicted to
#' end better 31% of the time did so 28% of the time. A prior from past
#' tests, through [best_shrink()] and [as_prior()], corrects for this.
#'
#' @section Formulas:
#' With posterior mean \eqn{m} and variance \eqn{s^2} of the difference now,
#' and \eqn{f} the share of the final information collected, the
#' information of a difference of means being proportional to
#' \eqn{1/(1/n_r + 1/n_t)}, the final estimate \eqn{\hat\Delta_T}{D_T} has
#' variance \eqn{v_T = f s^2} and, given the data so far, the predictive
#' distribution
#' \deqn{\hat\Delta_T \sim N\left(m,\ (1 - f) s^2\right).}{D_T ~ N(m, (1 -
#'   f) s^2).}
#' With the ROPE \eqn{[L, U]} and \eqn{z} the `threshold` quantile of the
#' standard normal, the final analysis decides "higher" when
#' \eqn{\hat\Delta_T > U + z\sqrt{v_T}}{D_T > U + z sqrt(v_T)}, "lower"
#' when \eqn{\hat\Delta_T < L - z\sqrt{v_T}}{D_T < L - z sqrt(v_T)} and
#' "inside" when \eqn{L + z\sqrt{v_T} < \hat\Delta_T < U - z\sqrt{v_T}}{L +
#' z sqrt(v_T) < D_T < U - z sqrt(v_T)}, so for example
#' \deqn{P(\text{higher}) = \Phi\left(\frac{m - U - z\sqrt{v_T}}{s\sqrt{1 -
#'   f}}\right).}{P(higher) = Phi((m - U - z sqrt(v_T)) / (s sqrt(1 -
#'   f))).}
#' This is the integral of Zaidi et al. (2025, sec. 2.2) evaluated exactly
#' under their normal model, which they estimate by simulation.
#'
#' A prior that you chose does not grow with the rows. With \eqn{v} the
#' variance of the estimate of the rows alone, its information is
#' \eqn{1/s^2 - 1/v}, and
#' \deqn{v_T = \left(\frac{1}{s^2} - \frac{1}{v} + \frac{1}{f v}\right)^{-1},
#'   \qquad \hat\Delta_T \sim N(m,\ s^2 - v_T),}{v_T = 1 / (1 / s^2 - 1 / v +
#'   1 / (f v)),  D_T ~ N(m, s^2 - v_T),}
#' with \eqn{\hat\Delta_T}{D_T} the posterior mean at the end. Without a prior
#' \eqn{v = s^2}, and these are the formulas above.
#'
#' @param fit An interim fit from [best_fit()].
#' @param n Planned rows per arm at the end.
#' @param threshold Posterior probability the final decision needs, as in
#'   [best_decide()]. Default 0.95.
#' @param rope ROPE of the final decision. Defaults to the fit's.
#' @returns A tibble with one row per contrast: `contrast`, `n_now` (rows in
#'   the smaller arm), `n`, `fraction` (share of the final information),
#'   and the probabilities that the final analysis decides `better`,
#'   `worse`, `equivalent` or nothing (`undecided`).
#' @references
#' Zaidi, A., Friedberg, R., Khan, S., Leow, Y.-Y., Soneji, M., Nassif, H.,
#' & Mudd, R. (2025). Bayesian predictive probabilities for online
#' experimentation. *arXiv*. \doi{10.48550/arXiv.2511.06320}
#' @family planning
#' @export
#' @examples
#' \donttest{
#' halfway <- checkout[c(1:400, 801:1200), ]
#' fit <- best_fit(halfway, minutes, arm,
#'   reference = "old", rope = 0.25, better = "lower", seed = 1
#' )
#' best_predictive_success(fit, n = 800)
#' }
best_predictive_success <- function(fit, n, threshold = 0.95, rope = fit$rope) {
  check_result(fit)
  check_count(n, "n")
  check_mass(threshold, "threshold")
  rope <- check_rope(rope)
  if (is.null(rope)) {
    best2_abort(
      "{.fn best_predictive_success} needs a ROPE.",
      class = "best2_error_no_rope"
    )
  }
  arms <- fit$arms
  if (nrow(arms) < 2) {
    best2_abort(
      "{.fn best_predictive_success} needs two or more arms.",
      class = "best2_error_unsupported"
    )
  }
  if (n <= max(arms$n)) {
    best2_abort(
      c(
        "{.arg n} must be larger than the rows so far ({max(arms$n)} per
         arm).",
        "i" = "At the planned size, read the result with {.fn best_decide}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  z <- stats::qnorm(threshold)
  labels <- contrast_labels(fit)
  rows <- lapply(seq_along(labels), function(k) {
    difference <- contrast_draws(fit, k)$difference
    m <- mean(difference)
    s2 <- stats::var(difference)
    n_r <- arms$n[1]
    n_t <- arms$n[k + 1]
    fraction <- (1 / (1 / n_r + 1 / n_t)) / (n / 2)
    v_final <- final_variance(fit, difference, k, fraction)
    spread <- sqrt(s2 - v_final)
    higher <- stats::pnorm((m - rope[2] - z * sqrt(v_final)) / spread)
    lower <- stats::pnorm((rope[1] - z * sqrt(v_final) - m) / spread)
    inner <- c(rope[1] + z * sqrt(v_final), rope[2] - z * sqrt(v_final))
    inside <- if (inner[1] < inner[2]) {
      stats::pnorm((inner[2] - m) / spread) -
        stats::pnorm((inner[1] - m) / spread)
    } else {
      0
    }
    better <- if (fit$better == "higher") higher else lower
    worse <- if (fit$better == "higher") lower else higher
    tibble::tibble(
      contrast = labels[k],
      n_now = min(n_r, n_t),
      n = n,
      fraction = fraction,
      better = better,
      worse = worse,
      equivalent = inside,
      undecided = max(0, 1 - better - worse - inside)
    )
  })
  dplyr::bind_rows(rows)
}

# Variance of the posterior at the planned size, when the rows so far are a
# share `fraction` of it. The information of the rows grows and that of a prior
# chosen by the user stays. The default priors weigh too little to tell apart.
final_variance <- function(fit, difference, k, fraction) {
  now <- stats::var(difference)
  if (is.null(fit$priors$effect)) {
    return(fraction * now)
  }
  rows <- difference_of_data(fit, difference, k)$variance
  prior <- max(0, 1 / now - 1 / rows)
  1 / (prior + 1 / (fraction * rows))
}
