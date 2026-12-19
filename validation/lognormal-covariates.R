# Lognormal outcomes with a covariate: coverage of the 95% interval of the
# difference in means and its width against the unadjusted fit, with no
# true difference. 1,000 tests of 600 users per arm.
#
#   Rscript validation/lognormal-covariates.R
# Results: inst/validation/lognormal-covariates.csv
#
# Depends: fit lognormal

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
results <- do.call(rbind, parallel::mclapply(1:1000, one,
  mc.cores = max(1, parallel::detectCores() - 2)
))
summary <- data.frame(
  tests = nrow(results), coverage = mean(results$covered),
  mc_se = sqrt(0.95 * 0.05 / nrow(results)),
  median_width_ratio = stats::median(results$width_ratio)
)
utils::write.csv(summary, "inst/validation/lognormal-covariates.csv", row.names = FALSE)
print(summary, digits = 3, row.names = FALSE)
