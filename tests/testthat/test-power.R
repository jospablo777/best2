test_that("power reports the chance of each decision", {
  skip_on_cran()
  power <- suppressMessages(best_power(
    n = 100, difference = 1, sd = 1,
    rope = 0.2, n_sims = 8
  ))
  expect_s3_class(power, "best2_power")
  expect_equal(power$decision, c("better", "equivalent", "undecided", "worse"))
  expect_equal(sum(power$probability), 1)
  inside <- power$lower <= power$probability &
    power$probability <= power$upper
  expect_true(all(inside))
  expect_gt(power$probability[1], 0.5)
})

test_that("power intervals are Beta highest density intervals", {
  interval <- beta_hdi(1, 11)
  expect_equal(interval[1], 0, tolerance = 1e-6)
  expect_equal(stats::pbeta(interval[2], 1, 11), 0.95, tolerance = 1e-6)
  symmetric <- beta_hdi(6, 6)
  expect_equal(symmetric, stats::qbeta(c(0.025, 0.975), 6, 6),
    tolerance = 1e-4
  )
})

test_that("power needs a ROPE and a difference", {
  expect_error(best_power(n = 10, difference = 1),
    class = "best2_error_bad_argument"
  )
  expect_error(best_power(n = 10, rope = 1),
    class = "best2_error_bad_argument"
  )
})

test_that("parallel workers fit on one core and give the sequential result", {
  skip_on_cran()
  skip_on_os("windows")
  skip_if_not_installed("future.apply")
  cores_seen <- function(x, sampler) sampler$cores
  withr::with_options(list(future.plan = NULL), {
    future::plan(future::multicore, workers = 2)
    on.exit(future::plan(future::sequential), add = TRUE)
    expect_equal(unlist(map_fits(1:2, cores_seen, best_sampler())), c(1, 1))
    parallel <- suppressMessages(best_power(
      n = 50, difference = 0.5, rope = 0.2, n_sims = 4, seed = 3
    ))
  })
  sequential <- suppressMessages(best_power(
    n = 50, difference = 0.5, rope = 0.2, n_sims = 4, seed = 3
  ))
  expect_equal(parallel$probability, sequential$probability)
})

test_that("the package seed does not depend on the generator in use", {
  withr::local_seed(1, .rng_kind = "L'Ecuyer-CMRG")
  inside <- with_package_seed(5, stats::runif(3))
  expect_equal(inside, withr::with_seed(5, stats::runif(3),
    .rng_kind = "Mersenne-Twister", .rng_normal_kind = "Inversion",
    .rng_sample_kind = "Rejection"
  ))
  expect_equal(RNGkind()[1], "L'Ecuyer-CMRG")
})

test_that("simulated covariates have the requested correlation", {
  data <- data.frame(
    g = rep(c("reference", "treatment"), each = 5000),
    y = stats::rnorm(10000)
  )
  data <- add_covariates(data, c("z", "w"), 0.7, seed = 1)
  expect_equal(stats::cor(data$y, data$z), 0.7, tolerance = 0.03)
  expect_lt(abs(stats::cor(data$y, data$w)), 0.05)
})

test_that("power with a correlated covariate fits adjusted experiments", {
  skip_on_cran()
  power <- suppressMessages(best_power(
    n = 60, difference = 0.5, sd = 1, rope = 0.1, correlation = 0.8,
    n_sims = 4
  ))
  expect_s3_class(power, "best2_power")
  expect_error(
    best_power(n = 60, difference = 0.5, rope = 0.1, correlation = 1.2),
    class = "best2_error_bad_argument"
  )
})
