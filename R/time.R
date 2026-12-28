# Rows with an order in time. Months before and after a change, days of sales:
# the model takes the rows as independent and the arms as alike in everything
# but the treatment. Time can break both.
#
# A test of autocorrelation, such as that of Ljung and Box, answers another
# question. Months that share a season are far from independent, and halves with
# whole years hold the same season, which then widens the interval and makes no
# false alarms. What counts is how far the order in time moves the variance of
# the difference, so that is what we estimate (validation/time-order.R).

# The moments of a column of times: the place of each row in the order, a
# number for each row that keeps the distances, and the length of a season in
# moments. Date-times are taken by day, or by hour when they cover two weeks or
# less, because a moment with one row says nothing about its neighbours.
time_parts <- function(when, name, call = rlang::caller_env()) {
  dated <- inherits(when, c("Date", "POSIXt"))
  if (!dated && !is.numeric(when)) {
    best2_abort(
      c(
        "{.var {name}} must hold dates, date-times or numbers.",
        "x" = "It is {.obj_type_friendly {when}}.",
        "i" = "Turn text into dates with {.fn as.Date}?"
      ),
      class = "best2_error_bad_argument", call = call
    )
  }
  if (anyNA(when)) {
    best2_abort(
      "{.var {name}} has {sum(is.na(when))} missing value{?s}.",
      class = "best2_error_missing_values", call = call
    )
  }
  if (inherits(when, "POSIXt")) {
    when <- as.POSIXct(when)
    hours <- as.numeric(difftime(max(when), min(when), units = "days")) <= 14
    when <- if (hours) {
      as.POSIXct(trunc(when, "hours"))
    } else {
      as.Date(format(when, "%Y-%m-%d"))
    }
  }
  moments <- sort(unique(when))
  days <- if (inherits(when, "POSIXct")) {
    as.numeric(when) / 86400
  } else {
    as.numeric(when)
  }
  cycle <- if (dated) season_cycle(sort(unique(days)))
  list(
    index = match(when, moments), moments = moments, position = days,
    count = length(moments), cycle = cycle,
    season = season_length(sort(unique(days)), cycle)
  )
}

# Days that a season lasts: a day for hours, a week for days, and a year for
# weeks, months or quarters.
season_cycle <- function(days) {
  if (length(days) < 3) {
    return(NULL)
  }
  gap <- stats::median(diff(days))
  if (gap < 0.5) 1 else if (gap < 6) 7 else if (gap < 100) 365.25
}

# Moments in a season. Days without rows, such as weekends, shorten it.
season_length <- function(days, cycle) {
  if (is.null(cycle)) {
    return(NULL)
  }
  per_day <- (length(days) - 1) / diff(range(days))
  max(2, round(cycle * per_day))
}

# How many moments apart two rows can be and still count: 1.3 sqrt(T), the rule
# of Lazarus et al. (2018, eq. 3), taken to the nearest whole number of seasons.
# Over whole seasons the weights below add a seasonal wave up to nothing.
time_bandwidth <- function(count, season = NULL) {
  wide <- ceiling(1.3 * sqrt(count))
  most <- max(1, floor(count / 3))
  if (!is.null(season) && season <= most) {
    seasons <- max(1, round(wide / season))
    wide <- season * min(seasons, floor(most / season))
  }
  min(wide, most)
}

# Sums of products of rows `lag` moments apart, for the lags below `bandwidth`,
# with the weights of Newey and West (1987), and lag 0 counted once.
long_run_sum <- function(x, bandwidth, squared = FALSE) {
  count <- length(x)
  lags <- seq_len(bandwidth - 1)
  weights <- 1 - lags / bandwidth
  products <- vapply(lags, function(l) {
    sum(x[seq_len(count - l)] * x[l + seq_len(count - l)])
  }, numeric(1))
  if (squared) {
    return(sum(x^2) / 2 + sum(weights^2 * products))
  }
  sum(x^2) + 2 * sum(weights * products)
}

#' Variance of the difference in means with the rows in their order over that
#' of independent rows
#'
#' With `u_i` the deviation of row i from the mean of its arm and `s_i` its sign
#' over the size of the arm, `S_t` is the sum of `s_i u_i` at moment t, and the
#' variance of the difference is the long-run sum of `S_t` (Newey & West, 1987).
#' Arms that run together cancel what moves both. The means are estimated, which
#' takes `v / (n - 1)` from every pair of rows of an arm; it is given back.
#' @param index Moment of each row, from 1 on.
#' @returns A list with `effect`, that ratio, and `z`, its distance to 1 in
#'   units of the noise that independent rows would give it.
#' @noRd
time_effect <- function(y, arm, index, bandwidth) {
  count <- max(index)
  arms <- unique(arm)
  signed <- numeric(count)
  variance <- numeric(count)
  returned <- 0
  independent <- 0
  own_square <- 0
  for (a in arms) {
    own <- arm == a
    n <- sum(own)
    if (n < 2) {
      return(list(effect = NA_real_, z = NA_real_))
    }
    u <- y[own] - mean(y[own])
    each <- sum(u^2) / (n - 1) / n^2
    rows <- tabulate(index[own], count)
    sums <- numeric(count)
    seen <- sort(unique(index[own]))
    sums[seen] <- rowsum(u, index[own])[, 1]
    signed <- signed + (if (a == arms[1]) -1 else 1) * sums / n
    variance <- variance + each * rows
    # Every pair of rows of the arm but each row with itself.
    pairs <- long_run_sum(rows, bandwidth) - n
    returned <- returned + each / (n - 1) * pairs + each
    independent <- independent + each * n
    own_square <- own_square + each^2 * n
  }
  if (independent <= 0) {
    return(list(effect = NA_real_, z = NA_real_))
  }
  total <- long_run_sum(signed, bandwidth) + returned
  noise <- sqrt(max(
    0, 4 * long_run_sum(variance, bandwidth, squared = TRUE) - 2 * own_square
  ))
  effect <- total / independent
  list(
    effect = effect,
    z = if (noise > 0) (effect - 1) * independent / noise else 0
  )
}

# What the trend inside the arms adds to their difference: the slope of the
# outcome on time, with a center for each arm, times the distance between the
# middles of the arms. Its error counts the order in time. A wave has a slope of
# its own over a few whole periods, so with two seasons or more the first two
# harmonics of the season leave first.
time_trend <- function(y, arm, index, position, bandwidth, cycle = NULL) {
  arms <- unique(arm)
  n <- length(y)
  known <- outer(arm, arms, "==") + 0
  if (!is.null(cycle) && diff(range(position)) > 1.9 * cycle) {
    angle <- 2 * pi * position / cycle
    known <- cbind(
      known, sin(angle), cos(angle), sin(2 * angle), cos(2 * angle)
    )
  }
  known <- qr(known)
  inside <- qr.resid(known, position)
  squares <- sum(inside^2)
  freedom <- n - known$rank - 1
  if (squares <= 1e-10 * sum(position^2) || freedom < 3) {
    return(NULL)
  }
  slope <- sum(inside * y) / squares
  rest <- qr.resid(known, y) - slope * inside
  scores <- numeric(max(index))
  seen <- sort(unique(index))
  scores[seen] <- rowsum(inside * rest, index)[, 1]
  meat <- max(
    long_run_sum(scores, bandwidth), sum((inside * rest)^2)
  ) * n / freedom
  apart <- mean(position[arm == arms[2]]) - mean(position[arm == arms[1]])
  error <- abs(apart) * sqrt(meat) / squares
  # Few moments leave a noisy variance: t with 1.5 T / S degrees of freedom,
  # those of these weights (Lazarus et al., 2018, eq. 13).
  worth <- 1.5 * max(index) / bandwidth
  list(
    added = slope * apart, slope = slope,
    clear = abs(slope * apart) > stats::qt(0.995, worth) * error,
    limits = slope * apart + c(-1, 1) * stats::qt(0.975, worth) * error
  )
}

# How the two arms share the time: `apart` when one ends before the other
# starts, and the share of pairs of rows in which the treatment is the later.
time_overlap <- function(index, treated) {
  own <- index[treated]
  other <- index[!treated]
  n <- c(length(own), length(other))
  ranks <- rank(c(own, other))
  later <- (sum(ranks[seq_len(n[1])]) - n[1] * (n[1] + 1) / 2) / prod(n)
  noise <- sqrt((sum(n) + 1) / (12 * prod(n)))
  list(
    apart = min(own) > max(other) || max(own) < min(other),
    later = later, z = (later - 0.5) / noise
  )
}

# The outcome, the arm and the moment of each row of a comparison. With
# exposure the outcome is what the rate of everyone leaves, and with covariates
# it is adjusted.
outcome_and_arm <- function(fit, data) {
  y <- as.numeric(data[[fit$names$outcome]])
  if (!is.null(fit$names$exposure)) {
    e <- data[[fit$names$exposure]]
    y <- y - e * sum(y) / sum(e)
  }
  if (length(fit$names$covariates) > 0) {
    y <- adjusted_values(fit, data)$value
  }
  arm <- if (is.null(fit$names$group)) {
    rep(fit$arms$name, nrow(data))
  } else {
    as.character(data[[fit$names$group]])
  }
  list(y = y, arm = arm)
}

# Rows of best_assumptions() ---------------------------------------------------

#' @param data The rows of the fit; one difference per pair in a paired fit.
#' @param given The data as the user gave them, with the two rows of a pair.
#' @noRd
time_assumptions <- function(fit, data, given, time) {
  parts <- time_parts(given[[time]], time, call = rlang::caller_env(2))
  own <- if (is_paired(fit)) {
    time_parts(data[[time]], time, call = rlang::caller_env(2))
  } else {
    parts
  }
  rows <- outcome_and_arm(fit, data)
  independent <- assumption_time_order(fit, rows, own, time)
  arms <- arms_in_time(fit, given)
  if (is.null(arms)) {
    return(independent)
  }
  y <- if (is_paired(fit)) as.numeric(given[[fit$names$outcome]]) else rows$y
  dplyr::bind_rows(
    assumption_same_time(arms, parts, time),
    assumption_no_trend(fit, y, arms, parts, time),
    independent
  )
}

# The two arms of each comparison, by row of the data that the user gave, or
# `NULL` with one group.
arms_in_time <- function(fit, given) {
  group <- if (is_paired(fit)) fit$pair$group else fit$names$group
  if (is.null(group) || !group %in% names(given)) {
    return(NULL)
  }
  list(
    arm = as.character(given[[group]]),
    reference = fit$contrasts$reference[1],
    treatments = fit$contrasts$treatment
  )
}

# The overlap of the comparison that shares the least time.
worst_overlap <- function(arms, parts) {
  found <- lapply(arms$treatments, function(a) {
    keep <- arms$arm %in% c(arms$reference, a)
    seen <- time_overlap(parts$index[keep], arms$arm[keep] == a)
    seen$treatment <- a
    seen
  })
  score <- vapply(found, function(f) f$apart + abs(f$later - 0.5), numeric(1))
  found[[which.max(score)]]
}

assumption_same_time <- function(arms, parts, time) {
  worst <- worst_overlap(arms, parts)
  uneven <- abs(worst$later - 0.5) > 0.1 && abs(worst$z) > stats::qnorm(0.999)
  span <- function(name) {
    ends <- range(parts$index[arms$arm == name])
    paste(format(parts$moments[ends[1]]), "to", format(parts$moments[ends[2]]))
  }
  assumption_row(
    "The arms ran at the same time.",
    if (worst$apart || uneven) "warning" else "ok",
    if (worst$apart) {
      paste0(
        "By ", time, ", ", arms$reference, " runs from ",
        span(arms$reference), " and ", worst$treatment, " from ",
        span(worst$treatment), ". All that changed between the two periods is ",
        "part of the difference, and no model can tell it from the treatment."
      )
    } else if (uneven) {
      paste0(
        "A row of ", worst$treatment, " is later than one of ",
        arms$reference, " in ", format_percent(worst$later), " of the pairs. ",
        "What changed with ", time, " is part of the difference."
      )
    } else {
      paste0(
        "Each arm has early and late rows, so what changed with ", time,
        " touched both."
      )
    },
    "Bertrand et al. (2004)",
    fix = if (worst$apart) {
      paste(
        "Compare with a group that did not have the change, over the same",
        "time: fit the changes of each unit, treated against not treated.",
        "Without such a group, best_placebo() repeats the comparison at",
        "earlier dates, where nothing happened."
      )
    } else {
      paste(
        "Compare the arms within each period: best_check_stability() gives the",
        "difference by day or week."
      )
    },
    see = if (worst$apart) "?best_placebo" else "?best_check_stability"
  )
}

# Two arms at the same time share a trend, so it only counts when their middles
# are apart.
assumption_no_trend <- function(fit, y, arms, parts, time) {
  worst <- worst_overlap(arms, parts)
  if (abs(worst$later - 0.5) <= 0.1) {
    return(NULL)
  }
  keep <- arms$arm %in% c(arms$reference, worst$treatment)
  arm <- factor(arms$arm[keep], c(arms$reference, worst$treatment))
  order <- order(arm)
  bandwidth <- time_bandwidth(parts$count, parts$season)
  trend <- time_trend(
    y[keep][order], as.character(arm)[order], parts$index[keep][order],
    parts$position[keep][order], bandwidth, parts$cycle
  )
  if (is.null(trend)) {
    return(NULL)
  }
  k <- match(worst$treatment, arms$treatments)
  difference <- stats::median(contrast_draws(fit, k)$difference)
  bad <- trend$clear
  shown <- display_scale(fit)
  number <- function(v) {
    paste0(format_limit(signif(v * shown$multiplier, 3)), shown$unit)
  }
  limits <- trend$limits
  assumption_row(
    "The outcome has no trend of its own.",
    if (bad) "warning" else "confirm",
    if (bad) {
      paste0(
        "Inside the arms the outcome ",
        if (trend$slope > 0) "rises" else "falls", " with ", time,
        ". That pace alone, from the middle of one arm to the middle of the ",
        "other, gives a difference of ", number(trend$added), " (95% CI ",
        brackets(number(limits[1]), number(limits[2])),
        "). The fit says ", number(difference), "."
      )
    } else {
      paste0(
        "Inside the arms the outcome has no clear trend with ", time,
        ". One too small to see could give a difference between ",
        number(limits[1]), " and ", number(limits[2]), " (95% CI). The fit ",
        "says ", number(difference), "."
      )
    },
    "Newey & West (1987)",
    fix = paste(
      "Take the trend away before the comparison: a group without the change",
      "over the same time, or a model of the series. best_placebo() shows the",
      "differences that the trend makes at earlier dates."
    ),
    see = "?best_placebo"
  )
}

assumption_time_order <- function(fit, rows, parts, time) {
  others <- if (nrow(fit$arms) == 1) fit$arms$name else fit$arms$name[-1]
  bandwidth <- time_bandwidth(parts$count, parts$season)
  tests <- lapply(others, function(a) {
    keep <- rows$arm %in% c(fit$arms$name[1], a)
    time_effect(rows$y[keep], rows$arm[keep], parts$index[keep], bandwidth)
  })
  z <- vapply(tests, `[[`, numeric(1), "z")
  if (all(is.na(z))) {
    return(NULL)
  }
  worst <- tests[[which.max(z)]]
  wider <- sqrt(max(0, worst$effect))
  bad <- worst$z > stats::qnorm(0.99) && wider > 1.05
  few <- parts$count < defaults$time_moments
  what <- if (nrow(fit$arms) == 1) "center" else "difference"
  assumption_row(
    "Rows close in time are no more alike than the rest.",
    if (bad) "warning" else if (few) "confirm" else "ok",
    paste0(
      count_text(parts$count), " values of ", time, ". With the rows in ",
      "their order, the variance of the ", what, " is ",
      number_text(worst$effect, 2), " times that of independent rows.",
      if (bad) {
        paste0(
          " The interval should be about ", number_text(wider, 2),
          " times as wide, or more: a short series shows only part of its ",
          "dependence."
        )
      } else if (few) {
        paste0(
          " Chance explains that, but fewer than ", defaults$time_moments,
          " often miss a dependence that matters."
        )
      } else {
        " Chance explains that."
      }
    ),
    "Lazarus et al. (2018)",
    fix = paste0(
      "Fit one row per longer period, or use a model of the series. ",
      if (nrow(fit$arms) > 1) {
        paste(
          "best_placebo() shows how large the differences are at dates where",
          "nothing happened."
        )
      }
    ),
    see = "?best_placebo"
  )
}

# Arms at different dates, found without being asked ---------------------------

# The first column of dates in which one arm of the fit starts after another
# has ended, or `NULL`. Two passes over each column of dates.
arms_apart <- function(fit, given) {
  arms <- arms_in_time(fit, given)
  if (is.null(arms)) {
    return(NULL)
  }
  dates <- names(given)[vapply(
    given, inherits, logical(1), c("Date", "POSIXct")
  )]
  for (name in setdiff(dates, unlist(fit$names))) {
    when <- as.numeric(given[[name]])
    ends <- lapply(split(when, arms$arm), function(x) {
      x <- x[!is.na(x)]
      if (length(x) == 0) NULL else range(x)
    })
    reference <- ends[[arms$reference]]
    for (a in arms$treatments) {
      own <- ends[[a]]
      if (is.null(own) || is.null(reference)) {
        next
      }
      if (own[1] > reference[2] || own[2] < reference[1]) {
        later <- own[1] > reference[2]
        return(list(
          column = name, treatment = a, reference = arms$reference,
          first = if (later) arms$reference else a,
          second = if (later) a else arms$reference
        ))
      }
    }
  }
  NULL
}

inform_arms_apart <- function(fit, data) {
  apart <- arms_apart(fit, data)
  if (is.null(apart)) {
    return(invisible())
  }
  best2_inform(
    c(
      "By {.var {apart$column}}, every row of {apart$second} comes after those
       of {apart$first}. All that changed between the two periods is part of
       the difference.",
      "i" = "{.code best_assumptions(fit, data, time = {apart$column})} measures
             the trend and the dependence, and {.fn best_placebo} repeats the
             comparison at earlier dates."
    ),
    class = "best2_message_arms_apart"
  )
}

check_time <- function(fit, given) {
  apart <- arms_apart(fit, given)
  if (is.null(apart)) {
    return(NULL)
  }
  check_row(
    "time", "warning",
    paste0(
      "Time: by ", apart$column, ", every row of ", apart$second,
      " comes after those of ", apart$first, ", so all that changed between ",
      "the two periods is part of the difference. See best_assumptions(fit, ",
      "data, time = ", apart$column, ") and best_placebo()."
    ),
    arm = apart$treatment
  )
}

# References -------------------------------------------------------------------
#
# Bertrand, M., Duflo, E., & Mullainathan, S. (2004). How much should we trust
# differences-in-differences estimates? The Quarterly Journal of Economics,
# 119(1), 249-275. https://doi.org/10.1162/003355304772839588
#
# Lazarus, E., Lewis, D. J., Stock, J. H., & Watson, M. W. (2018). HAR
# inference: Recommendations for practice. Journal of Business & Economic
# Statistics, 36(4), 541-559. https://doi.org/10.1080/07350015.2018.1506926
#
# Newey, W. K., & West, K. D. (1987). A simple, positive semi-definite,
# heteroskedasticity and autocorrelation consistent covariance matrix.
# Econometrica, 55(3), 703-708. https://doi.org/10.2307/1913610
