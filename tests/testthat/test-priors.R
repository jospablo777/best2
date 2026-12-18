test_that("nu must stay above 1", {
  expect_input_error(best_priors(nu = prior_exponential(29, lower = 0.5)))
  expect_input_error(best_priors(nu = prior_fixed(1)))
  expect_s3_class(best_priors(nu = prior_gamma()), "best2_priors")
  expect_s3_class(best_priors(nu = prior_fixed(Inf)), "best2_priors")
})

test_that("invalid priors are rejected", {
  expect_input_error(prior_normal(0, -1))
  expect_input_error(prior_gamma(0, 1))
  expect_input_error(best_priors(effect = 2))
  expect_input_error(best_priors("classic", effect = prior_normal()))
  expect_input_error(best_priors(nu = prior_normal()))
})

test_that("priors print their parameters", {
  expect_snapshot(best_priors())
  expect_snapshot(
    best_priors(effect = prior_normal(0, 2), nu = prior_gamma())
  )
})
