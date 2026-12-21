# Do the intervals of times to an event hold the truth for any hazard?
#
# Aims. Check the intervals of family = "survival" for hazards that its
#   model of pieces does not contain exactly.
# Data-generating mechanisms. Seven scenarios with a horizon of 30:
#   exponential times with and without a difference, a hazard that rises
#   slowly or steeply, gamma frailty under a constant effect on every unit
#   (Koenker & Gu, 2026, p. 144), 100 units per arm, and heavy censoring.
#   Units join at uniform times, so their follow-up varies.
# Estimand. The difference in restricted mean survival time up to the
#   horizon, and the difference in survival at the horizon.
# Methods. best_fit() with defaults, and the Kaplan-Meier restricted mean
#   with a grouped jackknife SE on the same data.
# Performance measures. Coverage of the three 95% intervals, the median
#   ratio of widths, and how often the censoring check warns although both
#   arms are censored alike.
# Number of experiments. 1,000 per scenario: the MCSE of a coverage of 95%
#   is 0.7 points, a third of the distance to the limit of 92.5%.
#
#   Rscript validation/survival-family.R
# Results: inst/validation/survival-family.csv, one row per scenario.
#
# Depends: survival R/defaults.R R/check.R R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
horizon <- 30

# Each scenario gives the survival function of each arm and a sampler of
# event times; `follow` bounds the uniform follow-up of each unit.
weibull <- function(scale, shape) {
  list(
    survival = function(t) exp(-(t / scale)^shape),
    draw = function(n) stats::rweibull(n, shape, scale)
  )
}
# Gamma frailty with mean 1 and variance d on a Weibull hazard scaled by r:
# S(t) = (1 + d r A(t))^(-1 / d) with A(t) = (t / scale)^shape (Koenker &
# Gu, 2026, p. 144, example 8.1).
frailty <- function(scale, shape, r, d) {
  list(
    survival = function(t) (1 + d * r * (t / scale)^shape)^(-1 / d),
    draw = function(n) {
      theta <- stats::rgamma(n, 1 / d, 1 / d)
      # Inverse of the cumulative hazard theta r (t / scale)^shape.
      scale * (stats::rexp(n) / (theta * r))^(1 / shape)
    }
  )
}

scenarios <- list(
  exponential = list(
    n = 1000, arms = list(weibull(32, 1), weibull(40, 1)),
    follow = c(10, 60)
  ),
  no_difference = list(
    n = 1000, arms = list(weibull(32, 1), weibull(32, 1)),
    follow = c(10, 60)
  ),
  rising_hazard = list(
    n = 1000, arms = list(weibull(30, 1.5), weibull(34, 1.5)),
    follow = c(10, 60)
  ),
  # The hazard rises steeply, so most events come near the horizon: the case
  # where a hazard constant over pieces of the window failed.
  steep_hazard = list(
    n = 5000, arms = list(weibull(44, 4), weibull(47, 4)),
    follow = c(10, 60)
  ),
  frailty = list(n = 1000, arms = list(
    frailty(25, 1.2, 1, 1), frailty(25, 1.2, 0.8, 1)
  ), follow = c(10, 60)),
  small = list(
    n = 100, arms = list(weibull(32, 1), weibull(40, 1)),
    follow = c(10, 60)
  ),
  heavy_censoring = list(
    n = 1000, arms = list(weibull(32, 1), weibull(40, 1)),
    follow = c(2, 35)
  )
)

truth <- function(s) {
  rmst <- vapply(s$arms, function(a) {
    stats::integrate(a$survival, 0, horizon, rel.tol = 1e-10)$value
  }, numeric(1))
  at <- vapply(s$arms, function(a) a$survival(horizon), numeric(1))
  c(rmst = rmst[2] - rmst[1], survival = at[2] - at[1])
}

sampler <- best_sampler(cores = 1)

one <- function(rep, name) {
  s <- scenarios[[name]]
  arm <- rep(c("old", "new"), each = s$n)
  event_time <- c(s$arms[[1]]$draw(s$n), s$arms[[2]]$draw(s$n))
  followed <- stats::runif(2 * s$n, s$follow[1], s$follow[2])
  data <- data.frame(
    arm = arm, time = pmin(event_time, followed),
    event = event_time <= followed
  )
  started <- Sys.time()
  fit <- quiet(best_fit(data, time, arm,
    reference = "old", family = "survival", event = event,
    horizon = horizon, seed = rep, sampler = sampler
  ))
  seconds <- as.numeric(Sys.time() - started, units = "secs")
  target <- truth(s)
  rmst <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
  surv <- stats::quantile(fit$draws$survival_difference, c(0.025, 0.975))
  classical <- quiet(best_frequentist(fit, data))
  km <- classical[classical$method == "Kaplan-Meier RMST", ]
  censoring <- check_censoring(fit)
  data.frame(
    scenario = name, rep = rep,
    covered = rmst[1] <= target[["rmst"]] && target[["rmst"]] <= rmst[2],
    survival_covered = surv[1] <= target[["survival"]] &&
      target[["survival"]] <= surv[2],
    km_covered = km$lower <= target[["rmst"]] && target[["rmst"]] <= km$upper,
    width_ratio = unname(diff(rmst)) / (km$upper - km$lower),
    censoring_flag = censoring$status == "warning",
    converged = isTRUE(fit$diagnostics$converged),
    seconds = seconds
  )
}

results <- do.call(rbind, lapply(seq_along(scenarios), function(j) {
  do.call(rbind, run_experiments(
    1000, one, 11000 + j,
    name = names(scenarios)[j]
  ))
}))
summary <- do.call(rbind, lapply(split(results, results$scenario), function(r) {
  data.frame(
    scenario = r$scenario[1],
    tests = nrow(r),
    measure("coverage", share_mcse(r$covered)),
    measure("survival_coverage", share_mcse(r$survival_covered)),
    measure("km_coverage", share_mcse(r$km_covered)),
    measure("median_width_ratio", quantile_mcse(r$width_ratio)),
    measure("censoring_flags", share_mcse(r$censoring_flag)),
    measure("converged", share_mcse(r$converged)),
    median_seconds = stats::median(r$seconds)
  )
}))
summary <- summary[match(names(scenarios), summary$scenario), ]
utils::write.csv(summary, "inst/validation/survival-family.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and
# duals. Cambridge University Press.
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
