# Rows with an order in time: the parts of a column of times, the two estimates
# and the rows of best_assumptions().

months <- function(count, from = "2015-01-01") {
  seq(as.Date(from), by = "month", length.out = count)
}

halves <- function(y) {
  n <- length(y)
  data.frame(
    y = y, month = months(n), half = rep(c("before", "after"), each = n / 2)
  )
}

# A fit with the arms of `data` and known draws: these checks read the data.
time_fit <- function(difference = 1) {
  fit <- new_test_fit(difference = rnorm(400, difference), n_draws = 400)
  fit$arms$name <- c("before", "after")
  fit$contrasts$treatment <- "after"
  fit$contrasts$reference <- "before"
  fit$names <- list(outcome = "y", group = "half", covariates = character())
  fit
}

time_rows <- function(data, difference = 1) {
  rows <- time_assumptions(time_fit(difference), data, data, "month")
  subject <- sub("^(The arms|The outcome|Rows).*", "\\1", rows$assumption)
  stats::setNames(rows$status, subject)
}

test_that("a column of times gives its moments and its season", {
  monthly <- time_parts(months(48), "month")
  expect_equal(monthly$count, 48)
  expect_equal(monthly$season, 12)
  expect_equal(monthly$index, 1:48)

  days <- seq(as.Date("2024-01-01"), by = "day", length.out = 60)
  expect_equal(time_parts(days, "day")$season, 7)
  weekdays <- days[!format(days, "%u") %in% c("6", "7")]
  expect_equal(time_parts(weekdays, "day")$season, 5)

  weeks <- seq(as.Date("2024-01-01"), by = "week", length.out = 60)
  expect_equal(time_parts(weeks, "week")$season, 52)
  expect_null(time_parts(1:30, "n")$season)
})

test_that("date-times are taken by hour or by day", {
  start <- as.POSIXct("2024-03-01 00:10:00", tz = "UTC")
  few <- time_parts(start + 1800 * (0:95), "at")
  expect_equal(few$count, 48)
  expect_equal(few$season, 24)
  many <- time_parts(start + 3600 * (0:(24 * 30 - 1)), "at")
  expect_equal(many$count, 30)
  expect_equal(many$season, 7)
})

test_that("a column that holds no times is refused", {
  expect_error(
    time_parts("2024-01-01", "month"),
    class = "best2_error_bad_argument"
  )
  expect_error(
    time_parts(as.Date(c("2024-01-01", NA)), "month"),
    class = "best2_error_missing_values"
  )
})

test_that("the bandwidth follows the rule and holds whole seasons", {
  expect_equal(time_bandwidth(100), 13)
  expect_equal(time_bandwidth(72, 12), 12)
  expect_equal(time_bandwidth(400, 12), 24)
  expect_equal(time_bandwidth(24, 12), 7)
  expect_equal(time_bandwidth(3), 1)
})

test_that("independent rows leave the variance as it is, on average", {
  withr::local_seed(1)
  arm <- rep(c("a", "b"), each = 36)
  sizes <- replicate(2000, {
    time_effect(rnorm(72), arm, 1:72, time_bandwidth(72, 12))$effect
  })
  expect_lt(abs(mean(sizes) - 1), 4 * sd(sizes) / sqrt(2000))
})

test_that("the variance of dependent rows comes close to the true one", {
  withr::local_seed(2)
  phi <- 0.6
  arm <- rep(c("a", "b"), each = 500)
  sizes <- replicate(200, {
    y <- as.numeric(stats::arima.sim(list(ar = phi), 1000))
    time_effect(y, arm, 1:1000, time_bandwidth(1000))$effect
  })
  truth <- (1 + phi) / (1 - phi)
  expect_gt(mean(sizes), 0.85 * truth)
  expect_lt(mean(sizes), 1.05 * truth)
})

test_that("a season shared by both halves doesn't widen the variance", {
  withr::local_seed(3)
  season <- 5 * sin(2 * pi * (1:72) / 12)
  arm <- rep(c("a", "b"), each = 36)
  sizes <- replicate(200, {
    seen <- time_effect(season + rnorm(72), arm, 1:72, time_bandwidth(72, 12))
    c(seen$effect, seen$z)
  })
  # The wave adds up to nothing. What is left, 12 / 72, gives back the variance
  # that the two estimated means take.
  expect_lt(mean(sizes[1, ]), 1.2)
  expect_lt(max(sizes[2, ]), stats::qnorm(0.99))
})

test_that("arms that run together cancel what moves both", {
  withr::local_seed(4)
  shock <- as.numeric(stats::arima.sim(list(ar = 0.8), 100))
  y <- rep(shock, each = 2) + rnorm(200, sd = 0.2)
  effect <- time_effect(y, rep(c("a", "b"), 100), rep(1:100, each = 2), 13)
  expect_lt(effect$effect, 0.5)
})

test_that("the trend adds its slope times the distance between the arms", {
  y <- 3 + 0.5 * (1:40) + rep(c(-0.1, 0.1), 20)
  arm <- rep(c("before", "after"), each = 20)
  trend <- time_trend(y, arm, 1:40, 1:40, time_bandwidth(40))
  expect_equal(trend$added, 0.5 * 20, tolerance = 0.01)
  expect_true(trend$clear)
  expect_gt(trend$limits[1], 0)
  # A step at the change is not a trend: each arm has its own center.
  step <- time_trend(
    rep(c(0, 10), each = 20) + rep(c(-1, 1), 20), arm, 1:40, 1:40, 9
  )
  expect_false(step$clear)
})

test_that("a season is no trend", {
  data <- halves(10 * sin(2 * pi * (1:72) / 12) + rep(c(-1, 1), 36))
  parts <- time_parts(data$month, "month")
  trend <- time_trend(
    data$y, data$half, parts$index, parts$position, 12, parts$cycle
  )
  expect_false(trend$clear)
})

test_that("best_assumptions() warns of periods, trends and dependence", {
  withr::local_seed(5)
  status <- time_rows(halves(0.2 * (1:72) + rnorm(72)))
  expect_equal(status[["The arms"]], "warning")
  expect_equal(status[["The outcome"]], "warning")

  dependent <- as.numeric(stats::arima.sim(list(ar = 0.85), 200))
  expect_equal(time_rows(halves(dependent))[["Rows"]], "warning")

  # With few moments, nothing found is left for the user to confirm.
  short <- time_rows(halves(rnorm(24)))
  expect_equal(short[["The outcome"]], "confirm")
  expect_equal(short[["Rows"]], "confirm")
  expect_equal(time_rows(halves(rnorm(144)))[["Rows"]], "ok")
})

test_that("arms that share the time pass, and uneven ones don't", {
  withr::local_seed(6)
  turns <- halves(rnorm(144))
  turns$half <- rep(c("before", "after"), 72)
  status <- time_rows(turns)
  expect_equal(status[["The arms"]], "ok")
  expect_false("The outcome" %in% names(status))

  uneven <- halves(rnorm(144))
  uneven$half <- ifelse(stats::runif(144) < (1:144) / 144, "after", "before")
  expect_equal(time_rows(uneven)[["The arms"]], "warning")
})

test_that("a paired fit is checked by its pairs and its rows", {
  data <- data.frame(
    y = c(rnorm(24), rnorm(24, 1)), month = months(48),
    half = rep(c("before", "after"), each = 24), id = rep(1:24, 2)
  )
  data$start <- rep(data$month[1:24], 2)
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, half,
    reference = "before", pair = id, seed = 1,
    sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
  )))
  rows <- suppressMessages(best_assumptions(fit, data, time = start))
  expect_true(any(grepl("close in time", rows$assumption)))
})

test_that("a comparison of two periods says so without being asked", {
  data <- halves(rep(c(1, 2, 3), 8))
  fit <- time_fit()
  expect_equal(arms_apart(fit, data)$second, "after")
  expect_message(
    inform_arms_apart(fit, data),
    class = "best2_message_arms_apart"
  )
  expect_equal(check_time(fit, data)$status, "warning")

  data$half <- rep(c("before", "after"), 12)
  expect_null(arms_apart(fit, data))
  expect_no_message(inform_arms_apart(fit, data))
  data$month <- NULL
  expect_null(check_time(fit, data))
})

test_that("best_fit() gives the message of two periods", {
  skip_on_cran()
  spread <- stats::qnorm(stats::ppoints(24))
  data <- halves(spread[c(seq(1, 23, 2), seq(2, 24, 2))])
  expect_message(
    suppressWarnings(best_fit(
      data, y, half,
      reference = "before", seed = 1,
      sampler = best_sampler(chains = 1, iter = 400, warmup = 200)
    )),
    class = "best2_message_arms_apart"
  )
})
