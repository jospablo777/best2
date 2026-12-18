registry_fit <- function(mean, sd = 0.1) {
  seed <- round(1000 * mean) + 7
  draws <- withr::with_seed(seed, stats::rnorm(4000, mean, sd))
  fit <- new_test_fit(difference = draws, n_draws = 4000, rope = c(-0.1, 0.1))
  fit$srm_p <- 0.4
  fit$priors <- best_priors("classic")
  fit
}

test_that("tests are appended and read back with filters", {
  path <- withr::local_tempfile(fileext = ".csv")
  best_registry_add(path, registry_fit(0.2), "a", "revenue", program = "web")
  best_registry_add(path, registry_fit(-0.1), "b", "revenue", program = "app")
  best_registry_add(path, registry_fit(0.05), "c", "clicks")
  all <- best_registry_read(path)
  expect_equal(nrow(all), 3)
  expect_equal(all$experiment, c("a", "b", "c"))
  expect_equal(all$estimate, c(0.2, -0.1, 0.05), tolerance = 0.02)
  expect_equal(all$std_error, rep(0.1, 3), tolerance = 0.05)
  expect_equal(nrow(best_registry_read(path, metric = "revenue")), 2)
  expect_equal(best_registry_read(path, program = "app")$experiment, "b")
})

test_that("the registry stores the decision and feeds shrinkage", {
  path <- withr::local_tempfile(fileext = ".csv")
  rm(list = ls(look_log), envir = look_log)
  withr::defer(rm(list = ls(look_log), envir = look_log))
  for (i in 1:8) {
    fit <- registry_fit(0.05 * i)
    fit$names$outcome <- paste0("y", i)
    best_registry_add(path, fit, paste("test", i), "revenue",
      decision = best_decide(fit)
    )
  }
  past <- best_registry_read(path)
  expect_true(all(past$decision %in% c("better", "equivalent", "undecided")))
  shrunk <- best_shrink(past, estimate, std_error,
    effects = "nonparametric"
  )
  expect_s3_class(shrunk, "best2_shrink")
})

test_that("the registry divides out an informative prior", {
  fit <- registry_fit(0.3, 0.05)
  fit$priors <- best_priors(effect = prior_normal(0, 0.1))
  fit$scaling <- list(center = 0, scale = 1)
  path <- withr::local_tempfile(fileext = ".csv")
  row <- best_registry_add(path, fit, "pulled", "revenue")
  # Posterior N(0.3, 0.05^2) under prior N(0, 0.1^2): precisions 400 - 100
  # give a likelihood N(0.4, 1/300).
  expect_equal(row$estimate, 0.4, tolerance = 0.02)
  expect_equal(row$std_error, sqrt(1 / 300), tolerance = 0.02)
})

test_that("the registry checks its arguments", {
  fit <- registry_fit(0.1)
  expect_error(best_registry_add(1, fit, "a", "m"),
    class = "best2_error_bad_argument"
  )
  expect_error(best_registry_add(tempfile(), fit, "", "m"),
    class = "best2_error_bad_argument"
  )
  expect_error(best_registry_read(tempfile()),
    class = "best2_error_bad_argument"
  )
})

test_that("the registry stores the quality score", {
  path <- withr::local_tempfile(fileext = ".csv")
  plan <- suppressMessages(best_plan(y, g,
    reference = "a", rope = 0.1, n = 50, sd = 1
  ))
  quality <- best_quality(plan)
  best_registry_add(path, registry_fit(0.2), "a", "revenue",
    quality = quality
  )
  best_registry_add(path, registry_fit(0.1), "b", "revenue")
  past <- best_registry_read(path)
  expect_equal(past$quality, c(attr(quality, "score"), NA))
  expect_error(
    best_registry_add(path, registry_fit(0.1), "c", "revenue", quality = 1),
    class = "best2_error_bad_argument"
  )
})

test_that("only the Student-t prior is divided out of the difference", {
  path <- withr::local_tempfile(fileext = ".csv")
  fit <- registry_fit(0.2)
  fit$priors <- best_priors()
  fit$family <- "lognormal"
  fit$scaling <- list(center = 0, scale = 0.01)
  best_registry_add(path, fit, "a", "spend")
  # A Normal(0, 0.01) prior divided out would move the estimate far away.
  expect_equal(best_registry_read(path)$estimate, 0.2, tolerance = 0.02)
})
