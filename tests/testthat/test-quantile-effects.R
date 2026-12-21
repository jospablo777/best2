test_that("the simultaneous band covers a pure shift at its level", {
  # Assumption: treatment = reference + 2, so every decile differs by 2.
  # The sup-t band must cover all nine deciles together in about 95% of
  # samples; 300 samples give a Monte Carlo SE of 1.3 points.
  withr::local_seed(20)
  probs <- 1:9 / 10
  covered <- replicate(300, {
    r <- stats::rnorm(150)
    t <- stats::rnorm(150) + 2
    s <- shift_harrell_davis(t, r, probs, n_boot = 300)
    all(s$band_lower <= 2 & s$band_upper >= 2)
  })
  expect_gt(mean(covered), 0.95 - 3 * sqrt(0.05 * 0.95 / 300))
})

test_that("a change of scale shows as differences growing with the decile", {
  withr::local_seed(21)
  r <- stats::rnorm(2000)
  t <- 2 * stats::rnorm(2000)
  s <- shift_harrell_davis(t, r, 1:9 / 10, n_boot = 50)
  expect_true(all(diff(s$difference) > 0))
  expect_equal(s$difference, stats::qnorm(1:9 / 10), tolerance = 0.15)
})

test_that("the band is wider than the pointwise intervals", {
  withr::local_seed(22)
  s <- shift_harrell_davis(stats::rnorm(200), stats::rnorm(200), 1:9 / 10)
  expect_true(all(s$band_upper - s$band_lower > s$upper - s$lower - 1e-12))
})

test_that("quantile effects come from the data and from the model", {
  skip_on_cran()
  fit <- local_example_fit()
  q <- best_quantile_effects(fit)
  expect_named(q, c(
    "prob", "reference", "difference", "lower", "upper", "band_lower",
    "band_upper", "model", "model_lower", "model_upper", "disagree"
  ))
  expect_equal(attr(q, "method"), "order_statistics")
  expect_true(all(q$model_lower <= q$model & q$model <= q$model_upper))
})

test_that("quantile effects refuse fits they can't describe", {
  skip_on_cran()
  expect_error(
    best_quantile_effects(local_kind_fit("covariates")),
    class = "best2_error_unsupported"
  )
  expect_error(
    best_quantile_effects(local_kind_fit("binomial")),
    class = "best2_error_unsupported"
  )
})

test_that("the contrast exists", {
  expect_error(
    best_quantile_effects(local_example_fit(), smart_drug, contrast = 2),
    class = "best2_error_bad_argument"
  )
})
