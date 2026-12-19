# Lognormal outcomes with a covariate whose log spread grows with |x|: the
# lognormal family assumes one log SD per arm, so its means, averaged over
# the covariates, drift from the arm means. One large test of 50,000 users
# per arm, where sampling error is small next to the drift.
#
#   Rscript validation/lognormal-spread.R
# Results: inst/validation/lognormal-spread.csv
#
# Depends: fit lognormal

pkgload::load_all(quiet = TRUE, debug = FALSE)
set.seed(4)
n <- 50000
arm <- rep(c("old", "new"), each = n)
x <- stats::rnorm(2 * n)
spread <- 0.5 + 0.4 * abs(x)
spend <- exp(0.5 + 0.3 * x + stats::rnorm(2 * n) * spread) *
  ifelse(arm == "new", 1.1, 1)
data <- data.frame(arm, x, spend)
truth <- mean(exp(0.5 + 0.3 * x + spread^2 / 2))
fit <- suppressMessages(best_fit(data, spend, arm,
  reference = "old", family = "lognormal", covariates = x, seed = 1
))
means <- c(
  stats::median(fit$draws$mu_reference),
  stats::median(fit$draws$mu_treatment)
)
out <- data.frame(
  arm = c("old", "new"),
  true_mean = truth * c(1, 1.1),
  sample_mean = as.numeric(tapply(spend, arm, mean)[c("old", "new")]),
  fitted_mean = means
)
out$relative_error <- out$fitted_mean / out$true_mean - 1
utils::write.csv(out, "inst/validation/lognormal-spread.csv", row.names = FALSE)
print(out, row.names = FALSE)
