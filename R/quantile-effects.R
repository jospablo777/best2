#' Where in the distribution the treatment acts
#'
#' A difference in centers says how the typical value moved. Many changes
#' act on part of the distribution: they cut the slowest load times, or
#' help the users who struggle most. `best_quantile_effects()` gives the
#' difference between the arms at each decile, in outcome units, twice:
#' from the data, and as the fitted t model implies. Where the two
#' disagree, the arms differ in shape in a way the model can't represent
#' (Rousselet et al., 2017).
#'
#' The data side uses Harrell-Davis deciles with bootstrap (Efron, 1979)
#' intervals up to
#' 5,000 rows per arm, and sample deciles with order-statistic intervals
#' above that or without `data` (from the quantiles the fit keeps). Each
#' decile has a pointwise 95% interval and a simultaneous 95% band, which
#' covers all deciles at once: read the band when looking for the deciles
#' that moved, since some pointwise intervals miss by chance. The model
#' side gives the posterior median and the 95% equal-tailed credible
#' interval of the difference at each decile.
#'
#' @section Formulas:
#' The t model implies a difference at probability \eqn{p} of
#' \deqn{q_t(p) - q_r(p) = (\mu_t - \mu_r) + (\sigma_t - \sigma_r)\,
#'   t_\nu^{-1}(p),}{q_t(p) - q_r(p) = (mu_t - mu_r) + (sigma_t - sigma_r)
#'   qt(p, nu),}
#' computed for each posterior draw. The Harrell-Davis estimate of a
#' quantile is \eqn{\sum_i w_i y_{(i)}}{sum of w_i y_(i)} with \eqn{w_i} the
#' probability that a Beta(\eqn{p(n + 1)}, \eqn{(1 - p)(n + 1)}) variable
#' falls in \eqn{((i - 1)/n, i/n]}{((i - 1) / n, i / n]} (Harrell & Davis,
#' 1982). The simultaneous band is \eqn{\hat d_p \pm c\, \hat s_p}{d_p +/- c
#' s_p}, with \eqn{\hat s_p}{s_p} the bootstrap SD at decile \eqn{p} and
#' \eqn{c} the 95th percentile of \eqn{\max_p |d^*_p - \hat d_p| / \hat
#' s_p}{max over p of |d*_p - d_p| / s_p} over bootstrap draws (the sup-t
#' band of Montiel Olea & `r "Plagborg-M\u00f8ller"`, 2019); with order
#' statistics, \eqn{c} is the Bonferroni quantile
#' \eqn{z_{1 - 0.025/m}}{z_(1 - 0.025 / m)} for \eqn{m} deciles. A decile
#' disagrees with the model when the gap exceeds \eqn{z_{1 -
#' 0.025/m}}{z_(1 - 0.025 / m)} times the combined standard error.
#'
#' @param fit A two-arm fit from [best_fit()] with the Student-t family and
#'   no covariates.
#' @param data The data the fit was made from, for Harrell-Davis deciles.
#'   Without it, the quantiles stored in the fit are used.
#' @param contrast Which treatment to compare with the reference, by
#'   position. Default 1.
#' @returns A tibble with one row per decile: `prob`, `reference` (the
#'   reference arm's quantile), `difference`, `lower` and `upper` (pointwise
#'   95%), `band_lower` and `band_upper` (simultaneous 95%), `model`,
#'   `model_lower` and `model_upper` (95% equal-tailed credible interval),
#'   and `disagree`. The attribute `method` names the data method.
#'   `autoplot(fit, type = "shift")` draws it.
#' @references
#' Harrell, F. E., & Davis, C. E. (1982). A new distribution-free quantile
#' estimator. *Biometrika, 69*(3), 635-640. \doi{10.1093/biomet/69.3.635}
#'
#' Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond
#' differences in means: Robust graphical methods to compare two groups in
#' neuroscience. *European Journal of Neuroscience, 46*(2), 1738-1748.
#' \doi{10.1111/ejn.13610}
#'
#' Efron, B. (1979). Bootstrap methods: Another look at the jackknife. *The
#' Annals of Statistics, 7*(1), 1-26. \doi{10.1214/aos/1176344552}
#'
#' Montiel Olea, J. L., & `r "Plagborg-M\u00f8ller"`, M. (2019). Simultaneous
#' confidence bands: Theory, implementation, and an application to SVARs.
#' *Journal of Applied Econometrics, 34*(1), 1-17. \doi{10.1002/jae.2656}
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(checkout, minutes, arm, reference = "old", seed = 1)
#' best_quantile_effects(fit, checkout)
#' }
best_quantile_effects <- function(fit, data = NULL, contrast = 1) {
  check_result(fit)
  unsupported <- !identical(fit$family %||% "student", "student") ||
    nrow(fit$arms) < 2 || length(fit$names$covariates) > 0 ||
    means_only(fit)
  if (unsupported) {
    best2_abort(
      c(
        "{.fn best_quantile_effects} needs a fit of two or more arms with the
         Student-t family and no covariates.",
        if (means_only(fit)) {
          c("i" = "A fit with {.code family = \"mean\"} describes the means
                   only; fit the same data with the default family.")
        },
        if (length(fit$names$covariates) > 0) {
          c("i" = "With covariates, fit the same data without them.")
        }
      ),
      class = "best2_error_unsupported"
    )
  }
  check_count(contrast, "contrast")
  if (contrast > nrow(fit$arms) - 1) {
    best2_abort(
      "{.arg contrast} must be at most {nrow(fit$arms) - 1}.",
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(data)) check_fit_data(fit, data)
  shift <- compute_shift(list(fit = fit, contrast = contrast, data = data))
  table <- shift$table
  out <- tibble::tibble(
    prob = table$prob,
    reference = table$x,
    difference = table$difference,
    lower = table$lower,
    upper = table$upper,
    band_lower = table$band_lower,
    band_upper = table$band_upper,
    model = table$model,
    model_lower = table$model_lower,
    model_upper = table$model_upper,
    disagree = table$disagree
  )
  attr(out, "method") <- shift$method
  out
}
