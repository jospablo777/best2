test_that("power reports the chance of each decision", {
  skip_on_cran()
  power <- suppressMessages(best_power(n = 100, difference = 1, sd = 1,
                                       rope = 0.2, n_sims = 8))
  expect_s3_class(power, "best2_power")
  expect_equal(power$decision, c("better", "equivalent", "undecided", "worse"))
  expect_equal(sum(power$probability), 1)
  expect_true(all(power$lower <= power$probability &
                    power$probability <= power$upper))
  expect_gt(power$probability[1], 0.5)
})

test_that("power intervals are Beta highest density intervals", {
  interval <- beta_hdi(1, 11)
  expect_equal(interval[1], 0, tolerance = 1e-6)
  expect_equal(stats::pbeta(interval[2], 1, 11), 0.95, tolerance = 1e-6)
  symmetric <- beta_hdi(6, 6)
  expect_equal(symmetric, stats::qbeta(c(0.025, 0.975), 6, 6),
               tolerance = 1e-4)
})

test_that("power needs a ROPE and a difference", {
  expect_error(best_power(n = 10, difference = 1),
               class = "best2_error_bad_argument")
  expect_error(best_power(n = 10, rope = 1),
               class = "best2_error_bad_argument")
})
