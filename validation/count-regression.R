# Why counts with covariates are not fitted with a negative binomial regression.
#
# Aims. Show the size of the error of averaging a regression over the covariate
#   when its mean model is not the one of the data.
# Data-generating mechanisms. One test of 200,000 units per arm. The count of
#   before the test is negative binomial (mean 2, dispersion 1) and the mean of
#   the outcome grows linearly with it, while the regressions are log-linear.
#   The treatment raises every mean by 10%.
# Estimand. The difference in mean counts for the units of the test.
# Methods. Negative binomial and Poisson regression, averaged over the covariate
#   of all the units; the means of the arms.
# Performance measures. Relative error of the fitted means against the means of
#   the arms.
# Number of experiments. One, since the question is a bias that does not vanish
#   with the size (Morris et al., 2019, p. 2089). With 200,000 units the
#   standard error of each mean is below 0.5% of it.
#
#   Rscript validation/count-regression.R
# Results: inst/validation/count-regression.csv
#
# Depends: validation/count-regression.R

simulate <- function(n) {
  arm <- rep(c("old", "new"), each = n)
  pre <- stats::rnbinom(2 * n, mu = 2, size = 1)
  mu <- ifelse(arm == "new", 1.1, 1) * 1.2 * (1 + pre) / 3
  data.frame(arm, pre, orders = stats::rnbinom(2 * n, mu = mu, size = 1.5))
}

set.seed(3)
large <- simulate(200000)
truth <- 0.1 * 1.2 * mean(1 + large$pre) / 3
averaged <- function(model) {
  vapply(c("old", "new"), function(a) {
    rows <- large[large$arm == a, ]
    fit <- if (model == "negative binomial") {
      MASS::glm.nb(orders ~ pre, data = rows)
    } else {
      stats::glm(orders ~ pre, family = stats::poisson(), data = rows)
    }
    mean(stats::predict(fit, newdata = large, type = "response"))
  }, numeric(1))
}
arm_means <- tapply(large$orders, large$arm, mean)[c("old", "new")]
results <- do.call(rbind, lapply(
  c("negative binomial", "Poisson"),
  function(model) {
    means <- averaged(model)
    data.frame(
      check = paste("averaged", model, "regression"),
      old = means[["old"]], new = means[["new"]],
      difference = means[["new"]] - means[["old"]],
      relative_to_arm_means = mean(means / arm_means) - 1
    )
  }
))
results <- rbind(results, data.frame(
  check = "arm means", old = arm_means[["old"]], new = arm_means[["new"]],
  difference = diff(arm_means), relative_to_arm_means = 0
))
results$truth <- truth

results$mcse <- vapply(c(1, 1, 1), function(i) {
  # Standard error of the relative mean of the arms, the same for every row.
  spread <- tapply(large$orders, large$arm, stats::sd) / sqrt(200000)
  mean(spread / tapply(large$orders, large$arm, mean)) / sqrt(2)
}, numeric(1))
utils::write.csv(results, "inst/validation/count-regression.csv",
  row.names = FALSE
)
print(results, digits = 3, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
