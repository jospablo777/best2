# Does the warning about a prior that contradicts the data ring when it must,
# and only then?
#
# Aims. Measure the false alarms and the power of the check of the prior that
#   best_fit() and best_check() share (R/prior-conflict.R). Up to version 0.3.0
#   the check divided the prior out of the posterior, and a prior so narrow
#   that the posterior repeats it passed: the check could not fail where the
#   prior was worst.
# Data-generating mechanisms. Two arms of normal values, of a Student-t with 3
#   degrees of freedom and of lognormal ones (log SD 1), shifted by the effect;
#   the first of them also with family = "mean"; one group of normal values;
#   conversions with a base rate of 0.3 and counts with a mean of 3, with the
#   effect on the log odds and on the log rate. 5, 20 or 200 rows per arm, and
#   50 or 500 for conversions and counts. The SD of the prior is 0.1, 1 or 10
#   standard errors of the estimate. When the prior is right, it is centred at
#   0 and the effect is drawn from it. When it is wrong, the effect is 0 and
#   the middle of the prior lies 6 SDs of the prior predictive distribution
#   away. (A far effect in place of a far prior would take conversion rates to
#   0 or 1, where no data can show its size.)
# Target. Whether best_fit() gives the warning.
# Methods. best_fit() with that prior: the check of this version, `rows`, and
#   the one of version 0.3.0 on the same fits, `posterior`. Two chains of 500
#   draws, since the check reads only their mean and their variance.
# Performance measures. `alarms`, the share of fits with a right prior that
#   get the warning, which is made to be 1%; `detected`, the share with a
#   wrong prior that get it.
# Number of experiments. 1,000 per cell with a right prior, for an MCSE of 0.3
#   points at 1%, and 200 with a wrong one (MCSE of 1.5 points at 95%).
#
#   Rscript validation/prior-conflict.R [experiments]
# Results: inst/validation/prior-conflict.csv
#
# Depends: fit binomial count R/prior-conflict.R R/notes.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 1000)[1])
quick <- best_sampler(chains = 2, iter = 1000, warmup = 500, cores = 1)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

# Each design draws data with an effect, and knows the standard error of its
# estimate: `se`, that of the rows, sets the width of the prior.
two <- function(n, y) data.frame(g = rep(c("a", "b"), each = n), y = y)
shifted <- function(noise, sd) {
  list(
    draw = function(n, effect) two(n, noise(2 * n) + rep(c(0, effect), each = n)),
    se = function(n) sd * sqrt(2 / n)
  )
}
skewed <- function(n) stats::rlnorm(n) - exp(0.5)
designs <- list(
  normal = c(shifted(stats::rnorm, 1), family = "student"),
  t3 = c(shifted(function(n) stats::rt(n, 3), sqrt(3)), family = "student"),
  lognormal = c(
    shifted(skewed, sqrt((exp(1) - 1) * exp(1))),
    family = "student"
  ),
  means = c(shifted(stats::rnorm, 1), family = "mean"),
  one_group = list(
    draw = function(n, effect) data.frame(y = stats::rnorm(n, effect)),
    se = function(n) 1 / sqrt(n), family = "student"
  ),
  conversions = list(
    draw = function(n, effect) {
      rate <- stats::plogis(stats::qlogis(0.3) + c(0, effect))
      two(n, stats::rbinom(2 * n, 1, rep(rate, each = n)))
    },
    se = function(n) sqrt(2 / (n * 0.3 * 0.7)), family = "binomial"
  ),
  counts = list(
    draw = function(n, effect) {
      two(n, stats::rpois(2 * n, rep(3 * exp(c(0, effect)), each = n)))
    },
    se = function(n) sqrt(2 / (n * 3)), family = "count"
  )
)

# The check of version 0.3.0: the prior divided out of the posterior, whatever
# is left.
old_check <- function(fit) {
  prior <- fit_effect_prior(fit)
  data <- quiet(likelihood_from_draws(effect_draws(fit, 1), prior))
  z <- (data$estimate - prior$mean) / sqrt(data$variance + prior$sd^2)
  2 * stats::pnorm(-abs(z)) < 0.01
}

one <- function(i, design, n, width, right) {
  se <- design$se(n)
  sd <- width * se
  effect <- if (right) stats::rnorm(1, 0, sd) else 0
  middle <- if (right) 0 else 6 * sqrt(sd^2 + se^2) * sample(c(-1, 1), 1)
  data <- design$draw(n, effect)
  arguments <- list(
    data = data, outcome = quote(y), family = design$family, seed = 1,
    sampler = quick, priors = best_priors(effect = prior_normal(middle, sd))
  )
  if (!is.null(data$g)) {
    arguments <- c(arguments, list(group = quote(g), reference = "a"))
  }
  # A sample that best_fit() refuses, such as an arm without conversions, is
  # drawn again.
  fit <- tryCatch(quiet(do.call(best_fit, arguments)), error = function(e) NULL)
  if (is.null(fit)) {
    return(one(i, design, n, width, right))
  }
  c(
    rows = "best2_warning_prior_conflict" %in% fit$notes$class,
    posterior = old_check(fit)
  )
}

cells <- expand.grid(
  width = c(0.1, 1, 10), n = c(5, 20, 200), design = names(designs),
  stringsAsFactors = FALSE
)
rates <- cells$design %in% c("conversions", "counts")
cells <- cells[!(rates & cells$n == 5), ]
rates <- cells$design %in% c("conversions", "counts")
cells$n[rates] <- c(`20` = 50, `200` = 500)[as.character(cells$n[rates])]

results <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) {
  cell <- cells[i, ]
  run <- function(count, right) {
    do.call(rbind, run_experiments(
      count, one, 1000 * i + right,
      design = designs[[cell$design]], n = cell$n, width = cell$width,
      right = right
    ))
  }
  alarms <- run(experiments, TRUE)
  detected <- run(ceiling(experiments / 5), FALSE)
  message(
    cell$design, " n ", cell$n, " width ", cell$width, ": alarms ",
    paste(round(100 * colMeans(alarms), 1), collapse = " / "), "%, detected ",
    paste(round(100 * colMeans(detected), 1), collapse = " / "), "%"
  )
  data.frame(
    design = cell$design, rows_per_arm = cell$n, prior_width = cell$width,
    check = colnames(alarms), experiments = nrow(alarms),
    alarms = colMeans(alarms), alarms_mcse = apply(alarms, 2, share_mcse)[2, ],
    detected = colMeans(detected),
    detected_mcse = apply(detected, 2, share_mcse)[2, ],
    row.names = NULL
  )
}))
utils::write.csv(results, "inst/validation/prior-conflict.csv", row.names = FALSE)

rows <- results[results$check == "rows", ]
old <- results[results$check == "posterior", ]
cat(
  "Alarms:", 100 * range(rows$alarms), "%; detected from 20 rows on:",
  100 * range(rows$detected[rows$rows_per_arm >= 20]), "%\n",
  "The check of 0.3.0 detected", 100 * range(old$detected), "%\n"
)

# References -------------------------------------------------------------------
#
# Box, G. E. P. (1980). Sampling and Bayes' inference in scientific modelling and
# robustness. Journal of the Royal Statistical Society: Series A, 143(4),
# 383-430. https://doi.org/10.2307/2982063
#
# Evans, M., & Moshonov, H. (2006). Checking for prior-data conflict. Bayesian
# Analysis, 1(4), 893-914. https://doi.org/10.1214/06-BA129
#
# Yuen, K. K. (1974). The two-sample trimmed t for unequal population variances.
# Biometrika, 61(1), 165-170. https://doi.org/10.1093/biomet/61.1.165
