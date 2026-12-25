test_that("adapt_delta and max_points are checked", {
  bad <- "best2_error_bad_argument"
  expect_error(best_sampler(adapt_delta = 1), class = bad)
  expect_error(best_sampler(max_points = 5), class = bad)
})

# Until 0.3.2 a fit that already had 40,000 draws was told to refit with
# best_sampler("precise") (issue 26).
test_that("the advice changes once it was followed", {
  fit_with <- function(..., nu = 5) {
    fit <- new_test_fit(nu = nu)
    fit$sampler <- best_sampler(...)
    fit
  }
  expect_equal(next_sampler(fit_with()), "best_sampler(\"precise\")")
  last <- "best_sampler(\"precise\", adapt_delta = 0.999)"
  expect_equal(next_sampler(fit_with("precise")), last)
  expect_equal(next_sampler(fit_with(chains = 10, iter = 5000)), last)
  # Careful steps are kept when more draws are asked for.
  expect_equal(next_sampler(fit_with(adapt_delta = 0.999)), last)
  expect_null(next_sampler(fit_with("precise", adapt_delta = 0.999)))
  shorter <- "best_sampler(adapt_delta = 0.999)"
  expect_equal(next_sampler(fit_with(), "divergences"), shorter)
  expect_equal(next_sampler(fit_with("precise"), "divergences"), last)
  expect_null(next_sampler(fit_with(adapt_delta = 0.999), "divergences"))
  # A fit without a sampler, such as one made of exact draws.
  expect_equal(next_sampler(new_test_fit()), "best_sampler(\"precise\")")

  used_up <- fit_with("precise", adapt_delta = 0.999)
  expect_match(refit_advice(used_up), "use the normal model", fixed = TRUE)
  expect_match(
    refit_advice(fit_with("precise", adapt_delta = 0.999, nu = Inf)),
    "collect more rows"
  )
  used_up$names$covariates <- "x"
  expect_match(refit_advice(used_up), "leave out the covariates")
})

test_that("a prior against the data is the first thing to look at", {
  skip_on_cran()
  # A prior that holds together two groups 22 units apart leaves two peaks, one
  # for each group that can widen, and more iterations don't join them.
  groups <- data.frame(
    y = c(7.2, 6.9, 6.4, 6.0, 5.8, -15.2, -15.4, -16.3, -15.2, -15.8),
    g = rep(c("a", "b"), each = 5)
  )
  few <- best_sampler(chains = 2, iter = 1000, warmup = 500, cores = 1)
  prior <- best_priors(effect = prior_normal(0, 0.01))
  fit <- suppressMessages(suppressWarnings(best_fit(
    groups, y, g,
    reference = "a", seed = 1, sampler = few, priors = prior
  )))
  expect_match(refit_advice(fit), "between your prior and the data")
  fit$prior_only <- TRUE
  expect_match(refit_advice(fit), "best_sampler")
})

test_that("no output repeats advice that was followed", {
  fit <- local_example_fit()
  fit$diagnostics$converged <- FALSE
  fit$diagnostics$failed <- fit$diagnostics$table[1, ]
  fit$diagnostics$table$rhat[1] <- 1.2
  fit$diagnostics$divergences <- 3
  words <- function(fit) {
    fit$diagnostics$failed$rhat <- 1.2
    warned <- character()
    withCallingHandlers(warn_diagnostics(fit), warning = function(w) {
      warned <<- c(warned, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
    paste(c(
      warned,
      utils::capture.output(print(fit)),
      check_convergence(fit)$detail,
      assumption_convergence(fit)$fix,
      best_diagnose(fit)$checks$detail
    ), collapse = " ")
  }
  first <- words(fit)
  expect_match(first, "best_sampler(\"precise\")", fixed = TRUE)
  fit$sampler <- best_sampler("precise", adapt_delta = 0.999)
  expect_no_match(words(fit), "best_sampler", fixed = TRUE)
  expect_match(words(fit), "does not settle this fit")
})
