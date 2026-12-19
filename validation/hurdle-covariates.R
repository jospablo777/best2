# Revenue per visitor with zeros and a pre-period covariate. Each visitor has
# a value that drives both the chance of buying and the basket, in the test
# and in the period before it, so past revenue predicts revenue. 200 tests
# of 3,000 visitors per arm with no difference. For the linear adjustment
# (best_fit(family = "hurdle", covariates = )) the study gives the coverage
# of the 95% interval and its width against two fits without covariates:
# the normal model of the revenue (what the adjustment improves on) and the
# hurdle model (the parametric fit of the same data).
#
#   Rscript validation/hurdle-covariates.R
# Results: inst/validation/hurdle-covariates.csv
#
# Depends: fit lognormal

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

period <- function(value) {
  buys <- stats::runif(length(value)) < stats::plogis(-1 + 1.5 * value)
  buys * stats::rlnorm(length(value), 3.5 + 0.8 * value, 0.6)
}

one <- function(rep) {
  set.seed(7000 + rep)
  n <- 3000
  value <- stats::rnorm(2 * n)
  data <- data.frame(
    arm = rep(c("old", "new"), each = n),
    before = period(value),
    spend = period(value)
  )
  adjusted <- quiet(best_fit(data, spend, arm,
    reference = "old", family = "hurdle", covariates = before, seed = rep
  ))
  linear <- quiet(best_fit(data, spend, arm,
    reference = "old", priors = best_priors(nu = prior_fixed(Inf)),
    seed = rep
  ))
  hurdle <- quiet(best_fit(data, spend, arm,
    reference = "old", family = "hurdle", seed = rep
  ))
  width <- function(fit) {
    unname(diff(stats::quantile(fit$draws$difference, c(0.025, 0.975))))
  }
  a <- stats::quantile(adjusted$draws$difference, c(0.025, 0.975))
  data.frame(
    rep = rep,
    covered = a[1] <= 0 && a[2] >= 0,
    ratio_linear = width(adjusted) / width(linear),
    ratio_hurdle = width(adjusted) / width(hurdle),
    correlation = stats::cor(data$before, data$spend)
  )
}
results <- do.call(rbind, lapply(1:200, one))
summary <- data.frame(
  tests = nrow(results),
  coverage = mean(results$covered),
  mc_se = sqrt(0.95 * 0.05 / nrow(results)),
  median_correlation = stats::median(results$correlation),
  width_vs_linear = stats::median(results$ratio_linear),
  width_vs_hurdle = stats::median(results$ratio_hurdle)
)
utils::write.csv(summary, "inst/validation/hurdle-covariates.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE)
