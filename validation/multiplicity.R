# Many metrics and many arms: which error rates the package controls.
#
# Aims. Measure how often a test without any effect wins as the metrics and the
#   arms grow, with and without the functions that account for it, and how much
#   luck the estimate of the best arm carries.
# Data-generating mechanisms. `metrics`: 1 to 10 success metrics with correlation
#   0 or 0.5 and one guardrail, 300 rows per arm, every success metric exactly on
#   the limit of its ROPE of 0.1 SD and the guardrail without change. `arms`: 1,
#   3 or 7 treatments of 300 rows, all on the limit of the ROPE; and for the
#   winner, true centers that are normal with an SD of one standard error of a
#   center.
# Estimand. The family-wise rate: the probability that anything ships. For the
#   winner, its lead over the mean of the other arms.
# Methods. `each alone`: best_decide() on each metric or arm, ship if any is
#   better. `together`: best_decide_metrics() for the metrics and the split of the
#   error of best_plan(treatments = ) for the arms. For the winner, the estimate
#   of the fit and that of best_pairs(pool = TRUE).
# Performance measures. Share of tests that ship, and the mean error of the
#   winner's lead in posterior SDs (`winner_bias`). Launch lists over many
#   experiments are in validation/launches.R.
# Number of experiments. 2,000 per cell: the MCSE of 5% is 0.5 points, a fifth of
#   the distance to the limit of 7.5% (scenario "multiplicity" of
#   inference-tolerances.csv).
#
#   Rscript validation/multiplicity.R
# Results: inst/validation/multiplicity.csv
#
# Depends: fit R/decide.R R/decide-metrics.R R/pairs.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
options(best2.peeking = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)
rope <- 0.1
n <- 300
two <- rep(c("a", "b"), each = n)

metrics_one <- function(i, metrics, correlation) {
  shared <- stats::rnorm(2 * n)
  fit <- function(true, rope, name) {
    y <- sqrt(correlation) * shared +
      sqrt(1 - correlation) * stats::rnorm(2 * n) + true * (two == "b")
    quiet(best_fit(stats::setNames(data.frame(two, y), c("g", name)),
      tidyselect::all_of(name), g,
      reference = "a", rope = rope, family = "mean", sampler = sampler,
      seed = i
    ))
  }
  names <- paste0("m", seq_len(metrics))
  fits <- stats::setNames(lapply(names, function(m) fit(rope, rope, m)), names)
  alone <- vapply(fits, function(f) {
    quiet(best_decide(f))$decision == "better"
  }, logical(1))
  fits$guard <- fit(0, 0.2, "guard")
  role <- stats::setNames(
    rep(c("success", "guardrail"), c(metrics, 1)), names(fits)
  )
  together <- quiet(best_decide_metrics(
    fits, role,
    margin = c(guard = 0.2), alpha = 0.05
  ))
  c(alone = any(alone), together = attr(together, "decision") == "ship")
}

arms_one <- function(i, treatments) {
  arms <- letters[seq_len(treatments + 1)]
  draw <- function(true) {
    data.frame(
      g = rep(arms, each = n),
      y = stats::rnorm(n * length(arms), rep(true, each = n))
    )
  }
  fit <- quiet(best_fit(draw(c(0, rep(rope, treatments))), y, g,
    reference = "a", rope = rope, family = "mean", sampler = sampler, seed = i
  ))
  # The plan gives each treatment its share of the 5% of two sides.
  split <- 1 - 0.025 / treatments
  ships <- function(threshold) {
    any(quiet(best_decide(fit, threshold = threshold))$decision == "better")
  }
  true <- stats::rnorm(length(arms), 0, sqrt(1 / n))
  if (treatments == 1) {
    return(c(ships(0.95), ships(split), NA, NA))
  }
  second <- quiet(best_fit(draw(true), y, g,
    reference = "a", family = "mean", sampler = sampler, seed = i
  ))
  centers <- arm_centers(second)
  best <- which.max(colMeans(centers))
  lead <- function(x) x[, best] - rowMeans(x[, -best, drop = FALSE])
  real <- true[best] - mean(true[-best])
  pooled <- lead(pool_arms(centers))
  plain <- lead(centers)
  c(
    ships(0.95), ships(split), (mean(plain) - real) / stats::sd(plain),
    (mean(pooled) - real) / stats::sd(pooled)
  )
}

none <- c(value = NA, mcse = NA)
row <- function(part, size, correlation, method, ship, bias, count) {
  data.frame(
    part = part, size = size, correlation = correlation, method = method,
    experiments = count, measure("ship", share_mcse(ship)),
    measure("winner_bias", if (anyNA(bias)) none else mean_mcse(bias))
  )
}
results <- list()
cells <- expand.grid(metrics = c(1, 2, 5, 10), correlation = c(0, 0.5))
for (j in seq_len(nrow(cells))) {
  runs <- do.call(rbind, run_experiments(2000, metrics_one, 90 + j,
    metrics = cells$metrics[j], correlation = cells$correlation[j]
  ))
  for (m in 1:2) {
    results[[length(results) + 1]] <- row(
      "metrics", cells$metrics[j], cells$correlation[j],
      c("each alone", "together")[m], runs[, m], NA, nrow(runs)
    )
  }
}
for (treatments in c(1, 3, 7)) {
  runs <- do.call(rbind, run_experiments(2000, arms_one, 99 + treatments,
    treatments = treatments
  ))
  for (m in 1:2) {
    results[[length(results) + 1]] <- row(
      "arms", treatments, NA, c("each alone", "together")[m], runs[, m],
      runs[, m + 2], nrow(runs)
    )
  }
}
results <- do.call(rbind, results)
utils::write.csv(results, "inst/validation/multiplicity.csv", row.names = FALSE)
print(results, digits = 3, row.names = FALSE)
