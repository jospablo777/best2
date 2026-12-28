short <- best_sampler(chains = 2, iter = 2000, warmup = 1000)

series <- function(y) {
  data.frame(
    month = seq(as.Date("2010-01-01"), by = "month", length.out = length(y)),
    y = y
  )
}

test_that("the plan keeps every placebo before the date", {
  parts <- time_parts(series(1:96)$month, "month")
  plan <- placebo_plan(parts, 73, NULL, 20, NULL, "month")
  expect_equal(plan$window, c(24, 24))
  expect_true(all(plan$cuts + plan$window[2] <= 73))
  expect_true(all(plan$cuts - plan$window[1] >= 1))
  expect_lte(length(plan$cuts), 20)
  expect_equal(plan$separate, 1)

  yearly <- placebo_plan(parts, 73, 12, 20, 12, "month")
  expect_equal(yearly$cuts, c(13, 25, 37, 49, 61))
  uneven <- placebo_plan(parts, 73, c(24, 6), 100, 1, "month")
  expect_equal(range(uneven$cuts), c(25, 67))
})

test_that("a plan that doesn't fit is refused", {
  parts <- time_parts(series(1:40)$month, "month")
  bad <- function(...) placebo_plan(parts, ..., time = "month")
  expect_error(
    bad(21, 30, 20, NULL),
    class = "best2_error_too_few_rows"
  )
  expect_error(bad(21, 15, 20, NULL), class = "best2_error_too_few_rows")
  expect_error(bad(21, 10, 20, 15), class = "best2_error_too_few_rows")
  expect_error(bad(21, 1.5, 20, NULL), class = "best2_error_bad_argument")
})

test_that("the date is read in the kind of the column", {
  parts <- time_parts(series(1:24)$month, "month")
  expect_equal(first_after(parts, "2011-01-01", "month"), 13)
  expect_equal(first_after(parts, as.Date("2010-12-15"), "month"), 13)
  expect_equal(first_after(time_parts(1:24, "n"), 13, "n"), 13)
  for (date in list("no date", 13, "2009-01-01", "2030-01-01", NA)) {
    expect_error(
      first_after(parts, date, "month"),
      class = "best2_error_bad_argument"
    )
  }
})

test_that("a series with a trend fails and one without passes", {
  skip_on_cran()
  withr::local_seed(1)
  noise <- rnorm(96)
  rising <- best_placebo(
    series(noise + 0.15 * (1:96)), y, month, "2016-01-01",
    window = 18, placebos = 6, seed = 1, sampler = short
  )
  expect_true(placebo_verdict(rising)$fails)
  expect_output(print(rising), "where nothing happened")

  flat <- best_placebo(
    series(noise + 3 * (1:96 > 72)), y, month, "2016-01-01",
    window = 18, placebos = 6, seed = 1, sampler = short
  )
  expect_false(placebo_verdict(flat)$fails)
  expect_equal(sum(!flat$placebo), 1)
  expect_true(flat$leaves_out_zero[!flat$placebo])
  expect_equal(placebo_verdict(flat)$as_large, 0)
  expect_output(print(flat), "0 of the")
})

test_that("the real comparison is the one of best_fit()", {
  skip_on_cran()
  withr::local_seed(2)
  data <- series(rnorm(60))
  out <- best_placebo(
    data, y, month, "2013-01-01",
    window = 12, placebos = 2, better = "lower", seed = 3, sampler = short
  )
  two <- data[25:48, ]
  two$side <- rep(c("before", "after"), each = 12)
  fit <- suppressMessages(suppressWarnings(best_fit(
    two, y, side,
    reference = "before", better = "lower", seed = 3, sampler = short
  )))
  expect_equal(
    out$median[!out$placebo], stats::median(fit$draws$difference)
  )
  expect_equal(attr(out, "seed"), 3)
})

test_that("arguments that a placebo can't repeat are refused", {
  data <- series(rnorm(60))
  expect_error(
    best_placebo(data, y, month, "2013-01-01", pair = month),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_placebo(data, y, month, "2013-01-01", 12, 20, NULL, "lower"),
    class = "best2_error_bad_argument"
  )
})

placebo_table <- function() {
  dates <- seq(as.Date("2010-01-01"), by = "quarter", length.out = 9)
  middle <- c(-3, 1, 2, -1, 0, 4, -2, 1, 11)
  out <- tibble::tibble(
    date = dates, placebo = seq_along(dates) < 9, n_before = 12L,
    n_after = 12L, median = middle, lower = middle - 4, upper = middle + 4,
    leaves_out_zero = abs(middle) > 4
  )
  attr(out, "outcome") <- "sales"
  attr(out, "time") <- "month"
  attr(out, "window") <- c(12, 12)
  attr(out, "separate") <- 3
  attr(out, "interval") <- "hdi"
  attr(out, "seed") <- 1
  result_table(out, "best2_placebo")
}

test_that("the print and the chart name what they show", {
  out <- placebo_table()
  expect_snapshot(print(out))
  chart <- autoplot(out)
  expect_match(chart$labels$title, "0 of 8 earlier dates")
  expect_match(chart$labels$subtitle, "95% HDI", fixed = TRUE)
  expect_match(chart$labels$alt, "2012-01-01")
  skip_on_cran()
  vdiffr::expect_doppelganger("placebo", chart)
  vdiffr::expect_doppelganger(
    "placebo-dark", autoplot(out, style = best_style(mode = "dark"))
  )
})

test_that("part of the table prints as a tibble", {
  part <- placebo_table()[, c("date", "median")]
  expect_no_error(utils::capture.output(print(part)))
})
