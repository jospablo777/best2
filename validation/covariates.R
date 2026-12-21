# Covariate adjustment with unequal arms: a Bayesian replication of Lin
# (2013, Table 1, p. 305).
#
# Aims. Check that one slope per arm keeps its precision when the arms have
#   different sizes, where one common slope loses it.
# Data-generating mechanisms. Lin's design (p. 304): a fixed population of
#   1,000 subjects with covariate z, uniform on (-4, 4), and potential
#   outcomes (exp(z) + exp(z/2)) / 4 and (-exp(z) + exp(z/2)) / 4 plus
#   standard normal noise. The random part is the assignment, with 750 or
#   500 subjects treated.
# Estimand. The average effect on the 1,000 subjects. The interval of best2
#   is about the population they come from, which adds the variance of the
#   unit effects and, since the slopes differ, that of the mean of z (Lin,
#   2013, p. 307, remark vi). Coverage for the 1,000 subjects must therefore
#   be above 95%.
# Methods. best_fit() without and with the covariate, normal likelihood (the
#   estimand is a mean); least squares with a common slope and with one
#   slope per arm.
# Performance measures. The empirical SE of each estimate (times 1,000, as
#   Lin gives it) and the coverage of the 95% intervals.
# Number of experiments. 1,000 assignments per cell. The MCSE of an
#   empirical SE is SE / sqrt(2 (n - 1)), 2.2% of it (Morris et al., 2019,
#   Table 6); the two regressions differ by a factor of two.
#
#   Rscript validation/covariates.R
# Results: inst/validation/covariates.csv
#
# Depends: fit

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

n_reps <- 1000
set.seed(2013)
n <- 1000
z <- stats::runif(n, -4, 4)
a <- (exp(z) + exp(z / 2)) / 4 + stats::rnorm(n)
b <- (-exp(z) + exp(z / 2)) / 4 + stats::rnorm(n)
ate <- mean(a - b)
normal <- best_priors(nu = prior_fixed(Inf))
sampler <- best_sampler(cores = 1)

one_randomization <- function(i, n_treated) {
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

results <- do.call(rbind, lapply(c(750, 500), function(n_treated) {
  do.call(rbind, run_experiments(
    n_reps, one_randomization, n_treated,
    n_treated = n_treated
  ))
}))

summary <- do.call(rbind, lapply(split(results, results$p_treated), function(r) {
  data.frame(
    p_treated = r$p_treated[1], experiments = nrow(r),
    measure("sd_unadjusted", 1000 * empirical_se(r$unadjusted)),
    measure("sd_adjusted", 1000 * empirical_se(r$adjusted)),
    measure("sd_ols_common", 1000 * empirical_se(r$ols_common)),
    measure("sd_ols_interact", 1000 * empirical_se(r$ols_interact)),
    measure("coverage_unadjusted", share_mcse(r$covers_unadjusted)),
    measure("coverage_adjusted", share_mcse(r$covers_adjusted))
  )
}))
utils::write.csv(summary, "inst/validation/covariates.csv", row.names = FALSE)
print(summary, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Lin, W. (2013). Agnostic notes on regression adjustments to experimental
# data: Reexamining Freedman's critique. Annals of Applied Statistics, 7(1),
# 295-318. https://doi.org/10.1214/12-AOAS583
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
