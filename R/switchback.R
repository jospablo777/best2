#' Plan and read a switchback experiment
#'
#' Some changes can't be given to half of the users. A new price, a new way to
#' send drivers or a ranking shared by everyone touches the whole market, and
#' the users of one arm affect those of the other. A switchback experiment
#' splits time instead: the whole market has the change for an hour or a day,
#' then goes back, many times (Bojinov et al., 2023). `best_switchback()`
#' writes the schedule, and `best_blocks()` turns the events into data that
#' [best_fit()] can read.
#'
#' Two things ruin these experiments, and the schedule takes care of both.
#'
#' * *The clock.* Fridays at eight are not Tuesdays at four. The schedule is
#'   drawn at random for the first half of the days and repeated with the arms
#'   swapped in the second half, as Bolt does with paired days (O'Connell &
#'   Bentes, 2022), so every block has a mirror at the same hour and weekday in
#'   the same region. `best_blocks()` subtracts one from the other, and the
#'   daily and weekly pattern goes away.
#' * *The past.* A market needs time to forget the previous block. With
#'   `washout`, the first part of each block runs and is not read. Statsig
#'   gives the example of 5 minutes in blocks of one hour (Stewart, 2023). It
#'   must be as long as the change takes to fade; if you don't know it, look
#'   at the first minutes of the blocks after a switch in a trial run.
#'
#' The unit of the experiment is the block and not the user, so the sample is
#' small: two weeks of one-hour blocks in one city are 168 pairs, whatever the
#' number of trips. Counting the trips as rows gives intervals that are far
#' too narrow: in our simulations they declared a difference in more than half
#' of the experiments that had none (`vignette("inference-tests")`). Plan with
#' the SD of the differences between mirrored blocks in past weeks, when
#' nothing changed: `best_power(n = pairs, sd = that_sd / sqrt(2), ...)`.
#'
#' @param start First moment of the experiment, a date or a date-time. Give
#'   date-times in a time zone without clock changes, such as UTC, so that
#'   every day has 24 hours.
#' @param days Length in days, an even number. With 14 or a multiple, each
#'   block has its mirror on the same weekday.
#' @param hours Length of each block in hours; a divisor of 24.
#' @param regions Names of the regions that switch on their own, or `NULL`
#'   for one market.
#' @param arms Names of the two arms, the reference first.
#' @param washout Hours at the start of each block that are not read.
#' @param seed Seed of the assignment, recorded in the result.
#' @returns `best_switchback()` returns a tibble of class `best2_switchback`
#'   with one row per block: `region` (when there are several), `pair`,
#'   `starts`, `reads_from`, `ends` and `arm`.
#' @references
#' Bojinov, I., Simchi-Levi, D., & Zhao, J. (2023). Design and analysis of
#' switchback experiments. *Management Science, 69*(7), 3759-3777.
#' \doi{10.1287/mnsc.2022.4583}
#'
#' O'Connell, G., & Bentes, C. (2022, November 24). Tips and considerations
#' for switchback test designs. *Bolt Labs*.
#' <https://medium.com/bolt-labs/tips-and-considerations-for-switchback-test-designs-d1bd7c493024>
#'
#' Stewart, M. (2023, November 14). Switchback experiments: Overview and
#' considerations. *Statsig blog*.
#' <https://www.statsig.com/blog/switchback-experiments>
#' @family planning
#' @export
#' @examples
#' schedule <- best_switchback("2026-03-02",
#'   days = 14, hours = 2, washout = 0.25, arms = c("old", "new"), seed = 1
#' )
#' schedule
#'
#' # Trips with a daily pattern, where the new dispatch saves one minute.
#' set.seed(1)
#' when <- as.POSIXct("2026-03-02", tz = "UTC") + runif(20000, 0, 14 * 86400)
#' hour <- as.numeric(format(when, "%H"))
#' block <- findInterval(when, schedule$starts)
#' trips <- data.frame(
#'   when = when,
#'   wait = 6 + 2 * sin(hour / 24 * 2 * pi) + rnorm(168, 0, 0.5)[block] -
#'     (schedule$arm[block] == "new") + rnorm(20000, 0, 2)
#' )
#' pairs <- best_blocks(trips, wait, when, schedule)
#' pairs
#' best_fit(pairs, difference, reference = 0, better = "lower", seed = 1)
best_switchback <- function(start, days, hours = 1, regions = NULL,
                            arms = c("off", "on"), washout = 0, seed = NULL) {
  start <- as_moment(start)
  check_count(days, "days")
  if (days %% 2 != 0) {
    best2_abort(
      c(
        "{.arg days} must be even, so that every block has its mirror.",
        "i" = "14 days mirror each weekday with itself."
      ),
      class = "best2_error_bad_argument"
    )
  }
  check_number(hours, "hours", min = 0)
  if (abs(24 / hours - round(24 / hours)) > 1e-9) {
    best2_abort(
      "{.arg hours} must divide the day: 24, 12, 8, 6, 4, 3, 2, 1, 0.5...",
      class = "best2_error_bad_argument"
    )
  }
  ok <- is.numeric(washout) && length(washout) == 1 && !is.na(washout) &&
    washout >= 0 && washout < hours
  if (!ok) {
    best2_abort(
      "{.arg washout} must be a number of hours of at least 0 and shorter than
       a block ({hours}).",
      class = "best2_error_bad_argument"
    )
  }
  two <- is.character(arms) && length(arms) == 2 && !anyNA(arms) &&
    arms[1] != arms[2]
  if (!two) {
    best2_abort(
      "{.arg arms} must hold two different names, the reference first.",
      class = "best2_error_bad_argument"
    )
  }
  distinct <- length(regions) > 0 && !anyNA(regions) && !anyDuplicated(regions)
  named <- is.null(regions) || distinct
  if (!named) {
    best2_abort(
      "{.arg regions} must hold different names.",
      class = "best2_error_bad_argument"
    )
  }
  seed <- check_seed(seed)
  per_day <- round(24 / hours)
  half <- days / 2 * per_day
  areas <- as.character(regions %||% "all")
  # Random and balanced in the first half, with as many blocks of each arm as
  # its size allows; the second half is its mirror.
  first <- with_package_seed(seed, lapply(areas, function(a) {
    sample(rep_len(sample(1:2), half))
  }))
  seconds <- hours * 3600
  starts <- start + (seq_len(2 * half) - 1) * seconds
  out <- dplyr::bind_rows(lapply(seq_along(areas), function(i) {
    tibble::tibble(
      region = areas[i],
      pair = (i - 1) * half + rep(seq_len(half), 2),
      starts = starts,
      reads_from = starts + washout * 3600,
      ends = starts + seconds,
      arm = factor(arms[c(first[[i]], 3 - first[[i]])], levels = arms)
    )
  }))
  if (is.null(regions)) out$region <- NULL
  attr(out, "hours") <- hours
  attr(out, "washout") <- washout
  attr(out, "days") <- days
  attr(out, "seed") <- seed
  out <- result_table(out, "best2_switchback")
  out
}

as_moment <- function(x, call = rlang::caller_env()) {
  out <- tryCatch(
    if (inherits(x, "POSIXct")) x else as.POSIXct(x, tz = "UTC"),
    error = function(e) NA
  )
  if (length(out) != 1 || is.na(out)) {
    best2_abort(
      "{.arg start} must be one date or date-time, such as
       {.code \"2026-03-02\"}.",
      class = "best2_error_bad_argument", call = call
    )
  }
  out
}

#' @rdname best_switchback
#' @param data A data frame with one row per event, such as a trip or a visit.
#' @param outcome Numeric column with the outcome of each event.
#' @param time Date-time column of each event.
#' @param schedule The result of `best_switchback()`.
#' @param region Column with the region of each event, when the schedule has
#'   regions.
#' @param summary `"mean"` (default) compares the mean outcome per event of the
#'   blocks; `"sum"` their totals, for questions such as revenue per hour.
#' @returns `best_blocks()` returns a tibble with one row per pair of mirrored
#'   blocks: `pair`, `region`, the outcome of each arm, their `difference` and
#'   the events behind it. Give it to [best_fit()] as one group with
#'   `reference = 0`. Pairs with an empty block are dropped with a message when
#'   `summary = "mean"`.
#' @export
best_blocks <- function(data, outcome, time, schedule, region = NULL,
                        summary = c("mean", "sum")) {
  check_data_frame(data)
  check_class(schedule, "best2_switchback", "best_switchback")
  summary <- rlang::arg_match(summary)
  outcome <- one_column(data, rlang::enquo(outcome), "outcome")
  time <- one_column(data, rlang::enquo(time), "time")
  region <- one_column(data, rlang::enquo(region), "region", optional = TRUE)
  y <- data[[outcome]]
  check_outcome(y, outcome)
  when <- data[[time]]
  if (!inherits(when, "POSIXct") || anyNA(when)) {
    best2_abort(
      c(
        "{.var {time}} must hold date-times without missing values.",
        "i" = "Turn text into them with {.code as.POSIXct(x, tz = \"UTC\")}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  zoned <- "region" %in% names(schedule)
  if (zoned == is.null(region)) {
    best2_abort(
      if (zoned) {
        "The schedule has regions, so {.arg region} must name their column."
      } else {
        "The schedule has no regions, so {.arg region} has nothing to match."
      },
      class = "best2_error_bad_argument"
    )
  }
  areas <- if (zoned) unique(schedule$region) else "all"
  area <- if (zoned) match(as.character(data[[region]]), areas) else 1L
  seconds <- attr(schedule, "hours") * 3600
  per_area <- nrow(schedule) / length(areas)
  passed <- as.numeric(difftime(when, schedule$starts[1], units = "secs"))
  slot <- floor(passed / seconds) + 1
  inside <- !is.na(area) & slot >= 1 & slot <= per_area
  read <- inside & passed - (slot - 1) * seconds >=
    attr(schedule, "washout") * 3600
  if (!any(read)) {
    best2_abort(
      "No event falls in the blocks of the schedule.",
      class = "best2_error_too_few_rows"
    )
  }
  block <- ((area - 1) * per_area + slot)[read]
  events <- tabulate(block, nrow(schedule))
  total <- numeric(nrow(schedule))
  found <- sort(unique(block))
  total[found] <- rowsum(as.numeric(y[read]), block)[, 1]
  value <- if (summary == "mean") total / events else total
  arms <- levels(schedule$arm)
  of_arm <- function(arm) {
    rows <- which(schedule$arm == arm)
    rows[order(schedule$pair[rows])]
  }
  a <- of_arm(arms[1])
  b <- of_arm(arms[2])
  out <- tibble::tibble(
    pair = schedule$pair[a],
    region = if (zoned) schedule$region[a] else NULL,
    reference = value[a], treatment = value[b],
    difference = value[b] - value[a], events = events[a] + events[b]
  )
  names(out)[match(c("reference", "treatment"), names(out))] <- arms
  empty <- is.na(out$difference)
  if (any(empty)) {
    best2_inform(
      "{sum(empty)} pair{?s} ha{?s/ve} a block without events and {?is/are}
       left out.",
      class = "best2_message_empty_blocks"
    )
    out <- out[!empty, ]
  }
  left <- c(outside = sum(!inside), washout = sum(inside & !read))
  attr(out, "not_read") <- left
  out
}

#' @export
print.best2_switchback <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  arms <- levels(x$arm)
  zoned <- "region" %in% names(x)
  cat(ui_strong(paste0(
    "Switchback between ", arms[1], " and ", arms[2], ": ",
    count_text(nrow(x)), " blocks of ", attr(x, "hours"),
    if (attr(x, "hours") == 1) " hour" else " hours",
    if (zoned) paste0(" in ", length(unique(x$region)), " regions")
  )), "\n", sep = "")
  cat("  ", max(x$pair), " pairs, each block with its mirror ",
    attr(x, "days") / 2, " days later\n",
    sep = ""
  )
  if (attr(x, "washout") > 0) {
    cat("  the first ", format(attr(x, "washout") * 60), " minutes of each ",
      "block are not read\n",
      sep = ""
    )
  }
  cat(ui_muted(paste0(
    "  Seed ", attr(x, "seed"), ". The pair is the unit: plan with ",
    max(x$pair), " rows, not with the number of events."
  )), "\n\n", sep = "")
  print(unclass_tibble(x), ...)
  invisible(x)
}

#' Plot the schedule of a switchback experiment
#'
#' One row per day and one tile per block, colored by its arm. The second half
#' is the negative of the first.
#'
#' @param object A result of [best_switchback()].
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @family charts
#' @export
autoplot.best2_switchback <- function(object,
                                      style = getOption(
                                        "best2.style", "modern"
                                      ),
                                      ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  data <- unclass_tibble(object)
  first <- data$starts[1]
  passed <- as.numeric(difftime(data$starts, first, units = "days"))
  data$day <- floor(passed + 1e-9)
  data$hour <- (passed - data$day) * 24 + attr(object, "hours") / 2
  dates <- unique(data$day)
  arms <- levels(data$arm)
  plot <- ggplot2::ggplot(
    data, ggplot2::aes(.data$hour, -.data$day, fill = .data$arm)
  ) +
    ggplot2::geom_tile(
      width = attr(object, "hours"), height = 0.9, color = style$paper,
      linewidth = 0.4
    ) +
    ggplot2::scale_fill_manual(
      values = stats::setNames(c(style$reference, style$treatment), arms),
      name = NULL
    ) +
    ggplot2::scale_x_continuous(
      breaks = seq(0, 24, 4), expand = ggplot2::expansion(0)
    ) +
    ggplot2::scale_y_continuous(
      breaks = -dates, labels = format(first + dates * 86400, "%a %d %b"),
      expand = ggplot2::expansion(0.01)
    ) +
    ggplot2::labs(
      title = paste0(
        max(data$pair), " pairs of blocks, ", arms[1], " against ", arms[2]
      ),
      subtitle = wrap_text(paste0(
        "Each tile is a block of ", attr(object, "hours"),
        if (attr(object, "hours") == 1) " hour" else " hours",
        ". The second half of the days repeats the first with the arms ",
        "swapped, so each block has a mirror at the same hour."
      )),
      x = "Hours since the start of the day", y = NULL,
      alt = paste0(
        "Schedule of ", nrow(data), " blocks over ", length(dates), " days."
      )
    ) +
    theme_best(style) +
    ggplot2::theme(
      panel.grid = ggplot2::element_blank(), legend.position = "top",
      legend.justification = "left"
    )
  if ("region" %in% names(data)) {
    plot <- plot + ggplot2::facet_wrap(ggplot2::vars(.data$region))
  }
  plot
}
