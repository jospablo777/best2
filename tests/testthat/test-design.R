test_that("best_design() reproduces Gelman and Carlin's reference values", {
  # Gelman & Carlin (2014, p. 643): D = 2.8 standard errors, alpha 0.05,
  # df Inf gives power 0.80, Type S 1.2e-6 and exaggeration 1.12.
  d <- best_design(difference = 2.8, se = 1)
  expect_equal(d$power, 0.80, tolerance = 0.005)
  expect_equal(d$type_s, 1.2e-6, tolerance = 0.05)
  expect_equal(d$exaggeration, 1.12, tolerance = 0.005)
})

test_that("power matches its textbook values", {
  # Gelman & Carlin (2014, p. 644): 50% power at 2 SE, 17% at 1 SE and
  # 10% at 0.65 SE. They round the critical value to 2 (p. 643); with 1.96
  # the power at 2 SE is 0.516.
  expect_equal(best_design(2, 1)$power, 0.516, tolerance = 0.001)
  expect_equal(best_design(1, 1)$power, 0.17, tolerance = 0.02)
  expect_equal(best_design(0.65, 1)$power, 0.10, tolerance = 0.03)
})

test_that("small tests exaggerate and can get the sign wrong", {
  small <- best_design(difference = 0.1, se = 0.25)
  large <- best_design(difference = 0.1, se = 0.02)
  expect_gt(small$exaggeration, 2)
  expect_gt(small$type_s, 0.01)
  expect_lt(large$exaggeration, 1.05)
  expect_equal(best_design(-0.1, 0.25), small)
})

test_that("the exaggeration ratio matches a simulation", {
  withr::local_seed(1)
  estimate <- stats::rnorm(2e5, 0.5, 1)
  significant <- abs(estimate) > stats::qnorm(0.975)
  simulated <- mean(abs(estimate[significant])) / 0.5
  expect_equal(best_design(0.5, 1)$exaggeration, simulated, tolerance = 0.01)
})

test_that("best_design() rejects a zero difference", {
  expect_error(best_design(0, 1), class = "best2_error_bad_argument")
  expect_error(best_design(1, -1), class = "best2_error_bad_argument")
})
