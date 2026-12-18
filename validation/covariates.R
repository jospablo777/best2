# Covariate adjustment under unequal allocation: a Bayesian replication of
# Lin (2013, Table 1, p. 305).
#
# A fixed population of 1,000 subjects (Lin's design, p. 304) is randomized
# many times. For each randomization the difference is estimated without
# covariates and with per-arm slopes, using the normal likelihood because the
# estimand is the difference in means. The study reports the spread of the
# posterior medians across randomizations, next to least squares with and
# without interactions, and the coverage of the 95% intervals for the
# finite-population average treatment effect.
#
# Coverage near 100% is expected here. The model's interval, like the
# sandwich standard error, includes the variance of the unit effects a - b,
# which a fixed population does not contribute across randomizations. With
# effects as heterogeneous as these, nominal 95% intervals for the
# finite-population effect cover more than 95% (Lin, 2013, p. 310).
#
# Run from the package root with an installed build:
#   Rscript validation/covariates.R
# Results: validation/results/covariates.csv

library(best2)

n_reps <- 300
set.seed(2013)
n <- 1000
z <- stats::runif(n, -4, 4)
a <- (exp(z) + exp(z / 2)) / 4 + stats::rnorm(n)
b <- (-exp(z) + exp(z / 2)) / 4 + stats::rnorm(n)
ate <- mean(a - b)
normal <- best_priors(nu = prior_fixed(Inf))
sampler <- best_sampler(cores = 1)

one_randomization <- function(i, n_treated) {
  set.seed(i)
  treated <- seq_len(n) %in% sample.int(n, n_treated)
  data <- data.frame(
    y = ifelse(treated, a, b),
    arm = ifelse(treated, "A", "B"),
    z = z
  )
  quiet <- function(expr) suppressMessages(suppressWarnings(expr))
  unadjusted <- quiet(best_fit(data, y, arm,
    reference = "B", seed = i,
    priors = normal, sampler = sampler
  ))
  adjusted <- quiet(best_fit(data, y, arm,
    reference = "B", covariates = z,
    seed = i, priors = normal, sampler = sampler
  ))
  zc <- z - mean(z)
  t_ind <- as.numeric(treated)
  ols_common <- stats::lm.fit(cbind(1, t_ind, zc), data$y)$coefficients[2]
  ols_interact <- stats::lm.fit(
    cbind(1, t_ind, zc, t_ind * zc),
    data$y
  )$coefficients[2]
  summarise <- function(fit) {
    d <- fit$draws$difference
    q <- stats::quantile(d, c(0.025, 0.975), names = FALSE)
    c(median = stats::median(d), covers = q[1] <= ate && ate <= q[2])
  }
  u <- summarise(unadjusted)
  j <- summarise(adjusted)
  data.frame(
    rep = i, p_treated = n_treated / n,
    unadjusted = u[["median"]], adjusted = j[["median"]],
    covers_unadjusted = u[["covers"]], covers_adjusted = j[["covers"]],
    ols_common = unname(ols_common), ols_interact = unname(ols_interact)
  )
}

apply_fun <- if (requireNamespace("future.apply", quietly = TRUE)) {
  workers <- max(1, parallel::detectCores() - 1)
  # Forked workers inherit the library paths and the loaded package.
  if (parallelly::supportsMulticore()) {
    future::plan(future::multicore, workers = workers)
  } else {
    future::plan(future::multisession, workers = workers)
  }
  function(x, f) future.apply::future_lapply(x, f, future.seed = TRUE)
} else {
  lapply
}

results <- do.call(rbind, lapply(c(750, 500), function(n_treated) {
  do.call(rbind, apply_fun(seq_len(n_reps), function(i) {
    one_randomization(i, n_treated)
  }))
}))

summary <- do.call(rbind, lapply(split(results, results$p_treated), function(r) {
  data.frame(
    p_treated = r$p_treated[1],
    sd_unadjusted = 1000 * stats::sd(r$unadjusted),
    sd_adjusted = 1000 * stats::sd(r$adjusted),
    sd_ols_common = 1000 * stats::sd(r$ols_common),
    sd_ols_interact = 1000 * stats::sd(r$ols_interact),
    coverage_unadjusted = mean(r$covers_unadjusted),
    coverage_adjusted = mean(r$covers_adjusted)
  )
}))
dir.create("validation/results", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(results, "validation/results/covariates.csv", row.names = FALSE)
utils::write.csv(summary, "validation/results/covariates-summary.csv",
  row.names = FALSE
)
dir.create("inst/validation", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(summary, "inst/validation/covariates.csv", row.names = FALSE)
print(summary, row.names = FALSE)
