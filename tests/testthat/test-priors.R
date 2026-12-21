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

test_that("a prior on the center is normal and goes with the default preset", {
  expect_error(
    best_priors(center = prior_student_t(0, 1)),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_priors("classic", center = prior_normal(0, 1)),
    class = "best2_error_bad_argument"
  )
})

test_that("priors print in words", {
  expect_output(print(prior_fixed(5)), "fixed at 5")
  mixed <- prior_mixture(prior_normal(0, 1), weight = 0.7)
  expect_match(format(mixed), "the default")
  robust <- prior_mixture(
    prior_normal(0, 1),
    weight = 0.7, robust = prior_normal(0, 10)
  )
  expect_match(format(robust), "Normal\\(0, 10\\)")
  expect_error(
    best_fit(smart_drug, iq, group,
      family = "binomial",
      priors = best_priors(center = prior_normal(0, 1))
    ),
    class = "best2_error_input"
  )
})
