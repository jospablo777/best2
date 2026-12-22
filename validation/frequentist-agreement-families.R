# The agreement check of best_check() for the other families.
#
# Aims. Check that the thresholds set in validation/frequentist-agreement.R
#   hold for the families that study leaves out.
# Data-generating mechanisms. Lognormal data (log SD 0.8, means 10% apart),
#   conversions of 10% and 12%, and normal data with a covariate, with 200
#   and 2,000 rows per arm. The covariate also with 8 rows per arm, where the
#   arms share one slope, and 15, where each has its own: the slopes' error
#   is then a large part of the classical one.
# Estimand. The difference in means; with the covariate, in centers.
# Methods. best_fit() with the family of the data; Welch's means, two
#   proportions, and Yuen's test on the outcome adjusted as in CUPED, whose
#   error includes that of the slopes.
# Performance measures. The gap between the estimates in standard errors,
#   and the share of warnings, which here are all false.
# Number of experiments. 400 per cell: a share of 1% has an MCSE of 0.5
#   points. Before the slopes' error was added, a pilot of 200 per cell gave
#   4% warnings with 8 rows and 2% with 15.
#
#   Rscript validation/frequentist-agreement-families.R
# Results: inst/validation/frequentist-agreement-families.csv, one row per
# data set.
#
# Depends: fit binomial lognormal R/check.R R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)
one <- function(i) {
  kind <- settings$kind[i]
  n <- settings$n[i]
  rep <- settings$rep[i]
  g <- rep(c("a", "b"), each = n)
  if (kind == "lognormal") {
    d <- data.frame(g = g, y = c(rlnorm(n, 3, 0.8), rlnorm(n, 3.1, 0.8)))
    fit <- quiet(best_fit(d, y, g,
      reference = "a", family = "lognormal",
      seed = rep, sampler = sampler
    ))
  } else if (kind == "binomial") {
    d <- data.frame(g = g, y = c(runif(n) < 0.10, runif(n) < 0.12))
    fit <- quiet(best_fit(d, y, g,
      reference = "a", family = "binomial",
      seed = rep, sampler = sampler
    ))
  } else {
    x <- rnorm(2 * n)
    d <- data.frame(g = g, x = x, y = 0.3 * (g == "b") + x + rnorm(2 * n))
    fit <- quiet(best_fit(d, y, g,
      reference = "a", covariates = x,
      seed = rep, sampler = sampler
    ))
  }
  row <- check_frequentist(fit, d)
  data.frame(
    kind = kind, n = n, rep = rep, gap = row$value,
    status = row$status
  )
}
settings <- rbind(
  expand.grid(
    kind = c("lognormal", "binomial", "covariates"),
    n = c(200, 2000), rep = 1:400, stringsAsFactors = FALSE
  ),
  expand.grid(
    kind = "covariates", n = c(8, 15), rep = 1:400, stringsAsFactors = FALSE
  )
)
results <- do.call(rbind, run_experiments(nrow(settings), one, 52))
utils::write.csv(results, "inst/validation/frequentist-agreement-families.csv",
  row.names = FALSE
)
for (key in split(results, list(results$kind, results$n))) {
  cat(sprintf(
    "%-10s n=%4d  |gap| 99%%: %.2f  max %.2f  warnings: %d of %d\n",
    key$kind[1], key$n[1], stats::quantile(abs(key$gap), 0.99),
    max(abs(key$gap)), sum(key$status == "warning"), nrow(key)
  ))
}

# References -------------------------------------------------------------------
#
# Lin, W. (2013). Agnostic notes on regression adjustments to experimental
# data: Reexamining Freedman's critique. Annals of Applied Statistics, 7(1),
# 295-318. https://doi.org/10.1214/12-AOAS583
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
