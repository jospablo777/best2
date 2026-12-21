test_that("adapt_delta and max_points are checked", {
  bad <- "best2_error_bad_argument"
  expect_error(best_sampler(adapt_delta = 1), class = bad)
  expect_error(best_sampler(max_points = 5), class = bad)
})
