# Are the launches of best_shrink() as good as it says? With fdr = 0.1 the launched tests should include at most 10% whose true
# effect doesn't beat the cost. Each program draws its true effects from a
# known distribution and estimates them with normal noise and standard errors
# between 0.15 and 0.45; the cost is 0.05. Four ways to get the probability
# that a test beats the cost are compared:
#
#   points    effects = "nonparametric", from the fit, a few points with mass
#   smooth    from the smooth distribution behind its intervals
#   smaller   the smaller of the two, which the package uses
#   t         effects = "t", the default
#
# Columns: the share of launched tests that don't beat the cost (`false`), the
# launches per program, and `gap`, the mean probability minus the real share
# among the tests with a probability of 0.7 or more (0 when honest).
#
# Distributions: normal with SD 0.2; 0.2 times a t with 3 degrees of freedom
# (Azevedo et al., 2019, found tails that heavy at Bing); an exponential with
# mean 0.2 minus 0.1; sparse, 80% of zeros and the rest normal around 0.3 with
# SD 0.2; and two values, 80% of zeros and the rest 0.5.
#
#   Rscript validation/launches.R [programs]
# Results: inst/validation/launches.csv
#
# Depends: fit shrink

pkgload::load_all(quiet = TRUE, debug = FALSE)
programs <- as.integer(c(commandArgs(trailingOnly = TRUE), 500)[1])
cores <- max(1, parallel::detectCores() - 2)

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
  set.seed(seed)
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
      chains = 2, iter = 1500, warmup = 500, cores = 1, adapt_delta = 0.95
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
    runs <- do.call(rbind, parallel::mclapply(seq_len(programs), one,
      draw = effects[[name]], tests = tests, mc.cores = cores
    ))
    for (rule in unique(runs$rule)) {
      r <- runs[runs$rule == rule, ]
      rows[[length(rows) + 1]] <- data.frame(
        effects = name, tests = tests, rule = rule, programs = programs,
        false = mean(r$false), launches = mean(r$launches),
        gap = sum(r$excess) / sum(r$sure)
      )
    }
  }
}
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/launches.csv", row.names = FALSE)
print(results, digits = 2, row.names = FALSE)
