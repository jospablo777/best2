# The lift of a paired fit, whose model describes the differences alone.
#
# Aims. Check that the interval of the lift holds the truth when the mean of the
#   reference comes from the rows of the pairs (pair_base() in R/paired.R).
# Data-generating mechanisms. 8, 20 or 100 pairs of normal values. The reference
#   has mean 100 and SD 20; the difference has mean 10 and SD 15, and correlates
#   -0.6, 0 or 0.6 with the reference. One cell has a mean of the reference of
#   40, where the ratio is most skewed, and one has a t distribution with 4
#   degrees of freedom for the differences.
# Estimand. 100 times the mean difference over the mean of the reference.
# Methods. best_fit(pair = ) and best_effects(), 95% HDI.
# Performance measures. Coverage, bias over the spread of the estimates, and the
#   coverage that an interval with a fixed reference mean would have.
# Number of experiments. 2,000 per cell: the MCSE of a coverage of 95% is 0.5
#   points (scenario "paired_lift" of inference-tolerances.csv).
#
#   Rscript validation/paired-lift.R
# Results: inst/validation/paired-lift.csv
#
# Depends: fit R/paired.R R/metrics.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)

one <- function(i, pairs, correlation, start, heavy) {
  base <- stats::rnorm(pairs)
  own <- if (heavy) stats::rt(pairs, 4) / sqrt(2) else stats::rnorm(pairs)
  change <- 10 + 15 * (correlation * base + sqrt(1 - correlation^2) * own)
  before <- start + 20 * base
  data <- data.frame(
    id = rep(seq_len(pairs), 2),
    when = rep(c("before", "after"), each = pairs),
    y = c(before, before + change)
  )
  fit <- quiet(best_fit(data, y, when,
    reference = "before", pair = id, sampler = sampler, seed = i
  ))
  lift <- quiet(best_effects(fit, metrics = "lift_pct"))
  fixed <- posterior_interval(100 * fit$draws$difference / mean(before))
  truth <- 100 * 10 / start
  c(
    lift$lower <= truth && truth <= lift$upper, lift$median - truth,
    fixed[1] <= truth && truth <= fixed[2]
  )
}

cells <- expand.grid(
  pairs = c(8, 20, 100), correlation = c(-0.6, 0, 0.6), start = 100,
  heavy = FALSE
)
cells <- rbind(cells, data.frame(
  pairs = 20, correlation = c(-0.6, -0.6), start = c(40, 100),
  heavy = c(FALSE, TRUE)
))
results <- lapply(seq_len(nrow(cells)), function(j) {
  runs <- do.call(rbind, run_experiments(2000, one, 760 + j,
    pairs = cells$pairs[j], correlation = cells$correlation[j],
    start = cells$start[j], heavy = cells$heavy[j]
  ))
  data.frame(
    cells[j, ],
    experiments = nrow(runs),
    measure("coverage", share_mcse(runs[, 1])),
    measure("bias_ratio", standard_bias(runs[, 2])),
    measure("coverage_fixed", share_mcse(runs[, 3]))
  )
})
results <- do.call(rbind, results)
utils::write.csv(results, "inst/validation/paired-lift.csv", row.names = FALSE)
print(results[, !grepl("_mcse", names(results))], digits = 3, row.names = FALSE)
