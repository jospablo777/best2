# Do a prior chosen by the user and the data each have their own weight?
#
# Aims. Check the posterior of a fit with such a prior, and the step that takes
#   the prior out again. The skeptical reader of best_decide(),
#   best_registry_add(), best_bayes_factor(), the Bayes factor of a plan in
#   best_monitor(), best_more_data() and best_predictive_success() rest on that
#   step. Up to version 0.3.1 the prior passed for data in several of them, and
#   the posterior could be several times wider than the prior where the
#   package corrects the spread of the draws.
# Data-generating mechanisms. One per part of the results:
#   "Bayes factor". Conversions in 20, 50, 200 or 1,000 units per arm, with a
#     rate of 0.05, 0.1, 0.3 or 0.5 in the reference. The log odds ratio is 0 in
#     half of the tests and comes from N(0, 1) in the others, the two hypotheses
#     that the Bayes factor compares. The arms are separate, or the same units
#     answer twice and 20% or 70% of the possible agreement is there.
#   "difference". Two arms of normal, t3 or skewed values (gamma with shape
#     1/2, lognormal), of values that a covariate explains by 64%, with the
#     same mean of the covariate in both arms or 1 SD apart, or with slopes of 0
#     and 2, of conversions (10%), counts with and without heavy users, and
#     values with 60% of zeros; lognormal values with slopes of 0.3 and 0.8;
#     also ten times more units in one arm, and five arms. The prior of the
#     effect is 0.1, 1 or 3 standard errors of the estimate wide. Its middle is
#     the true effect, or lies 3 standard errors away from it on either side.
#   "posterior". Seven of those designs, with a prior that is right: the effect
#     comes from it. It is 0.1 or 1 standard errors wide.
#   "prediction". Tests whose true difference comes from the prior of the
#     analysis, with 1,000 of 4,000 normal values per arm at the interim look
#     and a ROPE of 0.02. The SD of the prior is 0.5, 1 or 2 standard errors of
#     the interim estimate.
# Estimands. The log Bayes factor of the default model; the true difference of
#   the first comparison; the share of tests that end in "better".
# Methods. best_bayes_factor() on fits with the default priors, with uniform
#   rates and on the same units, against numerical integration of the default
#   model; difference_of_data() on fits with the chosen prior; the 95%
#   equal-tailed interval of those fits; and best_predictive_success() at the
#   look against the decision at the end.
# Performance measures. `log_bf_error`, the root mean square error of the log
#   Bayes factor where the exact one lies between 1/1,000 and 1,000;
#   `coverage` of the estimate give or take 1.96 standard errors, and
#   `bias_ratio`, its bias toward the middle of the prior over the spread of
#   the estimates; `coverage` of the interval of the posterior, and
#   `spread_ratio`, the SD of the posterior over the root mean square error of
#   its median; `gap`, the mean of the promised chances of "better" less the
#   share of tests that ended so.
# Number of experiments. 300 Bayes factors per cell, whose errors are within 5%
#   of their size; 400 differences per cell, for an MCSE of 1.1 points in a
#   coverage of 95%, less than half of the distance to its limits; 1,000
#   posteriors per cell (0.7 points); 2,000 predictions per prior, for an MCSE
#   of 0.6 points.
#
#   Rscript validation/prior-removed.R
# Results: inst/validation/prior-removed.csv
#
# Depends: fit binomial count lognormal R/bayes-factor.R R/prior-conflict.R
# Depends: R/mcse.R R/predictive.R R/sensitivity.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)
fit_quietly <- function(...) {
  quiet(best_fit(..., reference = "a", seed = 1, sampler = sampler))
}

# Bayes factors ----------------------------------------------------------------

# A grid of `points` values that covers 12 standard errors to each side of the
# estimate, and no more than 8 SDs of the prior.
axis_around <- function(estimate, se, middle, sd, points) {
  seq(
    max(estimate - 12 * se, middle - 8 * sd),
    min(estimate + 12 * se, middle + 8 * sd),
    length.out = points
  )
}
logits <- function(hits, n) {
  list(
    value = log((hits + 0.5) / (n - hits + 0.5)),
    variance = 1 / (hits + 0.5) + 1 / (n - hits + 0.5)
  )
}

# The likelihood of the log odds ratio in the default model, integrated over
# the average log odds, against the one at 0. `log_lik(r, t)` takes the log odds
# of both arms.
integrate_model <- function(log_lik, hits, n, center) {
  each <- logits(hits, n)
  se <- sqrt(sum(each$variance))
  beta <- axis_around(mean(each$value), se / 2, center, 2, 161)
  psi <- axis_around(diff(each$value), se, 0, 1, 241)
  integrate_beta <- function(psi) {
    grid <- expand.grid(beta = beta, psi = psi)
    both <- log_lik(grid$beta - grid$psi / 2, grid$beta + grid$psi / 2) +
      stats::dnorm(grid$beta, center, 2, log = TRUE)
    matrix(both, length(beta))
  }
  under_effect <- integrate_beta(psi)
  under_none <- integrate_beta(0)
  top <- max(under_effect, under_none)
  marginal <- colSums(exp(under_effect - top))
  log(sum(marginal * stats::dnorm(psi)) * diff(psi[1:2])) -
    log(sum(exp(under_none - top)))
}

exact_separate <- function(hits, n, center) {
  log_lik <- function(r, t) {
    stats::dbinom(hits[1], n, stats::plogis(r), log = TRUE) +
      stats::dbinom(hits[2], n, stats::plogis(t), log = TRUE)
  }
  integrate_model(log_lik, hits, n, center)
}

# `units` holds those with both answers positive, only the reference, only the
# treatment, and none. The share with both is uniform between its limits.
exact_same_units <- function(units, center) {
  term <- function(count, share) {
    if (count == 0) 0 else count * log(pmax(share, 1e-300))
  }
  log_lik <- function(r, t) {
    p <- stats::plogis(r)
    q <- stats::plogis(t)
    low <- pmax(0, p + q - 1)
    room <- pmin(p, q) - low
    parts <- vapply((seq_len(60) - 0.5) / 60, function(u) {
      both <- low + u * room
      term(units[1], both) + term(units[2], p - both) +
        term(units[3], q - both) + term(units[4], 1 - p - q + both)
    }, numeric(length(p)))
    top <- apply(parts, 1, max)
    top + log(rowMeans(exp(parts - top)))
  }
  hits <- c(units[1] + units[2], units[1] + units[3])
  integrate_model(log_lik, hits, sum(units), center)
}

one_bayes_factor <- function(i, n, prior) {
  rate <- sample(c(0.05, 0.1, 0.3, 0.5), 1)
  effect <- stats::rbinom(1, 1, 0.5) * stats::rnorm(1)
  p <- stats::plogis(stats::qlogis(rate) + c(0, effect))
  if (prior == "same units") {
    low <- max(0, sum(p) - 1)
    both <- low + sample(c(0.2, 0.7), 1) * (min(p) - low)
    shares <- c(both, p[1] - both, p[2] - both, 1 - sum(p) + both)
    units <- drop(stats::rmultinom(1, n, shares))
    if (sum(units[1:3]) == 0) {
      return(one_bayes_factor(i, n, prior))
    }
    data <- data.frame(
      id = rep(seq_len(n), 2), g = rep(c("a", "b"), each = n),
      y = c(rep(c(1, 1, 0, 0), units), rep(c(1, 0, 1, 0), units))
    )
    fit <- fit_quietly(data, y, g, pair = id, family = "binomial")
  } else {
    hits <- stats::rbinom(2, n, p)
    if (sum(hits) == 0) {
      return(one_bayes_factor(i, n, prior))
    }
    fit <- fit_quietly(data.frame(g = c("a", "b"), y = hits, n = n), y, g,
      trials = n, family = "binomial", priors = best_priors(prior)
    )
  }
  center <- binomial_center(fit$arms, fit$priors)$mean
  exact <- if (prior == "same units") {
    exact_same_units(units, center)
  } else {
    exact_separate(hits, n, center)
  }
  c(ours = quiet(best_bayes_factor(fit))$log_bf10, exact = exact)
}

cells <- expand.grid(
  rows_per_arm = c(20, 50, 200, 1000),
  prior = c("default", "independent", "same units"), stringsAsFactors = FALSE
)
bayes_factors <- lapply(seq_len(nrow(cells)), function(j) {
  cell <- cells[j, ]
  runs <- do.call(rbind, run_experiments(300, one_bayes_factor, 7100 + j,
    n = cell$rows_per_arm, prior = cell$prior
  ))
  inside <- runs[abs(runs[, "exact"]) < log(1000), , drop = FALSE]
  data.frame(
    part = "Bayes factor",
    design = c(
      default = "conversions, default priors",
      independent = "conversions, uniform rates",
      "same units" = "conversions, same units"
    )[[cell$prior]],
    rows_per_arm = cell$rows_per_arm, tests = nrow(inside),
    measure("log_bf_error", rmse_mcse(inside[, "ours"], inside[, "exact"]))
  )
})

# Differences ------------------------------------------------------------------

arms_of <- function(sizes) rep(letters[seq_along(sizes)], sizes)

# `draw` takes the arm of each row (0 for the reference and 1 for the others)
# and the effect, on the scale of the prior; `truth` gives the difference that
# it makes, and `se` is the standard error of the estimate of the effect.
heavy_users <- function(mean) {
  heavy <- stats::runif(length(mean)) < 0.1
  stats::rnbinom(length(mean),
    mu = mean * ifelse(heavy, 15, 1) / 2.4, size = 1.5
  )
}
conversions <- function(treated, effect) {
  rate <- stats::plogis(stats::qlogis(0.1) + effect * treated)
  stats::rbinom(length(treated), 1, rate)
}
gap_of_rates <- function(effect) {
  stats::plogis(stats::qlogis(0.1) + effect) - 0.1
}
logs <- function(treated, effect) {
  stats::rnorm(length(treated), 2 + effect * treated, 0.8)
}
gap_of_logs <- function(effect) exp(2.32 + effect) - exp(2.32)
designs <- list(
  "normal values" = list(
    sizes = c(100, 100), effect = 0.2, se = sqrt(2 / 100),
    draw = function(treated, e) stats::rnorm(length(treated), e * treated),
    truth = identity
  ),
  "values from a t3" = list(
    sizes = c(100, 100), effect = 0.2, se = sqrt(3 / 100),
    draw = function(treated, e) stats::rt(length(treated), 3) + e * treated,
    truth = identity
  ),
  "skewed values, t model" = list(
    sizes = c(300, 300), effect = 0.05, se = 0.042,
    draw = function(treated, e) {
      stats::rgamma(length(treated), 0.5) + e * treated
    },
    truth = identity
  ),
  "skewed values, means" = list(
    sizes = c(500, 500), effect = 0.2,
    se = sqrt(2 * (exp(1) - 1) * exp(1) / 500),
    draw = function(treated, e) stats::rlnorm(length(treated)) + e * treated,
    truth = identity, arguments = list(family = "mean")
  ),
  "values with a covariate" = list(
    sizes = c(100, 100), effect = 0.2, se = 0.6 * sqrt(2 / 100),
    draw = function(treated, e) {
      0.6 * stats::rnorm(length(treated)) + e * treated
    },
    truth = identity, slopes = c(0.8, 0.8)
  ),
  "a covariate that differs between the arms" = list(
    sizes = c(100, 100), effect = 0.2, se = 0.6 * sqrt(2 * 1.25 / 100),
    draw = function(treated, e) {
      0.6 * stats::rnorm(length(treated)) + e * treated
    },
    truth = identity, slopes = c(0.8, 0.8), gap = 1
  ),
  "a covariate, slopes that differ" = list(
    sizes = c(100, 100), effect = 0.2, se = sqrt(2 / 100 + 2^2 / 200),
    draw = function(treated, e) stats::rnorm(length(treated)) + e * treated,
    truth = identity, slopes = c(0, 2)
  ),
  "five arms" = list(
    sizes = rep(100, 5), effect = 0.2, se = sqrt(2 / 100),
    draw = function(treated, e) stats::rnorm(length(treated), e * treated),
    truth = identity
  ),
  "conversions" = list(
    sizes = c(500, 500), effect = 0.2, se = sqrt(2 / (500 * 0.09)),
    draw = conversions, truth = gap_of_rates,
    arguments = list(family = "binomial")
  ),
  "conversions, uneven arms" = list(
    sizes = c(2000, 200), effect = 0.2, se = sqrt(1.1 / (200 * 0.09)),
    draw = conversions, truth = gap_of_rates,
    arguments = list(family = "binomial")
  ),
  "conversions, five arms" = list(
    sizes = rep(500, 5), effect = 0.2, se = sqrt(2 / (500 * 0.09)),
    draw = conversions, truth = gap_of_rates,
    arguments = list(family = "binomial")
  ),
  "counts" = list(
    sizes = c(500, 500), effect = 0.1, se = sqrt(2 * (1 + 1 / 0.8) / 500),
    draw = function(treated, e) {
      stats::rnbinom(length(treated), mu = exp(e * treated), size = 0.8)
    },
    truth = function(e) exp(e) - 1, arguments = list(family = "count")
  ),
  "counts, heavy users" = list(
    sizes = c(500, 500), effect = 0.1, se = sqrt(2 * 6.77 / 500),
    draw = function(treated, e) heavy_users(exp(e * treated)),
    truth = function(e) exp(e) - 1, arguments = list(family = "count")
  ),
  "lognormal values" = list(
    sizes = c(200, 200), effect = 0.1, se = 0.8 * sqrt(2 / 200),
    draw = function(treated, e) exp(logs(treated, e)),
    truth = gap_of_logs, arguments = list(family = "lognormal")
  ),
  "lognormal values, slopes that differ" = list(
    sizes = c(200, 200), effect = 0.1,
    se = sqrt(2 * 0.8^2 / 200 + 0.5^2 / 400),
    draw = logs, truth = function(e) {
      exp(2.32 + e + 0.8^2 / 2) - exp(2.32 + 0.3^2 / 2)
    },
    slopes = c(0.3, 0.8), arguments = list(family = "lognormal"),
    logs = TRUE
  ),
  "values with zeros" = list(
    sizes = c(500, 500), effect = 0.1, se = 0.8 * sqrt(2 / 200),
    draw = function(treated, e) {
      stats::rbinom(length(treated), 1, 0.4) * exp(logs(treated, e))
    },
    truth = function(e) 0.4 * gap_of_logs(e),
    arguments = list(family = "hurdle")
  )
)

# A test with this effect, analysed with a prior `width` standard errors wide.
fit_design <- function(design, effect, middle, width) {
  g <- arms_of(design$sizes)
  treated <- as.numeric(g != "a")
  data <- data.frame(g, y = design$draw(treated, effect))
  covariates <- NULL
  if (!is.null(design$slopes)) {
    gap <- if (is.null(design$gap)) 0 else design$gap
    data$x <- stats::rnorm(nrow(data), gap * treated)
    data$y <- data$y + design$slopes[treated + 1] * data$x
    if (isTRUE(design$logs)) data$y <- exp(data$y)
    covariates <- list(covariates = quote(x))
  }
  prior <- best_priors(effect = prior_normal(middle, width * design$se))
  do.call(fit_quietly, c(
    list(data, quote(y), quote(g), priors = prior), covariates,
    design$arguments
  ))
}

one_difference <- function(i, design, width, away) {
  toward <- sample(c(-1, 1), 1)
  middle <- design$effect + toward * away * design$se
  fit <- fit_design(design, design$effect, middle, width)
  difference <- as.numeric(contrast_draws(fit, 1)$difference)
  found <- difference_of_data(fit, difference, 1)
  error <- found$estimate - design$truth(design$effect)
  c(
    error = toward * error, covered = abs(error) < 1.96 * sqrt(found$variance)
  )
}

cells <- expand.grid(
  width = c(0.1, 1, 3), away = c(0, 3), design = names(designs),
  stringsAsFactors = FALSE
)
differences <- lapply(seq_len(nrow(cells)), function(j) {
  cell <- cells[j, ]
  runs <- do.call(rbind, run_experiments(400, one_difference, 7300 + j,
    design = designs[[cell$design]], width = cell$width, away = cell$away
  ))
  data.frame(
    part = "difference", design = cell$design,
    rows_per_arm = min(designs[[cell$design]]$sizes), tests = nrow(runs),
    prior_width = cell$width, prior_away = cell$away,
    measure("coverage", share_mcse(runs[, "covered"])),
    measure("bias_ratio", standard_bias(runs[, "error"]))
  )
})

# Posteriors -------------------------------------------------------------------

one_posterior <- function(i, design, width) {
  effect <- stats::rnorm(1, design$effect, width * design$se)
  fit <- fit_design(design, effect, design$effect, width)
  difference <- as.numeric(contrast_draws(fit, 1)$difference)
  limits <- stats::quantile(difference, c(0.025, 0.975), names = FALSE)
  truth <- design$truth(effect)
  c(
    covered = truth > limits[1] && truth < limits[2],
    sd = stats::sd(difference), error = stats::median(difference) - truth
  )
}

cells <- expand.grid(
  width = c(0.1, 1),
  design = c(
    "normal values", "skewed values, t model",
    "a covariate, slopes that differ", "conversions", "counts",
    "counts, heavy users", "lognormal values"
  ),
  stringsAsFactors = FALSE
)
posteriors <- lapply(seq_len(nrow(cells)), function(j) {
  cell <- cells[j, ]
  runs <- do.call(rbind, run_experiments(1000, one_posterior, 7600 + j,
    design = designs[[cell$design]], width = cell$width
  ))
  data.frame(
    part = "posterior", design = cell$design,
    rows_per_arm = min(designs[[cell$design]]$sizes), tests = nrow(runs),
    prior_width = cell$width, prior_away = 0,
    measure("coverage", share_mcse(runs[, "covered"])),
    spread_ratio = mean(runs[, "sd"]) / sqrt(mean(runs[, "error"]^2))
  )
})

# Predictions ------------------------------------------------------------------

one_prediction <- function(i, width) {
  prior <- width * sqrt(2 / 1000)
  effect <- stats::rnorm(1, 0, prior)
  values <- function(n) {
    data.frame(
      g = rep(c("a", "b"), each = n),
      y = c(stats::rnorm(n), stats::rnorm(n, effect))
    )
  }
  first <- values(1000)
  look <- function(data) {
    fit_quietly(data, y, g,
      family = "mean", rope = 0.02,
      priors = best_priors(effect = prior_normal(0, prior))
    )
  }
  now <- look(first)
  end <- look(rbind(first, values(3000)))
  c(
    said = quiet(best_predictive_success(now, 4000))$better,
    happened = mean(end$draws$difference > 0.02) > 0.95
  )
}

predictions <- lapply(c(0.5, 1, 2), function(width) {
  runs <- do.call(rbind, run_experiments(
    2000, one_prediction, 7500 + 10 * width,
    width = width
  ))
  data.frame(
    part = "prediction", design = "normal values", rows_per_arm = 1000,
    tests = nrow(runs), prior_width = width,
    said = mean(runs[, "said"]), happened = mean(runs[, "happened"]),
    measure("gap", mean_mcse(runs[, "said"] - runs[, "happened"]))
  )
})

results <- as.data.frame(dplyr::bind_rows(
  c(bayes_factors, differences, posteriors, predictions)
))
utils::write.csv(results, "inst/validation/prior-removed.csv",
  row.names = FALSE
)
print(results, digits = 3, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Bradley, J. V. (1978). Robustness? British Journal of Mathematical and
# Statistical Psychology, 31(2), 144-152.
# https://doi.org/10.1111/j.2044-8317.1978.tb00581.x
#
# Lin, W. (2013). Agnostic notes on regression adjustments to experimental data:
# Reexamining Freedman's critique. The Annals of Applied Statistics, 7(1),
# 295-318. https://doi.org/10.1214/12-AOAS583
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
