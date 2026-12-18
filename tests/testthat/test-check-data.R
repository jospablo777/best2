test_that("the sample ratio test matches chisq.test()", {
  data <- data.frame(arm = rep(c("a", "b"), times = c(10000, 10400)))
  checks <- best_check_data(data, arm)
  reference <- stats::chisq.test(c(10000, 10400), p = c(0.5, 0.5))
  expect_equal(checks$value[1], reference$p.value, tolerance = 1e-12)
  expect_equal(unname(reference$statistic), 7.84, tolerance = 1e-3)
  counts <- attr(checks, "counts")
  expect_equal(counts$expected, c(10200, 10200))
  # p = 0.0051 is above the 0.001 alarm.
  expect_equal(checks$status[1], "ok")
})

test_that("planned shares are respected and a mismatch is flagged", {
  data <- data.frame(arm = rep(c("a", "b"), times = c(9000, 1000)))
  expect_equal(
    best_check_data(data, arm, allocation = c(0.9, 0.1))$status[1],
    "ok"
  )
  checks <- best_check_data(data, arm)
  expect_equal(checks$status[1], "warning")
  expect_match(checks$detail[1], "more rows than planned")
  expect_match(checks$detail[1], "p < 0.001")
  expect_output(print(checks), "find the cause")
})

test_that("under a correct assignment the test rejects at its level", {
  # Assumption: arms assigned independently with the planned shares, so the
  # p-values are close to uniform; rejections at 1% stay within 3 Monte
  # Carlo standard errors of 1%.
  withr::local_seed(10)
  p <- replicate(4000, {
    counts <- stats::rmultinom(1, 3000, c(0.5, 0.3, 0.2))[, 1]
    srm_test(counts, c(0.5, 0.3, 0.2))
  })
  mcse <- sqrt(0.01 * 0.99 / 4000)
  expect_lt(abs(mean(p < 0.01) - 0.01), 3 * mcse)
})

test_that("a mismatch in one segment is found", {
  withr::local_seed(11)
  n <- 20000
  segment <- rep(paste0("s", 1:10), length.out = n)
  arm <- ifelse(stats::runif(n) < 0.5, "a", "b")
  # In segment s3, a third of arm b's rows are lost.
  lost <- segment == "s3" & arm == "b" & stats::runif(n) < 0.33
  data <- data.frame(arm = arm, segment = segment)[!lost, ]
  checks <- best_check_data(data, arm, segments = segment)
  table <- attr(checks, "segments")
  flagged <- table$segment[table$p_adjusted < 0.001]
  expect_equal(flagged, "s3")
  expect_match(checks$detail[checks$check == "sample_ratio_segments"], "s3")
})

test_that("units in two arms and repeated rows are found", {
  data <- data.frame(
    user = c(1:100, 3, 7, 7),
    arm = c(rep(c("a", "b"), 50), "b", "a", "a")
  )
  checks <- best_check_data(data, arm, unit = user)
  crossing <- checks[checks$check == "units_in_one_arm", ]
  expect_equal(crossing$status, "warning")
  expect_match(crossing$detail, "1 user value is in more than one arm")
  repeated <- checks[checks$check == "one_row_per_unit", ]
  expect_equal(repeated$status, "warning")
  clean <- best_check_data(data[1:100, ], arm, unit = user)
  expect_true(all(clean$status == "ok"))
})

test_that("covariate imbalance beyond chance is flagged", {
  withr::local_seed(12)
  n <- 4000
  arm <- rep(c("a", "b"), each = n / 2)
  before <- stats::rnorm(n) + 0.3 * (arm == "b")
  data <- data.frame(arm = arm, before = before, noise = stats::rnorm(n))
  checks <- best_check_data(data, arm, covariates = c(before, noise))
  balance <- checks[checks$check == "balance", ]
  expect_equal(balance$status, "warning")
  expect_match(balance$detail, "before")
  ok <- best_check_data(data, arm, covariates = noise)
  expect_equal(ok$status[ok$check == "balance"], "ok")
})

test_that("time periods split the sample ratio test by day", {
  day <- as.POSIXct("2026-01-01", tz = "UTC") + c(rep(0, 400), rep(86400, 400))
  arm <- c(rep(c("a", "b"), c(300, 100)), rep(c("a", "b"), 200))
  checks <- best_check_data(data.frame(arm, day), arm, time = day)
  table <- attr(checks, "segments")
  expect_equal(nrow(table), 2)
  expect_equal(table$segment[table$p_adjusted < 0.001], "2026-01-01")
})

test_that("best_check_data() rejects data it can't check", {
  expect_error(
    best_check_data(data.frame(arm = rep("a", 10)), arm),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_check_data(data.frame(arm = c("a", NA)), arm),
    class = "best2_error_missing_values"
  )
  expect_error(
    best_check_data(data.frame(arm = c("a", "b")), arm, allocation = 1),
    class = "best2_error_bad_argument"
  )
})

test_that("a trigger that the treatment changes is flagged", {
  withr::local_seed(13)
  n <- 20000
  arm <- rep(c("a", "b"), each = n / 2)
  fair <- stats::runif(n) < 0.3
  checks <- best_check_data(data.frame(arm, fair), arm, trigger = fair)
  expect_true(all(checks$status == "ok"))
  # The treatment makes more units reach the trigger.
  skewed <- stats::runif(n) < ifelse(arm == "b", 0.35, 0.3)
  checks <- best_check_data(data.frame(arm, skewed), arm, trigger = skewed)
  expect_equal(checks$status[checks$check == "trigger_rate"], "warning")
  expect_equal(
    checks$status[checks$check == "sample_ratio_triggered"], "warning"
  )
  expect_error(
    best_check_data(data.frame(arm, x = 1), arm, trigger = x),
    class = "best2_error_bad_argument"
  )
})
