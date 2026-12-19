users_data <- function(k, lift = 1, seed = 1) {
  withr::with_seed(seed, {
    sessions <- stats::rpois(2 * k, 5) + 1
    arm <- rep(c("a", "b"), each = k)
    revenue <- stats::rgamma(2 * k, shape = sessions, rate = 1) *
      ifelse(arm == "b", lift, 1)
    data.frame(arm = arm, sessions = sessions, revenue = revenue)
  })
}

test_that("the delta-method variance matches a bootstrap over units", {
  data <- users_data(2000)
  a <- data[data$arm == "a", ]
  parts <- ratio_parts(a$revenue, a$sessions)
  boot <- withr::with_seed(2, replicate(2000, {
    i <- sample.int(nrow(a), replace = TRUE)
    sum(a$revenue[i]) / sum(a$sessions[i])
  }))
  expect_equal(sqrt(parts$variance), stats::sd(boot), tolerance = 0.1)
  expect_equal(parts$ratio, sum(a$revenue) / sum(a$sessions))
})

test_that("intervals cover the true difference at their level", {
  # Assumptions: independent units, many of them. The true ratio is 1 in
  # both arms, so the difference is 0. 1000 tests give a Monte Carlo SE of
  # 0.7 points.
  covered <- vapply(1:1000, function(seed) {
    r <- best_ratio(users_data(500, seed = seed), revenue, sessions, arm)
    r$lower <= 0 && r$upper >= 0
  }, logical(1))
  expect_gt(mean(covered), 0.95 - 3 * sqrt(0.05 * 0.95 / 1000))
  expect_lt(mean(covered), 0.95 + 3 * sqrt(0.05 * 0.95 / 1000))
})

test_that("a real lift is found and reported as a share", {
  r <- best_ratio(users_data(4000, lift = 1.1), revenue, sessions, arm,
    rope = 0.02
  )
  expect_equal(r$lift, 0.1, tolerance = 0.3)
  expect_true(r$lift_lower < r$lift && r$lift < r$lift_upper)
  expect_equal(r$decision, "better")
  expect_equal(r$p_lower + r$p_inside + r$p_higher, 1)
  expect_output(print(r), "revenue per sessions")
  lower <- best_ratio(users_data(4000, lift = 1.1), revenue, sessions, arm,
    rope = 0.02, better = "lower"
  )
  expect_equal(lower$decision, "worse")
})

test_that("best_ratio() rejects data it can't use", {
  data <- users_data(10)
  data$sessions[1] <- -1
  expect_error(best_ratio(data, revenue, sessions, arm),
    class = "best2_error_bad_argument"
  )
  data <- users_data(10)
  expect_error(best_ratio(data, revenue, sessions, arm, reference = "z"),
    class = "best2_error_bad_argument"
  )
  data$sessions[data$arm == "a"] <- 0
  expect_error(best_ratio(data, revenue, sessions, arm),
    class = "best2_error_too_few_rows"
  )
})

test_that("a denominator that moves is reported", {
  users <- withr::with_seed(5, data.frame(
    arm = rep(c("old", "new"), each = 1500),
    sessions = stats::rpois(3000, rep(c(5, 6), each = 1500)) + 1
  ))
  users$clicks <- withr::with_seed(6, stats::rpois(3000, 4))
  expect_message(
    out <- best_ratio(users, clicks, sessions, arm, reference = "old"),
    class = "best2_message_denominator_moved"
  )
  expect_lt(out$denominator_p, 0.01)
  # Clicks per user did not change; clicks per session fell.
  expect_lt(out$upper, 0)
  users$sessions <- withr::with_seed(7, stats::rpois(3000, 5) + 1)
  expect_no_message(
    out <- best_ratio(users, clicks, sessions, arm, reference = "old")
  )
  expect_gt(out$denominator_p, 0.01)
  users$sessions <- 1
  expect_no_message(
    out <- best_ratio(users, clicks, sessions, arm, reference = "old")
  )
  expect_equal(out$denominator_p, 1)
})

test_that("best_ratio() refuses missing arms", {
  users <- data.frame(arm = c("a", "a", "b", "b", NA), y = 1:5, n = 1)
  expect_error(best_ratio(users, y, n, arm), "missing arm",
    class = "best2_error_missing_values"
  )
})

test_that("a small arm with a long tail gives a warning", {
  data <- withr::with_seed(1, data.frame(
    arm = rep(c("a", "b"), c(5000, 300)),
    revenue = stats::rlnorm(5300, 0, 1.5) * stats::rbinom(5300, 1, 0.1),
    sessions = 1 + stats::rpois(5300, 2)
  ))
  expect_warning(
    best_ratio(data, revenue, sessions, arm),
    class = "best2_warning_mean_skewness"
  )
  equal <- data[c(1:300, 5001:5300), ]
  expect_no_warning(best_ratio(equal, revenue, sessions, arm))
})
