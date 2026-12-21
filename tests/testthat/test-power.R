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

test_that("several treatments get their own chances and the test's", {
  out <- best_power(
    n = 60, difference = c(0, 2), sd = 1, rope = 0.2, n_sims = 12,
    sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
  )
  expect_s3_class(out, "best2_power_arms")
  expect_equal(unique(out$arm), c("treatment 1", "treatment 2"))
  shares <- tapply(out$probability, out$arm, sum)
  expect_equal(as.vector(shares), c(1, 1))
  # A difference of 2 SD with 60 rows per arm is 11 standard errors.
  clear <- out$arm == "treatment 2" & out$decision == "better"
  expect_equal(out$probability[clear], 1)
  test <- attr(out, "test")
  expect_equal(test$probability[test$decision == "picks_best"], 1)
  expect_equal(test$probability[test$decision == "any_better"], 1)
  expect_lt(test$probability[test$decision == "false_better"], 0.5)
  text <- cli::ansi_strip(capture.output(print(out)))
  expect_match(text[1], "2 treatments, from 12")
  expect_match(text, "picks the best arm", all = FALSE)
})

test_that("treatments that lower a metric are picked when lower is better", {
  out <- best_power(
    n = 4000, difference = c(-0.1, 0.1), rate = 0.3, rope = 0.01,
    better = "lower", family = "binomial", n_sims = 4,
    sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
  )
  win <- out$probability[out$decision == "better"]
  expect_equal(win, c(1, 0))
  test <- attr(out, "test")
  expect_equal(test$probability[test$decision == "picks_best"], 1)
  expect_equal(test$probability[test$decision == "false_better"], 0)
})

test_that("several treatments explain what they can't do", {
  expect_error(
    best_power(
      n = 10, difference = c(1, 2), rope = 0.1, correlation = 0.5
    ),
    class = "best2_error_unsupported"
  )
  bad <- "best2_error_bad_argument"
  expect_error(
    best_power(n = 10, difference = c(1, NA), rope = 0.1),
    class = bad
  )
  expect_error(
    best_power(
      n = 10, difference = c(0.5, 0.8), rate = 0.3, rope = 0.1,
      family = "binomial"
    ),
    class = bad
  )
  expect_error(
    best_power(
      n = 10, difference = c(0.5, 0.8), rate = 1, rope = 0.1, family = "count"
    ),
    class = bad
  )
})

test_that("one difference for each treatment of the plan", {
  plan <- best_plan(y, g, reference = "a", rope = 0.1, n = 100)
  expect_error(
    best_power(plan = plan, difference = c(0.1, 0.2)),
    class = "best2_error_bad_argument"
  )
})

test_that("power from a fit needs two arms, and says so", {
  skip_on_cran()
  weighed <- palmer_penguins[!is.na(palmer_penguins$body_mass), ]
  three <- suppressMessages(suppressWarnings(best_fit(
    weighed, body_mass, species,
    seed = 1, sampler = best_sampler(chains = 1, iter = 400, warmup = 200)
  )))
  expect_error(
    best_power(n = 50, fit = three, rope = 100),
    "compares two arms, and this fit has 3",
    class = "best2_error_two_arms_only"
  )
})

test_that("power simulates every kind of outcome", {
  skip_on_cran()
  quick <- best_sampler(chains = 1, iter = 400, warmup = 200, cores = 1)
  power <- function(...) {
    suppressMessages(suppressWarnings(
      best_power(n_sims = 4, sampler = quick, seed = 2, ...)
    ))
  }
  expect_s3_class(
    power(
      n = 200, difference = 0.05, rate = 0.2, family = "binomial",
      rope = 0.01
    ),
    "best2_power"
  )
  expect_s3_class(
    power(n = 30, difference = 0.5, nu = 4, rope = 0.1),
    "best2_power"
  )
  expect_s3_class(
    power(n = 30, fit = local_example_fit(), rope = 2),
    "best2_power"
  )
  for (dispersion in c(5, Inf)) {
    expect_s3_class(
      power(
        n = 60, difference = 0.5, rate = 2, dispersion = dispersion,
        family = "count", rope = 0.1
      ),
      "best2_power"
    )
  }
})

test_that("power of a plan with several treatments", {
  skip_on_cran()
  quick <- best_sampler(chains = 1, iter = 400, warmup = 200, cores = 1)
  plan <- best_plan(y, g,
    reference = "a", rope = 0.1, n = 60, sd = 1, treatments = 2,
    looks = best_looks(2), sampler = quick
  )
  result <- suppressMessages(suppressWarnings(
    best_power(plan = plan, difference = c(0, 0.8), nu = 5, n_sims = 3)
  ))
  expect_s3_class(result, "best2_power_arms")
  harm <- best_plan(y, g,
    reference = "a", rope = 0.1, n = 60, sd = 1,
    looks = best_looks(2), sampler = quick
  )
  hurt <- suppressMessages(suppressWarnings(
    best_power(plan = harm, difference = -1, n_sims = 3)
  ))
  expect_true("worse" %in% hurt$decision)
})

test_that("power from a fit simulates and analyses its family", {
  skip_on_cran()
  quick <- best_sampler(chains = 1, iter = 400, warmup = 200, cores = 1)
  rates <- local_extra_fit("rates_independent")
  simulate <- binomial_fit_simulator(rates, 1)
  data <- simulate(1, 50)
  expect_true(all(data$y %in% c(0, 1)))
  power <- suppressMessages(suppressWarnings(
    best_power(n = 200, fit = rates, rope = 0.01, n_sims = 3, sampler = quick)
  ))
  expect_s3_class(power, "best2_power")
  expect_error(
    best_power(n = 200, fit = local_kind_fit("lognormal"), rope = 1),
    class = "best2_error_unsupported"
  )
  a <- rep(c(1, 0, 1, 1), 25)
  items <- data.frame(
    item = rep(1:100, 2), model = rep(c("a", "b"), each = 100),
    right = c(a, rev(a))
  )
  matched <- suppressMessages(best_fit(items, right, model,
    pair = item, family = "binomial", reference = "a", seed = 1
  ))
  expect_error(
    best_power(n = 200, fit = matched, rope = 0.01),
    class = "best2_error_unsupported"
  )
})
