#' Repeat a before-and-after comparison at earlier dates
#'
#' Did the sales rise because of what happened on that date, or would any two
#' periods of this series differ as much? `best_placebo()` repeats the same
#' comparison, with the same model, at earlier dates where nothing happened. If
#' it finds differences there too, its interval doesn't describe this series,
#' and the difference at the date of interest can't be read as the effect of
#' what happened that day.
#'
#' [best_fit()] takes the rows as independent and the two groups as alike in
#' everything but the treatment. Months in order break both: the outcome may
#' have a trend, and each month resembles the one before. Bertrand et al. (2004)
#' invented laws at random dates, in wage data, and found "effects" significant
#' at the 5% level for up to 45% of them. They propose to read the estimate of
#' the real law against the estimates of the invented ones, which is what the
#' print and `autoplot()` show.
#'
#' All the rows of the placebo comparisons are from before `date`, so what
#' happened then is in none of them. Choose a stretch without another event of
#' its own.
#'
#' A placebo at one date shares most of its rows with the next one, so 20
#' placebos are far fewer than 20 separate tries. The print says how many
#' comparisons would fit without sharing rows. With one or two, a clean result
#' says little.
#'
#' A placebo doesn't repair the comparison. When it fails, compare with a series
#' that did not have the change, over the same time.
#'
#' @param data A data frame with one row per unit or moment. It must reach
#'   further back than the comparison.
#' @param outcome The numeric outcome column.
#' @param time The column with the date, date-time or number of each row.
#' @param date When the change happened: the rows from this moment on are
#'   `after`. A date can be given as text, such as `"2020-01-01"`.
#' @param window How many moments (different values of `time`) to compare on
#'   each side: one number, or two for before and after. The default takes as
#'   many as there are after `date`, up to a third of those before it, in whole
#'   years when the dates allow it. Whole years or weeks keep the season the
#'   same on both sides.
#' @param placebos Largest number of earlier dates, spread over the time that
#'   there is.
#' @param by Moments between one placebo and the next. The default follows from
#'   `placebos`. With monthly data `by = 12` puts them all in the same month of
#'   the year.
#' @param ... Arguments of [best_fit()] for every comparison, such as `family`,
#'   `priors`, `rope`, `better`, `covariates` or `sampler`.
#' @param seed Seed of the fits, recorded in the result.
#' @returns A tibble of class `best2_placebo` with one row per comparison, the
#'   real one last: `date`, `placebo` (`FALSE` for the real one), `n_before`,
#'   `n_after`, `median`, the limits `lower` and `upper` of the 95% interval,
#'   and `leaves_out_zero`. `autoplot()` draws the intervals by date.
#' @references
#' Bertrand, M., Duflo, E., & Mullainathan, S. (2004). How much should we trust
#' differences-in-differences estimates? *The Quarterly Journal of Economics,
#' 119*(1), 249-275. \doi{10.1162/003355304772839588}
#'
#' Harvey, A. C., & Durbin, J. (1986). The effects of seat belt legislation on
#' British road casualties: A case study in structural time series modelling.
#' *Journal of the Royal Statistical Society: Series A, 149*(3), 187-227.
#' \doi{10.2307/2981553}
#' @family checks
#' @export
#' @examples
#' \donttest{
#' # Front-seat passengers killed or seriously injured in Great Britain, by
#' # month. Seat belts became compulsory for them on 31 January 1983 (Harvey &
#' # Durbin, 1986).
#' roads <- data.frame(
#'   month = seq(as.Date("1969-01-01"), by = "month", length.out = 192),
#'   front = as.numeric(Seatbelts[, "front"])
#' )
#' tried <- best_placebo(roads, front, month, "1983-02-01",
#'   window = 12, by = 12, better = "lower", seed = 1
#' )
#' tried
#' autoplot(tried)
#' }
best_placebo <- function(data, outcome, time, date, window = NULL,
                         placebos = 20, by = NULL, ..., seed = NULL) {
  check_data_frame(data)
  outcome <- select_column(data, rlang::enquo(outcome), "outcome")
  time <- select_column(data, rlang::enquo(time), "time")
  check_count(placebos, "placebos")
  settings <- placebo_settings(rlang::enquos(...))
  parts <- time_parts(data[[time]], time)
  first <- first_after(parts, date, time)
  plan <- placebo_plan(parts, first, window, placebos, by, time)
  seed <- check_seed(seed)
  interval <- interval_type()
  arm <- unused_name("period", names(data))
  one <- function(at, sampler) {
    before <- parts$index >= at - plan$window[1] & parts$index < at
    after <- parts$index >= at & parts$index < at + plan$window[2]
    rows <- data[before | after, , drop = FALSE]
    rows[[arm]] <- ifelse(after[before | after], "after", "before")
    fit <- suppressMessages(suppressWarnings(rlang::inject(best_fit(
      rows, !!rlang::sym(outcome), !!rlang::sym(arm),
      reference = "before", sampler = sampler, seed = seed, !!!settings
    ))))
    limits <- posterior_interval(fit$draws$difference, 0.95, interval)
    tibble::tibble(
      date = parts$moments[at], placebo = at != first,
      n_before = fit$arms$n[1], n_after = fit$arms$n[2],
      median = stats::median(fit$draws$difference),
      lower = limits[1], upper = limits[2],
      leaves_out_zero = limits[1] > 0 || limits[2] < 0,
      converged = fit$diagnostics$converged
    )
  }
  # The real comparison goes first and alone: an argument that best_fit()
  # refuses then stops here, with its own message.
  sampler <- settings$sampler %||% best_sampler()
  settings$sampler <- NULL
  real <- one(first, sampler)
  earlier <- map_fits(plan$cuts, one, sampler, label = "Fitting the placebos")
  out <- dplyr::bind_rows(earlier, real)
  if (!all(out$converged)) {
    best2_warn(
      c(
        "{sum(!out$converged)} of the {nrow(out)} fits did not converge.",
        "i" = "Give {.code sampler = best_sampler(\"precise\")}."
      ),
      class = "best2_warning_not_converged"
    )
  }
  out$converged <- NULL
  attr(out, "outcome") <- outcome
  attr(out, "time") <- time
  attr(out, "window") <- plan$window
  attr(out, "separate") <- plan$separate
  attr(out, "interval") <- interval
  attr(out, "seed") <- seed
  result_table(out, "best2_placebo")
}

# Arguments for best_fit() that a placebo can repeat.
placebo_settings <- function(quos, call = rlang::caller_env()) {
  names <- rlang::names2(quos)
  own <- c("group", "reference", "pair", "allocation", "prior_only", "scaling")
  known <- setdiff(
    names(formals(best_fit)), c("data", "outcome", "...", "seed", own)
  )
  wrong <- !names %in% known
  if (any(wrong)) {
    bad <- ifelse(nzchar(names[wrong]), names[wrong], "without a name")
    best2_abort(
      c(
        "{.fn best_placebo} can't pass on {.arg {bad}}.",
        "i" = "It takes these arguments of {.fn best_fit}: {.arg {known}}."
      ),
      class = "best2_error_bad_argument", call = call
    )
  }
  # Those that name columns are read inside the data, and the rest here.
  columns <- c("covariates", "trials", "exposure", "event", "weights")
  settings <- as.list(quos)
  values <- setdiff(names, columns)
  settings[values] <- lapply(settings[values], rlang::eval_tidy)
  settings
}

unused_name <- function(name, taken) {
  while (name %in% taken) {
    name <- paste0(name, "_")
  }
  name
}

# Place of the first moment from `date` on.
first_after <- function(parts, date, time, call = rlang::caller_env()) {
  moments <- parts$moments
  if (is.character(date) && length(date) == 1 && !is.numeric(moments)) {
    date <- tryCatch(as.Date(date), error = function(e) NA)
  }
  same <- if (is.numeric(moments)) {
    is.numeric(date)
  } else {
    inherits(date, c("Date", "POSIXt"))
  }
  if (length(date) != 1 || is.na(date) || !same) {
    best2_abort(
      c(
        "{.arg date} must be one value of the same kind as {.var {time}}.",
        "i" = "Such as {.val {format(moments[length(moments)])}}."
      ),
      class = "best2_error_bad_argument", call = call
    )
  }
  if (inherits(moments, "Date")) {
    date <- as.Date(date)
  } else if (inherits(moments, "POSIXct")) {
    date <- as.POSIXct(date)
  }
  after <- which(moments >= date)
  if (length(after) == 0 || after[1] == 1) {
    best2_abort(
      c(
        "{.arg date} must have rows before and after it.",
        "x" = "{.var {time}} goes from {format(moments[1])} to
               {format(moments[length(moments)])}."
      ),
      class = "best2_error_bad_argument", call = call
    )
  }
  after[1]
}

# The windows and the places of the placebos. Every row of a placebo is from
# before the real date.
placebo_plan <- function(parts, first, window, placebos, by, time,
                         call = rlang::caller_env()) {
  after <- parts$count - first + 1
  before <- first - 1
  if (is.null(window)) {
    window <- min(after, floor(before / 3))
    season <- parts$season
    if (!is.null(season) && window >= season) {
      window <- season * floor(window / season)
    }
    window <- max(2, window)
  }
  ok <- is.numeric(window) && length(window) %in% 1:2 && !anyNA(window) &&
    all(window >= 2) && all(window == round(window))
  if (!ok) {
    best2_abort(
      "{.arg window} must be one or two whole numbers of at least 2.",
      class = "best2_error_bad_argument", call = call
    )
  }
  window <- rep_len(window, 2)
  if (window[2] > after || window[1] > before) {
    best2_abort(
      c(
        "{.arg window} asks for more moments than there are.",
        "x" = "{.var {time}} has {before} before {.arg date} and {after} from it
               on."
      ),
      class = "best2_error_too_few_rows", call = call
    )
  }
  last <- first - window[2]
  earliest <- window[1] + 1
  if (last < earliest) {
    best2_abort(
      c(
        "There is no room for a placebo before {.arg date}.",
        "x" = "It needs {sum(window)} moments of {.var {time}} from before
               {.arg date}, and there are {before}.",
        "i" = "Use a shorter {.arg window}, or data that reach further back."
      ),
      class = "best2_error_too_few_rows", call = call
    )
  }
  if (is.null(by)) {
    by <- max(1, ceiling((last - earliest + 1) / placebos))
  } else {
    check_count(by, "by", call = call)
  }
  # Counted back from the real date, so that `by = 12` keeps its month.
  cuts <- first - by * seq_len(first)
  cuts <- rev(utils::head(cuts[cuts >= earliest & cuts <= last], placebos))
  if (length(cuts) == 0) {
    best2_abort(
      c(
        "No placebo is left with {.code by = {by}}.",
        "i" = "The earlier dates go from {format(parts$moments[earliest])} to
               {format(parts$moments[last])}."
      ),
      class = "best2_error_too_few_rows", call = call
    )
  }
  list(
    window = window, cuts = cuts, separate = floor(before / sum(window))
  )
}

# Whether the placebos find more differences than chance would. Those next to
# each other share rows, so one odd stretch gives several, and a rule at 5% of
# them would warn of one series in four with nothing wrong. At a fifth it warns
# of a few in 100 (validation/time-order.R).
placebo_verdict <- function(x) {
  earlier <- x[x$placebo, ]
  real <- x[!x$placebo, ]
  found <- sum(earlier$leaves_out_zero)
  list(
    count = nrow(earlier), found = found,
    fails = found >= 2 && found > 0.2 * nrow(earlier),
    as_large = sum(abs(earlier$median) >= abs(real$median)), real = real,
    range = range(earlier$median)
  )
}

#' @export
print.best2_placebo <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  seen <- placebo_verdict(x)
  window <- attr(x, "window")
  interval <- interval_label(0.95, attr(x, "interval"))
  number <- function(v) format_limit(signif(v, 3))
  real <- seen$real
  cat(ui_strong(paste0(
    attr(x, "outcome"), ": the ", window[2], " values of ", attr(x, "time"),
    " from ", format(real$date), " on, minus the ", window[1], " before"
  )), "\n\n", sep = "")
  cat(
    "  At that date: ", ui_strong(number(real$median)), "  ", interval, " ",
    brackets(number(real$lower), number(real$upper)), "\n",
    sep = ""
  )
  cat(
    "  At ", seen$count, " earlier ", plural(seen$count, "date"), ": ",
    if (seen$count == 1) {
      number(seen$range[1])
    } else {
      paste("medians from", number(seen$range[1]), "to", number(seen$range[2]))
    }, "\n\n",
    sep = ""
  )
  cat_wrapped(if (seen$fails) {
    ui_warn(paste0(
      "! The comparison finds a difference in ", seen$found, " of ", seen$count,
      " dates where nothing happened: its ", interval, " leaves out zero. So ",
      "the interval at ", format(real$date), " doesn't show an effect by ",
      "itself. Compare that difference with the earlier ones."
    ))
  } else {
    ui_good(paste0(
      cli::symbol$tick, " The ", interval, " leaves out zero in ", seen$found,
      " of the ", seen$count, " earlier ", plural(seen$count, "date"), "."
    ))
  }, exdent = 2)
  cat_wrapped(paste0(
    seen$as_large, " of the ", seen$count, " earlier differences ",
    if (seen$as_large == 1) "is" else "are", " as far from zero as the real ",
    "one."
  ), indent = 2)
  separate <- attr(x, "separate")
  cat_wrapped(ui_muted(paste0(
    "Neighbouring dates share rows. Without sharing, ", separate, " ",
    plural(separate, "comparison"), " would fit in the time before ",
    format(real$date), ".",
    if (separate < 3) " So few say little about what is usual."
  )), indent = 2)
  cat("\n")
  print(tibble::as_tibble(unclass(x)), ...)
  invisible(x)
}

#' Plot a comparison repeated at earlier dates
#'
#' One interval per date. The placebos, where nothing happened, are in grey, and
#' the real comparison in the color of the treatment. The line is zero: no
#' difference between the two sides of the date.
#'
#' @param object A result of [best_placebo()].
#' @param style A preset name or an object from [best_style()].
#' @param ... Not used.
#' @returns A `ggplot` object.
#' @family charts
#' @export
autoplot.best2_placebo <- function(object,
                                   style = getOption("best2.style", "modern"),
                                   ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  seen <- placebo_verdict(object)
  outcome <- attr(object, "outcome")
  window <- attr(object, "window")
  data <- unclass_tibble(object)
  data$kind <- ifelse(data$placebo, "placebo", "real")
  shown <- c(placebo = style$muted, real = style$treatment)
  named <- data[!data$placebo, ]
  named$label <- format(named$date)
  title <- paste0(
    seen$found, " of ", seen$count, " earlier dates ",
    if (seen$found == 1) "shows" else "show", " a difference too"
  )
  ggplot2::ggplot(
    data, ggplot2::aes(.data$date, .data$median, color = .data$kind)
  ) +
    ggplot2::geom_hline(
      yintercept = 0, color = style$ink, linewidth = 0.4
    ) +
    ggplot2::geom_linerange(
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      linewidth = 0.9
    ) +
    ggplot2::geom_point(size = 2.4) +
    ggplot2::geom_text(
      data = named,
      ggplot2::aes(y = .data$upper, label = .data$label),
      vjust = -0.7, hjust = 0.8, size = 3.5, fontface = "bold"
    ) +
    ggplot2::scale_color_manual(values = shown) +
    ggplot2::scale_y_continuous(
      labels = axis_number, expand = ggplot2::expansion(c(0.05, 0.12))
    ) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Each date compares the ", window[2], " values of ",
        attr(object, "time"), " from it on with the ", window[1], " before. ",
        "Points: medians. Lines: ",
        interval_label(0.95, attr(object, "interval")), ". Grey: earlier ",
        "dates, where nothing happened. In color: the date of interest. ",
        ink_name(style), " line: no difference (0)."
      )),
      x = "Date that separates the two periods",
      y = paste("Difference in", outcome),
      alt = paste0(
        "Differences in ", outcome, " between the two sides of ", nrow(data),
        " dates. ", title, ". At ", named$label, " the median is ",
        format_limit(signif(named$median, 3)), "."
      )
    ) +
    theme_best(style)
}
