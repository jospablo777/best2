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

test_that("decision errors count wrong signs and exaggeration", {
  # Gelman & Carlin (2014): Type S among decisive results, exaggeration as
  # |estimate| / |true difference| among the right ones.
  decisions <- c("better", "better", "worse", "undecided", "equivalent")
  results <- lapply(c(0.4, 0.6, -0.5, 0.1, 0), function(e) list(estimate = e))
  errors <- decision_errors(decisions, results, 0.2, "higher")
  expect_equal(errors$type_s, 1 / 3)
  expect_equal(errors$exaggeration, mean(c(0.4, 0.6)) / 0.2)
  lower <- decision_errors(decisions, results, -0.2, "lower")
  expect_equal(lower$type_s, 1 / 3)
  expect_null(decision_errors(decisions, results, 0, "higher"))
})

test_that("best_power() reports Type S and Type M errors", {
  skip_on_cran()
  power <- suppressMessages(best_power(
    n = 30, difference = 0.3, sd = 1, rope = 0.05, n_sims = 6
  ))
  errors <- attr(power, "errors")
  expect_named(errors, c("type_s", "exaggeration"))
  expect_output(print(power), "Type S")
})

test_that("simulated covariates do not reuse the outcome's random stream", {
  # Regression: the covariate's noise used the outcome's seed, which made the
  # covariate a linear function of the outcome and froze the sampler.
  simulate <- simulator(NULL, 0.5, 1, Inf, 1)
  data <- simulate(1, 200)
  data <- add_covariates(data, "z", 0.8, 1 + 1 + 104729)
  within <- stats::cor(
    data$y[data$g == "reference"],
    data$z[data$g == "reference"]
  )
  expect_lt(abs(within - 0.8), 0.1)
})

test_that("a design prior for the difference gives the assurance", {
  skip_on_cran()
  # A prior concentrated at 0.5 must reproduce the power at 0.5, since each
  # simulated test then draws the same true difference and the same noise.
  fixed <- best_power(
    n = 60, difference = 0.5, rope = 0.2, n_sims = 6,
    seed = 3
  )
  narrow <- best_power(
    n = 60, difference = prior_normal(0.5, 1e-6),
    rope = 0.2, n_sims = 6, seed = 3
  )
  expect_equal(narrow$probability, fixed$probability)
  expect_null(attr(narrow, "errors"))
  expect_error(
    best_power(n = 60, difference = prior_gamma(), rope = 0.2, n_sims = 2),
    class = "best2_error_bad_argument"
  )
})

test_that("power runs a plan look by look", {
  skip_on_cran()
  plan <- best_plan(y, g,
    reference = "reference", rope = 0.2, n = 60, sd = 1,
    looks = best_looks(2), seed = 1
  )
  power <- best_power(difference = 0.5, sd = 1, plan = plan, n_sims = 3)
  expect_s3_class(power, "best2_power")
  rows <- attr(power, "rows")
  expect_equal(rows[["planned"]], 60)
  expect_true(rows[["expected"]] <= 60)
  expect_output(print(power), "Rows per arm")
})

test_that("a long power run says how long it will take", {
  expect_message(inform_power_time(5000, NULL), class = "best2_message_time")
  expect_silent(inform_power_time(1, NULL))
})
