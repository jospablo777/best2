# Means of values with a long tail when the treatment changes them.
#
# Aims. Measure on which side the interval of a comparison of means misses when
#   the treatment multiplies skewed values, and choose the share of the spread in
#   one value from which best_fit(family = "mean") says it (defaults$long_tail).
# Data-generating mechanisms. Two arms of equal size. A share of the visitors
# buys
#   and spends a lognormal amount, with log SDs of 0.8, 1.5 and 2.5. The treatment
#   multiplies the amounts by 1 / 1.6, 1, 1.2 or 1.6, so it also spreads them.
# Estimand. The difference in the mean per visitor.
# Methods. Welch's interval, which the normal model of family = "mean" gives in
#   samples of these sizes; the scenario "revenue_sparse_mean" of
#   validation/inference.R repeats one cell with fits. tail_share() with limits
#   of 0.1, 0.2 and 0.3.
# Performance measures. Shares of 95% intervals entirely below and above the
# true
#   difference (`miss_low`, `miss_high`, 2.5% each when the interval is right);
#   the share of tests with the message at each limit (`told_10`, `told_20`,
#   `told_30`); `silent_miss`, the share of misses among the tests without the
#   message at the limit of the package, empty with fewer than 100 of them; and
#   `skewness`, how often another rule rings, the one of mean_skewness() with the
#   spread of each arm, which was left out because it rings without an effect.
# Number of experiments. 10,000 per cell: the MCSE of 2.5% is 0.16 points.
#
#   Rscript validation/mean-tail.R [experiments]
# Results: inst/validation/mean-tail.csv
#
# Depends: R/defaults.R R/mean-shape.R R/simulate.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 10000)[1])

cells <- data.frame(
  rows = c(2000, 50000, 5000, 5000, 20000, 5000),
  buyers = c(0.1, 0.1, 0.1, 0.05, 0.01, 0.1),
  log_sd = c(0.8, 0.8, 1.5, 1.5, 1.5, 2.5)
)
cells <- merge(cells, data.frame(factor = c(1 / 1.6, 1, 1.2, 1.6)))

# The skewness of the standardized difference, each arm with its own spread.
own_skewness <- function(y) {
  z <- unlist(lapply(y, function(v) (v - mean(v)) / stats::sd(v)))
  scale <- vapply(y, stats::sd, 0)
  n <- lengths(y)
  unname(mean(z^3) * diff(scale^3 / n^2) / sum(scale^2 / n)^1.5)
}

one <- function(cell) {
  data <- best_simulate("revenue",
    n = cell$rows, lift = cell$factor - 1, buyers = cell$buyers,
    log_sd = cell$log_sd
  )
  y <- split(data$y, data$arm)
  error <- diff(vapply(y, mean, 0)) - attr(data, "truth")$difference[2]
  z <- error / sqrt(sum(vapply(y, stats::var, 0) / lengths(y)))
  limit <- stats::qnorm(0.975)
  z <- unname(z)
  c(
    low = z < -limit, high = z > limit,
    share = max(tail_share(data$y, data$arm, names(y))),
    skewed = abs(own_skewness(y)) > mean_skewness_limit
  )
}

results <- do.call(rbind, lapply(seq_len(nrow(cells)), function(k) {
  runs <- do.call(rbind, run_experiments(
    experiments, function(i) one(cells[k, ]), 900 + k
  ))
  share <- runs[, "share"]
  missed <- runs[, "low"] + runs[, "high"]
  silent <- share < defaults$long_tail
  data.frame(
    cells[k, ],
    experiments = nrow(runs),
    measure("miss_low", share_mcse(runs[, "low"])),
    measure("miss_high", share_mcse(runs[, "high"])),
    measure("told_10", share_mcse(share >= 0.1)),
    measure("told_20", share_mcse(share >= 0.2)),
    measure("told_30", share_mcse(share >= 0.3)),
    measure("skewness", share_mcse(runs[, "skewed"])),
    measure("silent_miss", if (sum(silent) < 100) {
      c(value = NA, mcse = NA)
    } else {
      share_mcse(missed[silent])
    })
  )
}))
utils::write.csv(results, "inst/validation/mean-tail.csv", row.names = FALSE)
print(results, digits = 2, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
