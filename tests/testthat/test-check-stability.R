stable_data <- function(effect, seed, days = 14, n = 200) {
  withr::with_seed(seed, {
    day <- rep(seq_len(days), each = n)
    arm <- rep(c("a", "b"), length.out = length(day))
    y <- 10 + (arm == "b") * effect(day) + stats::rnorm(length(day))
    data.frame(day = day, arm = arm, y = y)
  })
}

test_that("each period's estimate matches t.test()", {
  data <- stable_data(function(d) 0.3, seed = 1)
  s <- best_check_stability(data, y, arm, day)
  first <- data[data$day == 1, ]
  b <- first$y[first$arm == "b"]
  a <- first$y[first$arm == "a"]
  reference <- stats::t.test(b, a)
  expect_equal(
    s$estimate[1],
    unname(reference$estimate[1] - reference$estimate[2])
  )
  expect_equal(nrow(s), 14)
})

test_that("a constant effect passes the checks in most samples", {
  # Assumption: one effect every day. Q, the trend and the halves are
  # flagged by chance at 1%, 5% and 1%; together in at most about 7%.
  flagged <- vapply(1:200, function(seed) {
    s <- best_check_stability(stable_data(function(d) 0.3, seed), y, arm, day)
    any(attr(s, "checks")$status == "warning")
  }, logical(1))
  expect_lt(mean(flagged), 0.07 + 3 * sqrt(0.07 * 0.93 / 200))
})

test_that("a fading effect is flagged as a trend", {
  data <- stable_data(function(d) 1.5 * exp(-d / 4), seed = 3)
  s <- best_check_stability(data, y, arm, day)
  checks <- attr(s, "checks")
  expect_equal(checks$status[checks$check == "trend"], "warning")
  expect_equal(checks$status[checks$check == "heterogeneity"], "warning")
  expect_output(print(s), "fell steadily")
  expect_s3_class(autoplot(s), "ggplot")
})

test_that("dates are grouped by day or week and short tests are flagged", {
  data <- stable_data(function(d) 0.3, seed = 4, days = 5)
  data$when <- as.Date("2026-03-01") + data$day - 1
  s <- best_check_stability(data, y, arm, when)
  checks <- attr(s, "checks")
  expect_equal(checks$status[checks$check == "duration"], "warning")
  long <- stable_data(function(d) 0.3, seed = 5, days = 21)
  long$when <- as.Date("2026-03-01") + long$day - 1
  weekly <- best_check_stability(long, y, arm, when, period = "week")
  expect_equal(nrow(weekly), 3)
})

test_that("best_check_stability() needs two arms and two periods", {
  data <- stable_data(function(d) 0, seed = 6, days = 1)
  expect_error(best_check_stability(data, y, arm, day),
    class = "best2_error_too_few_rows"
  )
  data$arm[1] <- "c"
  expect_error(best_check_stability(data, y, arm, day),
    class = "best2_error_bad_argument"
  )
})
