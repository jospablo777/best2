conversions <- function() {
  data.frame(
    arm = rep(c("A", "B"), each = 500),
    bought = c(rep(1:0, c(249, 251)), rep(1:0, c(269, 231)))
  )
}

test_that("the logistic model reproduces Gronau et al. (2021, Appendix D)", {
  skip_on_cran()
  # 249/500 against 269/500 with N(0, 1) priors on the mean log odds and the
  # log odds ratio (pp. 36-37): log odds ratio 0.159 [-0.089, 0.406],
  # absolute risk 0.039 with lower limit -0.022, p1 0.498 [0.455, 0.542].
  counts <- data.frame(arm = c("A", "B"), conv = c(249, 269), n = 500)
  fit <- best_fit(counts, conv, arm,
    reference = "A", trials = n, family = "binomial",
    sampler = best_sampler("precise"), seed = 1
  )
  lor <- stats::quantile(fit$draws$log_odds_ratio, c(0.5, 0.025, 0.975))
  expect_equal(unname(lor), c(0.159, -0.089, 0.406), tolerance = 0.01 / 0.159)
  expect_equal(stats::median(fit$draws$difference), 0.039, tolerance = 0.1)
  expect_lt(abs(stats::quantile(fit$draws$difference, 0.025) + 0.022), 0.01)
  p1 <- stats::quantile(fit$draws$mu_reference, c(0.5, 0.025, 0.975))
  expect_lt(max(abs(unname(p1) - c(0.498, 0.455, 0.542))), 0.01)
})

test_that("rows and counts give the same fit", {
  rows <- best_fit(conversions(), bought, arm,
    reference = "A", family = "binomial", seed = 1
  )
  counts <- data.frame(arm = c("A", "B"), conv = c(249, 269), n = 500)
  summed <- best_fit(counts, conv, arm,
    reference = "A", trials = n, family = "binomial", seed = 1
  )
  expect_equal(rows$arms$successes, summed$arms$successes)
  expect_equal(rows$draws$difference, summed$draws$difference)
  expect_equal(rows$family, "binomial")
})

test_that("independent Beta priors give exact posterior draws", {
  fit <- best_fit(conversions(), bought, arm,
    reference = "A", family = "binomial",
    priors = best_priors("independent"), seed = 1
  )
  expect_equal(mean(fit$draws$mu_reference), 250 / 502, tolerance = 0.01)
  expect_true(fit$diagnostics$converged)
})

test_that("0/1 outcomes in the t family point to the binomial family", {
  expect_error(best_fit(conversions(), bought, arm, reference = "A"),
    class = "best2_error_binary_outcome"
  )
  bad <- data.frame(arm = c("A", "B"), conv = c(5, 12), n = c(10, 10))
  expect_error(
    best_fit(bad, conv, arm,
      reference = "A", trials = n, family = "binomial"
    ),
    class = "best2_error_outcome_type"
  )
})

test_that("metrics follow the Bernoulli outcome", {
  fit <- best_fit(conversions(), bought, arm,
    reference = "A", family = "binomial", seed = 1
  )
  x <- contrast_draws(fit, 1)
  p <- x$mu_treatment
  q <- x$mu_reference
  expect_equal(
    metric_table$superiority$compute(x),
    p * (1 - q) + 0.5 * (p * q + (1 - p) * (1 - q))
  )
  effects <- best_effects(fit)
  expect_true("odds_ratio" %in% effects$metric)
  expect_error(autoplot(fit, type = "groups"),
    class = "best2_error_unsupported"
  )
  expect_s3_class(autoplot(fit, metric = "odds_ratio"), "ggplot")
  student <- local_example_fit()
  expect_false("odds_ratio" %in% best_effects(student)$metric)
})

test_that("conversion plans use the baseline rate", {
  base <- rep(c(1, 0), c(100, 900))
  plan <- best_plan(bought, arm,
    reference = "old", rope = 0.01, n = 4000,
    family = "binomial", baseline = base
  )
  expect_equal(plan$sd, sqrt(0.1 * 0.9))
  expect_null(plan$scaling)
  expect_error(
    best_power(n = 10, difference = 0.1, rope = 0.01, family = "binomial"),
    class = "best2_error_bad_argument"
  )
})

test_that("an empty covariate selection keeps the binomial model", {
  skip_on_cran()
  data <- data.frame(
    g = rep(c("a", "b"), each = 200),
    y = withr::with_seed(5, stats::rbinom(400, 1, 0.3))
  )
  none <- NULL
  fit <- best_fit(data, y, g,
    reference = "a", family = "binomial",
    covariates = if (is.null(none)) NULL else tidyselect::all_of(none),
    seed = 1
  )
  expect_equal(fit$family, "binomial")
})
