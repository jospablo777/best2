# How wide must the default prior on the difference be?
#
# Aims. Find a prior width whose interval holds the truth for any size of
#   the effect, and its cost when there is no effect. This study set the
#   default of 2.5 SDs, so it is no independent confirmation of it;
#   validation/small-samples.R and validation/inference.R are.
# Data-generating mechanisms. Normal data with an SD of 1, 5 to 200 rows per
#   arm and true differences from 0 to 4 SD. Second part: one group whose
#   reference is 0, 2 or 10 SDs away.
# Estimand. The difference in means.
# Methods. Each data set is fitted once with a prior 10 SDs wide and its
#   draws are reweighted to each candidate, so all the priors see the same
#   data: normal priors of 1, 1.5, 2, 2.5 and 10 SDs (sd_*), Student-t with
#   3 degrees of freedom and scales of 1 and 2 (t3_*), and a Cauchy
#   (cauchy_1). The SD is that of the outcome over both arms. Second part:
#   the prior around the reference 2.5 SDs wide, with and without the
#   distance added.
# Performance measures. Coverage of the 95% HDI, bias, root mean squared
#   error and width, and `sure_below`, the share of tests where the
#   posterior gives more than 95% to a difference below the true one. With
#   an exact posterior over effects drawn from the prior it would be 5%.
# Number of experiments. 2,000 per cell: the MCSE of a coverage of 95% is
#   0.5 points, against limits of 92.5% and 97.5%
#   (inference-tolerances.csv).
#
#   Rscript validation/default-prior.R
# Results: inst/validation/default-prior.csv and
# inst/validation/default-prior-one-group.csv
#
# Depends: fit

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(iter = 2500, warmup = 500, cores = 1)

priors <- list(
  sd_1 = function(d) stats::dnorm(d),
  sd_1.5 = function(d) stats::dnorm(d, 0, 1.5),
  sd_2 = function(d) stats::dnorm(d, 0, 2),
  sd_2.5 = function(d) stats::dnorm(d, 0, 2.5),
  t3_1 = function(d) stats::dt(d, 3),
  t3_2 = function(d) stats::dt(d / 2, 3),
  cauchy_1 = function(d) stats::dcauchy(d),
  sd_10 = function(d) stats::dnorm(d, 0, 10)
)

judge <- function(draws, truth) {
  limits <- compute_interval(draws, 0.95, "hdi")
  c(
    limits[1] <= truth && truth <= limits[2], stats::median(draws) - truth,
    diff(limits), mean(draws < truth) > 0.95
  )
}

two_arms <- function(i, n, d) {
  data <- data.frame(
    g = rep(c("a", "b"), each = n), y = c(stats::rnorm(n), stats::rnorm(n, d))
  )
  scale <- stats::sd(data$y)
  fit <- quiet(best_fit(data, y, g,
    reference = "a", seed = 1, sampler = sampler,
    priors = best_priors(effect = prior_normal(0, 10 * scale))
  ))
  draws <- fit$draws$difference / scale
  base <- stats::dnorm(draws, 0, 10)
  vapply(priors, function(p) {
    judge(scale * sample(draws, 4000, TRUE, p(draws) / base), d)
  }, numeric(4))
}

# One row per prior. `runs` holds the four numbers of judge() by prior and
# experiment.
summarise <- function(runs) {
  do.call(rbind, lapply(dimnames(runs)[[2]], function(name) {
    r <- runs[, name, ]
    data.frame(
      prior = name, measure("coverage", share_mcse(r[1, ])),
      measure("bias", mean_mcse(r[2, ])), measure("rmse", rmse_mcse(r[2, ], 0)),
      measure("width", mean_mcse(r[3, ])),
      measure("sure_below", share_mcse(r[4, ]))
    )
  }))
}
experiments <- 2000

rows <- list()
for (n in c(5, 10, 20, 50, 200)) {
  for (d in c(0, 0.2, 0.5, 1, 2, 4)) {
    runs <- simplify2array(run_experiments(
      experiments, two_arms, 100 + length(rows),
      n = n, d = d
    ))
    rows[[length(rows) + 1]] <- data.frame(
      rows_per_arm = n, difference = d, summarise(runs)
    )
  }
}
summary <- do.call(rbind, rows)
utils::write.csv(
  summary, "inst/validation/default-prior.csv",
  row.names = FALSE
)
worst <- tapply(summary$coverage, summary$prior, min)
print(round(worst[names(priors)], 3))

one_group <- function(i, n, distance) {
  data <- data.frame(y = stats::rnorm(n, distance))
  scale <- stats::sd(data$y)
  fit <- function(priors) {
    quiet(best_fit(data, y,
      reference = 0, seed = 1, priors = priors,
      sampler = best_sampler(cores = 1)
    ))$draws$difference
  }
  cbind(
    with_distance = judge(fit(best_priors()), distance),
    without = judge(
      fit(best_priors(effect = prior_normal(0, 2.5 * scale))), distance
    )
  )
}
rows <- list()
for (n in c(5, 10, 50)) {
  for (distance in c(0, 2, 10)) {
    runs <- simplify2array(run_experiments(
      experiments, one_group, 200 + length(rows),
      n = n, distance = distance
    ))
    rows[[length(rows) + 1]] <- data.frame(
      rows = n, distance = distance, summarise(runs)
    )
  }
}
one <- do.call(rbind, rows)
utils::write.csv(
  one, "inst/validation/default-prior-one-group.csv",
  row.names = FALSE
)
print(one, row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
