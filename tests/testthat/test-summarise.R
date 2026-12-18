test_that("a fit flattens to one row per contrast", {
  fit <- new_test_fit(
    difference = withr::with_seed(1, stats::rnorm(1000, 0.4, 0.1)),
    n_draws = 1000, rope = c(-0.1, 0.1)
  )
  fit$srm_p <- 0.5
  fit$seed <- 7L
  rm(list = ls(look_log), envir = look_log)
  withr::defer(rm(list = ls(look_log), envir = look_log))
  s <- best_summarise(fit, decision = best_decide(fit))
  expect_equal(nrow(s), 1)
  expect_equal(s$decision, "better")
  expect_equal(s$p_lower + s$p_inside + s$p_higher, 1)
  expect_true(s$lower < s$median && s$median < s$upper)
  expect_equal(s$seed, 7L)
  lift <- 100 * fit$draws$difference / fit$draws$mu_reference
  expect_equal(s$lift_pct, stats::median(lift))
})

test_that("summaries can be JSON", {
  skip_if_not_installed("jsonlite")
  fit <- new_test_fit(difference = 0.3, n_draws = 100)
  json <- best_summarise(fit, format = "json")
  back <- jsonlite::fromJSON(json)
  expect_equal(back$contrast, "b - a")
  expect_true(is.na(back$decision))
})
