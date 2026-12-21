# Revenue with many zeros and a long tail: false positives, power, and what
# best_aa() can say about it.
#
# Aims. Find why tests of revenue call too few differences when there is none,
#   what that costs in power, and which analysis to recommend. Check how to read
#   the p-values of best_aa(), whose splits reuse one data set.
# Data-generating mechanisms. 5,000 visitors per arm. A share of 0%, 50%, 90% or
#   99% spends nothing; the rest spend lognormal amounts with a log SD of 0.5,
#   1.5 or 2.5. The shares and the tails vary apart, which separates their
#   effects. The treatment multiplies the amounts by 1, 1.02, 1.05 or 1.10.
# Estimand. The difference in the mean per visitor, except for the default model
#   without zeros, the Student-t, which compares centers; the same factor moves
#   both.
# Methods, on the same data. `default`: best_fit() without a family, and the
#   family that it recommends when it refuses the data, which it does from 45% of
#   equal values on: "mean", or "hurdle" when one value holds a tenth of the
#   spread and at least 200 values per arm are above zero and look lognormal. `shape`: the family of the data, lognormal without zeros
#   and hurdle with them. `mean`: family = "mean". `welch`: Welch's test.
#   `capped`: Welch's test after both arms are capped at the 99.9th percentile of
#   all the values.
# Performance measures. The share of tests whose 95% equal-tailed interval
#   leaves out zero: false positives with a factor of 1, power with the others.
#   `top_share` is the mean share of the sum of squares that the largest value
#   holds. Second part, `splits`: for 400 data sets per cell, the false
#   positives of best_aa() with 1,000 splits each, their spread between data
#   sets over the spread that 1,000 independent tests would give, and how often
#   best_aa() fails the metric.
# Number of experiments. 2,000 for the false positives: the MCSE of 5% is 0.5
#   points, a fifth of the distance to the limits of 2.5% and 7.5% (Bradley,
#   1978). 500 for each power: the MCSE is at most 2.2 points and the limit of
#   the gap is 10 points (scenario "zeros" of inference-tolerances.csv,
#   committed before the run); the methods see the same data, so the gap between
#   them has less error than that.
#
#   Rscript validation/zeros.R [experiments]
# Results: inst/validation/zeros.csv and inst/validation/zeros-splits.csv
#
# Depends: fit binomial lognormal R/aa.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 2000)[1])
sampler <- best_sampler(cores = 1)

revenue <- function(n, zeros, log_sd, lift = 1) {
  lift * (stats::runif(n) >= zeros) * stats::rlnorm(n, 3, log_sd)
}
cells <- expand.grid(zeros = c(0, 0.5, 0.9, 0.99), log_sd = c(0.5, 1.5, 2.5))

# False positives and power -----------------------------------------------------

one <- function(i, zeros, log_sd, lift) {
  n <- 5000
  y <- c(revenue(n, zeros, log_sd), revenue(n, zeros, log_sd, lift))
  data <- data.frame(g = rep(c("a", "b"), each = n), y = y)
  calls <- function(...) {
    fit <- quiet(best_fit(data, y, g,
      reference = "a", sampler = sampler, seed = i, ...
    ))
    abs(mean(fit$draws$difference > 0) - 0.5) > 0.475
  }
  welch <- function(y) {
    stats::t.test(y[seq_len(n)], y[n + seq_len(n)])$p.value < 0.05
  }
  mean_family <- calls(family = "mean")
  c(
    default = tryCatch(
      calls(),
      best2_error_point_mass = function(e) {
        if (e$family == "mean") mean_family else calls(family = e$family)
      }
    ),
    shape = calls(family = if (zeros == 0) "lognormal" else "hurdle"),
    mean = mean_family, welch = welch(y),
    capped = welch(pmin(y, stats::quantile(y, 0.999))),
    top_share = max((y - mean(y))^2) / sum((y - mean(y))^2)
  )
}

methods <- c("default", "shape", "mean", "welch", "capped")
rows <- list()
for (j in seq_len(nrow(cells))) {
  for (lift in c(1, 1.02, 1.05, 1.1)) {
    count <- if (lift == 1) experiments else ceiling(experiments / 4)
    runs <- do.call(rbind, run_experiments(count, one, 500 + length(rows),
      zeros = cells$zeros[j], log_sd = cells$log_sd[j], lift = lift
    ))
    rows[[length(rows) + 1]] <- do.call(rbind, lapply(methods, function(m) {
      interval <- share_interval(runs[, m])
      data.frame(
        zeros = cells$zeros[j], log_sd = cells$log_sd[j], lift = lift - 1,
        method = m, experiments = count,
        measure("called", share_mcse(runs[, m])), lower = interval[1],
        upper = interval[2], measure("top_share", mean_mcse(runs[, "top_share"]))
      )
    }))
    message(sprintf(
      "zeros %.2f  log SD %.1f  lift %.2f  %s", cells$zeros[j],
      cells$log_sd[j], lift - 1,
      paste(methods, sprintf("%.3f", colMeans(runs)[methods]), collapse = "  ")
    ))
  }
}
utils::write.csv(do.call(rbind, rows), "inst/validation/zeros.csv",
  row.names = FALSE
)

# Splits of one data set --------------------------------------------------------

split_one <- function(i, zeros, log_sd) {
  aa <- quiet(best_aa(
    data.frame(y = revenue(10000, zeros, log_sd)), y,
    n_sims = 1000, seed = i
  ))
  c(
    rate = aa$false_positive_rate, binomial = aa$binomial_p < 0.01,
    uniform = aa$uniformity_p < 0.01
  )
}
splits <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
  runs <- do.call(rbind, run_experiments(
    ceiling(experiments / 5), split_one, 600 + j,
    zeros = cells$zeros[j], log_sd = cells$log_sd[j]
  ))
  rate <- mean_mcse(runs[, "rate"])
  data.frame(
    cells[j, ],
    data_sets = nrow(runs), splits = 1000,
    measure("rate", rate), smallest_rate = min(runs[, "rate"]),
    largest_rate = max(runs[, "rate"]),
    measure("spread_over_independent", empirical_se(runs[, "rate"]) /
      sqrt(rate[["value"]] * (1 - rate[["value"]]) / 1000)),
    measure("fails_binomial", share_mcse(runs[, "binomial"])),
    measure("fails_uniform", share_mcse(runs[, "uniform"])),
    measure("fails", share_mcse(runs[, "binomial"] | runs[, "uniform"]))
  )
}))
utils::write.csv(splits, "inst/validation/zeros-splits.csv", row.names = FALSE)
print(splits[, !grepl("_mcse", names(splits))], digits = 3, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Bradley, J. V. (1978). Robustness? British Journal of Mathematical and
# Statistical Psychology, 31(2), 144-152.
# https://doi.org/10.1111/j.2044-8317.1978.tb00581.x
