test_that("best_check() returns one row per check with a status", {
  skip_if_not_installed("priorsense")
  checks <- best_check(local_example_fit())
  expect_s3_class(checks, "best2_check")
  expect_named(checks, c("check", "arm", "status", "value", "detail"))
  expect_true(all(checks$status %in% c("ok", "warning", "skipped")))
  expect_true("convergence" %in% checks$check)
  expect_equal(checks$status[checks$check == "convergence"], "ok")
})

test_that("checks that need the data are added when data are given", {
  skip_if_not_installed("loo")
  skip_if_not_installed("priorsense")
  checks <- best_check(local_example_fit(), data = smart_drug)
  expect_true(all(c("influence", "superiority", "balance") %in% checks$check))
  expect_equal(checks$status[checks$check == "balance"], "skipped")
})

test_that("whole-number data are replicated on their grid", {
  expect_equal(data_grid(c(1, 2, 10)), 1)
  expect_equal(data_grid(c(1.5, 2.25)), 0.01)
  expect_true(is.na(data_grid(c(pi, exp(1)))))
})

test_that("the most common value of integer data is reproduced", {
  skip_if_not_installed("priorsense")
  checks <- best_check(local_example_fit())
  top <- checks[checks$check == "predictive_top_share", ]
  expect_equal(nrow(top), 2)
  expect_true(all(top$status == "ok"))
})

test_that("skewed data trigger the centers and means warning", {
  fit <- new_test_fit(difference = 0, n_draws = 200)
  fit$points <- tibble::tibble(
    arm = rep(c("a", "b"), each = 3),
    value = c(1, 2, 3, 1, 2, 30),
    weight = 100,
    ss = 0
  )
  expect_warning(check_centers(fit, NULL), class = "best2_warning_skew")
})

test_that("the print method counts the checks that need attention", {
  checks <- structure(
    tibble::tibble(
      check = c("a", "b"), arm = NA_character_,
      status = c("ok", "warning"), value = NA_real_,
      detail = c("First.", "Second.")
    ),
    class = c("best2_check", "tbl_df", "tbl", "data.frame")
  )
  expect_snapshot(print(checks))
})

test_that("checks of the other families run the checks that apply", {
  skip_on_cran()
  for (kind in c("binomial", "lognormal", "hurdle")) {
    fit <- local_kind_fit(kind)
    check <- suppressMessages(suppressWarnings(best_check(fit)))
    expect_s3_class(check, "best2_check")
    expect_true(any(grepl("onverge", check$check)), label = kind)
    expect_false(any(grepl("redictive", check$check)), label = kind)
  }
})

test_that("the frequentist agreement check passes when the model fits", {
  fit <- local_example_fit()
  check <- suppressMessages(suppressWarnings(best_check(fit, smart_drug)))
  row <- check[check$check == "frequentist_agreement", ]
  expect_equal(row$status, "ok")
  expect_match(row$detail, "Yuen trimmed")
})

test_that("the agreement check is skipped without data", {
  fit <- local_example_fit()
  row <- check_frequentist(fit, NULL)
  expect_equal(row$status, "skipped")
})

test_that("a dominating prior shows up as a disagreement", {
  skip_on_cran()
  withr::local_seed(3)
  d <- data.frame(
    g = rep(c("a", "b"), each = 15),
    y = c(stats::rnorm(15), stats::rnorm(15, 2))
  )
  wrong_prior <- best_priors(effect = prior_normal(-1, 0.05))
  fit <- suppressMessages(suppressWarnings(
    best_fit(d, y, g, reference = "a", priors = wrong_prior, seed = 1)
  ))
  row <- check_frequentist(fit, d)
  expect_equal(row$status, "warning")
  expect_match(row$detail, "fallback")
})

test_that("checks with data report the balance of each covariate", {
  skip_on_cran()
  fit <- local_kind_fit("covariates")
  data <- fit_cache[["data_covariates"]]
  checks <- best_check(fit, data = data)
  balance <- checks[checks$check == "balance", ]
  expect_true(nrow(balance) >= 1)
  expect_true(all(balance$status %in% c("ok", "warning")))
})

test_that("an extreme row under a normal model is flagged as influential", {
  skip_on_cran()
  skip_if_not_installed("loo")
  data <- withr::with_seed(15, data.frame(
    g = rep(c("a", "b"), each = 40),
    y = c(stats::rnorm(40), stats::rnorm(39), 25)
  ))
  normal <- best_priors(nu = prior_fixed(Inf))
  fit <- suppressMessages(suppressWarnings(
    best_fit(data, y, g, reference = "a", priors = normal, seed = 1)
  ))
  expect_warning(
    row <- check_influence(fit, data),
    "Row 80 \\(value 25\\)",
    class = "best2_warning_influential"
  )
  expect_equal(row$status, "warning")
  # "1 rows have Pareto k" until 0.3.2 (issue 25).
  expect_match(row$detail, "1 row has Pareto k above 0.7 (row 80)",
    fixed = TRUE
  )
})

test_that("influence is skipped above 5,000 rows per arm", {
  skip_on_cran()
  skip_if_not_installed("loo")
  big <- withr::with_seed(16, data.frame(
    g = rep(c("a", "b"), each = 5001),
    y = round(stats::rnorm(10002), 1)
  ))
  fit <- suppressMessages(suppressWarnings(
    best_fit(big, y, g, reference = "a", seed = 1)
  ))
  expect_message(row <- check_influence(fit, big),
    class = "best2_message_loo_skipped"
  )
  expect_equal(row$status, "skipped")
})

test_that("the check of the prior is Box's, and knows whose prior it is", {
  skip_on_cran()
  data <- withr::with_seed(8, data.frame(
    g = rep(c("a", "b"), each = 100), y = stats::rnorm(200)
  ))
  fit_with <- function(mean, sd) {
    best_fit(data, y, g,
      reference = "a", seed = 1, sampler = best_sampler(cores = 1),
      priors = best_priors(effect = prior_normal(mean, sd))
    )
  }
  fit <- fit_with(0, 0.3)
  likelihood <- likelihood_from_draws(
    fit$draws$difference, prior_normal(0, 0.3)
  )
  z <- likelihood$estimate / sqrt(likelihood$variance + 0.3^2)
  expect_equal(
    prior_predictive_p(fit, 1), 2 * stats::pnorm(-abs(z)),
    tolerance = 0.01
  )
  expect_equal(check_prior_conflict(fit)$status, "ok")
  expect_warning(
    far <- fit_with(2, 0.3),
    class = "best2_warning_prior_conflict"
  )
  expect_equal(check_prior_conflict(far)$status, "warning")
  skip_if_not_installed("priorsense")
  # A strong prior of the user is a matter to defend; it isn't an alarm.
  expect_equal(check_prior_sensitivity(far)$status, "confirm")
  # Nothing to contradict in the default prior.
  default <- best_fit(data, y, g,
    reference = "a", seed = 1, sampler = best_sampler(cores = 1)
  )
  expect_null(check_prior_conflict(default))
})

test_that("the print counts the checks that need attention", {
  rows <- function(status) {
    structure(
      tibble::tibble(check = "a", status = status, detail = "d", value = 1),
      class = c("best2_check", "tbl_df", "tbl", "data.frame")
    )
  }
  expect_output(print(rows("ok")), "No problems found")
  expect_output(print(rows(c("warning", "warning"))), "2 checks need")
  other <- structure(
    tibble::tibble(a = 1),
    class = c("best2_check", "tbl_df", "tbl", "data.frame")
  )
  expect_output(print(other), "a")
})

test_that("each check of a fit can fail", {
  fit <- local_example_fit()
  fit$mean_skewness <- c(placebo = 0.1, drug = 5)
  expect_equal(check_mean_skewness(fit)$status, "warning")
  fit$mean_skewness <- NULL
  expect_null(check_mean_skewness(fit))
  stuck <- local_example_fit()
  stuck$diagnostics$converged <- FALSE
  stuck$diagnostics$failed <- data.frame(variable = "nu")
  stuck$diagnostics$divergences <- 4
  rows <- check_convergence(stuck)
  expect_true(all(rows$status == "warning"))
  expect_match(rows$detail[2], "4 divergent transitions")
  shares <- local_example_fit()
  shares$allocation <- c(0.5, 0.5)
  shares$srm_p <- 1e-8
  expect_equal(check_sample_ratio(shares)$status, "warning")
  shares$srm_p <- 0.5
  expect_equal(check_sample_ratio(shares)$status, "ok")
})

test_that("the predictive check needs data and samples long arms", {
  long <- local_extra_fit("binned")
  # A fit made with keep_sample = FALSE holds no rows.
  bare <- long
  bare["sample"] <- list(NULL)
  expect_equal(check_predictive(bare, NULL)$status, "skipped")
  gaussian <- local_extra_fit("gaussian_two")
  expect_s3_class(
    check_predictive(long, fit_data(long, fit_cache$data_binned),
      max_rows = 200
    ),
    "tbl_df"
  )
  expect_s3_class(
    check_predictive(gaussian, fit_data(gaussian, fit_cache$data_gaussian_two)),
    "tbl_df"
  )
})

test_that("prior sensitivity reports a failed estimate and a chosen prior", {
  skip_if_not_installed("priorsense")
  fit <- local_example_fit()
  local_mocked_bindings(powerscale_table = function(fit) NULL)
  expect_equal(check_prior_sensitivity(fit)$status, "skipped")
  local_mocked_bindings(powerscale_table = function(fit) {
    tibble::tibble(
      variable = "difference", prior = 0.2, likelihood = 0.1,
      diagnosis = "prior-data conflict"
    )
  })
  expect_equal(check_prior_sensitivity(fit)$status, "warning")
  mine <- fit
  mine$priors <- best_priors(effect = prior_normal(0, 1))
  expect_equal(check_prior_sensitivity(mine)$status, "confirm")
})

test_that("a fit without covariate means has no parts to show", {
  expect_equal(nrow(adjustment_parts(local_example_fit(), 1)), 0)
})

# Until 0.3.2 the observed superiority was compared with the posterior of the
# parameter, which is never 0 or 1, so arms far apart got a warning (issue 29).
test_that("arms that don't overlap are no failure of the model", {
  withr::local_seed(3)
  n <- 1000
  around <- function(difference) {
    fit <- new_test_fit(
      difference = stats::rnorm(n, difference, 0.15), n_draws = n,
      sigma = c(1, 1), mu = stats::rnorm(n, 0, 0.1)
    )
    fit$names <- list(outcome = "y", group = "g", covariates = character())
    fit
  }
  data <- function(difference, rows = 40) {
    data.frame(
      g = rep(c("a", "b"), each = rows),
      y = c(stats::rnorm(rows), stats::rnorm(rows, difference))
    )
  }
  apart <- check_superiority(around(6), data(6))
  expect_equal(apart$status, "ok")
  expect_match(apart$detail, "observed 1 (ties counted half), model >0.999",
    fixed = TRUE
  )
  expect_equal(check_superiority(around(-6), data(-6))$status, "ok")
  expect_equal(check_superiority(around(0.5), data(0.5))$status, "ok")
  # The model says 1 SD and the data say 0.
  expect_equal(check_superiority(around(1), data(0, 400))$status, "warning")
})

test_that("predictive statistics that tie in every sample are no failure", {
  # On a grid of 1 with an SD of 0.1, all the samples have the same quantiles.
  fit <- new_test_fit(
    difference = 0, sigma = c(0.1, 0.1), mu = 5, n_draws = 200
  )
  data <- data.frame(g = rep(c("a", "b"), each = 30), y = 5)
  rows <- check_predictive(fit, data)
  quantiles <- rows[rows$check == "predictive_q05", ]
  expect_equal(quantiles$status, c("ok", "ok"))
  expect_match(quantiles$detail[1], "100% of simulated data sets are as large")
})
