# The choice of the ROPE and of the rule.
#
# Aims. Show how the decisions change with the width of the ROPE, and compare
#   the default rule of best_decide(), the posterior probability of each zone,
#   with the rule of Kruschke (2018), which asks the 95% highest density
#   interval to lie in one zone: their error rates, and whether the answer
#   depends on the scale of the effect.
# Data-generating mechanisms. `errors`: normal outcomes with an SD of 1 and 400
#   rows per arm, ROPEs of 0.1, 0.2 and 0.3, and a true difference on the limit
#   of the ROPE, where every decision is an error on one side, and of 0, where
#   the arms are equivalent. `scale`: conversions of 5% against 6.5% with 1,000
#   visitors per arm, whose effect has a skewed posterior. `examples`: the data
#   sets of the package, with ROPEs from 0 to 1 SD of the outcome.
# Estimand. The decision.
# Methods. best_fit() with the defaults; best_decide() with rule = "rope" and
#   "hdi_rope". For `scale`, the HDI rule with a ROPE of 5% on the ratio of the
#   rates and with the same ROPE on its logarithm.
# Performance measures. Share of each decision, and the share of data sets where
#   the two scales give different decisions. The probability rule gives the same
#   answer on both scales by construction, since a zone holds the same draws.
# Number of experiments. 2,000 per cell: the MCSE of 5% is 0.5 points, a fifth
#   of the distance to the limit of 7.5% (scenario "rope" of
#   inference-tolerances.csv).
#
#   Rscript validation/rope.R
# Results: inst/validation/rope.csv and inst/validation/rope-examples.csv
#
# Depends: fit binomial R/decide.R R/data.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
options(best2.peeking = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)

# Error rates ------------------------------------------------------------------

one <- function(i, rope, difference) {
  data <- data.frame(g = rep(c("a", "b"), each = 400), y = c(
    stats::rnorm(400), stats::rnorm(400, difference)
  ))
  fit <- quiet(best_fit(data, y, g,
    reference = "a", rope = rope, sampler = sampler, seed = i
  ))
  c(
    rope = quiet(best_decide(fit))$decision,
    hdi_rope = quiet(best_decide(fit, rule = "hdi_rope"))$decision
  )
}
cells <- rbind(
  expand.grid(rope = c(0.1, 0.2, 0.3), at = "limit"),
  expand.grid(rope = c(0.1, 0.2, 0.3), at = "zero")
)
errors <- do.call(rbind, lapply(seq_len(nrow(cells)), function(j) {
  truth <- if (cells$at[j] == "limit") cells$rope[j] else 0
  runs <- do.call(rbind, run_experiments(2000, one, 70 + j,
    rope = cells$rope[j], difference = truth
  ))
  do.call(rbind, lapply(colnames(runs), function(rule) {
    data.frame(
      part = "errors", rule = rule, rope = cells$rope[j], difference = truth,
      experiments = nrow(runs),
      measure("better", share_mcse(runs[, rule] == "better")),
      measure("equivalent", share_mcse(runs[, rule] == "equivalent")),
      measure("changes_with_scale", c(value = NA, mcse = NA))
    )
  }))
}))

# The same question on two scales ----------------------------------------------

zone <- function(draws, limits) {
  hdi <- compute_interval(draws, 0.95, "hdi")
  if (hdi[1] > limits[2]) {
    "better"
  } else if (hdi[2] < limits[1]) {
    "worse"
  } else if (hdi[1] >= limits[1] && hdi[2] <= limits[2]) {
    "equivalent"
  } else {
    "undecided"
  }
}
two_scales <- function(i) {
  data <- data.frame(
    g = c("a", "b"), n = 1000, y = stats::rbinom(2, 1000, c(0.05, 0.065))
  )
  draws <- quiet(best_fit(data, y, g,
    reference = "a", trials = n, family = "binomial", sampler = sampler,
    seed = i
  ))$draws
  ratio <- draws$mu_treatment / draws$mu_reference
  c(
    ratio = zone(ratio, c(0.95, 1.05)),
    log_ratio = zone(log(ratio), log(c(0.95, 1.05)))
  )
}
runs <- do.call(rbind, run_experiments(2000, two_scales, 79))
scales <- data.frame(
  part = "scale", rule = "hdi_rope", rope = 0.05, difference = 0.015,
  experiments = nrow(runs),
  measure("better", share_mcse(runs[, "ratio"] == "better")),
  measure("equivalent", share_mcse(runs[, "ratio"] == "equivalent")),
  measure(
    "changes_with_scale", share_mcse(runs[, "ratio"] != runs[, "log_ratio"])
  )
)
results <- rbind(errors, scales)
utils::write.csv(results, "inst/validation/rope.csv", row.names = FALSE)
print(results[, !grepl("_mcse", names(results))], digits = 3, row.names = FALSE)

# Example data -----------------------------------------------------------------

examples <- list(
  smart_drug = quiet(best_fit(smart_drug, iq, group, seed = 1)),
  checkout = quiet(best_fit(checkout, minutes, arm,
    better = "lower", seed = 1
  )),
  "checkout, with covariate" = quiet(best_fit(checkout, minutes, arm,
    covariates = minutes_before, better = "lower", seed = 1
  ))
)
sds <- c(
  stats::sd(smart_drug$iq), stats::sd(checkout$minutes),
  stats::sd(checkout$minutes)
)
curves <- do.call(rbind, Map(function(name, fit, sd) {
  do.call(rbind, lapply(seq(0.01, 1, by = 0.01), function(width) {
    rope <- width * sd
    d <- quiet(best_decide(fit, rope = rope))
    hdi <- quiet(best_decide(fit, rope = rope, rule = "hdi_rope"))
    data.frame(
      data = name, width_sd = width, rope = rope, below = d$p_lower,
      inside = d$p_inside, above = d$p_higher, decision = d$decision,
      skeptical = d$skeptical, hdi_decision = hdi$decision
    )
  }))
}, names(examples), examples, sds))
utils::write.csv(curves, "inst/validation/rope-examples.csv", row.names = FALSE)

# References -------------------------------------------------------------------
#
# Kruschke, J. K. (2018). Rejecting or accepting parameter values in Bayesian
# estimation. Advances in Methods and Practices in Psychological Science, 1(2),
# 270-280. https://doi.org/10.1177/2515245918771304
#
# Schwaferts, P., & Augustin, T. (2020). Bayesian decisions using regions of
# practical equivalence (ROPE): Foundations (Technical Report No. 235).
# Department of Statistics, LMU Munich. https://epub.ub.uni-muenchen.de/74222/
