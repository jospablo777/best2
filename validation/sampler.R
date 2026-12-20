# Can the draws be trusted, and repeated?
#
# Aims. Measure how often a fit with the default sampler fails its own
#   diagnostics over the range of data that the package accepts, and check that
#   the same seed gives the same draws.
# Data-generating mechanisms. Twelve kinds of data: the Student-t model with 3,
#   5, 20 and 800 rows per arm, with Cauchy data, with strong skew, with two
#   separate peaks, and with a covariate of correlation 0.95; means of revenue;
#   rare conversions; counts; and lognormal values. The classic priors with 3
#   rows are there because they are the hardest case known.
# Target. The limits of Vehtari et al. (2021, pp. 671-672): no divergences, a
#   rank-normalized R-hat below 1.01 and bulk and tail effective sample sizes of
#   at least 400. best_fit() warns when one fails.
# Methods. best_fit() with the defaults.
# Performance measures. Share of fits that fail each limit, the smallest
#   effective sample size, and whether a second fit with the same seed is
#   identical, with one and with two processes.
# Number of experiments. 1,000 per kind: a share of 1%, the limit of the scenario
#   "sampler" of inference-tolerances.csv, has an MCSE of 0.3 points.
#
#   Rscript validation/sampler.R
# Results: inst/validation/sampler.csv
#
# Depends: fit binomial count lognormal R/workers.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

arms <- function(n, a, b) data.frame(g = rep(c("a", "b"), each = n), y = c(a, b))
normal <- function(n) arms(n, stats::rnorm(n), stats::rnorm(n, 0.5))
kinds <- list(
  "3 rows" = list(function() normal(3)),
  "3 rows, classic priors" = list(
    function() normal(3),
    priors = best_priors("classic")
  ),
  "5 rows" = list(function() normal(5)),
  "20 rows" = list(function() normal(20)),
  "800 rows" = list(function() normal(800)),
  "Cauchy, 50 rows" = list(function() {
    arms(50, stats::rcauchy(50), stats::rcauchy(50, 0.5))
  }),
  "strong skew, 300 rows" = list(function() {
    arms(300, stats::rlnorm(300, 0, 1.5), stats::rlnorm(300, 0.1, 1.5))
  }),
  "two peaks, 300 rows" = list(function() {
    arms(
      300, stats::rnorm(300, sample(c(-2, 2), 300, TRUE), 0.5),
      stats::rnorm(300, sample(c(-2, 2), 300, TRUE), 0.5)
    )
  }),
  "covariate, correlation 0.95" = list(function() {
    data <- normal(100)
    data$x <- 0.95 * data$y + sqrt(1 - 0.95^2) * stats::rnorm(200)
    data
  }, covariates = quote(x)),
  "revenue, means" = list(function() {
    one <- function() stats::rbinom(5000, 1, 0.1) * stats::rlnorm(5000, 3, 1)
    arms(5000, one(), one())
  }, family = "mean"),
  "conversions, 0.2%" = list(function() {
    arms(5000, stats::rbinom(5000, 1, 0.002), stats::rbinom(5000, 1, 0.003))
  }, family = "binomial"),
  counts = list(function() {
    arms(
      500, stats::rnbinom(500, mu = 2, size = 1),
      stats::rnbinom(500, mu = 2.2, size = 1)
    )
  }, family = "count"),
  "lognormal, 100 rows" = list(function() {
    arms(100, stats::rlnorm(100), stats::rlnorm(100, 0.2))
  }, family = "lognormal")
)

fit_kind <- function(kind, data, seed, cores = 1) {
  quiet(do.call(best_fit, c(
    list(data, quote(y), quote(g),
      reference = "a", seed = seed, sampler = best_sampler(cores = cores)
    ), kind[-1]
  )))
}
one <- function(i, kind) {
  data <- kind[[1]]()
  fit <- fit_kind(kind, data, i)
  d <- best_diagnose(fit)
  ess <- pmin(d$parameters$ess_bulk, d$parameters$ess_tail)
  c(
    divergences = isTRUE(fit$diagnostics$divergences > 0),
    rhat = any(d$parameters$rhat >= defaults$rhat_max),
    ess = min(ess) < defaults$ess_min,
    failed = !fit$diagnostics$converged, smallest = min(ess)
  )
}
results <- do.call(rbind, lapply(seq_along(kinds), function(j) {
  kind <- kinds[[j]]
  runs <- do.call(rbind, run_experiments(1000, one, 160 + j, kind = kind))
  set.seed(j)
  data <- kind[[1]]()
  draws <- lapply(c(1, 1, 2), function(cores) {
    fit_kind(kind, data, 7, cores)$draws
  })
  row <- data.frame(
    data = names(kinds)[j], experiments = nrow(runs),
    measure("divergences", share_mcse(runs[, "divergences"])),
    measure("high_rhat", share_mcse(runs[, "rhat"])),
    measure("low_ess", share_mcse(runs[, "ess"])),
    measure("failed", share_mcse(runs[, "failed"])),
    smallest_ess = min(runs[, "smallest"]),
    median_ess = stats::median(runs[, "smallest"]),
    same_seed = identical(draws[[1]], draws[[2]]),
    same_with_two_processes = identical(draws[[1]], draws[[3]])
  )
  print(row[!grepl("_mcse", names(row))], digits = 3, row.names = FALSE)
  row
}))
utils::write.csv(results, "inst/validation/sampler.csv", row.names = FALSE)

# References -------------------------------------------------------------------
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Burkner, P.-C. (2021).
# Rank-normalization, folding, and localization: An improved R-hat for assessing
# convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
