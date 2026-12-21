# Rates measured on the same units: best_fit(family = "binomial", pair = ).
#
# Aims. Check that the 95% interval of the difference between two rates
#   measured on the same units holds the truth, and that the 95% rule ships a
#   difference on the limit of the ROPE no more often than it should, from 50 to
#   100,000 units and for rates from 50% to 99%. Measure how much narrower the
#   interval is than the one that ignores the pairs.
# Data-generating mechanisms. Each unit has a latent normal value shared by
#   the arms with correlation rho (0, 0.5 or 0.9) and one of its own per arm;
#   an arm gets the unit right when the sum passes the quantile of its rate, so
#   the rates are exact. The reference rate is 50%, 80%, 95% or 99%. The
#   treatment rate is the same (difference 0) or higher by the half-width of
#   the ROPE, the smaller of 1 point and a quarter of the errors of the
#   reference. 50, 200, 1,000, 10,000 and 100,000 units. One more set with
#   three arms (80%, 80% and 81%) checks the contrasts of several arms.
# Estimand. The difference between the rates of the arms.
# Methods. The Dirichlet posterior of the patterns (R/matched-rates.R), and,
#   for the width, independent Beta(1, 1) posteriors that ignore the pairs.
# Performance measures. Coverage of the 95% HDI, the share that misses on each
#   side, the share of ships when the difference is on the limit of the ROPE,
#   the posterior SD over the spread of the estimates, the width of the
#   paired interval over the unpaired one, and the mean number of units on
#   which the two arms differ.
# Number of experiments. 2,000 per cell: the MCSE of a coverage of 95% is 0.5
#   points.
#
#   Rscript validation/matched-rates.R
# Results: inst/validation/matched-rates.csv
#
# Depends: R/matched-rates.R R/family-binomial.R R/decide.R R/fit.R

source("validation/ademp.R")
pkgload::load_all(quiet = TRUE, debug = FALSE)

n_draws <- 4000

# 0/1 answers of each arm on n units.
answers <- function(n, rates, rho) {
  shared <- stats::rnorm(n)
  vapply(rates, function(p) {
    as.numeric(sqrt(rho) * shared + sqrt(1 - rho) * stats::rnorm(n) <
      stats::qnorm(p))
  }, numeric(n))
}

one <- function(i, n, rates, rho, rope) {
  y <- answers(n, rates, rho)
  k <- ncol(y)
  counts <- tabulate(drop(y %*% 2^(seq_len(k) - 1)) + 1, nbins = 2^k)
  draws <- matched_draws(counts, k, n_draws, 4, seed = i)
  out <- list()
  for (j in seq_len(k - 1)) {
    name <- variable_names(k)$difference[j]
    d <- draws[[name]]
    truth <- rates[j + 1] - rates[1]
    limits <- posterior_interval(d)
    # Independent Beta posteriors, which ignore the pairs.
    a <- stats::rbeta(n_draws, 1 + sum(y[, 1]), 1 + n - sum(y[, 1]))
    b <- stats::rbeta(n_draws, 1 + sum(y[, j + 1]), 1 + n - sum(y[, j + 1]))
    apart <- posterior_interval(b - a)
    # Units on which the two arms differ: the only ones that inform the
    # difference.
    discordant <- sum(y[, 1] != y[, j + 1])
    out[[j]] <- c(
      contrast = j, discordant = discordant,
      estimate = stats::median(d), sd = stats::sd(d), truth = truth,
      covered = limits[1] <= truth && truth <= limits[2],
      miss_low = truth < limits[1], miss_high = truth > limits[2],
      ship = mean(d > rope) > 0.95,
      width_ratio = diff(limits) / diff(apart)
    )
  }
  do.call(rbind, out)
}

summarise <- function(runs, cell) {
  runs <- do.call(rbind, runs)
  rows <- lapply(sort(unique(runs[, "contrast"])), function(j) {
    r <- runs[runs[, "contrast"] == j, , drop = FALSE]
    on_limit <- abs(r[1, "truth"] - cell$rope) < 1e-12
    data.frame(
      cell,
      contrast = j, experiments = nrow(r),
      measure("coverage", share_mcse(r[, "covered"] == 1)),
      measure("miss_low", share_mcse(r[, "miss_low"] == 1)),
      measure("miss_high", share_mcse(r[, "miss_high"] == 1)),
      measure(
        "false_ship",
        if (on_limit) share_mcse(r[, "ship"] == 1) else c(value = NA, mcse = NA)
      ),
      measure("spread_ratio", spread_ratio(r[, "estimate"], r[, "sd"])),
      measure("width_ratio", mean_mcse(r[, "width_ratio"])),
      measure("discordant", mean_mcse(r[, "discordant"]))
    )
  })
  do.call(rbind, rows)
}

rows <- list()
seed <- 5100
for (n in c(50, 200, 1000, 10000, 100000)) {
  for (reference in c(0.5, 0.8, 0.95, 0.99)) {
    rope <- min(0.01, (1 - reference) / 4)
    for (rho in c(0, 0.5, 0.9)) {
      for (difference in c(0, rope)) {
        seed <- seed + 1
        cell <- data.frame(
          units = n, reference = reference, difference = difference,
          rho = rho, rope = rope, arms = 2
        )
        runs <- run_experiments(2000, one, seed,
          n = n, rates = c(reference, reference + difference), rho = rho,
          rope = rope
        )
        rows[[length(rows) + 1]] <- summarise(runs, cell)
        message(format(Sys.time(), "%H:%M "), n, " ", reference, " ", rho)
      }
    }
  }
}
# Three arms.
for (n in c(200, 10000)) {
  seed <- seed + 1
  cell <- data.frame(
    units = n, reference = 0.8, difference = 0.01, rho = 0.5, rope = 0.01,
    arms = 3
  )
  runs <- run_experiments(2000, one, seed,
    n = n, rates = c(0.8, 0.8, 0.81), rho = 0.5, rope = 0.01
  )
  rows[[length(rows) + 1]] <- summarise(runs, cell)
}

result <- do.call(rbind, rows)
utils::write.csv(result, "inst/validation/matched-rates.csv",
  row.names = FALSE
)
