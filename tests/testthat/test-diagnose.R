# A fit whose chains we write by hand.
fit_with_chains <- function(chains) {
  fit <- new_test_fit(
    difference = as.vector(chains), n_draws = length(chains), mu = 10
  )
  wide <- as.vector(withr::with_seed(1, stats::rnorm(length(chains), 10)))
  columns <- list(
    mu_reference = wide, mu_treatment = wide + as.vector(chains),
    sigma_reference = exp(wide / 50), sigma_treatment = exp(wide / 40),
    difference = as.vector(chains), nu = rep(Inf, length(chains))
  )
  fit$draws <- do.call(
    posterior::draws_df, c(columns, list(.nchains = ncol(chains)))
  )
  fit$diagnostics <- list(
    converged = TRUE, divergences = 0, max_treedepth = 0,
    bfmi = rep(1, ncol(chains)), seconds = 0.2
  )
  fit
}

status_of <- function(x, check) x$sampler$status[x$sampler$check == check]

test_that("good chains get a clean bill of health", {
  chains <- withr::with_seed(2, matrix(stats::rnorm(4000), ncol = 4))
  out <- best_diagnose(fit_with_chains(chains))
  expect_true(out$healthy)
  row <- out$parameters[out$parameters$variable == "difference", ]
  expect_equal(row$rhat, posterior::rhat(chains))
  expect_equal(row$ess_bulk, posterior::ess_bulk(chains))
  expect_equal(row$mcse, posterior::mcse_mean(chains))
  # 4,000 independent draws: an error of 1 / sqrt(4000) SDs.
  expect_equal(row$mcse_share, 1 / sqrt(4000), tolerance = 0.1)
  expect_output(print(out), "did its job")
})

test_that("each kind of failure is named", {
  good <- withr::with_seed(2, matrix(stats::rnorm(4000), ncol = 4))
  # One chain in another place.
  apart <- good
  apart[, 4] <- apart[, 4] + 1
  out <- best_diagnose(fit_with_chains(apart))
  expect_equal(status_of(out, "chains agree"), "warning")
  expect_false(out$healthy)
  expect_output(print(out), "Look at the sampler")
  # Chains that remember: a random walk with a weak pull to the center.
  slow <- withr::with_seed(3, apply(good, 2, function(e) {
    as.numeric(stats::filter(e, 0.98, method = "recursive"))
  }))
  out <- best_diagnose(fit_with_chains(slow))
  expect_equal(status_of(out, "enough draws"), "warning")
  # Chains that never moved.
  stuck <- matrix(1, 1000, 4)
  fit <- fit_with_chains(good)
  fit$draws$sigma_reference <- 1
  out <- best_diagnose(fit)
  expect_match(
    out$sampler$detail[out$sampler$check == "chains agree"], "never moved"
  )
  # What the sampler itself reports.
  fit <- fit_with_chains(good)
  fit$diagnostics$divergences <- 3
  fit$diagnostics$max_treedepth <- 400
  fit$diagnostics$bfmi <- c(1, 1, 0.1, 1)
  out <- best_diagnose(fit)
  expect_equal(status_of(out, "no divergences"), "warning")
  expect_equal(status_of(out, "treedepth"), "warning")
  expect_equal(status_of(out, "energy"), "warning")
  expect_equal(status_of(out, "chains agree"), "ok")
})

test_that("the error of the HDI limits is the one seen between samples", {
  # 4,000 normal draws: the limits of the HDI have an SD near 0.073, measured
  # over 1,000 samples, and those of the quantiles 0.041.
  draws <- withr::with_seed(4, stats::rnorm(4000))
  error <- interval_error(draws, 4)
  expect_true(all(error > 0.05 & error < 0.1))
  withr::local_options(best2.interval = "eti")
  error <- interval_error(draws, 4)
  expect_true(all(error > 0.03 & error < 0.055))
})

test_that("real fits of every kind can be diagnosed", {
  out <- best_diagnose(local_example_fit())
  expect_true(all(c("chains agree", "energy") %in% out$sampler$check))
  data <- best_simulate("revenue", n = 400, seed = 1)
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, arm,
    family = "hurdle", seed = 1,
    sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
  )))
  # Both parts of a hurdle fit report their sampler.
  expect_length(fit$diagnostics$bfmi, 4)
  data <- best_simulate("retention", n = 200, seed = 1)
  fit <- best_fit(data, time, arm,
    family = "survival", event = event, horizon = 30, seed = 1
  )
  out <- best_diagnose(fit)
  expect_true(out$exact)
  expect_equal(out$sampler$check, c("exact draws", "precision"))
})

test_that("the four charts draw any parameter", {
  out <- best_diagnose(local_example_fit())
  for (type in c("rank", "trace", "autocorrelation", "ess")) {
    expect_no_error(ggplot2::ggplot_build(autoplot(out, type)))
  }
  ranks <- autoplot(out, variable = "nu")
  expect_match(ranks$labels$title, "agree on nu")
  expect_equal(sum(ranks$data$count), posterior::ndraws(out$fit$draws))
  expect_error(autoplot(out, variable = "zeta"),
    class = "best2_error_bad_argument"
  )
})

test_that("the rank ECDF finds a chain with another spread", {
  withr::local_seed(3)
  values <- matrix(stats::rnorm(4000), ncol = 4)
  expect_false(any(rank_ecdf(values)$outside))
  values[, 2] <- 1.5 * values[, 2]
  table <- rank_ecdf(values)
  expect_true(any(table$outside[table$chain == "2"]))
})

test_that("the ECDF chart draws one line per chain", {
  skip_on_cran()
  fit <- best_fit(smart_drug, iq, group, seed = 1)
  plot <- ggplot2::autoplot(best_diagnose(fit), type = "ecdf")
  expect_s3_class(plot, "ggplot")
  expect_length(unique(plot$data$chain), 4)
})

test_that("diagnosis charts draw good, stuck and slow chains", {
  good <- withr::with_seed(2, matrix(stats::rnorm(4000), ncol = 4))
  apart <- good + rep(c(0, 0, 0, 3), each = 1000)
  slow <- withr::with_seed(3, apply(
    matrix(stats::rnorm(4000), ncol = 4), 2,
    function(x) stats::filter(x, 0.99, method = "recursive")
  ))
  for (chains in list(good, apart, slow)) {
    out <- best_diagnose(fit_with_chains(chains))
    for (type in c("rank", "ecdf", "trace", "autocorrelation", "ess")) {
      plot <- autoplot(out, type = type, variable = "difference")
      expect_no_error(ggplot2::ggplot_build(plot))
    }
  }
  many <- best_diagnose(local_extra_fit("three"))
  expect_output(print(many), "more without problems")
})
