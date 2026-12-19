# Does the value that best_more_data() promises arrive? True differences are
# drawn from a normal prior, a test of 60 rows per arm is fitted, extended by
# 120 rows per arm and fitted again. The realised value is the gain of the
# second decision minus the gain of the first, averaged over 4,000 tests; the
# promised value is the mean of `value`. For normal data the gain uses the
# mean of the true difference given all the data, which is exact here and less
# noisy than the true difference itself and has the same average. Four
# settings: a fit with the prior the effects come from, the default prior,
# t-distributed data with 4 degrees of freedom, and effects half as spread as
# the prior of the fit believes. Units are SDs of the outcome.
#
#   Rscript validation/more-data.R
# Results: inst/validation/more-data.csv
#
# Depends: fit R/more-data.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

settings <- list(
  matching_prior = list(spread = 0.2, prior = 0.2, nu = Inf),
  default_prior = list(spread = 0.2, prior = NULL, nu = Inf),
  heavy_tails = list(spread = 0.2, prior = 0.2, nu = 4),
  prior_too_wide = list(spread = 0.1, prior = 0.2, nu = Inf)
)

one <- function(seed, setting) {
  set.seed(seed)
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

cores <- max(1, parallel::detectCores() - 2)
rows <- lapply(names(settings), function(name) {
  runs <- do.call(rbind, parallel::mclapply(
    seq_len(4000), one,
    setting = settings[[name]], mc.cores = cores
  ))
  data.frame(
    setting = name, regret = mean(runs[, "regret"]),
    promised = mean(runs[, "promised"]), realised = mean(runs[, "realised"]),
    realised_se = stats::sd(runs[, "realised"]) / sqrt(nrow(runs)),
    p_change = mean(runs[, "p_change"]), changed = mean(runs[, "changed"])
  )
})
summary <- do.call(rbind, rows)
summary$z <- (summary$realised - summary$promised) / summary$realised_se
utils::write.csv(summary, "inst/validation/more-data.csv", row.names = FALSE)
print(summary, row.names = FALSE, digits = 3)
