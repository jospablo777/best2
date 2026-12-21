calibration_data <- function(seed, n_tests = 150, spread = 0.3, se = 0.3) {
  withr::with_seed(seed, {
    # Heavy-tailed true effects make normal intervals too narrow in the tails.
    true <- 0.05 + spread * stats::rt(n_tests, 2)
    past <- data.frame(
      test = paste("test", seq_len(n_tests)),
      lift = true + stats::rnorm(n_tests, 0, se),
      se = se
    )
    follow <- data.frame(
      test = past$test,
      lift = true + stats::rnorm(n_tests, 0, 0.2),
      se = 0.2
    )
    list(past = past, follow = follow)
  })
}

test_that("intervals move by the conformal quantile of the scores", {
  d <- calibration_data(1)
  shrunk <- best_shrink(d$past, lift, se,
    label = test,
    effects = "nonparametric"
  )
  measured <- d$follow[1:99, ]
  calibrated <- best_calibrate(shrunk, measured, lift, se,
    label = test, level = 0.9
  )
  expect_s3_class(calibrated, "best2_calibration")
  kappa <- attr(calibrated, "kappa")
  rows <- match(measured$test, calibrated$label)
  scores <- pmax(
    calibrated$lower[rows] - measured$lift,
    measured$lift - calibrated$upper[rows]
  )
  expect_equal(kappa, sort(scores)[90])
  expect_equal(calibrated$calibrated_lower, calibrated$lower - kappa)
  expect_equal(calibrated$calibrated_upper, calibrated$upper + kappa)
  inside <- calibrated$calibrated_lower[rows] <= measured$lift &
    measured$lift <= calibrated$calibrated_upper[rows]
  expect_gte(mean(inside), 0.9)
  printed <- cli::ansi_strip(utils::capture.output(print(calibrated)))
  expect_match(printed[1], "99 follow-ups", fixed = TRUE)
})

test_that("calibrated intervals cover new follow-ups at their level", {
  covered <- unlist(lapply(1:40, function(seed) {
    d <- calibration_data(seed)
    shrunk <- suppressWarnings(
      best_shrink(d$past, lift, se, label = test, effects = "nonparametric"),
      classes = "best2_warning_not_converged"
    )
    calibrated <- best_calibrate(shrunk, d$follow[1:99, ], lift, se,
      label = test, level = 0.9
    )
    new <- 100:150
    calibrated$calibrated_lower[new] <= d$follow$lift[new] &
      d$follow$lift[new] <= calibrated$calibrated_upper[new]
  }))
  # 40 x 51 new tests; the guarantee is coverage of at least 90% on average.
  expect_gt(mean(covered), 0.88)
})

test_that("best_calibrate() checks its inputs", {
  d <- calibration_data(2, n_tests = 30)
  shrunk <- best_shrink(d$past, lift, se,
    label = test,
    effects = "nonparametric"
  )
  wrong <- d$follow
  wrong$test[1] <- "elsewhere"
  expect_error(best_calibrate(shrunk, wrong, lift, se, label = test),
    class = "best2_error_bad_argument"
  )
  twice <- rbind(d$follow[1, ], d$follow[1:10, ])
  expect_error(best_calibrate(shrunk, twice, lift, se, label = test),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_calibrate(shrunk, d$follow[1:5, ], lift, se, label = test),
    class = "best2_error_too_few_rows"
  )
  expect_error(
    best_calibrate(shrunk, d$follow, lift, se, label = test, future_se = -1),
    class = "best2_error_bad_argument"
  )
})

test_that("calibration repairs intervals from understated standard errors", {
  covered <- rowMeans(vapply(1:10, function(seed) {
    d <- calibration_data(seed, spread = 0.2)
    d$past$se <- d$past$se / 3
    shrunk <- best_shrink(d$past, lift, se,
      label = test, effects = "nonparametric"
    )
    calibrated <- best_calibrate(shrunk, d$follow[1:99, ], lift, se,
      label = test, level = 0.9
    )
    new <- 100:150
    y <- d$follow$lift[new]
    inside <- function(lower, upper) {
      mean(calibrated[[lower]][new] <= y & y <= calibrated[[upper]][new])
    }
    c(
      inside("lower", "upper"),
      inside("calibrated_lower", "calibrated_upper")
    )
  }, numeric(2)))
  expect_lt(covered[1], 0.85)
  expect_gt(covered[2], 0.86)
})

test_that("standard errors of the follow-up can't be negative", {
  d <- calibration_data(1)
  shrunk <- best_shrink(d$past, lift, se, label = test, effects = "normal")
  measured <- d$follow[1:20, ]
  measured$se[1] <- -0.2
  expect_error(
    best_calibrate(shrunk, measured, lift, se, label = test),
    class = "best2_error_bad_argument"
  )
})
