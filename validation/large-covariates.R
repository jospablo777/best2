# Does the interval hold the truth with many rows and groups that differ in the
# covariate?
#
# Aims. With more than 1,000 rows in an arm best_fit() takes the slopes of the
#   covariates from least squares, and the model gets the adjusted outcome. Check
#   that the interval counts the error of those slopes. It moves the center of
#   an arm by as much as the covariates of the arm differ from the others, so
#   it matters in groups that nobody assigned at random. Up to version 0.3.1 it
#   was left out.
# Data-generating mechanisms. Normal errors around a line. The means of the
#   covariate lie 0, 1 or 2 SDs apart in the two groups. Designs: 1,500 rows per
#   arm, with the same slope or with slopes of 0.5 and 1; three covariates that
#   are related to each other; errors from a t distribution with 3 degrees of
#   freedom; 2,000 and 200 rows; 2,000 and 15 rows with two covariates, where the
#   arms share their slopes; and lognormal values. In "own prior" the effect
#   comes from the prior of the analysis, normal with the standard error of the
#   estimate as its SD.
# Estimand. The difference between the groups at the same covariates, over the
#   population of the rows.
# Methods. best_fit(covariates = ) with "student", "mean" for the shared slopes,
#   and "lognormal".
# Performance measures. `coverage` of the 95% equal-tailed interval;
#   `coverage_before`, that of the draws without the moves that the errors of the
#   slopes make, as up to version 0.3.1; and `spread_ratio`, the SD of the
#   posterior over the root mean square error of its median.
# Number of experiments. 2,000 per cell, for an MCSE of 0.5 points in a coverage
#   of 95%.
#
#   Rscript validation/large-covariates.R
# Results: inst/validation/large-covariates.csv
#
# Depends: fit lognormal

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(chains = 2, iter = 1500, warmup = 500, cores = 1)

# `sizes` of the arms, `gap` between the means of the covariates, `slopes` of
# each arm for every covariate, and `error`, which draws the errors.
design <- function(label, gap, sizes = c(1500, 1500), slopes = c(0.7, 0.7),
                   covariates = 1, error = stats::rnorm, family = "student",
                   effect_sd = 0) {
  list(
    label = label, gap = gap, sizes = sizes, slopes = slopes,
    covariates = covariates, error = error, family = family,
    effect_sd = effect_sd
  )
}
heavy <- function(n) stats::rt(n, 3)
designs <- c(
  lapply(0:2, function(gap) design("same slope", gap)),
  list(
    design("slopes of 0.5 and 1", 1, slopes = c(0.5, 1)),
    design("three covariates", 1, slopes = c(0.4, 0.4), covariates = 3),
    design("errors from a t3", 1, error = heavy),
    design("2,000 and 200 rows", 1, sizes = c(2000, 200)),
    design("shared slopes, 2,000 and 15 rows", 1,
      sizes = c(2000, 15), covariates = 2, family = "mean"
    ),
    design("lognormal values", 1, slopes = c(0.3, 0.6), family = "lognormal"),
    design("own prior", 1, effect_sd = sqrt(2.5 / 1500))
  )
)

one_test <- function(i, d) {
  g <- rep(c("a", "b"), d$sizes)
  treated <- as.numeric(g == "b")
  # Covariates with a correlation of 0.5 between them.
  shared <- stats::rnorm(length(g))
  x <- vapply(seq_len(d$covariates), function(j) {
    (shared + stats::rnorm(length(g))) / sqrt(2)
  }, numeric(length(g))) + d$gap * treated
  x <- matrix(x, length(g), dimnames = list(NULL, paste0("x", seq_len(NCOL(x)))))
  effect <- 0.05 + stats::rnorm(1, 0, d$effect_sd)
  scale <- if (d$family == "lognormal") 0.5 else 1
  y <- effect * treated + d$slopes[treated + 1] * rowSums(x) +
    scale * d$error(length(g))
  # Both arms at the covariates of the population: for each arm, its mean there.
  share <- d$sizes / sum(d$sizes)
  truth <- if (d$family == "lognormal") {
    # x is normal in each group, with variance 1 and mean 0 or `gap`.
    at <- function(k) {
      b <- d$slopes[k]
      exp(effect * (k == 2) + scale^2 / 2 + b^2 / 2) *
        sum(share * exp(b * c(0, d$gap)))
    }
    at(2) - at(1)
  } else {
    effect + diff(d$slopes) * d$covariates * share[2] * d$gap
  }
  if (d$family == "lognormal") y <- exp(y)
  priors <- if (d$effect_sd > 0) {
    best_priors(effect = prior_normal(0.05, d$effect_sd))
  } else {
    best_priors()
  }
  fit <- quiet(best_fit(data.frame(g, y, x), y, g,
    reference = "a", covariates = tidyselect::all_of(colnames(x)), seed = i,
    family = d$family, sampler = sampler, priors = priors
  ))
  stopifnot(identical(fit$covariates$method, "two_stage"))
  draws <- fit$draws$difference
  holds <- function(draws) {
    limits <- stats::quantile(draws, c(0.025, 0.975), names = FALSE)
    truth > limits[1] && truth < limits[2]
  }
  # The moves of the centers, from the draws of the slopes. The lognormal means
  # and a fit with a prior don't take them as a sum.
  before <- NA
  if (d$family != "lognormal" && d$effect_sd == 0) {
    away <- arm_distances(fit$covariates)
    moves <- vapply(1:2, function(k) {
      errors <- sweep(arm_slopes(fit, k), 2, covariate_slopes(fit)[k, ])
      -drop(errors %*% away[k, ])
    }, numeric(length(draws)))
    before <- holds(draws - moves[, 2] + moves[, 1])
  }
  c(
    covered = holds(draws), before = before, sd = stats::sd(draws),
    error = stats::median(draws) - truth
  )
}

results <- lapply(seq_along(designs), function(j) {
  d <- designs[[j]]
  runs <- do.call(rbind, run_experiments(2000, one_test, 7800 + j, d = d))
  before <- runs[, "before"]
  data.frame(
    design = d$label, covariate_gap = d$gap, rows_reference = d$sizes[1],
    rows_treatment = d$sizes[2], experiments = nrow(runs),
    measure("coverage", share_mcse(runs[, "covered"])),
    if (anyNA(before)) {
      data.frame(coverage_before = NA, coverage_before_mcse = NA)
    } else {
      measure("coverage_before", share_mcse(before))
    },
    spread_ratio = mean(runs[, "sd"]) / sqrt(mean(runs[, "error"]^2))
  )
})
results <- do.call(rbind, results)
utils::write.csv(results, "inst/validation/large-covariates.csv",
  row.names = FALSE
)
print(results, row.names = FALSE)
