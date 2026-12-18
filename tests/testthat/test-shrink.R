test_that("shrinkage reproduces the launch thresholds of Azevedo et al.", {
  # Bing's t distribution of effects (Azevedo et al., 2019, Fig. 1): the
  # posterior mean crosses 0, 0.01 and 0.05 at t = 0.47, 2.39 and 3.61.
  se <- 0.0224
  mean_at <- shrink_mean(c(0.47, 2.39, 3.61) * se, se, -0.0009, 0.0030, 1.309)
  expect_equal(mean_at, c(0, 0.01, 0.05), tolerance = 0.002 / 0.05)
  expect_lt(abs(mean_at[1]), 0.0005)
})

test_that("best_shrink() pulls noisy estimates toward the typical effect", {
  skip_on_cran()
  withr::local_seed(1)
  true <- 0.2 * stats::rt(40, 2)
  past <- data.frame(id = 1:40, lift = true + stats::rnorm(40, 0, 0.3),
                     se = 0.3)
  shrunk <- suppressWarnings(best_shrink(past, lift, se, label = id,
                                         cost = 0.1))
  e <- shrunk$experiments
  expect_s3_class(shrunk, "best2_shrink")
  expect_lt(sqrt(mean((e$mean - true)^2)), sqrt(mean((e$estimate - true)^2)))
  expect_equal(e$launch, e$mean > 0.1)
  expect_s3_class(autoplot(shrunk), "ggplot")
  expect_s3_class(autoplot(shrunk, type = "shrinkage"), "ggplot")
  expect_error(best_shrink(past[1:3, ], lift, se),
               class = "best2_error_too_few_rows")
})
