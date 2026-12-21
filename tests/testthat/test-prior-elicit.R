test_that("the weight of a mixture is at most 1", {
  expect_error(
    prior_mixture(prior_normal(0, 1), weight = 1.5),
    class = "best2_error_bad_argument"
  )
})
