# Two warnings about means, tested on data of known shape (R/mean-shape.R).
#
# Aims. Check that the warnings about lognormal means and about skewed means
#   come when the answer is wrong and stay quiet when it is right.
# Data-generating mechanisms. Study `lognormal`: three lognormal shapes and
#   four that are not, with 30, 100 and 1,000 rows. Study `skewness`: seven
#   shapes, the same in both arms, with arms of 50 to 45,000 rows, equal and
#   unequal.
# Estimand. The mean of the data, and the difference in means, which is 0.
# Methods. lognormal_gap() and mean_skewness(). The normal model of family =
#   "mean" gives Welch's interval in samples of these sizes, so Welch's
#   statistic stands in for thousands of fits; the cells "mean ..." of
#   validation/stress.R repeat part of it with fits.
# Performance measures. Median of the lognormal mean over the observed one;
#   the share of tests that call a difference at the 5% level on each side
#   (`too_high`, `too_low`); and the share of warnings, which for lognormal
#   data should be at most 1%.
# Number of experiments. 4,000 per cell of `skewness` (MCSE of 5%: 0.3
#   points) and 2,000 of `lognormal` (MCSE of 1%: 0.2 points).
#
#   Rscript validation/mean-shape.R [experiments]
# Results: inst/validation/mean-shape.csv
#
# Depends: R/defaults.R R/mean-shape.R R/family-lognormal.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 4000)[1])

positive <- list(
  "lognormal, log SD 0.5" = function(n) stats::rlnorm(n, 0, 0.5),
  "lognormal, log SD 1" = function(n) stats::rlnorm(n, 0, 1),
  "lognormal, log SD 2" = function(n) stats::rlnorm(n, 0, 2),
  "gamma, shape 0.5" = function(n) stats::rgamma(n, 0.5),
  "gamma, shape 2" = function(n) stats::rgamma(n, 2),
  "Weibull, shape 0.7" = function(n) stats::rweibull(n, 0.7),
  "two kinds of buyers" = function(n) {
    stats::rlnorm(n, 0, 0.5) * ifelse(stats::runif(n) < 0.1, 6, 1)
  }
)
purchases <- function(n, sd) stats::rlnorm(n, 0, sd) * stats::rbinom(n, 1, 0.05)
any_shape <- c(positive[c(1, 2, 4)], list(
  "normal" = function(n) stats::rnorm(n),
  "conversions, 2%" = function(n) stats::rbinom(n, 1, 0.02),
  "revenue, 5% buy, log SD 1" = function(n) purchases(n, 1),
  "revenue, 5% buy, log SD 1.5" = function(n) purchases(n, 1.5)
))

rows <- list()
run <- function(one, reps) {
  do.call(rbind, run_experiments(reps, function(i) one(), 600 + length(rows)))
}
none <- c(value = NA, mcse = NA)
for (shape in names(positive)) {
  for (n in c(30, 100, 1000)) {
    out <- run(function() {
      test <- lognormal_gap(positive[[shape]](n))
      bad <- test$p < 0.01 && abs(test$ratio - 1) > 0.02
      c(test$ratio, bad)
    }, experiments %/% 2)
    rows[[length(rows) + 1]] <- data.frame(
      study = "lognormal", shape = shape, n_reference = n, n_treatment = n,
      measure("mean_ratio", quantile_mcse(out[, 1])),
      measure("too_high", none), measure("too_low", none),
      measure("warned", share_mcse(out[, 2]))
    )
  }
}
sizes <- list(
  c(50, 50), c(500, 500), c(500, 50), c(1000, 500), c(5000, 500),
  c(45000, 5000)
)
for (shape in names(any_shape)) {
  for (n in sizes) {
    out <- run(function() {
      x <- any_shape[[shape]](n[1])
      y <- any_shape[[shape]](n[2])
      if (stats::sd(x) == 0 || stats::sd(y) == 0) {
        return(c(NA, NA, NA))
      }
      z <- (mean(y) - mean(x)) /
        sqrt(stats::var(x) / n[1] + stats::var(y) / n[2])
      skewness <- mean_skewness(c(x, y), rep(c("a", "b"), n), c("a", "b"))
      c(
        z > stats::qnorm(0.95), z < stats::qnorm(0.05),
        abs(skewness) > mean_skewness_limit
      )
    }, experiments)
    # An arm whose values are all equal has no test.
    out <- out[!is.na(out[, 1]), ]
    rows[[length(rows) + 1]] <- data.frame(
      study = "skewness", shape = shape, n_reference = n[1],
      n_treatment = n[2], measure("mean_ratio", none),
      measure("too_high", share_mcse(out[, 1])),
      measure("too_low", share_mcse(out[, 2])),
      measure("warned", share_mcse(out[, 3]))
    )
  }
}
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/mean-shape.csv", row.names = FALSE)
print(results, digits = 2)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
