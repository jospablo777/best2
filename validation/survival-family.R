# Times to an event: coverage of the 95% intervals of the difference in
# restricted mean survival time (RMST) and in survival at the horizon, next
# to the Kaplan-Meier RMST with a grouped jackknife SE on the same data; the
# width of the Bayesian interval over the Kaplan-Meier one; and how often
# the censoring check warns when both arms are censored alike. Units join
# the test at uniform times, so their follow-up varies. 1,000 tests per
# scenario, horizon 30.
#
#   Rscript validation/survival-family.R
# Results: validation/scratch/survival-family.csv (one row per test) and
# inst/validation/survival-family.csv (one row per scenario).
#
# Depends: survival R/defaults.R R/check.R R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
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

one <- function(name, rep) {
  s <- scenarios[[name]]
  set.seed(11000 + rep)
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
    horizon = horizon, seed = rep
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

reps <- 1000
results <- do.call(rbind, lapply(names(scenarios), function(name) {
  do.call(rbind, parallel::mclapply(
    seq_len(reps), function(rep) one(name, rep),
    mc.cores = max(1, parallel::detectCores() - 2)
  ))
}))
dir.create("validation/scratch", showWarnings = FALSE)
utils::write.csv(results, "validation/scratch/survival-family.csv",
  row.names = FALSE
)
summary <- do.call(rbind, lapply(split(results, results$scenario), function(r) {
  data.frame(
    scenario = r$scenario[1],
    tests = nrow(r),
    coverage = mean(r$covered),
    survival_coverage = mean(r$survival_covered),
    km_coverage = mean(r$km_covered),
    mc_se = sqrt(0.95 * 0.05 / nrow(r)),
    median_width_ratio = stats::median(r$width_ratio),
    censoring_flags = mean(r$censoring_flag),
    converged = mean(r$converged),
    median_seconds = stats::median(r$seconds)
  )
}))
summary <- summary[match(names(scenarios), summary$scenario), ]
utils::write.csv(summary, "inst/validation/survival-family.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE)

# References ----------------------------------------------------------------
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
