# Error rates of plans with the Student-t model.
#
# Aims. Check that the boundaries of best_looks(), which come from the
#   normal distribution and treat the posterior probability as Phi(z), keep
#   their error rate with the full t model, heavy tails and informative
#   priors.
# Data-generating mechanisms. Data from a t with 4 degrees of freedom, 400
#   rows per arm, and a true difference on the upper ROPE limit, 0.2, where
#   shipping is a false positive.
# Estimand. The probability that the plan ships.
# Methods. One look with the 0.95 rule, and four looks with O'Brien-Fleming,
#   Pocock spending and a constant limit, each with the default prior, a
#   skeptical one centred at 0 and an optimistic one centred at twice the
#   ROPE limit.
# Performance measures. Share of tests that ship, with its exact 95%
#   interval and its MCSE, against the alpha spent on that side: 0.025 for
#   the two-sided plans with alpha 0.05, and 0.05 for one look. Expected
#   rows per test.
# Number of experiments. 1,000 tests per cell: the MCSE is 0.5 points at 2.5%
#   and 0.7 at 5%, against limits 1.25 and 2.5 points away. Four looks take 2 to
#   3 seconds of one core per test, so the study is about two hours long.
#
#   Rscript validation/plans.R
# Results: inst/validation/plans.csv
#
# Depends: fit R/plan.R R/looks.R R/power.R R/decide.R R/monitor.R
# Depends: R/mcse.R

pkgload::load_all(quiet = TRUE, debug = FALSE)

n_sims <- min(2000, as.numeric(Sys.getenv("BEST2_TRY", "Inf")))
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
dir.create("validation/scratch", showWarnings = FALSE, recursive = TRUE)
partial <- "validation/scratch/plans-partial.csv"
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
      ship_mcse = sqrt(
        power$probability[power$decision == "better"] *
          (1 - power$probability[power$decision == "better"]) / n_sims
      ),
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
dir.create("inst/validation", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(results, "inst/validation/plans.csv", row.names = FALSE)
unlink(partial)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
