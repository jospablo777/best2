#' Size of the effect
#'
#' Summarizes the posterior of several measures of the difference between each
#' treatment and the reference.
#'
#' @section Formulas:
#' Each metric is computed draw by draw and summarized by its median and
#' credible interval. With centers \eqn{\mu_r, \mu_t}{mu_r, mu_t}, scales
#' \eqn{\sigma_r, \sigma_t}{sigma_r, sigma_t}, shared normality
#' \eqn{\nu}{nu} and \eqn{\Delta = \mu_t - \mu_r}{Delta = mu_t - mu_r}:
#' \deqn{\mathrm{lift} = 100\,\Delta/\mu_r, \qquad d_{\mathrm{scale}} =
#'   \Delta \Big/ \sqrt{(\sigma_r^2 + \sigma_t^2)/2}, \qquad d_{\mathrm{sd}}
#'   = d_{\mathrm{scale}} \sqrt{(\nu - 2)/\nu},}{lift = 100 Delta / mu_r,
#'   d_scale = Delta / sqrt((sigma_r^2 + sigma_t^2) / 2),
#'   d_sd = d_scale sqrt((nu - 2) / nu),}
#' since a t distribution with scale \eqn{\sigma}{sigma} has SD
#' \eqn{\sigma\sqrt{\nu/(\nu - 2)}}{sigma sqrt(nu / (nu - 2))} for
#' \eqn{\nu > 2}{nu > 2} (Kruschke, 2013, p. 579, for
#' \eqn{d_{\mathrm{scale}}}{d_scale}).
#' The ratio of scales is \eqn{\sigma_t/\sigma_r}{sigma_t / sigma_r}. With
#' \eqn{F} and \eqn{f} the distribution and density functions of each arm,
#' \deqn{\mathrm{superiority} = P(Y_t > Y_r) = \int F_r(y)\, f_t(y)\, dy,
#'   \qquad \mathrm{overlap} = \int \min(f_r(y), f_t(y))\, dy,}{superiority
#'   = P(Y_t > Y_r) = integral of F_r(y) f_t(y) dy,
#'   overlap = integral of min(f_r(y), f_t(y)) dy,}
#' computed on a grid of quantiles of the treatment arm (McGraw & Wong,
#' 1992). For conversion rates \eqn{p} (treatment) and \eqn{q} (reference),
#' superiority is \eqn{p(1 - q) + (pq + (1 - p)(1 - q))/2}, ties counted
#' half (Vargha & Delaney, 2000), overlap is \eqn{\min(p, q) + \min(1 - p,
#' 1 - q)}{min(p, q) + min(1 - p, 1 - q)} and the odds ratio is
#' \eqn{[p/(1 - p)] / [q/(1 - q)]}{(p / (1 - p)) / (q / (1 - q))}. For the
#' lognormal family, with log centers \eqn{m} and log scales \eqn{s},
#' superiority is \eqn{\Phi\left((m_t - m_r)/\sqrt{s_t^2 +
#' s_r^2}\right)}{Phi((m_t - m_r) / sqrt(s_t^2 + s_r^2))}.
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
#' * `lift_pct`: difference as a percentage of the reference center, which in a
#'   paired fit is the mean of the reference rows of the pairs, with its
#'   uncertainty and its relation to the differences. `NA` when more than 1%
#'   of the draws have a reference center of zero or less. A
#'   message says when the center is below 5% of the spread of the outcome,
#'   where a small change in the center moves the lift by many points.
#' * `d_scale`: difference divided by the root mean square of the two t scales
#'   (Kruschke, 2013, p. 579). The `BEST` package called this effect size. The
#'   scale of a t distribution is smaller than its standard deviation, so
#'   `d_scale` is farther from 0 than Cohen's d, and the usual words for a small
#'   or a large d don't apply to it. With heavy tails the two are far apart: in
#'   [smart_drug] `d_scale` is 0.63 and Cohen's d of the rows is 0.33.
#' * `d_sd`: difference divided by the root mean square of the two standard
#'   deviations. `NA` when more than 1% of the draws have `nu` of 2 or less,
#'   where the standard deviation is infinite. `superiority` has a value there.
#' * `scale_ratio`: treatment scale divided by reference scale.
#' * `superiority`: probability that a random treatment value is larger than a
#'   random reference value, the common language effect size of McGraw and
#'   Wong (1992). Cliff's delta is `2 * superiority - 1`. With one group, the
#'   share of values above the comparison value.
#' * `overlap`: area shared by the two fitted distributions.
#' * `odds_ratio` (conversions): odds of the treatment over odds of the
#'   reference.
#' * `rate_ratio` (counts): mean count of the treatment over that of the
#'   reference.
#'
#' With covariates, the scales are residual scales, so the last four metrics
#' compare values at equal covariate values, and a row `difference_unadjusted`
#' gives the difference without covariates (Freedman, 2008). Conversions,
#' counts and revenue with covariates are fitted with a normal model of the
#' means, which says nothing about two random values, so `superiority` and
#' `overlap` are left out.
#' @references
#' Etz, A., `r "Ch\u00e1vez"` de la `r "Pe\u00f1a"`, A. F., Baroja, L.,
#' Medriano, K., &
#' Vandekerckhove, J. (2024). The HDI + ROPE decision rule is logically
#' incoherent but we can fix it. *Psychological Methods*.
#' \doi{10.1037/met0000660}
#'
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the t test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#'
#' McGraw, K. O., & Wong, S. P. (1992). A common language effect size statistic.
#' *Psychological Bulletin, 111*(2), 361-365. \doi{10.1037/0033-2909.111.2.361}
#'
#' Vargha, A., & Delaney, H. D. (2000). A critique and improvement of the CL
#' common language effect size statistics of McGraw and Wong. *Journal of
#' Educational and Behavioral Statistics, 25*(2), 101-132.
#' \doi{10.3102/10769986025002101}
#'
#' Freedman, D. A. (2008). On regression adjustments in experiments with
#' several treatments. *The Annals of Applied Statistics, 2*(1), 176-196.
#' \doi{10.1214/07-AOAS143}
#'
#' Chen, M.-H., & Shao, Q.-M. (1999). Monte Carlo estimation of Bayesian
#' credible and HPD intervals. *Journal of Computational and Graphical
#' Statistics, 8*(1), 69-92. \doi{10.1080/10618600.1999.10474802}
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
  labels <- contrast_labels(fit)
  rows <- list()
  gaps <- list()
  for (k in seq_along(labels)) {
    x <- contrast_draws(fit, k)
    for (metric in metrics) {
      value <- metric_table[[metric]]$compute(x)
      reason <- attr(value, "reason")
      if (!is.null(reason)) {
        gap <- paste(metric, reason)
        gaps[[gap]] <- list(
          value = value, metric = metric,
          contrasts = c(gaps[[gap]]$contrasts, labels[k])
        )
      }
      rows[[length(rows) + 1]] <- summarize_metric(
        value, labels[k], metric, mass, interval
      )
    }
  }
  for (gap in gaps) {
    everywhere <- length(gap$contrasts) == length(labels)
    report_undefined(
      gap$value, gap$metric, if (!everywhere) gap$contrasts
    )
  }
  if (!is.null(fit$unadjusted) && "difference" %in% metrics) {
    for (k in seq_along(labels)) {
      rows[[length(rows) + 1]] <- summarize_metric(
        fit$unadjusted[[k]], labels[k], "difference_unadjusted", mass,
        interval
      )
    }
  }
  out <- dplyr::bind_rows(rows)
  attr(out, "mass") <- mass
  attr(out, "interval") <- interval
  attr(out, "outcome") <- fit$names$outcome
  attr(out, "estimand") <- estimand_of(fit)
  # The other metrics are functions of the same draws, and their limits move by
  # about the same share of their width.
  attr(out, "limit_error") <- limit_error(fit, mass, interval)$share
  attr(out, "prior_only") <- if (isTRUE(fit$prior_only)) TRUE
  out <- result_table(out, "best2_effects")
  out
}

#' @export
print.best2_effects <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  needed <- c("contrast", "metric", "median", "lower", "upper")
  known <- c(names(metric_table), "difference_unadjusted")
  whole <- all(needed %in% names(x)) && !is.null(attr(x, "mass"))
  if (!whole || !all(x$metric %in% known)) {
    return(NextMethod())
  }
  label <- vapply(x$metric, function(m) {
    if (m == "difference_unadjusted") {
      "Difference without covariates"
    } else {
      metric_table[[m]]$label
    }
  }, character(1))
  # The two probabilities lie strictly between 0 and 1.
  probability <- x$metric %in% c("superiority", "overlap")
  number <- function(v) {
    shown <- format_limit(signif(v, 3))
    shown[probability] <- format_unit(v[probability])
    ifelse(is.na(v), "undefined", shown)
  }
  middle <- number(x$median)
  limits <- ifelse(
    is.na(x$median), "", brackets(number(x$lower), number(x$upper))
  )
  width <- max(nchar(label))
  wide <- max(nchar(middle))
  for (contrast in unique(x$contrast)) {
    cat(
      ui_strong(contrast), ui_muted(paste0(
        "  median and ",
        interval_label(attr(x, "mass"), attr(x, "interval")), " of ",
        attr(x, "outcome")
      )), "\n",
      sep = ""
    )
    for (i in which(x$contrast == contrast)) {
      line <- paste0(
        "  ", formatC(label[i], width = -width), "  ",
        formatC(middle[i], width = wide), "  ", limits[i]
      )
      cat(if (x$metric[i] == "difference") ui_strong(line) else line, "\n",
        sep = ""
      )
    }
    cat("\n")
  }
  if (!is.null(attr(x, "estimand", exact = TRUE))) {
    cat_wrapped(ui_muted(paste0(
      "The difference is ", attr(x, "estimand", exact = TRUE), "."
    )))
  }
  error <- attr(x, "limit_error", exact = TRUE)
  if (!is.null(error)) {
    cat_wrapped(ui_muted(paste0(
      "Another seed would move each limit by about ", format_percent(error),
      " of the width of its interval."
    )))
  }
  transformed <- !x$metric %in% c("difference", "difference_unadjusted")
  if (identical(attr(x, "interval"), "hdi") && any(transformed)) {
    cat_wrapped(ui_muted(paste(
      "The HDI of a ratio or a percentage depends on its scale, and the",
      "equal-tailed interval doesn't (Etz et al., 2024): `interval = \"eti\"`."
    )))
  }
  if (isTRUE(attr(x, "prior_only"))) {
    cat("The fit sampled the prior alone, without the data.\n")
  }
  cat(ui_muted(paste(
    "The columns are contrast, metric, median, lower and upper; see",
    "?best_effects for what each metric means."
  )), "\n", sep = "")
  invisible(x)
}

# Says why a metric has no value, and in which contrasts when it has one in
# the others.
report_undefined <- function(value, metric, contrasts = NULL) {
  reason <- attr(value, "reason")
  if (is.null(reason)) {
    return(invisible())
  }
  where <- if (length(contrasts) > 0) " for {.val {contrasts}}"
  best2_inform(
    c(
      paste0("{.field {metric}} is {.code NA}", where, "."),
      "i" = "{capitalize(reason)}.",
      "i" = attr(value, "instead")
    ),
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
  # Highest density interval: the narrowest interval that holds `mass` of
  # the sorted draws (Chen & Shao, 1999).
  sorted <- sort(draws)
  n_inside <- ceiling(mass * length(sorted))
  lower <- utils::head(sorted, length(sorted) - n_inside + 1)
  upper <- utils::tail(sorted, length(sorted) - n_inside + 1)
  narrowest <- which.min(upper - lower)
  c(lower[narrowest], upper[narrowest])
}
