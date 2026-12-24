#' Is it worth collecting more data?
#'
#' An undecided test invites one more week. `best_more_data()` puts a number
#' on it: what a decision today is expected to cost, how much of that cost
#' more rows would remove, and, given how many units the decision will reach,
#' the number of extra rows that earns the most.
#'
#' Deciding now means taking the side with the larger expected gain. If that
#' side is wrong, each unit that gets it loses the difference; averaged over
#' the posterior, that loss is the *expected regret*. More rows can change the
#' decision, which lowers the regret. The expected drop is the *value of the
#' extra data* (expected value of sample information; Raiffa & Schlaifer,
#' 1961). Datadog reports both numbers for one more week of a test (Datadog,
#' 2026); here you get the whole curve, because the value can stay near zero
#' for a few rows and rise later.
#'
#' Rows are not free. While the test runs, part of the traffic stays on the
#' worse side, and fewer units are left to enjoy the decision. With `reach`,
#' the net gain counts both, as in the test and roll of Feit and Berman
#' (2019), who show that the test that earns the most is often much smaller
#' than the one a hypothesis test asks for, above all when the outcome is
#' noisy or the population is small.
#'
#' Use it to plan the next step, once, or to choose the size of a follow-up.
#' It has no error guarantee: asking every morning and stopping when more data
#' look useless is peeking. In the simulations of Schultzberg and
#' `r "Fr\u00e5nberg"` (2026, table 2), stopping on a small expected loss
#' declared half of the useless changes winners. To look many times use
#' [best_plan()].
#'
#' The value rests on the prior of the fit, more than an estimate does. A vague
#' prior takes large effects for likely and expects to learn more than it
#' will. In `validation/more-data.R`, with true effects whose SD is 0.2 SDs of
#' the outcome, a fit whose prior matched that spread kept its promise, and the
#' default prior promised about 1.4 times the value that arrived. Fit with a
#' prior from past tests ([best_shrink()] and [as_prior()]) before you act on
#' a small net gain; with the default prior, read the value as an upper
#' estimate.
#'
#' The calculation assumes that the effect stays the same after the test, that
#' new rows look like the ones you have, and that the posterior of the
#' difference is close to normal.
#'
#' @section Formulas:
#' Let \eqn{a} be the posterior mean of the gain, the difference in the better
#' direction minus `cost`, and \eqn{v} its variance. Deciding now earns
#' \eqn{\max(a, 0)}{max(a, 0)} per unit. The rows so far, \eqn{N}, give the
#' difference a standard error \eqn{s} without the prior, so \eqn{M} more
#' rows give an independent estimate with variance \eqn{s_f^2 = s^2 N / M}.
#' Before seeing them, the new posterior mean is normal around \eqn{a} with
#' standard deviation
#' \deqn{\omega = \frac{v}{\sqrt{v + s_f^2}},}{w = v / sqrt(v + s_f^2),}
#' and the value of the extra rows, per unit, is
#' \deqn{\mathrm{EVSI}(M) = \omega\,\phi(|a|/\omega) - |a|\,\Phi(-|a|/\omega).
#'   }{EVSI(M) = w phi(|a| / w) - |a| Phi(-|a| / w).}
#' With \eqn{\omega = \sqrt{v}}{w = sqrt(v)} this is the expected regret of
#' deciding now, the most that any amount of data can add. The decision
#' changes with probability \eqn{\Phi(-|a|/\omega)}{Phi(-|a| / w)}.
#'
#' With \eqn{R} units still to come (`reach`), a share \eqn{q} of the extra
#' rows in the treatment and `cost_per_row` \eqn{k}, the net gain over
#' deciding now is
#' \deqn{(R - M)\,(\max(a, 0) + \mathrm{EVSI}(M)) + M q a - R \max(a, 0) -
#'   k M.}{(R - M) (max(a, 0) + EVSI(M)) + M q a - R max(a, 0) - k M.}
#' Before any data, with equal arms and no costs, its maximum is equation
#' (10) of Feit and Berman (2019).
#'
#' @param fit A fit from [best_fit()] with two or more arms.
#' @param reach Units still to come that the decision affects, such as the
#'   visitors of the next year, counting those of the extra rows. Without it
#'   only the value per unit is computed.
#' @param cost Smallest gain per unit that pays for the change, in outcome
#'   units. The default 0 ships any gain, however small.
#' @param cost_per_row Cost of collecting one more row, in outcome units.
#' @param rows Extra rows to evaluate, over both arms. By default, from a
#'   tenth of the rows so far up to ten times as many, or past the best
#'   number if that is larger, and never more than `reach`.
#' @param contrast Which treatment to compare with the reference, for fits
#'   with more than two arms.
#' @returns A tibble of class `best2_more_data` with one row per number of
#'   extra `rows`: `value`, the expected regret they remove per unit;
#'   `regret_left`, what remains; `p_change`, the probability that they change
#'   the decision; and with `reach`, `net_gain`, the total gain over deciding
#'   now. The attributes `decision` (`"ship"` or `"keep"`), `regret` (of
#'   deciding now, per unit) and `best_rows` (the extra rows with the largest
#'   net gain, 0 when deciding now earns the most) hold the summary that the
#'   print shows. `autoplot()` draws the curve.
#' @references
#' Datadog. (2026). *Expected regret and EVSI*. Datadog documentation.
#' Retrieved December 18, 2026, from
#' <https://docs.datadoghq.com/experiments/statistics/expected_regret_and_evsi/>
#'
#' Feit, E. M., & Berman, R. (2019). Test & roll: Profit-maximizing A/B tests.
#' *Marketing Science, 38*(6), 1038-1058. \doi{10.1287/mksc.2019.1194}
#'
#' Raiffa, H., & Schlaifer, R. (1961). *Applied statistical decision theory*.
#' Harvard University.
#'
#' Schultzberg, M., & `r "Fr\u00e5nberg"`, M. (2026). Bayesian inference
#' procedures for A/B testing: An overview. *arXiv*.
#' \doi{10.48550/arXiv.2608.12949}
#' @family planning
#' @export
#' @examples
#' \donttest{
#' first_days <- checkout[c(1:40, 801:840), ]
#' fit <- best_fit(first_days, minutes, arm, better = "lower", seed = 1)
#' # 20,000 checkouts are expected while this page is in use.
#' more <- best_more_data(fit, reach = 20000)
#' more
#' autoplot(more)
#' }
best_more_data <- function(fit,
                           reach = NULL,
                           cost = 0,
                           cost_per_row = 0,
                           rows = NULL,
                           contrast = 1) {
  check_result(fit)
  arms <- fit$arms
  if (nrow(arms) < 2) {
    best2_abort(
      "{.fn best_more_data} needs two or more arms.",
      class = "best2_error_unsupported"
    )
  }
  if (!contrast %in% seq_len(nrow(arms) - 1)) {
    best2_abort(
      "{.arg contrast} must be a number from 1 to {nrow(arms) - 1}.",
      class = "best2_error_bad_argument"
    )
  }
  check_number(cost, "cost")
  check_number(cost_per_row, "cost_per_row")
  if (cost_per_row < 0) {
    best2_abort(
      "{.arg cost_per_row} must be zero or more.",
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(reach)) check_count(reach, "reach")
  if (cost_per_row > 0 && is.null(reach)) {
    best2_abort(
      c(
        "{.arg cost_per_row} needs {.arg reach}.",
        "i" = "The cost of a row is paid once, and the gain comes with every
               unit the decision reaches."
      ),
      class = "best2_error_bad_argument"
    )
  }
  n <- arms$n[c(1, contrast + 1)]
  difference <- contrast_draws(fit, contrast)$difference
  sign <- if (identical(fit$better, "lower")) -1 else 1
  state <- list(
    gain = mean(sign * difference) - cost,
    variance = stats::var(difference),
    # Variance of the estimate if one row had been collected.
    row_variance = difference_of_data(fit, difference, contrast)$variance *
      sum(n),
    share = n[2] / sum(n)
  )
  best_rows <- if (!is.null(reach)) {
    best_extra_rows(state, reach, cost_per_row)
  }
  rows <- extra_rows(rows, sum(n), reach, best_rows)
  saved <- value_of_rows(state, rows)
  regret <- value_at_spread(state$gain, sqrt(state$variance))
  out <- tibble::tibble(
    rows = rows,
    value = saved$value,
    regret_left = regret - saved$value,
    p_change = saved$p_change
  )
  if (!is.null(reach)) {
    out$net_gain <- net_gain(state, rows, reach, cost_per_row)
  }
  attr(out, "decision") <- if (state$gain > 0) "ship" else "keep"
  attr(out, "regret") <- regret
  # Regrets far below the uncertainty of the effect, such as 1e-19.
  attr(out, "settled") <- regret < 1e-3 * sqrt(state$variance)
  attr(out, "best_rows") <- best_rows
  attr(out, "best_gain") <- if (!is.null(best_rows)) {
    net_gain(state, best_rows, reach, cost_per_row)
  }
  attr(out, "reach") <- reach
  attr(out, "outcome") <- fit$names$outcome
  attr(out, "treatment") <- arms$name[contrast + 1]
  attr(out, "reference") <- arms$name[1]
  attr(out, "n") <- sum(n)
  attr(out, "default_prior") <- is.null(fit$priors$effect) ||
    identical(fit$priors, best_priors())
  out <- result_table(out, "best2_more_data")
  out
}

# By default the range goes past the best size, so the curve shows the fall
# after it.
extra_rows <- function(rows, n, reach, best = NULL,
                       call = rlang::caller_env()) {
  if (is.null(rows)) {
    top <- max(10 * n, 6 * (best %||% 0))
    rows <- unique(round(exp(seq(log(0.1 * n), log(top), length.out = 41))))
    rows <- rows[rows >= 2]
    if (!is.null(reach)) {
      rows <- unique(c(rows[rows < reach], min(reach, max(rows))))
    }
    return(rows)
  }
  ok <- is.numeric(rows) && length(rows) > 0 && !anyNA(rows) &&
    all(rows >= 1 & is.finite(rows) & rows == round(rows)) &&
    (is.null(reach) || all(rows <= reach))
  if (!ok) {
    best2_abort(
      "{.arg rows} must hold whole numbers of at least 1, and no more than
       {.arg reach}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  sort(unique(rows))
}

# Expected gain of choosing after a posterior mean that is normal around
# `gain` with standard deviation `spread`, over choosing now: the unit normal
# loss integral of Raiffa and Schlaifer (1961).
value_at_spread <- function(gain, spread) {
  z <- abs(gain) / spread
  value <- spread * stats::dnorm(z) - abs(gain) * stats::pnorm(-z)
  ifelse(spread > 0, pmax(value, 0), 0)
}

value_of_rows <- function(state, rows) {
  spread <- state$variance /
    sqrt(state$variance + state$row_variance / pmax(rows, 1e-9))
  list(
    value = value_at_spread(state$gain, spread),
    p_change = stats::pnorm(-abs(state$gain) / spread)
  )
}

net_gain <- function(state, rows, reach, cost_per_row) {
  now <- max(state$gain, 0)
  later <- now + value_of_rows(state, rows)$value
  (reach - rows) * later + rows * state$share * state$gain - reach * now -
    cost_per_row * rows
}

# The net gain can dip before it rises, since a few rows cost traffic and
# seldom change the decision, so the maximum is searched on a grid first.
best_extra_rows <- function(state, reach, cost_per_row) {
  gain <- function(rows) net_gain(state, rows, reach, cost_per_row)
  grid <- unique(round(exp(seq(0, log(reach), length.out = 400))))
  top <- which.max(gain(grid))
  around <- grid[c(max(top - 1, 1), min(top + 1, length(grid)))]
  best <- if (diff(around) > 1) {
    round(stats::optimize(gain, around, maximum = TRUE, tol = 0.1)$maximum)
  } else {
    grid[top]
  }
  if (gain(best) > 0) best else 0
}

#' @export
print.best2_more_data <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  number <- function(v) format_limit(signif(v, 3))
  ship <- attr(x, "decision") == "ship"
  cat(ui_strong(paste0(
    "Today: ", if (ship) "ship " else "don't ship ", attr(x, "treatment")
  )), "\n", sep = "")
  double <- which.min(abs(x$rows - attr(x, "n")))
  if (isTRUE(attr(x, "settled"))) {
    cat(decimal_text(paste(
      "  expected regret below 0.1% of the posterior SD of the effect: more",
      "data would\n  save almost nothing\n"
    )))
  } else {
    cat("  expected regret ", number(attr(x, "regret")), " ",
      attr(x, "outcome"), " per unit, the most that more data can save\n",
      sep = ""
    )
  }
  cat("  ", number(x$rows[double]), " more rows would ",
    if (!isTRUE(attr(x, "settled"))) {
      paste0("save ", number(x$value[double]), " of it and ")
    },
    "change the decision with probability ", format_percent(x$p_change[double]),
    "\n",
    sep = ""
  )
  best <- attr(x, "best_rows")
  if (!is.null(best)) {
    cat(ui_good(if (best == 0) {
      paste0(
        "  for ", number(attr(x, "reach")), " units, deciding now earns the ",
        "most"
      )
    } else {
      paste0(
        "  for ", number(attr(x, "reach")), " units, ", number(best),
        " more rows earn the most: ", number(attr(x, "best_gain")), " ",
        attr(x, "outcome"), " in total over deciding now"
      )
    }), "\n", sep = "")
  }
  if (isTRUE(attr(x, "default_prior"))) {
    cat(ui_muted(paste0(
      "  With the default prior this is an upper estimate; a prior from past ",
      "tests is sharper."
    )), "\n", sep = "")
  }
  cat(ui_muted(paste(
    "  A guide for one decision. To look again and again, use best_plan()."
  )), "\n\n", sep = "")
  print(unclass_tibble(x), ...)
  invisible(x)
}

#' @export
autoplot.best2_more_data <- function(object,
                                     style = getOption("best2.style", "modern"),
                                     ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  data <- unclass_tibble(object)
  reach <- attr(object, "reach")
  outcome <- attr(object, "outcome")
  best <- attr(object, "best_rows")
  number <- function(v) format_limit(signif(v, 3))
  action <- if (attr(object, "decision") == "ship") "shipping" else "keeping"
  side <- if (action == "shipping") "treatment" else "reference"
  choice <- paste(action, attr(object, side))
  if (is.null(reach)) {
    data$y <- data$value
    title <- paste0(
      "More data can save at most ", number(attr(object, "regret")), " ",
      outcome, " per unit"
    )
    subtitle <- paste0(
      "Line: the part of the expected regret of ", choice, " today that the ",
      "extra rows would remove. Dashed: all of it, what perfect knowledge ",
      "would save."
    )
    reference <- attr(object, "regret")
    label <- paste(outcome, "saved per unit")
  } else {
    data$y <- data$net_gain
    title <- if (best == 0) {
      "Deciding today earns the most"
    } else {
      paste0(number(best), " more rows earn the most")
    }
    subtitle <- paste0(
      "Line: total gain over ", choice, " today, for ", number(reach),
      " units, after what the longer test costs. Dashed: deciding today.",
      if (best > 0) " Circle: the best number of extra rows."
    )
    reference <- 0
    label <- paste("Total gain,", outcome)
  }
  plot <- ggplot2::ggplot(data, ggplot2::aes(.data$rows, .data$y)) +
    ggplot2::geom_hline(
      yintercept = reference, linetype = "22", color = style$muted
    ) +
    ggplot2::geom_line(color = style$treatment, linewidth = 1.1)
  if (!is.null(reach) && best > 0) {
    plot <- plot + ggplot2::annotate(
      "point",
      x = best, y = attr(object, "best_gain"), shape = 21, size = 3.4,
      fill = style$paper, color = style$ink, stroke = 1
    )
  }
  plot +
    ggplot2::scale_x_log10(
      labels = function(v) commas(v)
    ) +
    ggplot2::labs(
      title = title, subtitle = wrap_text(subtitle),
      x = "Extra rows, over both arms", y = label,
      alt = paste0(title, ". Curve against the number of extra rows.")
    ) +
    theme_best(style)
}

# References ----------------------------------------------------------------
#
# Feit, E. M., & Berman, R. (2019). Test & roll: Profit-maximizing A/B tests.
# Marketing Science, 38(6), 1038-1058. https://doi.org/10.1287/mksc.2019.1194
#
# Raiffa, H., & Schlaifer, R. (1961). Applied statistical decision theory.
# Harvard University.
