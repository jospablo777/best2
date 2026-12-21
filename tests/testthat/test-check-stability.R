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

rare_sales <- function() {
  withr::with_seed(1, {
    n <- 2000
    d <- data.frame(
      arm = rep(c("a", "b"), n / 2), day = sample(10, n, TRUE),
      segment = sample(c("x", "y"), n, TRUE)
    )
    d$buy <- stats::rbinom(n, 1, 0.01)
    d$buy[d$day == 3 | d$segment == "y"] <- 0
    d
  })
}

test_that("days without any event don't break the check", {
  out <- best_check_stability(rare_sales(), buy, arm, day)
  expect_false(anyNA(attr(out, "checks")$value))
  expect_equal(nrow(out), 10)
  expect_true(all(out$std_error > 0))
  interaction <- best_check_interaction(rare_sales(), buy, arm, segment)
  expect_equal(interaction$status, "ok")
  expect_error(
    best_check_stability(transform(rare_sales(), buy = 0), buy, arm, day),
    "nothing to\\s+compare",
    class = "best2_error_constant_group"
  )
})

test_that("cells agree with Welch's test when they have their own variance", {
  withr::local_seed(2)
  d <- data.frame(
    y = stats::rnorm(300), t = rep(1:3, 100), b = stats::runif(300) < 0.4
  )
  cells <- cell_differences(d$y, d$b, d$t, "y")
  for (part in 1:3) {
    welch <- stats::t.test(
      d$y[d$t == part & d$b], d$y[d$t == part & !d$b]
    )
    expect_equal(cells$estimate[part], -diff(unname(welch$estimate)))
    expect_equal(cells$std_error[part], unname(welch$stderr))
  }
  # 0/1 outcomes pool the variance of each arm over the parts.
  d$z <- as.numeric(d$y > 1)
  cells <- cell_differences(d$z, d$b, d$t, "z")
  within <- function(arm) {
    v <- tapply(d$z[d$b == arm], d$t[d$b == arm], stats::var)
    n <- tapply(d$z[d$b == arm], d$t[d$b == arm], length)
    sum(v * (n - 1)) / sum(n - 1)
  }
  n <- table(d$t, d$b)
  expect_equal(
    cells$std_error,
    as.vector(sqrt(within(FALSE) / n[, 1] + within(TRUE) / n[, 2]))
  )
})

test_that("healthy rare conversions seldom ring the alarm", {
  skip_on_cran()
  rings <- vapply(1:400, function(seed) {
    d <- withr::with_seed(seed, data.frame(
      arm = rep(c("a", "b"), 1500), day = rep(1:10, each = 300),
      buy = stats::rbinom(3000, 1, 0.01)
    ))
    checks <- attr(best_check_stability(d, buy, arm, day), "checks")
    checks$status[checks$check == "heterogeneity"] == "warning"
  }, logical(1))
  # A level of 1%: more than 13 alarms in 400 happens once in 10,000 runs.
  expect_lte(sum(rings), stats::qbinom(1 - 1e-4, 400, 0.01))
})

test_that("stability takes factors and prints its verdict", {
  data <- stable_data(function(d) 0.3, 1)
  data$arm <- factor(data$arm)
  s <- best_check_stability(data, y, arm, day)
  expect_output(print(s), "periods")
})
