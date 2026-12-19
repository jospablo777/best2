#' Make a metric trustworthy and sensitive before the test
#'
#' Heavy tails make a metric both untrustworthy and insensitive: a few
#' extreme values decide each test, p-values stop behaving, and the noise
#' they add hides real effects. `best_metric()` tries the usual fixes on
#' historical data and says which one to fix in the plan. Each candidate is
#' checked with simulated A/A tests ([best_aa()]) and compared with the raw
#' metric on the rows it needs to detect the same relative lift:
#'
#' * the raw metric;
#' * capped at the 99.9th, 99th and 95th percentiles (and the matching
#'   lower percentiles when the metric takes negative values), the
#'   winsorizing that Microsoft and others apply to revenue and counts
#'   (Mitchell et al., 2020);
#' * `log(1 + y)` when every value is zero or more.
#'
#' The recommendation is the least aggressive candidate that passes: the raw
#' metric if it passes, else the highest cap that does. A cap changes what
#' is estimated, the mean of the capped values, so the shift in the mean is
#' shown next to the gain, and a log scale estimates a different quantity
#' altogether. Fix the cap from these data before the test, and apply it to
#' every row of both arms: caps chosen arm by arm, or after seeing the
#' result, raised false positives up to 43% (`r "Andr\u00e9"`, 2022, cited
#' by Kohavi et al., 2022, sec. 6).
#'
#' @section Formulas:
#' With mean \eqn{\bar y_c}{ybar_c} and SD \eqn{s_c} of candidate \eqn{c},
#' the rows needed to detect a lift of a given share of the mean grow with
#' the squared coefficient of variation, so relative to the raw metric
#' \deqn{\mathrm{rows}_c = \frac{(s_c/\bar y_c)^2}{(s_{\mathrm{raw}}/\bar
#'   y_{\mathrm{raw}})^2},}{rows_c = (s_c / ybar_c)^2 / (s_raw /
#'   ybar_raw)^2,}
#' assuming the change moves each candidate by the same share. It is `NA`
#' for the log scale, whose lifts are not shares of the mean. A cap at
#' percentile \eqn{p} replaces values above the \eqn{p} quantile
#' \eqn{q_p} of all rows by \eqn{q_p}, and with negative values those below
#' \eqn{q_{1-p}}{q_(1-p)} by \eqn{q_{1-p}}{q_(1-p)}. A candidate passes when
#' the binomial test of its A/A false positive rate and the
#' Kolmogorov-Smirnov test of uniform p-values both give p of at least 0.01
#' and no single or pair of values holds most of its spread.
#'
#' @inheritParams best_aa
#' @param caps Percentiles to cap at, between 0.5 and 1. Default 0.999,
#'   0.99 and 0.95.
#' @param log Try `log(1 + y)`. `NULL` (default) tries it when every value
#'   is zero or more.
#' @param n Optional planned rows per arm. With it, each version gets its
#'   minimum detectable effect at that size, the smallest true difference a
#'   test at level `alpha` finds with probability `power`:
#'   \eqn{(z_{1-\alpha/2} + z_{power})\, s \sqrt{2/n}}{(z_(1 - alpha/2) +
#'   z_power) s sqrt(2 / n)} for SD \eqn{s} (Kohavi et al., 2022, sec. 4,
#'   eq. 1), in the version's units and as a share of its mean.
#' @param power Power for the minimum detectable effect. Default 0.8.
#' @returns A tibble of class `best2_metric` with one row per candidate:
#'   `candidate`, `lower` and `upper` (the cap limits, `NA` when none),
#'   `mean_shift` (change of the mean as a share of the raw mean),
#'   `rows_relative`, `false_positive_rate`, `binomial_p`, `uniformity_p`,
#'   `causes`, `passes`, `mde` and `mde_relative` (with `n`) and
#'   `recommended`.
#' @references
#' `r "Andr\u00e9"`, Q. (2022). Outlier exclusion procedures must be blind to
#' the researcher's hypothesis. *Journal of Experimental Psychology:
#' General, 151*(1), 213-223. \doi{10.1037/xge0001069}
#'
#' Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
#' busters: Common misunderstandings in online controlled experiments. In
#' *Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery and
#' Data Mining* (pp. 3168-3177). \doi{10.1145/3534678.3539160}
#'
#' Mitchell, C., Drake, A., Litz, J., & Vaz, G. (2020, October 21).
#' p-Values for your p-values: Validating metric trustworthiness by
#' simulated A/A tests. *Microsoft Research blog, Experimentation Platform*.
#' <https://www.microsoft.com/en-us/research/articles/p-values-for-your-p-values-validating-metric-trustworthiness-by-simulated-a-a-tests/>
#' @family checks
#' @export
#' @examples
#' # Revenue per visitor: most visitors buy nothing, a few spend a lot
#' set.seed(1)
#' visits <- data.frame(
#'   revenue = c(rep(0, 4500), stats::rlnorm(500, 3, 1.5))
#' )
#' best_metric(visits, revenue, n_sims = 100, seed = 1)
best_metric <- function(data,
                        outcome,
                        caps = c(0.999, 0.99, 0.95),
                        log = NULL,
                        n_sims = 200,
                        alpha = 0.05,
                        seed = NULL,
                        n = NULL,
                        power = 0.8) {
  check_data_frame(data)
  outcome <- names(tidyselect::eval_select(
    rlang::enquo(outcome), data,
    allow_rename = FALSE
  ))
  if (length(outcome) != 1) {
    best2_abort(
      "{.arg outcome} must select one column.",
      class = "best2_error_bad_argument"
    )
  }
  y <- data[[outcome]]
  check_outcome(y, outcome)
  y <- as.numeric(y)
  if (length(unique(y)) < 2) {
    best2_abort(
      "{.var {outcome}} needs two or more different values to judge.",
      class = "best2_error_too_few_rows"
    )
  }
  ok <- is.numeric(caps) && length(caps) >= 1 && !anyNA(caps) &&
    all(caps > 0.5 & caps < 1)
  if (!ok) {
    best2_abort(
      "{.arg caps} must be percentiles between 0.5 and 1, such as 0.99.",
      class = "best2_error_bad_argument"
    )
  }
  caps <- sort(unique(caps), decreasing = TRUE)
  if (!is.null(n)) check_count(n, "n")
  check_mass(power, "power")
  seed <- check_seed(seed)
  log <- log %||% all(y >= 0)
  if (isTRUE(log) && any(y < 0)) {
    best2_abort(
      "{.arg log} needs values of zero or more.",
      class = "best2_error_bad_argument"
    )
  }
  two_tails <- any(y < 0)
  candidates <- list(list(name = "raw", y = y, lower = NA, upper = NA))
  for (p in caps) {
    upper <- unname(stats::quantile(y, p))
    lower <- if (two_tails) unname(stats::quantile(y, 1 - p)) else NA_real_
    capped <- pmin(y, upper)
    if (two_tails) capped <- pmax(capped, lower)
    candidates[[length(candidates) + 1]] <- list(
      name = paste0("capped at ", format(100 * p), "th percentile"),
      y = capped, lower = lower, upper = upper
    )
  }
  if (isTRUE(log)) {
    candidates[[length(candidates) + 1]] <- list(
      name = "log(1 + y)", y = log1p(y), lower = NA, upper = NA
    )
  }
  raw_mean <- mean(y)
  raw_cv2 <- stats::var(y) / raw_mean^2
  rows <- lapply(candidates, function(cand) {
    if (stats::sd(cand$y) == 0) {
      return(NULL)
    }
    aa <- best_aa(
      data.frame(y = cand$y), "y",
      n_sims = n_sims, alpha = alpha, seed = seed
    )
    shares <- cand$name != "log(1 + y)" && abs(raw_mean) > 0
    tibble::tibble(
      candidate = cand$name,
      lower = cand$lower,
      upper = cand$upper,
      mean_shift = if (shares) mean(cand$y) / raw_mean - 1 else NA_real_,
      rows_relative = if (shares) {
        (stats::var(cand$y) / mean(cand$y)^2) / raw_cv2
      } else {
        NA_real_
      },
      false_positive_rate = aa$false_positive_rate,
      binomial_p = aa$binomial_p,
      uniformity_p = aa$uniformity_p,
      causes = paste(aa$causes$cause, collapse = ", "),
      passes = aa$binomial_p >= 0.01 && aa$uniformity_p >= 0.01 &&
        !any(aa$causes$cause %in% c("one_value", "two_values")),
      mde = if (is.null(n)) {
        NA_real_
      } else {
        (stats::qnorm(1 - alpha / 2) + stats::qnorm(power)) *
          stats::sd(cand$y) * sqrt(2 / n)
      }
    )
  })
  out <- dplyr::bind_rows(rows)
  out$mde_relative <- if (is.null(n)) {
    NA_real_
  } else {
    means <- vapply(candidates, function(cand) mean(cand$y), numeric(1))
    keep <- vapply(candidates, function(cand) stats::sd(cand$y) > 0, logical(1))
    shares <- out$mde / abs(means[keep])
    shares[out$candidate == "log(1 + y)"] <- NA_real_
    shares
  }
  first <- which(out$passes)[1]
  out$recommended <- seq_len(nrow(out)) == (first %||% 0)
  attr(out, "outcome") <- outcome
  attr(out, "n") <- length(y)
  class(out) <- c("best2_metric", class(out))
  out
}

#' @export
print.best2_metric <- function(x, ...) {
  cat(ui_strong(paste0(
    "Versions of ", attr(x, "outcome"), " checked with simulated A/A tests (",
    format(attr(x, "n"), big.mark = ","), " rows)"
  )), "\n\n", sep = "")
  for (i in seq_len(nrow(x))) {
    gain <- if (is.na(x$rows_relative[i]) || x$candidate[i] == "raw") {
      ""
    } else {
      paste0(
        ", needs ", round(100 * x$rows_relative[i]), "% of the rows",
        if (abs(x$mean_shift[i]) > 0.0005) {
          paste0(", mean moved ", sprintf("%+.1f%%", 100 * x$mean_shift[i]))
        } else {
          ""
        }
      )
    }
    detects <- if (is.na(x$mde_relative[i])) {
      ""
    } else {
      paste0(
        ", detects ", sprintf("%.1f%%", 100 * x$mde_relative[i]),
        " of the mean"
      )
    }
    line <- paste0(
      x$candidate[i], ": ", format_percent(x$false_positive_rate[i]),
      " false positives", gain, detects
    )
    mark <- if (x$passes[i]) {
      ui_good(paste(cli::symbol$tick, line))
    } else {
      ui_bad(paste(cli::symbol$cross, line))
    }
    cat("  ", mark, if (x$recommended[i]) ui_strong("  <- recommended"),
      "\n",
      sep = ""
    )
  }
  best <- which(x$recommended)
  cat(ui_muted(paste(
    "\nRows: needed for the same relative lift as the raw metric.",
    "Mean moved: what a cap changes in the quantity estimated."
  )), "\n\n", sep = "")
  if (length(best) == 0) {
    cat(ui_warn(paste(
      "! No version passes. Look for the cause in best_aa() of the raw",
      "metric, or collect more rows."
    )), "\n", sep = "")
  } else if (!is.na(x$upper[best])) {
    cat(ui_muted(paste0(
      "Fix the cap now and apply it to every row of both arms: values above ",
      format(signif(x$upper[best], 4)),
      if (!is.na(x$lower[best])) {
        paste0(" or below ", format(signif(x$lower[best], 4)))
      } else {
        ""
      },
      " become that limit. Never choose it after seeing the result."
    )), "\n", sep = "")
  }
  invisible(x)
}
