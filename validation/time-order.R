# Rows in the order of time: months before a date against the months after it.
#
# Aims. Measure what a season, a trend and the likeness of neighbouring months do
#   to a before-and-after comparison, how often the checks see it, and how often
#   they warn when the order does no harm.
# Data-generating mechanisms. Monthly series of 72 or 144 values with an SD of 1
#   around their pattern and no effect at any date: independent values, with a
#   yearly wave of 1.2 SD, with an autocorrelation of 0.3 or 0.6, with 0.6 and
#   the wave, with a rise of 0.33 SD per year, and with 0.6 in arms that take
#   turns at random. All but the last are cut in two halves. `placebo`: series
#   of 168 months compared at month 145, 24 months on each side.
# Estimand. The difference between the halves, 0 for a stationary series.
# Methods. best_fit() and best_assumptions(time = ) on the 95% HDI, the test of
#   Ljung and Box with 12 lags at the 1% level on the residuals, for comparison,
#   and best_placebo() with its default of up to 20 dates.
# Performance measures. How often the HDI leaves out zero; how often each check
#   warns; the widening that the check of the order gives (median) and the one
#   needed: the SD of the estimates over the mean posterior SD; how often the
#   placebos end in a warning.
# Number of experiments. 1,000 series per cell for the checks and 400 for the
#   placebos: the MCSE of a false warning of 5% is 0.7 and 1.1 points (scenario
#   "time_order" of inference-tolerances.csv). A pilot with t tests and other
#   seeds chose the levels of the rules.
#
#   Rscript validation/time-order.R
# Results: inst/validation/time-order.csv
#
# Depends: fit R/time.R R/placebo.R R/independence.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)

months <- function(n) seq(as.Date("2000-01-01"), by = "month", length.out = n)
alike <- function(n, r) {
  if (r == 0) {
    return(stats::rnorm(n))
  }
  x <- stats::arima.sim(list(ar = r), n, n.start = 100)
  as.numeric(x) * sqrt(1 - r^2)
}
series <- function(kind, n) {
  at <- seq_len(n)
  wave <- 1.2 * sin(2 * pi * at / 12)
  switch(kind,
    independent = alike(n, 0), season = alike(n, 0) + wave,
    "autocorrelation 0.3" = alike(n, 0.3),
    "autocorrelation 0.6" = alike(n, 0.6),
    "autocorrelation 0.6, season" = alike(n, 0.6) + wave,
    trend = alike(n, 0) + 0.33 * at / 12,
    "autocorrelation 0.6, arms in turns" = alike(n, 0.6)
  )
}

checks_one <- function(i, kind, n) {
  y <- series(kind, n)
  turns <- grepl("turns", kind)
  arm <- rep(c("before", "after"), each = n / 2)
  data <- data.frame(y = y, arm = if (turns) sample(arm) else arm)
  data$month <- months(n)
  fit <- quiet(best_fit(data, y, arm,
    reference = "before", sampler = sampler, seed = i
  ))
  limits <- posterior_interval(fit$draws$difference)
  rows <- best_assumptions(fit, data, time = month)
  status <- function(pattern) {
    found <- rows$status[grepl(pattern, rows$assumption)]
    length(found) == 1 && found == "warning"
  }
  parts <- time_parts(data$month, "month")
  widening <- sqrt(max(0, time_effect(
    y, data$arm, parts$index, time_bandwidth(parts$count, parts$season)
  )$effect))
  residual <- y - stats::ave(y, data$arm)
  c(
    limits[1] > 0 || limits[2] < 0, status("^Rows close"),
    status("no trend"), status("same time"),
    stats::Box.test(residual, 12, "Ljung-Box")$p.value < 0.01, widening,
    stats::median(fit$draws$difference), stats::sd(fit$draws$difference)
  )
}

placebo_one <- function(i, kind) {
  n <- 168
  data <- data.frame(y = series(kind, n), month = months(n))
  tried <- quiet(best_placebo(data, y, month, data$month[145],
    window = 24, sampler = sampler, seed = i
  ))
  c(placebo_verdict(tried)$fails, mean(tried$leaves_out_zero[tried$placebo]))
}

none <- c(value = NA, mcse = NA)
results <- list()
kinds <- c(
  "independent", "season", "autocorrelation 0.3", "autocorrelation 0.6",
  "autocorrelation 0.6, season", "trend", "autocorrelation 0.6, arms in turns"
)
cells <- expand.grid(kind = kinds, n = c(72, 144), stringsAsFactors = FALSE)
for (j in seq_len(nrow(cells))) {
  runs <- do.call(rbind, run_experiments(1000, checks_one, 700 + j,
    kind = cells$kind[j], n = cells$n[j]
  ))
  estimates <- runs[, 7]
  stationary <- cells$kind[j] != "trend"
  results[[j]] <- data.frame(
    part = "checks", cells[j, ], experiments = nrow(runs),
    measure("leaves_out_zero", share_mcse(runs[, 1])),
    measure("order", share_mcse(runs[, 2])),
    measure("trend", share_mcse(runs[, 3])),
    measure("same_time", share_mcse(runs[, 4])),
    measure("ljung_box", share_mcse(runs[, 5])),
    widening = stats::median(runs[, 6]),
    needed = if (stationary) stats::sd(estimates) / mean(runs[, 8]) else NA,
    measure("placebo", none), placebos_out = NA
  )
}
for (kind in c("independent", "season", "autocorrelation 0.6", "trend")) {
  runs <- do.call(rbind, run_experiments(400, placebo_one,
    730 + match(kind, kinds),
    kind = kind
  ))
  results[[length(results) + 1]] <- data.frame(
    part = "placebo", kind = kind, n = 168, experiments = nrow(runs),
    measure("leaves_out_zero", none), measure("order", none),
    measure("trend", none), measure("same_time", none),
    measure("ljung_box", none), widening = NA, needed = NA,
    measure("placebo", share_mcse(runs[, 1])), placebos_out = mean(runs[, 2])
  )
}
results <- do.call(rbind, results)
utils::write.csv(results, "inst/validation/time-order.csv", row.names = FALSE)
print(results[, !grepl("_mcse", names(results))], digits = 2, row.names = FALSE)
