#' How strict should the launch bar be?
#'
#' A program that runs many tests chooses a bar for launching: the
#' posterior probability that a change beats its cost. A strict bar
#' launches few changes, almost all real; a lenient one launches more,
#' some of them duds. `best_threshold_sweep()` takes the shrinkage fit of
#' past tests from [best_shrink()] and shows, for each bar, how many tests
#' would launch, the expected total gain of the launches, and the share of
#' them expected to be false (Koenker & Gu, 2026, pp. 119-121).
#'
#' Each launch adds its expected effect minus the cost, so the total gain is
#' largest when every test with a positive expected net effect launches;
#' with costs that are small next to the effects, that is a lenient bar,
#' and the false launch rate it brings is the price. The raw-estimate gain
#' is shown next to it: the gap is how much the winners' estimates
#' overstate what the launches would bring.
#'
#' @section Formulas:
#' With \eqn{m_i} the shrunken estimate and \eqn{p_i = P(\theta_i > c \mid
#' y)}{p_i = P(theta_i > c | y)} for test \eqn{i} and cost \eqn{c}, the bar
#' \eqn{t} launches \eqn{L_t = \{i : p_i \ge t\}}{L_t = {i : p_i >= t}},
#' with
#' \deqn{\mathrm{gain}(t) = \sum_{i \in L_t} (m_i - c), \qquad
#'   \mathrm{FDR}(t) = \frac{1}{|L_t|} \sum_{i \in L_t} (1 - p_i)}{gain(t) =
#'   sum over L_t of (m_i - c),  FDR(t) = mean over L_t of (1 - p_i)}
#' (Koenker & Gu, 2026, p. 121, for the estimated false discovery rate of a
#' selection).
#'
#' @param shrink A result of [best_shrink()].
#' @param thresholds Bars to try, probabilities between 0 and 1. Default
#'   0.5 to 0.99.
#' @returns A tibble of class `best2_threshold_sweep` with `threshold`,
#'   `launches`, `gain` (shrunken), `raw_gain` and `false_launch_rate`; the
#'   attribute `best` is the bar with the largest gain. `autoplot()` draws
#'   the gain and the false launch rate against the bar.
#' @references
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#' @family planning
#' @export
#' @examples
#' \donttest{
#' set.seed(1)
#' past <- data.frame(lift = 0.2 * rt(60, 3) + rnorm(60, 0, 0.3), se = 0.3)
#' shrunk <- best_shrink(past, lift, se, cost = 0.05, effects = "nonparametric")
#' sweep <- best_threshold_sweep(shrunk)
#' sweep
#' autoplot(sweep)
#' }
best_threshold_sweep <- function(shrink,
                                 thresholds = seq(0.5, 0.99, by = 0.01)) {
  check_class(shrink, "best2_shrink", "best_shrink")
  ok <- is.numeric(thresholds) && length(thresholds) >= 1 &&
    !anyNA(thresholds) && all(thresholds > 0 & thresholds < 1)
  if (!ok) {
    best2_abort(
      "{.arg thresholds} must be probabilities between 0 and 1.",
      class = "best2_error_bad_argument"
    )
  }
  e <- shrink$experiments
  cost <- shrink$cost %||% 0
  rows <- lapply(sort(thresholds), function(t) {
    launched <- e$p_above_cost >= t
    tibble::tibble(
      threshold = t,
      launches = sum(launched),
      gain = sum(e$mean[launched] - cost),
      raw_gain = sum(e$estimate[launched] - cost),
      false_launch_rate = if (any(launched)) {
        mean(1 - e$p_above_cost[launched])
      } else {
        NA_real_
      }
    )
  })
  out <- dplyr::bind_rows(rows)
  attr(out, "best") <- out$threshold[which.max(out$gain)]
  attr(out, "tests") <- nrow(e)
  out <- result_table(out, "best2_threshold_sweep")
  out
}

#' @export
print.best2_threshold_sweep <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  best <- attr(x, "best")
  row <- x[x$threshold == best, ]
  cat(ui_strong(paste0(
    "Launch bars across ", attr(x, "tests"), " past tests"
  )), "\n\n", sep = "")
  cat(
    "  The largest expected gain, ", signif(row$gain, 3), ", comes at a bar ",
    "of ", format(best), ": ", row$launches, " launches, about ",
    format_percent(row$false_launch_rate), " of them false.\n\n",
    sep = ""
  )
  shown <- x[x$threshold %in% unique(c(
    stats::quantile(x$threshold, c(0, 0.5, 1), type = 1), best
  )), ]
  print(tibble::as_tibble(unclass(shown)), ...)
  invisible(x)
}

#' @export
autoplot.best2_threshold_sweep <- function(object,
                                           style = getOption(
                                             "best2.style", "modern"
                                           ),
                                           ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  data <- tibble::as_tibble(unclass(object))
  long <- rbind(
    data.frame(
      threshold = data$threshold, value = data$gain,
      panel = "Expected total gain (shrunken estimates)"
    ),
    data.frame(
      threshold = data$threshold, value = 100 * data$false_launch_rate,
      panel = "Share of launches expected to be false (%)"
    )
  )
  # Bars that launch nothing have no false launch rate.
  long <- long[!is.na(long$value), ]
  best <- attr(object, "best")
  ggplot2::ggplot(long, ggplot2::aes(.data$threshold, .data$value)) +
    ggplot2::geom_vline(
      xintercept = best, linetype = "22", color = style$muted
    ) +
    ggplot2::geom_line(color = style$treatment, linewidth = 0.9) +
    ggplot2::facet_wrap(~panel, ncol = 1, scales = "free_y") +
    ggplot2::labs(
      title = paste0("The largest expected gain comes at a bar of ", best),
      subtitle = wrap_text(paste0(
        "For each launch bar (the posterior probability that a change beats ",
        "its cost), the expected total gain of the launches and the share ",
        "expected to be false. Dashed line: the bar with the largest gain."
      )),
      x = "Launch bar: P(effect beats the cost)",
      y = NULL,
      alt = "Expected gain and false launch rate against the launch bar."
    ) +
    theme_best(style)
}
