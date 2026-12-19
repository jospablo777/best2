# Price tests with a known demand curve. Visitors value the product at
# lognormal amounts (median 8, log SD 0.8) and 15% of them consider buying at
# all; five prices from 6 to 18, unit cost 2, 300 to 5,000 visitors per price,
# 2,000 tests per size. best_price() with the falling demand is compared with
# separate estimates of each price: coverage of the 95% HDIs of the
# share who buy, mean squared error of the shares, and the profit per visitor
# given up by the chosen price, as a share of the best profit.
#
#   Rscript validation/price-tests.R
# Results: inst/validation/price-tests.csv
#
# Depends: R/defaults.R R/price.R

pkgload::load_all(quiet = TRUE, debug = FALSE)

prices <- c(6, 9, 12, 15, 18)
demand <- 0.15 * stats::plnorm(prices, log(8), 0.8, lower.tail = FALSE)
profit <- (prices - 2) * demand

one <- function(seed, n) {
  set.seed(seed)
  data <- data.frame(
    price = prices, visitors = n, buyers = stats::rbinom(5, n, demand)
  )
  measure <- function(monotone) {
    out <- suppressMessages(best_price(data, price, buyers,
      visitors = visitors, unit_cost = 2, monotone = monotone, draws = 2000
    ))
    c(
      coverage = mean(out$demand_lower <= demand & demand <= out$demand_upper),
      error = mean((out$demand - demand)^2),
      given_up = 1 - profit[prices == attr(out, "best")] / max(profit)
    )
  }
  cbind(falling = measure(TRUE), separate = measure(FALSE))
}

cores <- max(1, parallel::detectCores() - 2)
rows <- lapply(c(300, 1000, 5000), function(n) {
  runs <- simplify2array(
    parallel::mclapply(1:2000, one, n = n, mc.cores = cores)
  )
  means <- apply(runs, c(1, 2), mean)
  data.frame(
    visitors = n, estimate = colnames(means),
    coverage = means["coverage", ],
    relative_error = means["error", ] / means["error", "separate"],
    profit_given_up = means["given_up", ]
  )
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/price-tests.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE, digits = 3)
