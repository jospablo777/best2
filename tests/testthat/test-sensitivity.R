test_that("power-scaling finds the data dominate in the smart drug data", {
  skip_if_not_installed("priorsense")
  sensitivity <- best_sensitivity(local_example_fit())
  expect_s3_class(sensitivity, "best2_sensitivity")
  expect_equal(attr(sensitivity, "method"), "powerscale")
  expect_true("difference" %in% sensitivity$variable)
  expect_true(all(sensitivity$prior < 0.05))
  expect_true(all(sensitivity$diagnosis == "data dominate"))
})

test_that("uniform priors are reported, not measured", {
  skip_if_not_installed("priorsense")
  fit <- local_example_fit()
  fit$priors <- best_priors("classic")
  expect_message(powerscale_table(fit),
    class = "best2_message_powerscale_uniform"
  )
})

test_that("refits need the data and a named list of priors", {
  fit <- local_example_fit()
  expect_error(best_sensitivity(fit, method = "refit"),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_sensitivity(fit,
      method = "refit", data = smart_drug,
      priors = list(best_priors())
    ),
    class = "best2_error_bad_argument"
  )
})

test_that("refits report the difference under each prior", {
  skip_on_cran()
  fit <- local_example_fit()
  priors <- list(
    default = best_priors(),
    normal = best_priors(nu = prior_fixed(Inf))
  )
  refits <- best_sensitivity(fit,
    method = "refit", data = smart_drug,
    priors = priors
  )
  expect_equal(refits$prior, c("default", "normal"))
  expect_equal(refits$p_lower + refits$p_inside + refits$p_higher, c(1, 1))
  expect_true(all(refits$lower < refits$median & refits$median < refits$upper))
  expect_s3_class(autoplot(refits), "ggplot")
})

test_that("only refits can be drawn", {
  skip_if_not_installed("priorsense")
  expect_error(autoplot(best_sensitivity(local_example_fit())),
    class = "best2_error_unsupported"
  )
})
