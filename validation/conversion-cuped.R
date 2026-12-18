# Conversions with a covariate: coverage of the 95% interval and the gain in
# width from the linear adjustment, with no true difference. 200 tests of
# 2,000 users per arm; converting before the test raises the chance of
# converting during it from 5% to 45%.
#
#   Rscript validation/conversion-cuped.R
# Results: validation/results/conversion-cuped.csv

devtools::load_all(quiet = TRUE)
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
results <- do.call(rbind, lapply(1:200, one))
dir.create("validation/results", showWarnings = FALSE)
utils::write.csv(results, "validation/results/conversion-cuped.csv",
  row.names = FALSE
)
cat(sprintf(
  "coverage %.3f (MC SE %.3f); median width ratio %.2f\n",
  mean(results$covered), sqrt(0.95 * 0.05 / nrow(results)),
  stats::median(results$width_ratio)
))
