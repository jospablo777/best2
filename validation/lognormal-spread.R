# How far do lognormal means drift when the spread depends on the covariate?
#
# Aims. Measure the error of the lognormal family, which has one log SD per
#   arm, when the log spread grows with the covariate.
# Data-generating mechanisms. One test of 50,000 users per arm. Log spend is
#   normal with mean 0.5 + 0.3 x and SD 0.5 + 0.4 |x|, and the treatment
#   raises it by 10%.
# Estimand. The mean of each arm.
# Methods. best_fit() with family = "lognormal" and the covariate.
# Performance measures. Relative error of each mean, with the posterior SD
#   of that mean as the size of its random part.
# Number of experiments. One, since the error is a bias that does not vanish
#   with the size (Morris et al., 2019, p. 2089) and is several times its
#   random part.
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
out$relative_error_mcse <- c(
  stats::sd(fit$draws$mu_reference), stats::sd(fit$draws$mu_treatment)
) / out$true_mean
utils::write.csv(out, "inst/validation/lognormal-spread.csv", row.names = FALSE)
print(out, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
