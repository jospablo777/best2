# Deciding by expected value, next to the rule of the ROPE.
#
# Aims. Measure what a program of tests gains when it acts on the expected value
#   (best_decide(cost = )) and when it acts on the zone of the ROPE, and check
#   that the stated regret is the one that happens.
# Data-generating mechanisms. Tests with normal outcomes, an SD of 1 and 100 to
#   1,000,000 rows per arm. The true effects come from N(0, 0.1^2) or from a t
#   with 3 degrees of freedom and the same SD (`population`), or are all 0, or
#   all equal to the cost (`fixed`). A change costs 0.05 per row, which is also
#   the limit of the ROPE.
# Estimands. The gain per row of the program: the true effect less the cost for
#   the tests that act, and 0 for the others.
# Methods. `zone`: act when P(effect > 0.05) is above 95%. `value, flat`: act when
#   the posterior mean under a flat prior is above the cost. `value, prior`: the
#   same with the normal prior of the population. `best`: act when the true
#   effect is above the cost, the most that any rule can gain. The posteriors
#   are normal, which is what best_fit() gives with these sizes, and the regret
#   is the closed form of the one in best_decide(), which test-decide.R compares.
# Performance measures. Mean gain, the share of `best` that a rule reaches, the
#   share of tests that act, and `regret_ratio`, the mean stated regret over the
#   mean realised one.
# Number of experiments. 1,000,000 tests per cell: the MCSE of the gain is below
#   0.0001.
#
#   Rscript validation/expected-value.R
# Results: inst/validation/expected-value.csv
#
# Depends: R/decide.R

source("validation/ademp.R")

experiments <- 1e6
cost <- 0.05
spread <- 0.1
draw_effects <- list(
  "population, normal" = function(n) stats::rnorm(n, 0, spread),
  "population, t" = function(n) stats::rt(n, 3) / sqrt(3) * spread,
  "fixed, none" = function(n) rep(0, n),
  "fixed, at the cost" = function(n) rep(cost, n)
)

# Expected loss of the better action, from the normal posterior of the net gain
# (Raiffa & Schlaifer, 1961).
stated_regret <- function(mean, sd) {
  z <- abs(mean) / sd
  sd * (stats::dnorm(z) - z * stats::pnorm(-z))
}

set.seed(2027)
results <- list()
for (effects in names(draw_effects)) {
  for (rows in 10^(2:6)) {
    truth <- draw_effects[[effects]](experiments)
    error <- sqrt(2 / rows)
    estimate <- stats::rnorm(experiments, truth, error)
    weight <- spread^2 / (spread^2 + error^2)
    posterior <- list(
      flat = list(mean = estimate, sd = error),
      prior = list(mean = weight * estimate, sd = sqrt(weight) * error)
    )
    best <- pmax(truth - cost, 0)
    rules <- list(
      zone = stats::pnorm((estimate - cost) / error) > 0.95,
      "value, flat" = posterior$flat$mean > cost,
      "value, prior" = posterior$prior$mean > cost
    )
    for (rule in names(rules)) {
      act <- rules[[rule]]
      gain <- mean_mcse(act * (truth - cost))
      used <- posterior[[sub("value, ", "", rule)]]
      regret <- mean(best - act * (truth - cost))
      results[[length(results) + 1]] <- data.frame(
        effects = effects, rows = rows, rule = rule, experiments = experiments,
        gain = gain[["value"]], gain_mcse = gain[["mcse"]],
        share_of_best = if (mean(best) > 0) {
          gain[["value"]] / mean(best)
        } else {
          NA
        },
        acts = mean(act), acts_mcse = share_mcse(act)[["mcse"]],
        regret = regret,
        regret_ratio = if (is.null(used) || regret == 0) {
          NA
        } else {
          mean(stated_regret(used$mean - cost, used$sd)) / regret
        }
      )
    }
  }
}
results <- do.call(rbind, results)
print(results, row.names = FALSE, digits = 3)
utils::write.csv(results, "inst/validation/expected-value.csv", row.names = FALSE)

# References -------------------------------------------------------------------
#
# Raiffa, H., & Schlaifer, R. (1961). Applied statistical decision theory.
# Division of Research, Graduate School of Business Administration, Harvard
# University.
