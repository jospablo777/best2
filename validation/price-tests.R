# What does a falling demand curve add to a price test?
#
# Aims. Measure what best_price() gains when it makes the share who buy fall
#   with the price (Dunson & Neelon, 2003), and check that its intervals
#   keep their coverage.
# Data-generating mechanisms. Visitors value the product at lognormal
#   amounts (median 8, log SD 0.8) and 15% of them consider buying at all.
#   Five prices from 6 to 18, unit cost 2, and 300, 1,000 or 5,000 visitors
#   per price.
# Estimand. The share who buy at each price, and the price with the best
#   profit.
# Methods. best_price() with the falling demand and with separate estimates
#   of each price, on the same data.
# Performance measures. Coverage of the 95% HDIs of the shares, mean squared
#   error over that of the separate estimates, and the profit per visitor
#   given up by the chosen price, as a share of the best profit.
# Number of experiments. 2,000 tests per size. The five intervals of a test
#   are averaged first, so the MCSE of the coverage is below 0.5 points.
#
#   Rscript validation/price-tests.R
# Results: inst/validation/price-tests.csv
#
# Depends: R/defaults.R R/price.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

prices <- c(6, 9, 12, 15, 18)
demand <- 0.15 * stats::plnorm(prices, log(8), 0.8, lower.tail = FALSE)
profit <- (prices - 2) * demand

one <- function(i, n) {
  data <- data.frame(
    price = prices, visitors = n, buyers = stats::rbinom(5, n, demand)
  )
  judge <- function(monotone) {
    out <- suppressMessages(best_price(data, price, buyers,
      visitors = visitors, unit_cost = 2, monotone = monotone, draws = 2000
    ))
    c(
      coverage = mean(out$demand_lower <= demand & demand <= out$demand_upper),
      error = mean((out$demand - demand)^2),
      given_up = 1 - profit[prices == attr(out, "best")] / max(profit)
    )
  }
  cbind(falling = judge(TRUE), separate = judge(FALSE))
}

rows <- lapply(c(300, 1000, 5000), function(n) {
  runs <- simplify2array(run_experiments(2000, one, n, n = n))
  do.call(rbind, lapply(c("falling", "separate"), function(name) {
    data.frame(
      visitors = n, estimate = name,
      measure("coverage", mean_mcse(runs["coverage", name, ])),
      measure("relative_error", ratio_mcse(
        runs["error", name, ], runs["error", "separate", ]
      )),
      measure("profit_given_up", mean_mcse(runs["given_up", name, ]))
    )
  }))
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/price-tests.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Dunson, D. B., & Neelon, B. (2003). Bayesian inference on
# order-constrained parameters in generalized linear models. Biometrics,
# 59(2), 286-295. https://doi.org/10.1111/1541-0420.00035
