# How much of a decision comes from the prior?
#
# Aims. Show the rate of wrong ships as a function of the place and the width of
#   the prior on the difference, the power that each prior buys or costs, and
#   how often the answer of best_decide() would not hold for a skeptical reader.
# Data-generating mechanisms. Normal outcomes with an SD of 1, 50, 400 or 2,000
#   rows per arm and a ROPE of 0.2. The true difference is 0.2, the limit of the
#   ROPE, where shipping is an error, or 0.4.
# Estimand. The probability that the test ships.
# Methods. The rule of best_decide(): ship when the posterior gives more than
#   95% to a difference above 0.2. Normal priors with mean 0, 0.2 or 0.4 and SDs
#   of 0.1 to 2.5. The default of best_fit() is mean 0 and 2.5 SDs, the one that
#   rstanarm gives to coefficients (Gabry & Goodrich, 2026). The skeptical
#   reader has mean 0 and an SD of 0.2 (best_prior_guide()).
# Performance measures. All exact: with a normal prior and a known SD the test
#   ships when the estimate passes one value, and the estimate is normal.
#   `false_ship` and `power` are its probability at 0.2 and at 0.4.
#   `skeptic_disagrees` is the share of ships at 0.4 that the skeptical prior
#   leaves undecided.
# Number of experiments. None, so no Monte Carlo error. validation/plans.R
#   measures three of these cells by simulation with the t model and heavy
#   tails.
#
#   Rscript validation/prior-decision.R
# Results: inst/validation/prior-decision.csv
#
# Depends: R/decide.R R/defaults.R

limit <- 0.2
# Smallest estimate that ships.
needed <- function(mean, sd, se, threshold = 0.95) {
  variance <- 1 / (1 / se^2 + 1 / sd^2)
  center <- limit + stats::qnorm(threshold) * sqrt(variance)
  se^2 * (center / variance - mean / sd^2)
}
cells <- expand.grid(
  prior_sd = c(0.1, 0.2, 0.5, 1, 2.5), prior_mean = c(0, 0.2, 0.4),
  rows_per_arm = c(50, 400, 2000)
)
se <- sqrt(2 / cells$rows_per_arm)
cut <- needed(cells$prior_mean, cells$prior_sd, se)
skeptic <- needed(0, limit, se)
ships <- function(truth, cut) {
  stats::pnorm(cut, truth, se, lower.tail = FALSE)
}
results <- data.frame(
  cells[c("rows_per_arm", "prior_mean", "prior_sd")],
  false_ship = ships(limit, cut), power = ships(0.4, cut),
  skeptic_disagrees = 1 - ships(0.4, pmax(cut, skeptic)) / ships(0.4, cut)
)
utils::write.csv(results, "inst/validation/prior-decision.csv",
  row.names = FALSE
)
print(results, digits = 2, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Gabry, J., & Goodrich, B. (2026). Prior distributions for rstanarm models.
# https://mc-stan.org/rstanarm/articles/priors.html
