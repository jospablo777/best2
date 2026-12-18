# Lognormal outcomes with a covariate: coverage of the 95% interval of the
# difference in means and its width against the unadjusted fit, with no
# true difference. 100 tests of 600 users per arm.
#
#   Rscript validation/lognormal-covariates.R
# Results: validation/results/lognormal-covariates.csv

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
one <- function(rep) {
  set.seed(8000 + rep)
  n <- 600
  arm <- rep(c("old", "new"), each = n)
  before <- stats::rnorm(2 * n)
  spend <- exp(3 + 0.6 * before + stats::rnorm(2 * n, 0, 0.5))
  data <- data.frame(arm, before, spend)
  adjusted <- quiet(best_fit(data, spend, arm,
    reference = "old", family = "lognormal", covariates = before, seed = rep
  ))
  plain <- quiet(best_fit(data, spend, arm,
    reference = "old", family = "lognormal", seed = rep
  ))
  a <- stats::quantile(adjusted$draws$difference, c(0.025, 0.975))
  p <- stats::quantile(plain$draws$difference, c(0.025, 0.975))
  data.frame(
    rep = rep, covered = a[1] <= 0 && a[2] >= 0,
    width_ratio = unname(diff(a) / diff(p))
  )
}
results <- do.call(rbind, lapply(1:100, one))
dir.create("validation/results", showWarnings = FALSE)
utils::write.csv(results, "validation/results/lognormal-covariates.csv",
  row.names = FALSE
)
cat(sprintf(
  "coverage %.3f (MC SE %.3f); median width ratio %.2f\n",
  mean(results$covered), sqrt(0.95 * 0.05 / nrow(results)),
  stats::median(results$width_ratio)
))
