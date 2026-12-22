# One group with few rows, or few pairs: does the interval hold the truth?
#
# Aims. Find from how many rows the answer of best_fit() about one group holds,
#   and why it fails below. The result decides the size below which best_fit()
#   prints a message (one_group_rows in R/notes.R). One group has half the rows
#   of a comparison of two, so the size of validation/small-samples.R does not
#   cover it.
# Data-generating mechanisms. Normal data with an SD of 1 and 3, 4, 5, 6, 8, 10,
#   15 or 20 rows, whose mean is 0 or 2 SDs from the reference. Pairs: 3, 5, 6,
#   10 or 20 of them without a difference, each value with an SD of 1.
# Estimand. The mean, or the mean difference within a pair.
# Methods. best_fit() with the default priors; the same draws weighted to the
#   prior on the SD of versions up to 0.1, 2.5 times as narrow (narrow spread);
#   the classic priors; and the t interval, which is exact here. All see the same data (Morris et al., 2019,
#   p. 2084).
# Performance measures (Morris et al., 2019, Table 6, p. 2086). Coverage of the
#   95% interval (the HDI for best_fit()), its mean width, and the bias.
# Number of experiments. 3,000 per cell: the MCSE of a coverage of 95% is 0.4
#   points and the limit is 2.5 points away (scenario "one_group" of
#   inference-tolerances.csv).
#
#   Rscript validation/one-group.R [experiments]
# Results: inst/validation/one-group.csv
#
# Depends: fit R/paired.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 3000)[1])
sampler <- best_sampler(cores = 1)

judge <- function(limits, estimate, truth) {
  c(
    holds = limits[1] <= truth && truth <= limits[2],
    width = diff(limits), error = estimate - truth
  )
}

one <- function(i, n, distance, pairs) {
  if (pairs) {
    data <- data.frame(
      id = rep(seq_len(n), 2), g = rep(c("a", "b"), each = n),
      y = stats::rnorm(2 * n)
    )
    y <- data$y[data$g == "b"] - data$y[data$g == "a"]
    fit <- function(priors) {
      quiet(best_fit(data, y, g,
        reference = "a", pair = id, seed = 1, sampler = sampler, priors = priors
      ))
    }
  } else {
    y <- stats::rnorm(n, distance)
    data <- data.frame(y = y)
    fit <- function(priors) {
      quiet(best_fit(data, y,
        reference = 0, seed = 1, sampler = sampler, priors = priors
      ))
    }
  }
  of_draws <- function(x) {
    judge(compute_interval(x, 0.95, "hdi"), stats::median(x), distance)
  }
  default <- fit(best_priors())
  draws <- default$draws$difference
  # The prior of the SD is half-normal, with defaults$sigma_scale times the SD
  # of the data as its scale; the old one had the SD of the data.
  spread <- default$draws$sigma / stats::sd(y)
  weight <- stats::dnorm(spread) / stats::dnorm(spread / defaults$sigma_scale)
  t <- stats::t.test(y)
  rbind(
    default = of_draws(draws),
    `narrow spread` = of_draws(sample(draws, 4000, TRUE, weight)),
    classic = of_draws(fit(best_priors("classic"))$draws$difference),
    `t interval` = judge(as.numeric(t$conf.int), t$estimate[[1]], distance)
  )
}

cells <- rbind(
  expand.grid(
    rows = c(3, 4, 5, 6, 8, 10, 15, 20), distance = c(0, 2),
    design = "one group"
  ),
  expand.grid(rows = c(3, 5, 6, 10, 20), distance = 0, design = "pairs")
)
rows <- lapply(seq_len(nrow(cells)), function(i) {
  cell <- cells[i, ]
  runs <- simplify2array(run_experiments(
    experiments, one, 4000 + i,
    n = cell$rows, distance = cell$distance, pairs = cell$design == "pairs"
  ))
  do.call(rbind, lapply(dimnames(runs)[[1]], function(method) {
    r <- runs[method, , ]
    data.frame(
      design = cell$design, rows = cell$rows, distance = cell$distance,
      method = method, experiments = dim(runs)[3],
      measure("coverage", share_mcse(r["holds", ])),
      measure("width", mean_mcse(r["width", ])),
      measure("bias", mean_mcse(r["error", ]))
    )
  }))
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/one-group.csv", row.names = FALSE)
print(summary[c(1:4, 6, 8, 10)], row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
