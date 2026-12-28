#' Check that the effect is stable over the test
#'
#' An effect measured over two weeks is an average over those weeks. If it
#' was large on the first days and faded, as new features often do while
#' users explore them, or if it changes with the day of the week, the
#' average says little about the months after launch.
#' `best_check_stability()` estimates the difference in each period of the
#' test and checks whether the periods agree:
#'
#' * **Heterogeneity.** Cochran's Q test of equal effects across periods,
#'   and \eqn{I^2}{I^2}, the share of the spread of period estimates beyond
#'   chance (Cochran, 1954; Higgins & Thompson, 2002).
#' * **Trend.** Kendall's (1938) tau between period and effect, at the 1%
#'   level, so that all the checks together seldom ring on a healthy test. A
#'   steady decline points to novelty that is wearing off, a steady rise to
#'   users learning the change.
#' * **Halves.** Whether the estimates of the first and second halves of
#'   the periods differ, by a z test at the 1% level.
#' * **Duration.** Fewer than 7 days leave weekly cycles out of the
#'   average.
#'
#' Each period is compared with Welch's test of the means, so the check
#' needs no model fit and runs in a moment on large data.
#'
#' @section Formulas:
#' With estimates \eqn{d_j} and standard errors \eqn{s_j} for the \eqn{J}
#' periods, weights \eqn{w_j = 1/s_j^2} and the weighted mean \eqn{\bar
#' d}{dbar},
#' \deqn{Q = \sum_j w_j (d_j - \bar d)^2 \sim \chi^2_{J - 1}, \qquad I^2 =
#'   \max\left(0, \frac{Q - (J - 1)}{Q}\right)}{Q = sum of w_j (d_j -
#'   dbar)^2 ~ chi-square(J - 1),  I^2 = max(0, (Q - (J - 1)) / Q)}
#' (Cochran, 1954; Higgins & Thompson, 2002, sec. 3).
#'
#' @param data A data frame with one row per unit.
#' @param outcome Numeric column with the outcome.
#' @param group Column with the arm of each row; the first level, or the
#'   first value in sorted order, is the reference.
#' @param time Column with the time of each row: a date, a date-time, or a
#'   number such as the day of the test.
#' @param period `"day"` (default) or `"week"` for dates and date-times.
#'   Numbers are used as they are.
#' @returns A tibble of class `best2_stability` with one row per period:
#'   `period`, `rows`, `estimate`, `std_error`, `lower` and `upper` (95%).
#'   The attribute `checks` holds the heterogeneity, trend, halves and
#'   duration checks, each with a status and a sentence. `autoplot()` draws
#'   the estimate of each period.
#' @references
#' Cochran, W. G. (1954). The combination of estimates from different
#' experiments. *Biometrics, 10*(1), 101-129. \doi{10.2307/3001666}
#'
#' Higgins, J. P. T., & Thompson, S. G. (2002). Quantifying heterogeneity in
#' a meta-analysis. *Statistics in Medicine, 21*(11), 1539-1558.
#' \doi{10.1002/sim.1186}
#'
#' Kendall, M. G. (1938). A new measure of rank correlation. *Biometrika,
#' 30*(1-2), 81-93. \doi{10.2307/2332226}
#' @family checks
#' @export
#' @examples
#' set.seed(1)
#' days <- rep(1:14, each = 200)
#' arm <- rep(c("old", "new"), length.out = length(days))
#' # An effect that fades as users get used to the new page
#' minutes <- 10 - (arm == "new") * 1.5 * exp(-days / 4) + rnorm(length(days))
#' novelty <- data.frame(day = days, arm = arm, minutes = minutes)
#' stability <- best_check_stability(novelty, minutes, arm, day)
#' stability
#' autoplot(stability)
best_check_stability <- function(data,
                                 outcome,
                                 group,
                                 time,
                                 period = c("day", "week")) {
  check_data_frame(data)
  period <- rlang::arg_match(period)
  outcome <- one_column(data, rlang::enquo(outcome), "outcome")
  group <- one_column(data, rlang::enquo(group), "group")
  time <- one_column(data, rlang::enquo(time), "time")
  y <- data[[outcome]]
  check_outcome(y, outcome)
  g <- data[[group]]
  arms <- if (is.factor(g)) levels(droplevels(g)) else sort(unique(g))
  if (length(arms) != 2) {
    best2_abort(
      "{.fn best_check_stability} compares two arms; {.var {group}} has
       {length(arms)}.",
      class = "best2_error_bad_argument"
    )
  }
  g <- as.character(g)
  when <- data[[time]]
  dated <- inherits(when, c("Date", "POSIXt"))
  key <- if (dated) {
    day <- as.Date(when)
    if (period == "week") {
      day - (as.numeric(day - min(day)) %% 7)
    } else {
      day
    }
  } else {
    when
  }
  periods <- sort(unique(key[!is.na(key)]))
  cells <- cell_differences(y, g == arms[2], match(key, periods), outcome)
  table <- tibble::tibble(
    period = if (dated) {
      format(periods[cells$part])
    } else {
      as.character(periods[cells$part])
    },
    order = cells$part, rows = cells$rows, estimate = cells$estimate,
    std_error = cells$std_error,
    lower = cells$estimate - stats::qnorm(0.975) * cells$std_error,
    upper = cells$estimate + stats::qnorm(0.975) * cells$std_error
  )
  if (nrow(table) < 2) {
    best2_abort(
      "Stability needs two or more periods with 2 rows per arm or more.",
      class = "best2_error_too_few_rows"
    )
  }
  span <- if (dated) {
    days <- range(as.Date(when), na.rm = TRUE)
    as.numeric(days[2] - days[1]) + 1
  } else {
    NA_real_
  }
  checks <- stability_checks(table, span, arms)
  out <- table[, setdiff(names(table), "order")]
  attr(out, "checks") <- checks
  attr(out, "order") <- table$order
  attr(out, "outcome") <- outcome
  attr(out, "arms") <- arms
  out <- result_table(out, "best2_stability")
  out
}

# Difference of two arms in each part of the data (a day, an arm of another
# test), for the parts with 2 rows or more per arm. Each part has its own
# variance. For 0/1 outcomes, and when some part has no variation at all, such
# as a day without sales, the variance of each arm is pooled over the parts:
# a variance estimated from one or two events is noise, and one of 0 would
# give the part an infinite weight. In simulations with rates from 0.1% to 5%
# the test of equal effects then keeps its level.
cell_differences <- function(y, treated, part, name,
                             call = rlang::caller_env()) {
  if (anyNA(treated)) {
    best2_abort(
      "{sum(is.na(treated))} row{?s} ha{?s/ve} no arm.",
      class = "best2_error_missing_values", call = call
    )
  }
  keep <- !is.na(part)
  y <- as.numeric(y[keep])
  treated <- treated[keep]
  part <- part[keep]
  parts <- max(part)
  cell <- part + parts * treated
  bins <- 2 * parts
  n <- tabulate(cell, bins)
  total <- numeric(bins)
  found <- sort(unique(cell))
  total[found] <- rowsum(y, cell)[, 1]
  mean <- ifelse(n > 0, total / n, NA)
  squares <- numeric(bins)
  squares[found] <- rowsum((y - mean[cell])^2, cell)[, 1]
  arm <- rep(1:2, each = parts)
  usable <- n[arm == 1] >= 2 & n[arm == 2] >= 2
  variance <- ifelse(n >= 2, squares / (n - 1), NA)
  binary <- all(y %in% c(0, 1))
  flat <- variance[arm == 1] + variance[arm == 2] == 0
  if (binary || any(flat[usable])) {
    used <- rep(usable, 2)
    pooled <- vapply(1:2, function(a) {
      sum(squares[used & arm == a]) / sum(n[used & arm == a] - 1)
    }, numeric(1))
    variance <- pooled[arm]
  }
  if (any(usable) && sum(variance[rep(usable, 2)]) == 0) {
    best2_abort(
      "{.var {name}} is constant in both arms, so there is nothing to
       compare.",
      class = "best2_error_constant_group", call = call
    )
  }
  error <- sqrt(
    variance[arm == 1] / n[arm == 1] + variance[arm == 2] / n[arm == 2]
  )
  tibble::tibble(
    part = which(usable), rows = (n[arm == 1] + n[arm == 2])[usable],
    estimate = (mean[arm == 2] - mean[arm == 1])[usable],
    std_error = error[usable]
  )
}

stability_checks <- function(table, span, arms) {
  w <- 1 / table$std_error^2
  pooled <- sum(w * table$estimate) / sum(w)
  q <- sum(w * (table$estimate - pooled)^2)
  df <- nrow(table) - 1
  q_p <- stats::pchisq(q, df, lower.tail = FALSE)
  i2 <- max(0, (q - df) / q)
  differ <- q_p < 0.01
  rows <- list(data_check_row(
    "heterogeneity", if (differ) "warning" else "ok",
    paste0(
      "Periods ", if (differ) "disagree" else "agree", ": Q = ",
      fixed_text(q, 1), " on ", df, " degrees of freedom (p = ",
      signif(q_p, 2), "), I^2 = ", format_share(i2), ".",
      if (differ) {
        " The effect changed during the test, so its average may not last."
      } else {
        ""
      }
    ),
    q_p
  ))
  trend <- NA_real_
  if (nrow(table) >= 4) {
    test <- suppressWarnings(
      stats::cor.test(table$order, table$estimate, method = "kendall")
    )
    trend <- test$p.value
    moving <- trend < 0.01
    rows <- c(rows, list(data_check_row(
      "trend", if (moving) "warning" else "ok",
      paste0(
        "Trend over the periods: Kendall's tau ",
        format_number(test$estimate[[1]], 2),
        " (p = ", signif(trend, 2), ").",
        if (moving) {
          paste0(
            " The difference ", if (test$estimate > 0) "rose" else "fell",
            " steadily: novelty or learning, so the last periods say more ",
            "about the long run than the average does."
          )
        } else {
          ""
        }
      ),
      trend
    )))
  }
  half <- floor(nrow(table) / 2)
  first <- table[seq_len(half), ]
  second <- table[-seq_len(half), ]
  pooled_of <- function(t) {
    w <- 1 / t$std_error^2
    c(estimate = sum(w * t$estimate) / sum(w), se = sqrt(1 / sum(w)))
  }
  a <- pooled_of(first)
  b <- pooled_of(second)
  gap <- b[["estimate"]] - a[["estimate"]]
  gap_p <- 2 * stats::pnorm(-abs(gap) / sqrt(a[["se"]]^2 + b[["se"]]^2))
  outside <- gap_p < 0.01
  rows <- c(rows, list(data_check_row(
    "halves", if (outside) "warning" else "ok",
    paste0(
      "Second half ", signif(b[["estimate"]], 3), ", first half ",
      signif(a[["estimate"]], 3), " (p = ", signif(gap_p, 2), " for the ",
      "change).", if (outside) " The effect moved between the halves." else ""
    ),
    gap
  )))
  if (!is.na(span)) {
    short <- span < 7
    rows <- c(rows, list(data_check_row(
      "duration", if (short) "warning" else "ok",
      paste0(
        "The test covers ", span, " day", if (span != 1) "s", ".",
        if (short) " Under a week, weekly cycles are left out." else ""
      ),
      span
    )))
  }
  dplyr::bind_rows(rows)
}

#' @export
print.best2_stability <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  checks <- attr(x, "checks")
  arms <- attr(x, "arms")
  n_warn <- sum(checks$status == "warning")
  headline <- paste0(
    attr(x, "outcome"), ": ", arms[2], " minus ", arms[1], " in ", nrow(x),
    " periods. ",
    if (n_warn == 0) "The effect is stable." else "The effect changed."
  )
  cat(if (n_warn > 0) ui_warn(headline) else ui_good(headline), "\n\n",
    sep = ""
  )
  for (i in seq_len(nrow(checks))) {
    mark <- if (checks$status[i] == "ok") {
      ui_good(cli::symbol$tick)
    } else {
      ui_bad(cli::symbol$cross)
    }
    cat("  ", mark, " ", checks$detail[i], "\n", sep = "")
  }
  cat("\n")
  print(tibble::as_tibble(unclass(x)), ...)
  invisible(x)
}

#' @export
autoplot.best2_stability <- function(object,
                                     style = getOption("best2.style", "modern"),
                                     ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  arms <- attr(object, "arms")
  data <- tibble::as_tibble(unclass(object))
  data$period <- factor(data$period, levels = data$period)
  w <- 1 / data$std_error^2
  pooled <- sum(w * data$estimate) / sum(w)
  ggplot2::ggplot(data, ggplot2::aes(.data$period, .data$estimate)) +
    ggplot2::geom_hline(yintercept = 0, color = style$muted, linewidth = 0.4) +
    ggplot2::geom_hline(
      yintercept = pooled, color = style$treatment, linetype = "22"
    ) +
    ggplot2::geom_linerange(
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      color = style$ink, linewidth = 0.7
    ) +
    ggplot2::geom_point(
      shape = 21, size = 2.6, fill = style$paper, color = style$ink,
      stroke = 0.9
    ) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(
      title = paste0(
        "Difference in ", attr(object, "outcome"), " by period: ",
        arms[2], " minus ", arms[1]
      ),
      subtitle = wrap_text(paste0(
        "Points: difference of means in each period, with 95% confidence ",
        "intervals (Welch). Dashed line: the average over the test, ",
        "weighting each period by its precision."
      )),
      x = "Period",
      y = paste("Difference in", attr(object, "outcome")),
      alt = paste0(
        "Difference between the arms in each of ", nrow(data), " periods."
      )
    ) +
    theme_best(style)
}
