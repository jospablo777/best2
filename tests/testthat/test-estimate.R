test_that("best_estimate() is the median when both errors cost the same", {
  fit <- local_example_fit()
  e <- best_estimate(fit)
  expect_named(e, c("contrast", "estimate", "probability", "median"))
  expect_equal(e$estimate, e$median)
  expect_equal(e$probability, 0.5)
})

test_that("a costly overstatement gives a cautious estimate", {
  # Asymmetric linear loss: the Bayes estimate is the posterior quantile at
  # 1 / (1 + overstate) (Koenker & Gu, 2026, sec. 2.1.1).
  fit <- local_example_fit()
  e <- best_estimate(fit, overstate = 3)
  draws <- fit$draws$difference
  expect_equal(e$estimate, stats::quantile(draws, 0.25, names = FALSE))
  expect_equal(e$probability, 0.75)
  expect_lt(e$estimate, e$median)
})

test_that("a cautious estimate shrinks a reduction when lower is better", {
  fit <- local_example_fit()
  fit$better <- "lower"
  e <- best_estimate(fit, overstate = 3)
  draws <- fit$draws$difference
  expect_equal(e$estimate, stats::quantile(draws, 0.75, names = FALSE))
})

test_that("best_estimate() rejects a cost that is not positive", {
  fit <- local_example_fit()
  expect_error(best_estimate(fit, overstate = 0),
    class = "best2_error_bad_argument"
  )
})
