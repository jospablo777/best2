# What stays of an effect once the novelty has gone?
#
# Aims. Check the two numbers of best_exposure() for tests whose effect
#   changes with the days of use: the mean of the days that look settled,
#   and the lasting effect of a model in which the first impression fades.
# Data-generating mechanisms. Tests of 15 days with 1,000 units per arm,
#   whose days correlate 0.5. The lasting effect is 0.1; the first
#   impression is 0, 0.3, 0.9 or -0.5 and halves every 1, 2, 3 or 5 days.
#   The daily differences are drawn from their normal distribution, which is
#   what the means of that many units have.
# Estimand. The lasting effect.
# Methods. settling_day() with the mean from that day on (settled_*), and
#   lasting_effect() (lasting_*).
# Performance measures. Coverage of the 95% intervals (`settled`,
#   `lasting`), median width, bias (`*_error`), and `withheld`, the share of
#   tests where the fit check, at the 1% level, leaves the lasting effect
#   out. Coverage and bias of the lasting effect are those of the tests that
#   show it.
# Number of experiments. 2,000 per cell: the MCSE of a coverage of 95% is
#   0.5 points.
#
#   Rscript validation/exposure.R [tests]
# Results: inst/validation/exposure.csv
#
# Depends: R/defaults.R R/exposure.R R/check-stability.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
tests <- as.integer(c(commandArgs(trailingOnly = TRUE), 2000)[1])
days <- 0:14
covariance <- (0.5 + 0.5 * diag(length(days))) * 2 * 2 / 1000
root <- chol(covariance)
truth <- 0.1

one <- function(i, half, first) {
  estimate <- drop(
    truth + first * 0.5^(days / half) + stats::rnorm(length(days)) %*% root
  )
  from <- settling_day(estimate, covariance, seq_along(days))
  span <- if (is.na(from)) NULL else from:length(days)
  settled <- if (is.null(span)) {
    c(NA, NA, NA)
  } else {
    center <- mean(estimate[span])
    half_width <- stats::qnorm(0.975) *
      sqrt(sum(covariance[span, span])) / length(span)
    c(abs(center - truth) < half_width, 2 * half_width, center - truth)
  }
  stays <- lasting_effect(estimate, covariance, days)$effect
  if (is.null(stays)) {
    return(c(settled, NA, NA, NA))
  }
  c(
    settled,
    stays$lower <= truth && truth <= stays$upper, stays$upper - stays$lower,
    stays$estimate - truth
  )
}

settings <- rbind(
  data.frame(first = 0, half_life = 1),
  expand.grid(first = c(0.3, 0.9, -0.5), half_life = c(1, 2, 3, 5))
)
rows <- lapply(seq_len(nrow(settings)), function(i) {
  runs <- do.call(rbind, run_experiments(tests, one, 3100 + i,
    half = settings$half_life[i], first = settings$first[i]
  ))
  colnames(runs) <- c(
    "settled", "settled_width", "settled_error",
    "lasting", "lasting_width", "lasting_error"
  )
  known <- function(name) runs[!is.na(runs[, name]), name]
  data.frame(
    first_impression = settings$first[i],
    half_life = if (settings$first[i] == 0) NA else settings$half_life[i],
    tests = tests, measure("settled", share_mcse(known("settled"))),
    measure("lasting", share_mcse(known("lasting"))),
    measure("withheld", share_mcse(is.na(runs[, "lasting"]))),
    measure("settled_width", quantile_mcse(known("settled_width"))),
    measure("lasting_width", quantile_mcse(known("lasting_width"))),
    measure("settled_error", mean_mcse(known("settled_error"))),
    measure("lasting_error", mean_mcse(known("lasting_error")))
  )
})
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/exposure.csv", row.names = FALSE)
print(results, digits = 2, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
