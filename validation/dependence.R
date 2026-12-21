# Rows that belong together, and units that affect each other.
#
# Aims. Measure what dependence does to the intervals when the rows are read as
#   if they were independent, and how often the checks of the package see it.
# Data-generating mechanisms. `rows`: 100 or 400 users per arm with 5 or 20 rows
#   each, whose rows correlate 0, 0.02, 0.05, 0.1 or 0.3 (normal outcomes, no
#   effect). `interference`: 400 units per arm in a test by unit and 60 clusters
#   per arm in a test by cluster; the effect by unit is lower than the one by
#   cluster by 0, 1, 2, 3 or 4 standard errors of their difference.
# Estimand. The difference in means, 0 for `rows`.
# Methods. best_fit() on the rows with the column of the user in the data, which
#   warns by itself, and on one row per user from best_aggregate();
#   best_check_interference() on the two fits.
# Performance measures. Coverage of the 95% intervals, and the share of warnings:
#   false alarms where the rows are independent or the two effects are equal, and
#   power elsewhere.
# Number of experiments. 1,000 per cell: the MCSE of a coverage of 95% is 0.7
#   points and that of a power of 90% is 1 point (scenario "dependence" of
#   inference-tolerances.csv).
#
#   Rscript validation/dependence.R
# Results: inst/validation/dependence.csv
#
# Depends: fit R/independence.R R/notes.R R/aggregate.R R/check-interference.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)

covers <- function(fit) {
  limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
  limits[[1]] <= 0 && 0 <= limits[[2]]
}
rows_one <- function(i, users, per_user, correlation) {
  id <- rep(seq_len(2 * users), each = per_user)
  data <- data.frame(
    user = id, g = c("a", "b")[(id > users) + 1],
    y = sqrt(correlation) * stats::rnorm(2 * users)[id] +
      sqrt(1 - correlation) * stats::rnorm(length(id))
  )
  raw <- quiet(best_fit(data, y, g,
    reference = "a", family = "mean", sampler = sampler, seed = i
  ))
  per <- quiet(best_aggregate(data, user, g, y))
  whole <- quiet(best_fit(per, y, g,
    reference = "a", family = "mean", sampler = sampler, seed = i
  ))
  c(
    covers(raw), covers(whole),
    "best2_warning_repeated_units" %in% best_notes(raw)$class
  )
}

interference_one <- function(i, gap) {
  se <- sqrt(2 / 400 + 2 * 0.16 / 60)
  fit <- function(n, sd, difference) {
    data <- data.frame(
      g = rep(c("a", "b"), each = n),
      y = stats::rnorm(2 * n, rep(c(0, difference), each = n), sd)
    )
    quiet(best_fit(data, y, g, reference = "a", sampler = sampler, seed = i))
  }
  units <- fit(400, 1, 0.3)
  clusters <- fit(60, 0.4, 0.3 + gap * se)
  c(NA, NA, quiet(best_check_interference(units, clusters))$interference)
}

none <- c(value = NA, mcse = NA)
summarise <- function(part, cell, runs) {
  share <- function(k) {
    if (anyNA(runs[, k])) none else share_mcse(runs[, k])
  }
  data.frame(
    part = part, cell, experiments = nrow(runs),
    measure("coverage_rows", share(1)), measure("coverage_users", share(2)),
    measure("warned", share(3))
  )
}
results <- list()
cells <- expand.grid(
  correlation = c(0, 0.02, 0.05, 0.1, 0.3), per_user = c(5, 20),
  users = c(100, 400)
)
for (j in seq_len(nrow(cells))) {
  runs <- do.call(rbind, run_experiments(1000, rows_one, 110 + j,
    users = cells$users[j], per_user = cells$per_user[j],
    correlation = cells$correlation[j]
  ))
  results[[j]] <- summarise("rows", data.frame(
    cells[j, ],
    gap = NA
  ), runs)
}
for (gap in 0:4) {
  runs <- do.call(rbind, run_experiments(1000, interference_one, 140 + gap,
    gap = gap
  ))
  results[[length(results) + 1]] <- summarise("interference", data.frame(
    correlation = NA, per_user = NA, users = 400, gap = gap
  ), runs)
}
results <- do.call(rbind, results)
utils::write.csv(results, "inst/validation/dependence.csv", row.names = FALSE)
print(results[, !grepl("_mcse", names(results))], digits = 3, row.names = FALSE)
