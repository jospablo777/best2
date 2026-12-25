#' One number to plan with
#'
#' Gives a single estimate of each difference for a plan or a forecast, when
#' overstating the benefit costs more (or less) than understating it. Under a
#' loss that charges `overstate` for each unit of overstated benefit and 1
#' for each unit of understated benefit, the best single number is the
#' posterior quantile at `1 / (1 + overstate)` on the side of the benefit
#' (Koenker & Gu, 2026, sec. 2.1.1, p. 19). With `overstate = 1` it is the
#' median; with `overstate = 3` it is the quantile that the benefit exceeds
#' with probability 75%.
#'
#' The benefit's side comes from `better` in [best_fit()]: with
#' `better = "lower"` a cautious estimate is a smaller reduction, so it is
#' taken from the upper side of the posterior.
#'
#' @section Formulas:
#' With \eqn{\theta}{theta} the true difference, \eqn{a} the estimate and
#' \eqn{k} = `overstate`, the loss charges \eqn{k} per unit of overstated
#' benefit and 1 per unit of understated benefit. When higher is better,
#' \deqn{L(\theta, a) = k\,(a - \theta)_+ + (\theta - a)_+,}{L(theta, a) =
#'   k (a - theta)+ + (theta - a)+,}
#' and the posterior expected loss is smallest at the posterior quantile
#' \eqn{a = H^{-1}(1/(1 + k))}{a = H^-1(1/(1 + k))}, with \eqn{H} the
#' posterior distribution
#' function of \eqn{\theta} (Koenker & Gu, 2026, sec. 2.1.1, p. 19). When
#' lower is better the roles swap and the quantile is \eqn{k/(1 + k)}.
#'
#' @param fit An object returned by [best_fit()].
#' @param overstate How many times worse it is to overstate the benefit than
#'   to understate it, a positive number. Default 1.
#' @returns A tibble with one row per contrast: `contrast`, `estimate`, the
#'   posterior `probability` that the benefit is at least as large as the
#'   estimate, and the `median` for comparison.
#' @references
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, seed = 1)
#' # Promising too much costs three times as much as promising too little.
#' best_estimate(fit, overstate = 3)
#' }
best_estimate <- function(fit, overstate = 1) {
  check_result(fit)
  check_number(overstate, "overstate", min = 0)
  tail <- 1 / (1 + overstate)
  lower_is_better <- identical(fit$better, "lower")
  probability_level <- if (lower_is_better) 1 - tail else tail
  labels <- contrast_labels(fit)
  rows <- lapply(seq_along(labels), function(k) {
    difference <- contrast_draws(fit, k)$difference
    tibble::tibble(
      contrast = labels[k],
      estimate = stats::quantile(difference, probability_level, names = FALSE),
      probability = 1 - tail,
      median = stats::median(difference)
    )
  })
  dplyr::bind_rows(rows)
}
