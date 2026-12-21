# Does the value that best_more_data() promises arrive?
#
# Aims. Check the expected value of more rows against the value that they
#   bring.
# Data-generating mechanisms. The true difference is drawn from a normal
#   prior, a test of 60 rows per arm is fitted, extended by 120 rows per arm
#   and fitted again. Four settings: a fit with the prior that the effects
#   come from, the default prior, t-distributed data with 4 degrees of
#   freedom, and effects half as spread as the prior of the fit believes.
#   Units are SDs of the outcome.
# Estimand. The gain of the second decision minus the gain of the first.
# Methods. best_more_data() on the first fit. The realised gain of normal
#   data uses the mean of the true difference given all the data, which is
#   exact here, has the same average as the true difference and less noise.
# Performance measures. Mean promised and realised value, and the share of
#   decisions that change against the promised share. `z` is the realised
#   minus the promised value over the MCSE of their difference.
# Number of experiments. 4,000 tests per setting, so the MCSE of the
#   realised value is about 2% of the spread of the effects.
#
#   Rscript validation/more-data.R
# Results: inst/validation/more-data.csv
#
# Depends: fit R/more-data.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

settings <- list(
  matching_prior = list(spread = 0.2, prior = 0.2, nu = Inf),
  default_prior = list(spread = 0.2, prior = NULL, nu = Inf),
  heavy_tails = list(spread = 0.2, prior = 0.2, nu = 4),
  prior_too_wide = list(spread = 0.1, prior = 0.2, nu = Inf)
)

one <- function(seed, setting) {
  true <- stats::rnorm(1, 0, setting$spread)
  noise <- function(n) {
    if (is.infinite(setting$nu)) stats::rnorm(n) else stats::rt(n, setting$nu)
  }
  data <- function(n) {
    data.frame(
      arm = rep(c("old", "new"), each = n),
      y = c(noise(n), noise(n) + true)
    )
  }
  # The prior is stated in outcome units; the scaling is fixed so that it
  # stays the same in both fits.
  priors <- if (is.null(setting$prior)) {
    best_priors()
  } else {
    best_priors(effect = prior_normal(0, setting$prior))
  }
  fit_to <- function(d) {
    quiet(best_fit(d, y, arm,
      reference = "old", priors = priors, seed = seed,
      scaling = list(center = 0, scale = 1),
      sampler = best_sampler(chains = 2, iter = 2000, warmup = 500, cores = 1)
    ))
  }
  first <- data(60)
  fit <- fit_to(first)
  more <- best_more_data(fit, rows = 240)
  all <- rbind(first, data(120))
  second <- fit_to(all)
  gain <- if (is.infinite(setting$nu)) {
    means <- tapply(all$y, all$arm, mean)
    noise_variance <- 2 / 180
    shrink <- setting$spread^2 / (setting$spread^2 + noise_variance)
    shrink * (means[["new"]] - means[["old"]])
  } else {
    true
  }
  ship <- function(f) mean(f$draws$difference) > 0
  c(
    promised = more$value, regret = attr(more, "regret"),
    realised = gain * (ship(second) - ship(fit)),
    p_change = more$p_change, changed = ship(second) != ship(fit)
  )
}

rows <- lapply(seq_along(settings), function(i) {
  runs <- do.call(rbind, run_experiments(
    4000, one, 800 + i,
    setting = settings[[i]]
  ))
  gap <- bias_mcse(runs[, "realised"], runs[, "promised"])
  data.frame(
    setting = names(settings)[i], tests = nrow(runs),
    measure_columns(runs[, c(
      "regret", "promised", "realised", "p_change", "changed"
    )]),
    z = gap[["value"]] / gap[["mcse"]]
  )
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/more-data.csv", row.names = FALSE)
print(summary, row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
