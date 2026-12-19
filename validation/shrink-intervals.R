# Do the shrunken intervals hold the truth for effects of any shape?
#
# Aims. Check the coverage of the 95% intervals of best_shrink() when the
#   distribution of the true effects is not the one of the model.
# Data-generating mechanisms. Standard errors uniform between 0.3 and 0.9,
#   normal noise, and true effects that are normal, a t with 3 degrees of
#   freedom, a gamma (skewed), two points (80% at 0, 20% at 2), a spike at 0
#   with 10% wide normal, or all 0.
# Estimand. The true effect of each experiment.
# Methods. The nonparametric fit for 60 and 400 experiments and the default
#   t fit for 60.
# Performance measures. Coverage, as the share of true effects inside their
#   interval averaged over experiments and data sets, and the mean width
#   over that of the raw intervals. The MCSE is over data sets, since the
#   experiments of one data set share the estimated distribution.
# Number of experiments. 400 data sets of the nonparametric fit and 100 of
#   the t fit. Each holds at least 60 intervals; the MCSE was at most 0.5
#   points with 200 and 50.
#
#   Rscript validation/shrink-intervals.R
# Results: inst/validation/shrink-intervals.csv
#
# Depends: fit shrink

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

shapes <- list(
  normal = function(n) stats::rnorm(n, 0.1, 0.5),
  t3 = function(n) 0.4 * stats::rt(n, 3),
  gamma = function(n) stats::rgamma(n, 1, 2),
  two_points = function(n) ifelse(stats::runif(n) < 0.8, 0, 2),
  spike = function(n) {
    ifelse(stats::runif(n) < 0.9, 0, stats::rnorm(n, 0, 2))
  },
  zero = function(n) rep(0, n)
)

one <- function(i, shape, tests, effects) {
  true <- shapes[[shape]](tests)
  se <- stats::runif(tests, 0.3, 0.9)
  data <- data.frame(x = true + stats::rnorm(tests, 0, se), se = se)
  e <- quiet(best_shrink(data, x, se,
    effects = effects, sampler = best_sampler(cores = 1)
  ))$experiments
  # The grid of the nonparametric fit can miss an effect at an end point by
  # rounding.
  covered <- e$lower <= true + 1e-9 & e$upper >= true - 1e-9
  c(
    coverage = mean(covered), width = mean(e$upper - e$lower),
    raw_width = mean(2 * stats::qnorm(0.975) * se)
  )
}

design <- rbind(
  expand.grid(
    shape = names(shapes), experiments = c(60, 400),
    effects = "nonparametric", sets = 400
  ),
  expand.grid(shape = names(shapes), experiments = 60, effects = "t", sets = 100)
)
rows <- lapply(seq_len(nrow(design)), function(i) {
  d <- design[i, ]
  runs <- do.call(rbind, run_experiments(d$sets, one, 1200 + i,
    shape = as.character(d$shape), tests = d$experiments,
    effects = as.character(d$effects)
  ))
  data.frame(
    d, measure("coverage", mean_mcse(runs[, "coverage"])),
    measure("width_vs_raw", ratio_mcse(runs[, "width"], runs[, "raw_width"]))
  )
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/shrink-intervals.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
