# The main inference test: experiments with a known truth, analysed with the
# defaults that a user gets.
#
# Aims. Check the intervals, the error rate of the decision, the bias and
#   the stated uncertainty of every family at sizes that a planned test has.
# Data-generating mechanisms. The scenarios below, drawn with
#   best_simulate(): every family, unequal arms, 15 rows per arm, four arms,
#   a covariate, and revenue with 95% and 99% of zeros. The lifts are about
#   two to three standard errors, the size that a planned test looks for.
#   `wrong_model` is a negative control, the t model for revenue, and must
#   miss the truth.
# Estimand. The true difference in means, or in centers for the Student-t
#   model.
# Methods. best_fit() with the family of the data and the defaults.
# Performance measures. `coverage` of the 95% HDI; `miss_low` and
#   `miss_high`, the shares of equal-tailed intervals entirely below and
#   above the truth; `false_ship`, the share with P(difference > truth)
#   above 0.95, which is the rate of wrong ships when the true effect lies
#   on the ROPE limit; `bias_ratio`, the mean error of the posterior median
#   over its spread; `spread_ratio`, the mean posterior SD over the
#   empirical SE; `converged`, the share of fits that passed the limits of
#   R-hat and ESS (Vehtari et al., 2021, pp. 671-672). With four arms the
#   three differences of one experiment are averaged first.
# Number of experiments. 2,000 per scenario: the MCSE is 0.5 points for a
#   coverage of 95% and 0.35 for a tail of 2.5%, and the limits are 2.5 and
#   1.25 points away (inference-tolerances.csv, committed before the run).
#
#   Rscript validation/inference.R [experiments] [scenarios...]
# Results: inst/validation/inference.csv, one row per scenario, and
# inst/validation/inference-answers.csv, the posterior of one experiment per
# scenario, which the tests fit again to notice a changed model. Naming
# scenarios runs only those and updates their rows.
#
# Depends: fit binomial count lognormal survival R/simulate.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

arguments <- commandArgs(trailingOnly = TRUE)
experiments <- as.integer(c(arguments, 2000)[1])
fit_arguments <- list(
  skewed = list(family = "lognormal"),
  revenue = list(family = "hurdle"),
  conversion = list(family = "binomial"),
  orders = list(family = "count"),
  retention = list(
    outcome = quote(time), family = "survival", event = quote(event),
    horizon = 30
  ),
  before_after = list(covariates = quote(before))
)

# Scenario of best_simulate(), units per arm and true lift. Lifts are about
# two to three standard errors, the size that a planned test looks for.
scenarios <- list(
  normal = list("normal", n = 500, lift = 0.03),
  unequal = list("normal", n = c(1600, 400), lift = 0.03),
  small = list("normal", n = 15, lift = 0.075),
  heavy_tails = list("heavy_tails", n = 500, lift = 0.03),
  outliers = list("outliers", n = 500, lift = 0.04),
  skewed = list("skewed", n = 500, lift = 0.15),
  revenue = list("revenue", n = 5000, lift = 0.15),
  # The same revenue with no shape assumed.
  revenue_mean = list("revenue", n = 5000, lift = 0.15),
  # Few buyers and a long tail, the hardest case for a mean.
  revenue_sparse = list("revenue",
    n = 20000, lift = 0.6, buyers = 0.01, log_sd = 1.5
  ),
  revenue_sparse_mean = list("revenue",
    n = 20000, lift = 0.6, buyers = 0.01, log_sd = 1.5
  ),
  conversion = list("conversion", n = 5000, lift = 0.15),
  orders = list("orders", n = 1000, lift = 0.15),
  retention = list("retention", n = 1000, lift = 0.2),
  before_after = list("before_after", n = 500, lift = 0.02),
  four_arms = list("conversion",
    n = 4000, lift = c(0, 0.1, 0.2),
    arms = c("a", "b", "c", "d")
  ),
  wrong_model = list("revenue",
    n = 1000, lift = 0.2, buyers = 0.9, log_sd = 1.2
  )
)

fit_one <- function(name, seed) {
  s <- scenarios[[name]]
  data <- do.call(best_simulate, c(s, seed = seed))
  arguments <- switch(name,
    wrong_model = list(),
    revenue_mean = ,
    revenue_sparse_mean = list(family = "mean"),
    fit_arguments[[s[[1]]]]
  )
  fit <- suppressMessages(suppressWarnings(do.call(best_fit, utils::modifyList(
    list(
      data = data, outcome = quote(y), group = quote(arm),
      sampler = best_sampler(cores = 1), seed = seed
    ),
    arguments %||% list()
  ))))
  list(fit = fit, truth = attr(data, "truth")$difference[-1])
}

one <- function(seed, name) {
  x <- fit_one(name, seed)
  do.call(rbind, lapply(seq_along(x$truth), function(k) {
    draws <- contrast_draws(x$fit, k)$difference
    truth <- x$truth[k]
    hdi <- compute_interval(draws, 0.95, "hdi")
    below <- mean(draws < truth)
    c(
      experiment = seed, contrast = k, covered = hdi[1] <= truth && truth <= hdi[2],
      below = below, error = stats::median(draws) - truth,
      sd = stats::sd(draws), converged = x$fit$diagnostics$converged
    )
  }))
}

# `runs` has one row per contrast and experiment.
summarise_runs <- function(name, runs) {
  per_experiment <- function(x) tapply(x, runs[, "experiment"], mean)
  # The spread of the estimates is taken within each contrast, whose true
  # differences are not the same. The MCSE of the averages over contrasts is
  # that of one contrast, its upper limit.
  contrasts <- split(as.data.frame(runs), runs[, "contrast"])
  average <- function(one) {
    rowMeans(vapply(contrasts, one, numeric(2)))
  }
  data.frame(
    scenario = name, experiments = experiments,
    measure("coverage", mean_mcse(per_experiment(runs[, "covered"]))),
    measure("miss_low", mean_mcse(per_experiment(runs[, "below"] > 0.975))),
    measure("miss_high", mean_mcse(per_experiment(runs[, "below"] < 0.025))),
    measure("false_ship", mean_mcse(per_experiment(runs[, "below"] < 0.05))),
    measure("bias_ratio", average(function(r) standard_bias(r$error))),
    measure("spread_ratio", average(function(r) spread_ratio(r$error, r$sd))),
    measure("converged", mean_mcse(per_experiment(runs[, "converged"])))
  )
}

# Puts new rows in the place of the old ones of the same scenario.
update_rows <- function(new, path) {
  old <- if (file.exists(path)) utils::read.csv(path)
  if (!identical(names(old), names(new))) old <- NULL
  both <- rbind(old[!old$scenario %in% new$scenario, ], new)
  both <- both[both$scenario %in% names(scenarios), ]
  both <- both[order(match(both$scenario, names(scenarios))), ]
  utils::write.csv(both, path, row.names = FALSE)
}

wanted <- if (length(arguments) > 1) arguments[-1] else names(scenarios)
results <- NULL
for (name in wanted) {
  runs <- do.call(rbind, run_experiments(
    experiments, one, 1,
    name = name
  ))
  results <- rbind(results, summarise_runs(name, runs))
  print(results[nrow(results), ], row.names = FALSE, digits = 3)
}
update_rows(results, "inst/validation/inference.csv")

answers <- do.call(rbind, lapply(wanted, function(name) {
  fit <- fit_one(name, seed = 1)$fit
  draws <- contrast_draws(fit, 1)$difference
  data.frame(
    scenario = name, mean = mean(draws), sd = stats::sd(draws),
    mcse = posterior::mcse_mean(draws)
  )
}))
update_rows(answers, "inst/validation/inference-answers.csv")

limits <- utils::read.csv("inst/validation/inference-tolerances.csv")
for (i in seq_len(nrow(results))) {
  for (q in intersect(names(results), limits$quantity)) {
    row <- limits[limits$quantity == q &
      limits$scenario == results$scenario[i], ]
    if (nrow(row) == 0 && results$scenario[i] != "wrong_model") {
      row <- limits[limits$quantity == q & limits$scenario == "all", ]
    }
    value <- results[[q]][i]
    if (nrow(row) == 1 && (value < row$lower || value > row$upper)) {
      cat(
        "OUTSIDE:", results$scenario[i], q, signif(value, 3), "not in",
        row$lower, "to", row$upper, "\n"
      )
    }
  }
}

# References -------------------------------------------------------------------
#
# Bradley, J. V. (1978). Robustness? British Journal of Mathematical and
# Statistical Psychology, 31(2), 144-152.
# https://doi.org/10.1111/j.2044-8317.1978.tb00581.x
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Burkner, P.-C.
# (2021). Rank-normalization, folding, and localization: An improved R-hat
# for assessing convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
