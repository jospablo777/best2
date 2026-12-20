# Decisions on the edge, and the Monte Carlo error of what a fit prints.
#
# Aims. Check the message that a decision is unstable: best_decide() says it when
#   a probability is within two Monte Carlo standard errors of its threshold
#   (decision_mcse_band in R/defaults.R). Measure how much the limits of the
#   intervals move with another seed, since Kruschke (2021, p. 1286) asks for
#   10,000 effective draws for the limits of an HDI and the default sampler has
#   4,000 draws.
# Data-generating mechanisms. 20 data sets of two normal arms of 100 rows whose
#   difference is 0.3 SD. Each one is fitted once with 100,000 draws, which gives
#   the ROPE limit where the posterior probability of "better" is exactly p, and
#   then 100 times with the default sampler and other seeds.
# Estimand. The decision and the limits that a fit without Monte Carlo error
#   would give.
# Methods. best_decide() with p = 0.93, 0.94, 0.945, 0.95, 0.955, 0.96 and 0.97,
#   and both intervals of best_effects().
# Performance measures. `flagged`, the share of fits with the message;
#   `changes`, the share of pairs of seeds with different decisions; `unseen`,
#   the share of pairs with different decisions where neither fit had the
#   message. `limits`: the SD of the two limits over the seeds, in posterior
#   SDs. The MCSEs are over the 20 data sets.
# Number of experiments. 2,000 fits. At p = 0.95 the message should come in 95%
#   of them, and its share has an MCSE of about 0.5 points (scenario "stability"
#   of inference-tolerances.csv).
#
#   Rscript validation/stability.R
# Results: inst/validation/stability.csv and
# inst/validation/stability-limits.csv
#
# Depends: fit R/decide.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
options(best2.peeking = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
probabilities <- c(0.93, 0.94, 0.945, 0.95, 0.955, 0.96, 0.97)

one <- function(i, seeds = 100) {
  data <- data.frame(
    g = rep(c("a", "b"), each = 100),
    y = c(stats::rnorm(100), stats::rnorm(100, 0.3))
  )
  fit <- function(sampler, seed) {
    quiet(best_fit(data, y, g, reference = "a", sampler = sampler, seed = seed))
  }
  exact <- fit(best_sampler(iter = 26000, warmup = 1000, cores = 1), 999)
  # P(difference > limit) is p at these limits, moved to be above 0.
  limits <- stats::quantile(exact$draws$difference, 1 - probabilities,
    names = FALSE
  )
  shift <- 1 - min(limits)
  fits <- lapply(seq_len(seeds), function(s) {
    f <- fit(best_sampler(cores = 1), s)
    f$draws$difference <- f$draws$difference + shift
    f
  })
  edges <- vapply(limits + shift, function(limit) {
    seen <- vapply(fits, function(f) {
      unstable <- FALSE
      decision <- withCallingHandlers(
        best_decide(f, rope = limit)$decision,
        message = function(m) {
          if (inherits(m, "best2_message_decision_unstable")) {
            unstable <<- TRUE
          }
          rlang::cnd_muffle(m)
        }
      )
      c(decision == "better", unstable)
    }, logical(2))
    pairs <- utils::combn(seeds, 2)
    differ <- seen[1, pairs[1, ]] != seen[1, pairs[2, ]]
    quiet_pair <- !seen[2, pairs[1, ]] & !seen[2, pairs[2, ]]
    c(mean(seen[2, ]), mean(differ), mean(differ & quiet_pair))
  }, numeric(3))
  sd <- stats::sd(exact$draws$difference)
  move <- vapply(c("hdi", "eti"), function(kind) {
    at <- vapply(fits, function(f) {
      compute_interval(f$draws$difference, 0.95, kind)
    }, numeric(2))
    mean(apply(at, 1, stats::sd)) / sd
  }, numeric(1))
  list(edges = edges, move = move)
}
runs <- run_experiments(20, one, 80)
edges <- simplify2array(lapply(runs, `[[`, "edges"))
results <- do.call(rbind, lapply(seq_along(probabilities), function(k) {
  data.frame(
    probability = probabilities[k], data_sets = length(runs), seeds = 100,
    measure("flagged", mean_mcse(edges[1, k, ])),
    measure("changes", mean_mcse(edges[2, k, ])),
    measure("unseen", mean_mcse(edges[3, k, ]))
  )
}))
utils::write.csv(results, "inst/validation/stability.csv", row.names = FALSE)
print(results, digits = 3, row.names = FALSE)
move <- do.call(rbind, lapply(runs, `[[`, "move"))
limits <- do.call(rbind, lapply(colnames(move), function(kind) {
  data.frame(
    interval = kind, draws = 4000,
    measure("sd_of_limit", mean_mcse(move[, kind]))
  )
}))
utils::write.csv(limits, "inst/validation/stability-limits.csv",
  row.names = FALSE
)
print(limits, digits = 3, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. Nature Human
# Behaviour, 5, 1282-1291. https://doi.org/10.1038/s41562-021-01177-7
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Burkner, P.-C. (2021).
# Rank-normalization, folding, and localization: An improved R-hat for assessing
# convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
