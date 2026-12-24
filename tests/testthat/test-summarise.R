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

test_that("the summary gives the numbers of best_effects()", {
  data <- data.frame(y = withr::with_seed(1, stats::rnorm(100, 12, 1)))
  one <- suppressMessages(suppressWarnings(best_fit(
    data, y,
    reference = 10, seed = 1,
    sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
  )))
  for (fit in list(one, local_example_fit())) {
    s <- best_summarise(fit)
    e <- suppressMessages(best_effects(fit))
    expect_equal(s$median, e$median[e$metric == "difference"])
    expect_equal(s$lift_pct, e$median[e$metric == "lift_pct"])
  }
  # 12 is 20% above 10.
  expect_equal(best_summarise(one)$lift_pct, 20, tolerance = 0.15)
})

test_that("one group has no reference rows and no arms in the texts", {
  skip_on_cran()
  one <- suppressMessages(suppressWarnings(best_fit(
    smart_drug[smart_drug$group == "drug", ], iq,
    reference = 102, rope = 0.1, seed = 1,
    sampler = best_sampler(chains = 2, iter = 500, warmup = 250)
  )))
  row <- best_summarise(one)
  expect_true(is.na(row$n_reference))
  expect_equal(row$n_treatment, sum(smart_drug$group == "drug"))
  expect_match(
    autoplot(one)$labels$subtitle, "no\\s+difference from 102 \\(0\\)"
  )
  message <- expect_message(
    suppressWarnings(best_decide(one)),
    class = "best2_message_equivalence_unreachable"
  )
  expect_match(conditionMessage(message), "rows at\\s+this spread")
})
