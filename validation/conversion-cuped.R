# Conversions with a covariate: coverage of the 95% interval and the gain in
# width from the linear adjustment, with no true difference. 1,000 tests of
# 2,000 users per arm; converting before the test raises the chance of
# converting during it from 5% to 45%.
#
#   Rscript validation/conversion-cuped.R
# Results: inst/validation/conversion-cuped.csv
#
# Depends: fit binomial

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
one <- function(rep) {
  set.seed(7000 + rep)
  n <- 2000
  arm <- rep(c("old", "new"), each = n)
  before <- stats::rbinom(2 * n, 1, 0.3)
  converted <- stats::rbinom(2 * n, 1, 0.05 + 0.4 * before)
  data <- data.frame(arm, before, converted)
  adjusted <- quiet(best_fit(data, converted, arm,
    reference = "old", family = "binomial", covariates = before, seed = rep
  ))
  plain <- quiet(best_fit(data, converted, arm,
    reference = "old", family = "binomial", seed = rep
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
utils::write.csv(summary, "inst/validation/conversion-cuped.csv", row.names = FALSE)
print(summary, digits = 3, row.names = FALSE)
