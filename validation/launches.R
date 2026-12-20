# Does a list of launches keep its promised share of useless ones?
#
# Aims. Check that the tests launched by best_shrink() with fdr = 0.1 hold
#   at most about 10% whose true effect does not beat the cost, and compare
#   four ways to get the probability behind the rule.
# Data-generating mechanisms. Programs of 60 or 200 tests with normal noise,
#   standard errors between 0.15 and 0.45 and a cost of 0.05. True effects:
#   normal with SD 0.2; 0.2 times a t with 3 degrees of freedom (tails that
#   heavy were found at Bing; Azevedo et al., 2019, p. 44); an exponential
#   with mean 0.2 minus 0.1; sparse, 80% of zeros and the rest normal around
#   0.3 with SD 0.2; and two values, 80% of zeros and the rest 0.5.
# Estimand. The share of launched tests whose true effect is at most the
#   cost, the false discovery rate.
# Methods. Rule `points`: the probability from the nonparametric fit, a few
#   points with mass. `smooth`: from the smooth distribution behind its
#   intervals. `smaller`: the smaller of the two, which the package uses.
#   `t`: effects = "t", the default.
# Performance measures. `false`, the mean share over programs, 0 without
#   launches; launches per program; and `gap`, the mean probability minus
#   the real share among the tests with a probability of 0.7 or more, 0 when
#   honest. Limits in inference-tolerances.csv.
# Number of experiments. 500 programs per cell. The share varies between
#   programs with an SD of about 0.15, so its MCSE is about 0.7 points.
#
#   Rscript validation/launches.R [programs]
# Results: inst/validation/launches.csv
#
# Depends: fit shrink

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
programs <- as.integer(c(commandArgs(trailingOnly = TRUE), 500)[1])

effects <- list(
  normal = function(n) stats::rnorm(n, 0, 0.2),
  tails = function(n) 0.2 * stats::rt(n, 3),
  exponential = function(n) stats::rexp(n, 5) - 0.1,
  sparse = function(n) {
    ifelse(stats::runif(n) < 0.8, 0, stats::rnorm(n, 0.3, 0.2))
  },
  two_values = function(n) ifelse(stats::runif(n) < 0.8, 0, 0.5)
)
cost <- 0.05

one <- function(seed, draw, tests) {
  true <- draw(tests)
  se <- stats::runif(tests, 0.15, 0.45)
  x <- stats::rnorm(tests, true, se)
  fit <- npmle_fit(x, se)
  above <- fit$grid > cost
  points <- npmle_posterior(fit, x, se)
  smooth <- npmle_posterior(smooth_prior(fit, x, se), x, se)
  probability <- list(
    points = rowSums(points[, above, drop = FALSE]),
    smooth = rowSums(smooth[, above, drop = FALSE])
  )
  probability$smaller <- pmin(probability$points, probability$smooth)
  mean <- drop(points %*% fit$grid)
  past <- data.frame(lift = x, se = se)
  student <- suppressMessages(suppressWarnings(best_shrink(past, lift, se,
    cost = cost, fdr = 0.1, seed = seed,
    sampler = best_sampler(
      chains = 2, iter = 1500, warmup = 500, cores = 1, adapt_delta = 0.99
    )
  )))$experiments
  probability$t <- student$p_above_cost
  do.call(rbind, lapply(names(probability), function(name) {
    p <- probability[[name]]
    launched <- if (name == "t") {
      student$launch
    } else {
      launch_rule(mean, p, cost, 0.1)
    }
    sure <- p >= 0.7
    data.frame(
      rule = name, launches = sum(launched),
      false = if (any(launched)) mean(true[launched] <= cost) else 0,
      sure = sum(sure), excess = sum(p[sure] - (true[sure] > cost))
    )
  }))
}

rows <- list()
for (tests in c(60, 200)) {
  for (name in names(effects)) {
    runs <- do.call(rbind, run_experiments(
      programs, one, 1400 + length(rows),
      draw = effects[[name]], tests = tests
    ))
    for (rule in unique(runs$rule)) {
      r <- runs[runs$rule == rule, ]
      rows[[length(rows) + 1]] <- data.frame(
        effects = name, tests = tests, rule = rule, programs = programs,
        measure("false", mean_mcse(r$false)),
        measure("launches", mean_mcse(r$launches)),
        measure("gap", ratio_mcse(r$excess, r$sure))
      )
    }
  }
}
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/launches.csv", row.names = FALSE)
print(results, digits = 2, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
# Empirical Bayes estimation of treatment effects with many A/B tests: An
# overview. AEA Papers and Proceedings, 109, 43-47.
# https://doi.org/10.1257/pandp.20191003
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
