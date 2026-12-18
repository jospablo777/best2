#' Size of the effect
#'
#' Summarizes the posterior of several measures of the difference between each
#' treatment and the reference.
#'
#' @param fit An object returned by [best_fit()].
#' @param mass Probability covered by the interval.
#' @param interval `"hdi"` for highest density intervals or `"eti"` for
#'   equal-tailed intervals. The default comes from
#'   `getOption("best2.interval")`, which is `"hdi"` unless set. Equal-tailed
#'   limits keep their meaning when a metric is transformed, and HDI limits
#'   do not (Etz et al., 2024).
#' @param metrics Metrics to report, or `NULL` for all that apply.
#' @returns A tibble with one row per contrast and metric:
#'
#' * `difference`: treatment minus reference, in outcome units.
#' * `lift_pct`: difference as a percentage of the reference center. `NA` when
#'   more than 1% of the draws have a reference center of zero or less.
#' * `d_scale`: difference divided by the root mean square of the two t scales
#'   (Kruschke, 2013, p. 579). The `BEST` package called this effect size.
#' * `d_sd`: difference divided by the root mean square of the two standard
#'   deviations. `NA` when more than 1% of the draws have `nu` of 2 or less,
#'   where the standard deviation is infinite.
#' * `scale_ratio`: treatment scale divided by reference scale.
#' * `superiority`: probability that a random treatment value is larger than a
#'   random reference value, the common language effect size of McGraw and
#'   Wong (1992). Cliff's delta is `2 * superiority - 1`. With one group, the
#'   share of values above the comparison value.
#' * `overlap`: area shared by the two fitted distributions.
#'
#' With covariates, the scales are residual scales, so the last four metrics
#' compare values at equal covariate values, and a row `difference_unadjusted`
#' gives the difference without covariates (Freedman, 2008).
#' @references
#' Etz, A., `r "Ch\u00e1vez"` de la `r "Pe\u00f1a"`, A. F., Baroja, L.,
#' Medriano, K., &
#' Vandekerckhove, J. (2024). The HDI + ROPE decision rule is logically
#' incoherent but we can fix it. *Psychological Methods*.
#' \doi{10.1037/met0000660}
#'
#' McGraw, K. O., & Wong, S. P. (1992). A common language effect size statistic.
#' *Psychological Bulletin, 111*(2), 361-365. \doi{10.1037/0033-2909.111.2.361}
#'
#' Freedman, D. A. (2008). On regression adjustments in experiments with
#' several treatments. *The Annals of Applied Statistics, 2*(1), 176-196.
#' \doi{10.1214/07-AOAS143}
#' @family effects and decisions
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, seed = 1)
#' best_effects(fit)
#' best_effects(fit, metrics = c("difference", "superiority"))
#' }
best_effects <- function(fit, mass = 0.95, interval = interval_type(),
                         metrics = NULL) {
  check_fit(fit)
  check_mass(mass)
  interval <- rlang::arg_match(interval, c("hdi", "eti"))
  one_group <- nrow(fit$arms) == 1
  available <- intersect(metrics_for(fit), names(metric_table)[vapply(
    metric_table, function(m) !one_group || m$one_group, logical(1)
  )])
  metrics <- metrics %||% available
  unknown <- setdiff(metrics, available)
  if (length(unknown) > 0) {
    best2_abort(
      c(
        "Unknown metric{?s} {.val {unknown}}.",
        "i" = "Available: {.val {available}}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  if (interval == "hdi" && any(metrics != "difference")) {
    best2_inform(
      c(
        "HDI limits of transformed metrics depend on their scale; equal-tailed
         limits don't (Etz et al., 2024).",
        "i" = "Use {.code interval = \"eti\"} for ratios and percentages."
      ),
      class = "best2_message_hdi_scale",
      .frequency = "once",
      .frequency_id = "best2_hdi_scale"
    )
  }
  labels <- contrast_labels(fit)
  rows <- list()
  for (k in seq_along(labels)) {
    x <- contrast_draws(fit, k)
    for (metric in metrics) {
      value <- metric_table[[metric]]$compute(x)
      report_undefined(value, metric)
      rows[[length(rows) + 1]] <- summarize_metric(
        value, labels[k], metric, mass, interval
      )
    }
  }
  if (!is.null(fit$unadjusted) && "difference" %in% metrics) {
    for (k in seq_along(labels)) {
      rows[[length(rows) + 1]] <- summarize_metric(
        fit$unadjusted[[k]], labels[k], "difference_unadjusted", mass,
        interval
      )
    }
  }
  dplyr::bind_rows(rows)
}

report_undefined <- function(value, metric) {
  reason <- attr(value, "reason")
  if (is.null(reason)) {
    return(invisible())
  }
  best2_inform(
    c("{.field {metric}} is {.code NA}.", "i" = "{reason}."),
    class = attr(value, "message_class") %||% "best2_message_infinite_sd"
  )
}

summarize_metric <- function(value, contrast, metric, mass, interval) {
  limits <- compute_interval(value, mass, interval)
  tibble::tibble(
    contrast = contrast,
    metric = metric,
    median = if (anyNA(value)) NA_real_ else stats::median(value),
    lower = limits[1],
    upper = limits[2]
  )
}

compute_interval <- function(draws, mass, interval = "eti") {
  if (anyNA(draws)) {
    return(c(NA_real_, NA_real_))
  }
  if (interval == "eti") {
    probs <- c((1 - mass) / 2, (1 + mass) / 2)
    return(stats::quantile(draws, probs, names = FALSE))
  }
  sorted <- sort(draws)
  n_inside <- ceiling(mass * length(sorted))
  lower <- utils::head(sorted, length(sorted) - n_inside + 1)
  upper <- utils::tail(sorted, length(sorted) - n_inside + 1)
  narrowest <- which.min(upper - lower)
  c(lower[narrowest], upper[narrowest])
}
