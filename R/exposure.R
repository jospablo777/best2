#' The effect by days since the first exposure
#'
#' People react to a change because it is a change. Some are curious and click
#' everything for a week (novelty); some miss the old page and do worse until
#' they learn the new one (aversion, or primacy). Both fade, and a test that
#' averages the first days with the rest reports neither the first impression
#' nor what stays (Hohnhold et al., 2015; Sadeghi et al., 2022).
#' `best_exposure()` lines up every unit at its own first day, shows the
#' difference on each day since then, finds the day from which it no longer
#' moves, and gives the effect after that day. Monzo measured a new home
#' screen this way: the time of a session rose 11% by day 2 and settled by day
#' 14, so they measured the effect after that day (Bryant, 2024).
#'
#' [best_check_stability()] reads the calendar: weekends, a campaign, an
#' outage. `best_exposure()` reads the age of each unit in the test. A test
#' where people join every day mixes the two, so look at both.
#'
#' Only units seen on every day of the window are used, so each day compares
#' the same people. Otherwise a day would differ from the next one because
#' other units are in it. If the change makes people leave, the units that
#' stay are no longer comparable between the arms: the function compares the
#' share of complete units in the arms and warns when they differ.
#'
#' Days before the exposure, with negative numbers, are a test of the
#' comparison itself. Nothing had changed yet, so the difference must be near
#' zero. Staged rollouts often fail here, since the first units to receive a
#' new version are the most active ones (Weber, 2017).
#'
#' @section Formulas:
#' With \eqn{y_{id}} the outcome of unit \eqn{i} on day \eqn{d}, the vector of
#' daily differences \eqn{\hat\delta}{delta} has covariance \eqn{V = S_t / n_t
#' + S_r / n_r}{V = S_t / n_t + S_r / n_r}, with \eqn{S} the covariance matrix
#' of the days within each arm, since the days of one unit are correlated.
#' From day \eqn{s} to the last, the differences agree when
#' \deqn{Q_s = (\hat\delta_s - \bar\delta_s 1)^\top V_s^{-1} (\hat\delta_s -
#'   \bar\delta_s 1) \sim \chi^2_{m - 1},}{Q_s = (delta_s - dbar_s 1)'
#'   V_s^-1 (delta_s - dbar_s 1) ~ chi-square(m - 1),}
#' with \eqn{m} the number of days and \eqn{\bar\delta_s}{dbar_s} their
#' generalized least squares mean. The effect settles on the first day whose
#' \eqn{Q_s} has a p-value above 0.05 and from which the differences have no
#' slope (generalized least squares, p above 0.2). The effect from then on is
#' the difference between the arms of each unit's mean over those days. It
#' needs at least three days. The interval does not count the uncertainty about
#' the settling day itself.
#'
#' @section How far to trust it:
#' In simulations of 15 days with 300 and 1,000 units per arm, the 95% interval
#' of what stays held the truth in 94% to 95% of the tests when the effect was
#' constant or halved every day, in 89% to 91% when it faded by 20% a day, and
#' in 54% to 77% when it faded by 10% a day. Such a slow fade looks like a
#' plateau in two weeks. Look at the chart, and if the last days still lean to
#' one side, run longer.
#'
#' @param data A data frame with one row per unit and day.
#' @param outcome Numeric column with the outcome of that day.
#' @param group Column with the arm. Two arms.
#' @param unit Column that identifies the unit, such as a user.
#' @param day Days since the unit's first exposure, a whole number: 0 is the
#'   day it first met the change, or would have met it in the reference arm,
#'   and negative days come before. Or a date, and then each unit's first date
#'   is its day 0.
#' @param reference The reference arm. Default, the first level or the first
#'   value in sorted order.
#' @param window Last day to show. Default, the last day that at least half of
#'   the units reached.
#' @returns A tibble of class `best2_exposure` with one row per `day`:
#'   `estimate`, `std_error`, `lower` and `upper` (95%). The attribute `effect`
#'   is a tibble with the average effect over the `"whole window"`, the
#'   `"first days"` before it settled and what stays once `"settled"`;
#'   `settles` is the day, or `NA` if the effect was still moving at the end;
#'   `p_change` the p-value for a constant effect; `p_before` for no
#'   difference before the exposure; and `p_complete` for equal shares of
#'   complete units. `autoplot()` draws the days.
#' @references
#' Bryant, K. (2024, April 26). How we measured change aversion with our new
#' home screen. *Monzo blog*.
#' <https://monzo.com/blog/how-we-measured-change-aversion-with-our-new-home-screen>
#'
#' Hohnhold, H., O'Brien, D., & Tang, D. (2015). Focusing on the long-term:
#' It's good for users and business. In *Proceedings of the 21th ACM SIGKDD
#' International Conference on Knowledge Discovery and Data Mining* (pp.
#' 1849-1858). \doi{10.1145/2783258.2788583}
#'
#' Sadeghi, S., Gupta, S., Gramatovici, S., Lu, J., Ai, H., & Zhang, R. (2022).
#' Novelty and primacy: A long-term estimator for online experiments.
#' *Technometrics, 64*(4), 524-534. \doi{10.1080/00401706.2022.2124309}
#'
#' Weber, B. (2017, January 16). A/B testing using staged rollouts. *Game
#' Developer*.
#' <https://gamedeveloper.com/business/a-b-testing-using-staged-rollouts>
#' @family checks
#' @export
#' @examples
#' set.seed(1)
#' visits <- expand.grid(user = 1:600, day = -3:13)
#' visits$arm <- ifelse(visits$user %% 2 == 0, "new", "old")
#' habit <- rnorm(600, 20, 4)
#' curiosity <- ifelse(visits$day < 0, 0, 1 + 4 * exp(-visits$day / 2))
#' visits$minutes <- habit[visits$user] + rnorm(nrow(visits), 0, 4) +
#'   ifelse(visits$arm == "new", curiosity, 0)
#' exposure <- best_exposure(visits, minutes, arm, user, day, reference = "old")
#' exposure
#' autoplot(exposure)
best_exposure <- function(data, outcome, group, unit, day, reference = NULL,
                          window = NULL) {
  check_data_frame(data)
  outcome <- one_column(data, rlang::enquo(outcome), "outcome")
  group <- one_column(data, rlang::enquo(group), "group")
  unit <- one_column(data, rlang::enquo(unit), "unit")
  day <- one_column(data, rlang::enquo(day), "day")
  y <- data[[outcome]]
  check_outcome(y, outcome)
  g <- data[[group]]
  arms <- if (is.factor(g)) levels(droplevels(g)) else sort(unique(g))
  arms <- as.character(arms)
  if (length(arms) != 2) {
    best2_abort(
      "{.fn best_exposure} compares two arms; {.var {group}} has
       {length(arms)}.",
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(reference)) {
    if (length(reference) != 1 || !as.character(reference) %in% arms) {
      best2_abort(
        "{.arg reference} must be one of the arms, {.val {arms}}.",
        class = "best2_error_reference_unknown"
      )
    }
    arms <- c(as.character(reference), setdiff(arms, as.character(reference)))
  }
  id <- match(data[[unit]], unique(data[[unit]]))
  age <- exposure_age(data[[day]], id, day)
  if (anyDuplicated(data.frame(id, age)) > 0) {
    best2_abort(
      c(
        "Some units have more than one row on the same day.",
        "i" = "Add them up first, for example with {.fn best_aggregate} on
               each day."
      ),
      class = "best2_error_bad_argument"
    )
  }
  arm_of <- tapply(match(as.character(g), arms), id, function(x) {
    if (length(unique(x)) == 1) x[1] else NA
  })
  if (anyNA(arm_of)) {
    best2_abort(
      "{sum(is.na(arm_of))} unit{?s} {?is/are} in both arms.",
      class = "best2_error_bad_argument"
    )
  }
  window <- exposure_window(age, id, window)
  days <- sort(unique(age[age <= window]))
  wide <- matrix(NA_real_, length(arm_of), length(days))
  keep <- age <= window
  wide[cbind(id[keep], match(age[keep], days))] <- y[keep]
  complete <- stats::complete.cases(wide)
  treated <- as.vector(arm_of) == 2
  size <- c(sum(complete & !treated), sum(complete & treated))
  if (min(size) < 5 * length(days)) {
    best2_abort(
      c(
        "Only {min(size)} units of the smaller arm were seen on all the
         {length(days)} days.",
        "i" = "The days of one unit are correlated, and learning how much takes
               at least 5 units per day. Choose a shorter {.arg window}, or
               fill the days without activity with 0 if they mean no use."
      ),
      class = "best2_error_too_few_rows"
    )
  }
  moments <- list(
    wide[complete & !treated, , drop = FALSE],
    wide[complete & treated, , drop = FALSE]
  )
  estimate <- colMeans(moments[[2]]) - colMeans(moments[[1]])
  covariance <- day_covariance(moments[[1]], outcome) / size[1] +
    day_covariance(moments[[2]], outcome) / size[2]
  se <- sqrt(diag(covariance))
  after <- which(days >= 0)
  p_from <- vapply(after, function(s) {
    constant_p(estimate, covariance, s:length(days))
  }, numeric(1))
  slope_from <- vapply(after, function(s) {
    slope_p(estimate, covariance, s:length(days))
  }, numeric(1))
  days_left <- length(after) - seq_along(after) + 1
  steady <- which(p_from > 0.05 & slope_from > 0.2 & days_left >= 3)
  start <- if (length(steady) > 0) after[steady[1]] else NA
  spans <- list("whole window" = after)
  if (!is.na(start) && start > after[1]) {
    spans[["first days"]] <- after[1]:(start - 1)
  }
  if (!is.na(start)) spans[["settled"]] <- start:length(days)
  effect <- dplyr::bind_rows(lapply(names(spans), function(name) {
    span <- spans[[name]]
    mean_effect <- mean(estimate[span])
    mean_se <- sqrt(sum(covariance[span, span])) / length(span)
    tibble::tibble(
      period = name, from = days[span[1]], to = days[max(span)],
      estimate = mean_effect, std_error = mean_se,
      lower = mean_effect - stats::qnorm(0.975) * mean_se,
      upper = mean_effect + stats::qnorm(0.975) * mean_se
    )
  }))
  before <- which(days < 0)
  out <- tibble::tibble(
    day = days, estimate = estimate, std_error = se,
    lower = estimate - stats::qnorm(0.975) * se,
    upper = estimate + stats::qnorm(0.975) * se
  )
  attr(out, "effect") <- effect
  attr(out, "settles") <- if (is.na(start)) NA_real_ else days[start]
  attr(out, "p_change") <- p_from[1]
  attr(out, "p_before") <- if (length(before) > 0) {
    zero_p(estimate[before], covariance[before, before, drop = FALSE])
  } else {
    NA_real_
  }
  attr(out, "p_complete") <- complete_p(complete, treated)
  attr(out, "complete") <- c(
    reference = mean(complete[!treated]), treatment = mean(complete[treated])
  )
  attr(out, "outcome") <- outcome
  attr(out, "arms") <- arms
  attr(out, "units") <- size
  class(out) <- c("best2_exposure", class(out))
  out
}

# Covariance of the days within one arm. A day where no unit did anything has
# a variance of 0, which would give it an infinite weight; it takes the mean
# variance of the other days.
day_covariance <- function(wide, name, call = rlang::caller_env()) {
  out <- stats::cov(wide)
  flat <- diag(out) == 0
  if (all(flat)) {
    best2_abort(
      "{.var {name}} is constant in one arm, so there is nothing to compare.",
      class = "best2_error_constant_group", call = call
    )
  }
  diag(out)[flat] <- mean(diag(out)[!flat])
  out
}

# Days since first exposure. Dates are counted from the unit's first date.
exposure_age <- function(when, id, name, call = rlang::caller_env()) {
  if (inherits(when, c("Date", "POSIXt"))) {
    when <- as.numeric(as.Date(when))
    if (!anyNA(when)) {
      return(when - as.vector(tapply(when, id, min))[id])
    }
  }
  ok <- is.numeric(when) && !anyNA(when) && all(when == round(when))
  if (!ok) {
    best2_abort(
      "{.var {name}} must hold dates or whole numbers of days, without missing
       values.",
      class = "best2_error_bad_argument", call = call
    )
  }
  as.numeric(when)
}

exposure_window <- function(age, id, window, call = rlang::caller_env()) {
  if (is.null(window)) {
    last <- tapply(age, id, max)
    window <- floor(stats::median(last))
  } else {
    check_number(window, "window", call = call)
  }
  if (sum(unique(age) >= 0 & unique(age) <= window) < 3) {
    best2_abort(
      "The window needs at least three days from the first exposure on.",
      class = "best2_error_too_few_rows", call = call
    )
  }
  window
}

# p-value that the differences of the days in `span` are equal.
constant_p <- function(estimate, covariance, span) {
  if (length(span) < 2) {
    return(1)
  }
  inverse <- solve(covariance[span, span])
  d <- estimate[span]
  common <- sum(inverse %*% d) / sum(inverse)
  q <- drop(crossprod(d - common, inverse %*% (d - common)))
  stats::pchisq(q, length(span) - 1, lower.tail = FALSE)
}

# p-value that the differences of the days in `span` follow no straight line. A
# slow fade moves each day too little for constant_p() to see, and all of them
# together in one direction.
slope_p <- function(estimate, covariance, span) {
  m <- length(span)
  if (m < 3) {
    return(1)
  }
  design <- cbind(1, seq_len(m) - (m + 1) / 2)
  weighted <- solve(covariance[span, span], design)
  spread <- solve(crossprod(design, weighted))
  slope <- drop(spread %*% crossprod(weighted, estimate[span]))[2]
  2 * stats::pnorm(-abs(slope) / sqrt(spread[2, 2]))
}

zero_p <- function(d, covariance) {
  q <- drop(crossprod(d, solve(covariance, d)))
  stats::pchisq(q, length(d), lower.tail = FALSE)
}

complete_p <- function(complete, treated) {
  table <- table(treated, factor(complete, c(FALSE, TRUE)))
  if (any(colSums(table) == 0)) {
    return(1)
  }
  suppressWarnings(stats::chisq.test(table, correct = FALSE)$p.value)
}

#' @export
print.best2_exposure <- function(x, ...) {
  arms <- attr(x, "arms")
  effect <- attr(x, "effect")
  settles <- attr(x, "settles")
  moved <- attr(x, "p_change") < 0.05
  cat(ui_strong(paste0(
    attr(x, "outcome"), ": ", arms[2], " minus ", arms[1],
    " by days since the first exposure"
  )), "\n", sep = "")
  number <- function(v) format_limit(signif(v, 3))
  text <- if (is.na(settles)) {
    "The effect was still moving at the end: run longer before deciding."
  } else if (!moved) {
    "The effect is the same from the first day on."
  } else {
    paste0("The effect moved at first and settled on day ", settles, ".")
  }
  cat(if (is.na(settles)) ui_warn(text) else ui_good(text), "\n\n", sep = "")
  for (i in seq_len(nrow(effect))) {
    row <- effect[i, ]
    cat("  ", format(row$period, width = 12), " days ", row$from, " to ",
      row$to, ": ", number(row$estimate), ", 95% CI [", number(row$lower),
      ", ", number(row$upper), "]\n",
      sep = ""
    )
  }
  p_before <- attr(x, "p_before")
  if (!is.na(p_before)) {
    bad <- p_before < 0.01
    line <- paste0(
      "  Before the exposure the arms ",
      if (bad) "already differed" else "looked alike",
      " (p = ", signif(p_before, 2), ").",
      if (bad) " The later differences can't be read as an effect."
    )
    cat(if (bad) ui_bad(line) else ui_muted(line), "\n", sep = "")
  }
  share <- attr(x, "complete")
  uneven <- attr(x, "p_complete") < 0.01
  line <- paste0(
    "  Seen on every day: ", format_percent(share[["reference"]]), " of ",
    arms[1], " and ", format_percent(share[["treatment"]]), " of ", arms[2],
    if (uneven) ". The change may make units leave, which biases every day."
  )
  cat(if (uneven) ui_bad(line) else ui_muted(line), "\n", sep = "")
  invisible(x)
}

#' Plot the effect by days since the first exposure
#'
#' Each point is the difference between the arms on one day since the units'
#' first exposure, with its 95% confidence interval. The shaded band marks the
#' days from which the effect no longer moves, and its line the effect that
#' stays. Days before the exposure are drawn in grey and must lie around zero.
#'
#' @param object A result of [best_exposure()].
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @family charts
#' @export
autoplot.best2_exposure <- function(object,
                                    style = getOption("best2.style", "modern"),
                                    ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  data <- unclass_tibble(object)
  arms <- attr(object, "arms")
  effect <- attr(object, "effect")
  settled <- effect[effect$period == "settled", ]
  number <- function(v) format_limit(signif(v, 3))
  ink <- ifelse(data$day < 0, style$muted, style$ink)
  title <- if (nrow(settled) == 0) {
    "The effect was still moving at the end"
  } else {
    paste0(
      "From day ", settled$from, " on the effect stays at ",
      number(settled$estimate)
    )
  }
  plot <- ggplot2::ggplot(data, ggplot2::aes(.data$day, .data$estimate))
  if (nrow(settled) == 1) {
    plot <- plot +
      ggplot2::annotate("rect",
        xmin = settled$from - 0.5, xmax = settled$to + 0.5,
        ymin = settled$lower, ymax = settled$upper,
        fill = style$treatment, alpha = 0.22
      ) +
      ggplot2::annotate("segment",
        x = settled$from - 0.5, xend = settled$to + 0.5,
        y = settled$estimate, yend = settled$estimate,
        color = style$treatment, linewidth = 1.1
      )
  }
  if (any(data$day < 0)) {
    plot <- plot + ggplot2::geom_vline(
      xintercept = -0.5, linetype = "22", color = style$muted
    )
  }
  plot +
    ggplot2::geom_hline(yintercept = 0, color = style$muted, linewidth = 0.4) +
    ggplot2::geom_linerange(
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      color = ink, linewidth = 0.7
    ) +
    ggplot2::geom_point(
      shape = 21, size = 2.8, stroke = 1, fill = style$paper, color = ink
    ) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Circles: difference on each day since the first exposure (", arms[2],
        " minus ", arms[1], ") with its 95% confidence interval.",
        if (nrow(settled) == 1) {
          " Colored line and band: the effect that stays, with its interval."
        },
        if (any(data$day < 0)) " Grey: days before the exposure."
      )),
      x = "Days since the first exposure",
      y = paste("Difference in", attr(object, "outcome")),
      alt = paste0(
        title, ". Differences on ", nrow(data), " days since the first ",
        "exposure."
      )
    ) +
    theme_best(style)
}
