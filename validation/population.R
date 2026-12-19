# Coverage of the default fit over a population of experiments.
#
# Aims. The default prior takes its center and its scale from the data, so the
#   data are used twice and no joint distribution exists from which
#   simulation-based calibration could draw (Talts et al., 2018, sec. 4, need a
#   prior fixed before the data). This study checks whether the double use costs
#   coverage. It also separates two readings of "95%": for each true effect
#   (validation/small-samples.R), and on average over the effects that a team
#   meets, which is what a posterior promises when its prior is that population.
# Data-generating mechanisms. The true parameters of each experiment come from
#   one fixed population: a reference center from N(100, 15), scales 15 exp(z)
#   with z from N(0, 0.25), nu - 1 from an exponential with mean 29, and a
#   difference from N(0, 15 s) with s = 0.2, 0.5, 1 or 2.5. The data are
#   Student-t with 3, 5, 10, 20 and 200 rows per arm.
# Estimand. The difference in centers.
# Methods. best_fit() with its defaults; with the prior of the population for
#   the effect, prior_normal(0, 15 s); and with the classic priors.
# Performance measures. Coverage of the equal-tailed 50%, 80% and 95%
#   intervals, mean width of the last one, and root mean squared error. The
#   intervals are equal-tailed because their coverage at every level is the same
#   as uniform ranks (Modrak et al., 2025, p. 467).
# Number of experiments. 2,000 per cell: the MCSE is 0.5 points for 95% and 1.1
#   for 50%, and the limits of the first are 2.5 points away (scenario
#   "population" of inference-tolerances.csv, committed before the run).
#
#   Rscript validation/population.R [experiments]
# Results: inst/validation/population.csv
#
# Depends: fit

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 2000)[1])
sampler <- best_sampler(cores = 1)
levels <- c(coverage_50 = 0.5, coverage_80 = 0.8, coverage_95 = 0.95)

one <- function(i, n, effects) {
  center <- stats::rnorm(1, 100, 15)
  difference <- stats::rnorm(1, 0, 15 * effects)
  sigma <- 15 * exp(stats::rnorm(2, 0, 0.25))
  nu <- 1 + stats::rexp(1, 1 / 29)
  data <- data.frame(g = rep(c("a", "b"), each = n), y = c(
    center + sigma[1] * stats::rt(n, nu),
    center + difference + sigma[2] * stats::rt(n, nu)
  ))
  judge <- function(priors) {
    d <- quiet(best_fit(data, y, g,
      reference = "a", priors = priors, sampler = sampler, seed = i
    ))$draws$difference
    below <- mean(d < difference)
    c(
      abs(below - 0.5) < levels / 2,
      width = diff(stats::quantile(d, c(0.025, 0.975), names = FALSE)),
      error = stats::median(d) - difference
    )
  }
  cbind(
    default = judge(best_priors()),
    population = judge(best_priors(effect = prior_normal(0, 15 * effects))),
    classic = judge(best_priors("classic"))
  )
}

cells <- expand.grid(
  rows_per_arm = c(3, 5, 10, 20, 200), effects = c(0.2, 0.5, 1, 2.5)
)
results <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
  cell <- cells[j, ]
  runs <- simplify2array(run_experiments(experiments, one, 400 + j,
    n = cell$rows_per_arm, effects = cell$effects
  ))
  do.call(rbind, lapply(dimnames(runs)[[2]], function(prior) {
    r <- runs[, prior, ]
    data.frame(
      rows_per_arm = cell$rows_per_arm, effects_sd = cell$effects,
      prior = prior, experiments = experiments,
      measure("coverage_50", share_mcse(r["coverage_50", ])),
      measure("coverage_80", share_mcse(r["coverage_80", ])),
      measure("coverage_95", share_mcse(r["coverage_95", ])),
      measure("width", mean_mcse(r["width", ])),
      measure("rmse", rmse_mcse(r["error", ], 0))
    )
  }))
}))
utils::write.csv(results, "inst/validation/population.csv", row.names = FALSE)
print(results[, !grepl("_mcse", names(results))], row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Modrak, M., Moon, A. H., Kim, S., Burkner, P., Huurre, N., Faltejskova, K.,
# Gelman, A., & Vehtari, A. (2025). Simulation-based calibration checking for
# Bayesian computation: The choice of test quantities shapes sensitivity.
# Bayesian Analysis, 20(2), 461-488. https://doi.org/10.1214/23-BA1404
#
# Talts, S., Betancourt, M., Simpson, D., Vehtari, A., & Gelman, A. (2018).
# Validating Bayesian inference algorithms with simulation-based calibration.
# arXiv. https://doi.org/10.48550/arXiv.1804.06788
