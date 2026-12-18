# Simulation-based calibration (Talts et al., 2018) of the default model.
#
# Parameters are drawn from the prior on the standardized scale, data are
# simulated from them, and the model is fitted with the scaling constants
# fixed at 0 and 1, so the prior does not depend on the simulated data. For a
# correct sampler the rank of each true value among thinned posterior draws is
# uniform.
#
# Run from the package root with an installed build:
#   Rscript validation/sbc.R
# Results: validation/results/sbc.csv

library(best2)

n_sims <- 500
n_per_arm <- 50
n_ranks <- 99 # thinned draws per fit; ranks take values 0..99

simulate_one <- function(i) {
  set.seed(1000 + i)
  truth <- list(
    mu_reference = stats::rnorm(1, 0, 1),
    difference = stats::rnorm(1, 0, 1),
    sigma_reference = abs(stats::rnorm(1, 0, 1)),
    sigma_treatment = abs(stats::rnorm(1, 0, 1)),
    nu = 1 + stats::rexp(1, 1 / 29)
  )
  y <- c(
    truth$mu_reference + truth$sigma_reference * stats::rt(n_per_arm, truth$nu),
    truth$mu_reference + truth$difference +
      truth$sigma_treatment * stats::rt(n_per_arm, truth$nu)
  )
  data <- data.frame(y = y, g = rep(c("a", "b"), each = n_per_arm))
  prepared <- suppressMessages(suppressWarnings(best2:::prepare_data(
    data, "y", "g", "a", character(), "error", NULL, 500,
    scaling = list(center = 0, scale = 1)
  )))
  stan_data <- best2:::as_stan_data(prepared, best_priors(), FALSE)
  stanfit <- best2:::run_sampler(stan_data, best_sampler(cores = 1), seed = i)
  draws <- best2:::rescale_draws(stanfit, prepared, best_priors())
  keep <- round(seq(1, posterior::ndraws(draws), length.out = n_ranks))
  ranks <- vapply(names(truth), function(v) {
    sum(draws[[v]][keep] < truth[[v]])
  }, numeric(1))
  data.frame(sim = i, variable = names(truth), rank = ranks)
}

apply_fun <- if (requireNamespace("future.apply", quietly = TRUE)) {
  workers <- max(1, parallel::detectCores() - 1)
  # Forked workers inherit the library paths and the loaded package.
  if (parallelly::supportsMulticore()) {
    future::plan(future::multicore, workers = workers)
  } else {
    future::plan(future::multisession, workers = workers)
  }
  function(x, f) future.apply::future_lapply(x, f, future.seed = TRUE)
} else {
  lapply
}
results <- do.call(rbind, apply_fun(seq_len(n_sims), simulate_one))

# Uniformity of ranks in 10 bins, chi-square test per variable.
summary <- do.call(rbind, lapply(split(results, results$variable), function(r) {
  counts <- tabulate(findInterval(r$rank, seq(0, n_ranks + 1, length.out = 11),
    rightmost.closed = TRUE
  ), nbins = 10)
  test <- stats::chisq.test(counts)
  data.frame(
    variable = r$variable[1], chisq = unname(test$statistic),
    p_value = test$p.value, min_bin = min(counts), max_bin = max(counts)
  )
}))
dir.create("validation/results", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(results, "validation/results/sbc.csv", row.names = FALSE)
utils::write.csv(summary, "validation/results/sbc-summary.csv", row.names = FALSE)
dir.create("inst/validation", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(summary, "inst/validation/sbc.csv", row.names = FALSE)
print(summary, row.names = FALSE)
