# Default against classic priors in very small samples.
#
# The default prior on the difference is Normal(0, SD of the outcome). With 5
# to 10 rows per arm it pulls large differences toward zero, while the
# classic priors of Kruschke (2013) leave the estimate to the data but leave
# the scales poorly constrained. For normal data with differences of 0, 0.5,
# 1 and 2 SD, this study reports the bias and RMSE of the posterior median,
# the coverage of the 95% interval and its width, for each prior.
#
# Run from the package root:
#   Rscript validation/small-samples.R
# Results: validation/results/small-samples.csv and
# inst/validation/small-samples.csv

pkgload::load_all(quiet = TRUE, debug = FALSE)

n_sims <- 300
sizes <- c(5, 8, 10)
effects <- c(0, 0.5, 1, 2)
priors <- list(default = best_priors(), classic = best_priors("classic"))
sampler <- best_sampler(cores = 1)

apply_fun <- if (requireNamespace("future.apply", quietly = TRUE)) {
  workers <- max(1, parallel::detectCores() - 1)
  if (parallelly::supportsMulticore()) {
    future::plan(future::multicore, workers = workers)
  } else {
    future::plan(future::multisession, workers = workers)
  }
  function(x, f) future.apply::future_lapply(x, f, future.seed = TRUE)
} else {
  lapply
}

one <- function(i, n, delta, prior) {
  y <- withr::with_seed(
    1000 * n + 100 * delta + i,
    c(stats::rnorm(n), delta + stats::rnorm(n)),
    .rng_kind = "Mersenne-Twister"
  )
  data <- data.frame(g = rep(c("a", "b"), each = n), y = y)
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, g,
    reference = "a", priors = prior, sampler = sampler, seed = i
  )))
  d <- fit$draws$difference
  limits <- stats::quantile(d, c(0.025, 0.975), names = FALSE)
  c(
    median = stats::median(d), lower = limits[1], upper = limits[2],
    converged = fit$diagnostics$converged
  )
}

rows <- list()
for (n in sizes) {
  for (delta in effects) {
    for (prior_name in names(priors)) {
      r <- do.call(rbind, apply_fun(seq_len(n_sims), function(i) {
        one(i, n, delta, priors[[prior_name]])
      }))
      row <- data.frame(
        rows_per_arm = n, difference = delta, prior = prior_name,
        bias = mean(r[, "median"]) - delta,
        rmse = sqrt(mean((r[, "median"] - delta)^2)),
        coverage = mean(r[, "lower"] <= delta & delta <= r[, "upper"]),
        width = mean(r[, "upper"] - r[, "lower"]),
        converged = mean(r[, "converged"])
      )
      message(sprintf(
        "n %2d  difference %.1f  %-7s bias %+.3f  rmse %.3f  cover %.3f  width %.2f",
        n, delta, prior_name, row$bias, row$rmse, row$coverage, row$width
      ))
      rows[[length(rows) + 1]] <- row
    }
  }
}
results <- do.call(rbind, rows)
dir.create("validation/results", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(results, "validation/results/small-samples.csv",
  row.names = FALSE
)
dir.create("inst/validation", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(results, "inst/validation/small-samples.csv",
  row.names = FALSE
)
