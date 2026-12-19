# The main inference test: experiments with a known truth, analysed with the
# defaults that a user gets. For each scenario, 2,000 experiments are drawn
# with best_simulate(), fitted, and compared with the truth:
#
#   coverage      share of 95% HDIs that hold the true difference
#   miss_low      share of 95% equal-tailed intervals entirely below the truth
#   miss_high     share entirely above it
#   false_ship    share with P(difference > truth) above 0.95: the rate of
#                 wrong ships when the true effect lies on the ROPE limit
#   bias_ratio    mean error of the posterior median over its spread
#   spread_ratio  mean posterior SD over the real spread of the medians
#   converged     share of fits that passed the sampler checks
#
# With 2,000 experiments a coverage near 95% has a Monte Carlo standard error
# of 0.5 points (Morris et al., 2019). The limits are in
# inst/validation/inference-tolerances.csv and were written before the run.
# `wrong_model` is a negative control and must miss the truth.
#
#   Rscript validation/inference.R [experiments] [scenarios...]
# Naming scenarios runs only those and updates their rows.
# Results: inst/validation/inference.csv, one row per scenario, and
# inst/validation/inference-answers.csv, the posterior of one experiment per
# scenario, which the tests fit again to notice a changed model.
#
# Depends: fit binomial count lognormal survival R/simulate.R

pkgload::load_all(quiet = TRUE, debug = FALSE)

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
    revenue_mean = list(family = "mean"),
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
      contrast = k, covered = hdi[1] <= truth && truth <= hdi[2],
      below = below, error = stats::median(draws) - truth,
      sd = stats::sd(draws), converged = x$fit$diagnostics$converged
    )
  }))
}

summarise_runs <- function(name, runs) {
  # The spread of the estimates is taken within each contrast, whose true
  # differences are not the same.
  spread <- tapply(runs[, "error"], runs[, "contrast"], stats::sd)
  spread <- spread[as.character(runs[, "contrast"])]
  data.frame(
    scenario = name, experiments = experiments,
    coverage = mean(runs[, "covered"]),
    miss_low = mean(runs[, "below"] > 0.975),
    miss_high = mean(runs[, "below"] < 0.025),
    false_ship = mean(runs[, "below"] < 0.05),
    bias_ratio = mean(runs[, "error"] / spread),
    spread_ratio = mean(runs[, "sd"] / spread),
    converged = mean(runs[, "converged"])
  )
}

# Puts new rows in the place of the old ones of the same scenario.
update_rows <- function(new, path) {
  old <- if (file.exists(path)) utils::read.csv(path)
  both <- rbind(old[!old$scenario %in% new$scenario, ], new)
  both <- both[both$scenario %in% names(scenarios), ]
  both <- both[order(match(both$scenario, names(scenarios))), ]
  utils::write.csv(both, path, row.names = FALSE)
}

wanted <- if (length(arguments) > 1) arguments[-1] else names(scenarios)
cores <- max(1, parallel::detectCores() - 2)
results <- NULL
for (name in wanted) {
  runs <- do.call(rbind, parallel::mclapply(
    seq_len(experiments), one,
    name = name, mc.cores = cores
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
  for (q in setdiff(names(results), c("scenario", "experiments"))) {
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
