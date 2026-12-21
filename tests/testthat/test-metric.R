heavy_revenue <- function() {
  withr::with_seed(1, data.frame(
    revenue = c(rep(0, 9000), stats::rlnorm(1000, 3, 1.5))
  ))
}

test_that("a heavy-tailed metric is fixed by the least aggressive cap", {
  m <- best_metric(heavy_revenue(), revenue, seed = 1)
  expect_s3_class(m, "best2_metric")
  expect_false(m$passes[m$candidate == "raw"])
  recommended <- m[m$recommended, ]
  expect_equal(recommended$candidate, "capped at 99.9th percentile")
  expect_equal(
    recommended$upper,
    unname(stats::quantile(heavy_revenue()$revenue, 0.999))
  )
  # Capping a heavy tail cuts the rows needed and moves the mean down.
  expect_lt(recommended$rows_relative, 0.5)
  expect_lt(recommended$mean_shift, 0)
  expect_true("log(1 + y)" %in% m$candidate)
  expect_output(print(m), "recommended")
  expect_output(print(m), "every row of both arms")
})

test_that("a well-behaved metric keeps its raw form", {
  m <- best_metric(checkout, minutes_before, seed = 1)
  expect_equal(m$candidate[m$recommended], "raw")
  expect_equal(m$rows_relative[1], 1)
})

test_that("caps reach both tails when values can be negative", {
  withr::local_seed(2)
  data <- data.frame(y = c(stats::rt(3000, 2), -500, 500))
  m <- best_metric(data, y, caps = 0.99, seed = 1)
  capped <- m[m$candidate == "capped at 99th percentile", ]
  expect_equal(capped$lower, unname(stats::quantile(data$y, 0.01)))
  expect_false("log(1 + y)" %in% m$candidate)
  expect_error(best_metric(data, y, log = TRUE),
    class = "best2_error_bad_argument"
  )
})

test_that("best_metric() rejects bad caps", {
  expect_error(
    best_metric(checkout, minutes_before, caps = 0.3),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_metric(checkout, minutes_before, caps = 1),
    class = "best2_error_bad_argument"
  )
})

test_that("with a planned size each version gets its detectable effect", {
  m <- best_metric(heavy_revenue(), revenue, seed = 1, n = 5000)
  raw <- m[m$candidate == "raw", ]
  y <- heavy_revenue()$revenue
  expected <- (stats::qnorm(0.975) + stats::qnorm(0.8)) * stats::sd(y) *
    sqrt(2 / 5000)
  expect_equal(raw$mde, expected)
  expect_equal(raw$mde_relative, expected / mean(y))
  capped <- m[m$recommended, ]
  expect_lt(capped$mde_relative, raw$mde_relative)
  expect_true(is.na(m$mde_relative[m$candidate == "log(1 + y)"]))
  expect_output(print(m), "detects")
})

test_that("nothing is recommended when no version passes", {
  data <- data.frame(y = c(1e6, rep(0:1, 50)))
  out <- suppressWarnings(best_metric(data, y,
    caps = 0.999, log = FALSE, n_sims = 50, seed = 1
  ))
  expect_false(any(out$passes))
  expect_identical(out$recommended, rep(FALSE, nrow(out)))
  expect_no_error(capture.output(print(out)))
})

test_that("best_metric() wants one outcome with two values or more", {
  d <- data.frame(a = stats::rnorm(20), b = stats::rnorm(20), c = 1)
  expect_error(best_metric(d, c(a, b)), class = "best2_error_bad_argument")
  expect_error(best_metric(d, c), class = "best2_error_too_few_rows")
})
