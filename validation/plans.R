# Error rates of plans with the Student-t model.
#
# The boundaries of best_looks() come from the normal distribution and treat
# the posterior probability as Phi(z), which holds for a flat prior. This
# study measures the rate at which plans ship when the true difference lies
# on the upper ROPE limit, where shipping is a false positive, with the full
# t model, heavy-tailed data (t with 4 degrees of freedom) and interim looks.
# The target is the alpha spent on that side: 0.025 for the two-sided plans
# with alpha 0.05, and 0.05 for one look with the 0.95 rule.
#
# Priors on the difference: the default, a skeptical one centred at 0 and an
# optimistic one centred at twice the ROPE limit, which the boundaries don't
# account for. Each row is written as soon as it is done.
#
# Run from the package root:
#   Rscript validation/plans.R
# Results: validation/results/plans.csv and inst/validation/plans.csv

pkgload::load_all(quiet = TRUE, debug = FALSE)

n_sims <- 600
n <- 400
rope <- 0.2
nu <- 4
set.seed(2027)
baseline <- stats::rt(4000, nu)

if (requireNamespace("future.apply", quietly = TRUE)) {
  workers <- max(1, parallel::detectCores() - 1)
  if (parallelly::supportsMulticore()) {
    future::plan(future::multicore, workers = workers)
  } else {
    future::plan(future::multisession, workers = workers)
  }
}

plans <- list(
  "one look" = NULL,
  "O'Brien-Fleming, 4 looks" = best_looks(4),
  "Pocock spending, 4 looks" = best_looks(4, type = "pocock"),
  "Pocock constant, 4 looks" = best_looks(4, type = "constant")
)
scale <- stats::sd(baseline)
priors <- list(
  default = best_priors(),
  skeptical = best_priors(effect = prior_normal(0, 0.1)),
  optimistic = best_priors(effect = prior_normal(2 * rope, 0.1))
)

results <- list()
dir.create("validation/results", showWarnings = FALSE, recursive = TRUE)
partial <- "validation/results/plans-partial.csv"
for (plan_name in names(plans)) {
  for (prior_name in names(priors)) {
    plan <- best_plan(
      y, g,
      reference = "reference", rope = rope, n = n,
      looks = plans[[plan_name]], baseline = baseline,
      priors = priors[[prior_name]], seed = 1
    )
    start <- Sys.time()
    power <- suppressMessages(best_power(
      difference = rope, sd = 1, nu = nu, plan = plan, n_sims = n_sims,
      seed = 100
    ))
    seconds <- as.numeric(Sys.time() - start, units = "secs")
    target <- if (is.null(plans[[plan_name]])) 0.05 else 0.025
    row <- data.frame(
      plan = plan_name, prior = prior_name, target = target,
      ship = power$probability[power$decision == "better"],
      lower = power$lower[power$decision == "better"],
      upper = power$upper[power$decision == "better"],
      expected_rows = attr(power, "rows")[["expected"]],
      seconds = seconds
    )
    # Progress goes to stderr, which is not buffered.
    message(sprintf(
      "%-26s %-10s ship %.3f [%.3f, %.3f] target %.3f (%.0f s)",
      plan_name, prior_name, row$ship, row$lower, row$upper, target, seconds
    ))
    results[[length(results) + 1]] <- row
    utils::write.csv(do.call(rbind, results), partial, row.names = FALSE)
  }
}
results <- do.call(rbind, results)
dir.create("validation/results", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(results, "validation/results/plans.csv", row.names = FALSE)
dir.create("inst/validation", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(results, "inst/validation/plans.csv", row.names = FALSE)
unlink(partial)
