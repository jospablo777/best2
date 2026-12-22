# Inference tests: is the answer right? The unit tests check that the code does
# what it says; these check that the statistics do. See
# vignette("inference-tests").
#
# 1. Exact answers. With two arms the parameters of one arm meet those of the
#    other only in the prior, so the posterior can be computed by adding up a
#    grid, in R and without Stan. The fit must agree within its Monte Carlo
#    error.
# 2. Stored studies. validation/inference.R and validation/
#    inference-functions.R run thousands of experiments with a known truth.
#    Their results must lie inside the tolerances, which were written first.
# 3. Reference answers. Each scenario is fitted again and compared with the
#    fit of the study, so a changed model can't keep old results.
# 4. A small live simulation, large enough to catch a broken interval.

# Exact posterior on a grid ----------------------------------------------------

# Log likelihood of each center, with the other parameters of the arm summed
# out: `loglik(center, other)` for every pair, plus the log prior of `other`.
sum_out <- function(loglik, centers, others, log_prior) {
  values <- outer(centers, others, Vectorize(loglik)) +
    rep(log_prior, each = length(centers))
  top <- max(values)
  top + log(rowSums(exp(values - top)))
}

# Mean, SD and quantiles of `effect(a, b)` when arm 1 has center a and arm 2
# center b, from the log posterior on their grid.
grid_posterior <- function(log_posterior, effect) {
  weight <- exp(log_posterior - max(log_posterior))
  weight <- weight / sum(weight)
  mean <- sum(weight * effect)
  list(
    mean = mean, sd = sqrt(sum(weight * (effect - mean)^2))
  )
}

expect_exact <- function(draws, exact) {
  # 4.5 Monte Carlo standard errors: a false alarm in 150,000 comparisons.
  gap <- abs(mean(draws) - exact$mean) / posterior::mcse_mean(draws)
  expect_lt(gap, 4.5)
  gap <- abs(stats::sd(draws) - exact$sd) / posterior::mcse_sd(draws)
  expect_lt(gap, 4.5)
}

precise_fit <- function(...) {
  suppressMessages(suppressWarnings(best_fit(
    ...,
    seed = 1, sampler = best_sampler("precise")
  )))
}

test_that("the t model gives the posterior of its formulas", {
  skip_on_cran()
  data <- withr::with_seed(21, data.frame(
    g = rep(c("a", "b"), each = 25),
    y = c(stats::rt(25, 4), 0.7 + 1.5 * stats::rt(25, 4))
  ))
  # Priors written out: centers N(0, 1) for the reference, N(0, 1) for the
  # difference, half-normal with scale defaults$sigma_scale for each scale, and
  # nu - 1 exponential with mean 29. The scaling is fixed so they mean the same
  # in outcome units.
  fit <- precise_fit(data, y, g,
    reference = "a", scaling = list(center = 0, scale = 1),
    priors = best_priors(effect = prior_normal(0, 1))
  )
  centers <- seq(-2.5, 4, length.out = 131)
  scales <- seq(0.05, 5, length.out = 100)
  nus <- 1 + stats::qexp((seq_len(40) - 0.5) / 40, 1 / 29)
  scale_prior <- stats::dnorm(scales, 0, defaults$sigma_scale, log = TRUE)
  arm_likelihood <- function(y, nu) {
    sum_out(
      function(m, s) {
        sum(stats::dt((y - m) / s, nu, log = TRUE)) -
          length(y) * log(s)
      },
      centers, scales, scale_prior
    )
  }
  a <- data$y[data$g == "a"]
  b <- data$y[data$g == "b"]
  prior <- outer(centers, centers, function(m, n) {
    stats::dnorm(m, log = TRUE) + stats::dnorm(n - m, log = TRUE)
  })
  # The values of nu are quantiles of its prior, so they weigh the same.
  layers <- lapply(nus, function(nu) {
    outer(arm_likelihood(a, nu), arm_likelihood(b, nu), `+`) + prior
  })
  top <- max(vapply(layers, max, numeric(1)))
  total <- Reduce(`+`, lapply(layers, function(l) exp(l - top)))
  exact <- grid_posterior(log(total), outer(centers, centers, function(m, n) {
    n - m
  }))
  expect_exact(fit$draws$difference, exact)
})

test_that("conversion rates give the posterior of their formulas", {
  data <- data.frame(
    g = c("a", "b"), buyers = c(31, 47), visitors = c(400, 390)
  )
  rows <- data.frame(
    g = rep(data$g, data$visitors),
    y = unlist(Map(
      function(x, n) rep(1:0, c(x, n - x)), data$buyers, data$visitors
    ))
  )
  fit <- precise_fit(rows, y, g,
    reference = "a", family = "binomial",
    priors = best_priors(
      center = prior_normal(-2, 1), effect = prior_normal(0, 0.5)
    )
  )
  # The center prior is on the mean log odds and the effect prior on the log
  # odds ratio.
  odds <- seq(-4, 0, length.out = 401)
  arm <- lapply(1:2, function(j) {
    stats::dbinom(
      data$buyers[j], data$visitors[j], stats::plogis(odds),
      log = TRUE
    )
  })
  log_posterior <- outer(arm[[1]], arm[[2]], `+`) +
    outer(odds, odds, function(p, q) {
      stats::dnorm((p + q) / 2, -2, 1, log = TRUE) +
        stats::dnorm(q - p, 0, 0.5, log = TRUE)
    })
  exact <- grid_posterior(log_posterior, outer(
    odds, odds, function(p, q) stats::plogis(q) - stats::plogis(p)
  ))
  expect_exact(fit$draws$difference, exact)
})

test_that("shrinkage gives the posterior of its formulas", {
  skip_on_cran()
  x <- withr::with_seed(5, stats::rnorm(12, 0.2, 1))
  se <- rep(c(0.5, 0.8, 1.1), 4)
  past <- data.frame(x = x, se = se)
  shrunk <- suppressWarnings(best_shrink(past, x, se,
    effects = "normal", seed = 1,
    sampler = best_sampler("precise", adapt_delta = 0.99)
  ))
  # Priors in SDs of the estimates: location N(0, 1), scale half-normal(1).
  # Given both, each effect has the usual normal posterior.
  unit <- stats::sd(x)
  x <- x / unit
  se <- se / unit
  grid <- expand.grid(
    location = seq(-4, 4, length.out = 201),
    scale = seq(0.0025, 5, length.out = 400)
  )
  log_weight <- stats::dnorm(grid$location, log = TRUE) +
    stats::dnorm(grid$scale, log = TRUE)
  for (j in seq_along(x)) {
    log_weight <- log_weight + stats::dnorm(
      x[j], grid$location, sqrt(grid$scale^2 + se[j]^2),
      log = TRUE
    )
  }
  weight <- exp(log_weight - max(log_weight))
  weight <- weight / sum(weight)
  exact <- vapply(seq_along(x), function(j) {
    pull <- grid$scale^2 / (grid$scale^2 + se[j]^2)
    sum(weight * (grid$location + pull * (x[j] - grid$location)))
  }, numeric(1)) * unit
  # The means of 12 effects, each with a Monte Carlo error under 0.01.
  expect_lt(max(abs(shrunk$experiments$mean - exact)), 0.04)
  location <- sum(weight * grid$location) * unit
  expect_lt(abs(mean(shrunk$hyper$location) - location), 0.04)
  scale <- sum(weight * grid$scale) * unit
  expect_lt(abs(mean(shrunk$hyper$scale) - scale), 0.04)
})

# Stored studies ---------------------------------------------------------------

stored <- function(name) {
  utils::read.csv(system.file("validation", name, package = "best2"))
}

# Limits of a quantity in a scenario: its own row, or the row for all.
limits_for <- function(tolerances, quantity, scenario) {
  own <- tolerances$quantity == quantity & tolerances$scenario == scenario
  if (!any(own) && !scenario %in% c("wrong_model", "functions")) {
    own <- tolerances$quantity == quantity & tolerances$scenario == "all"
  }
  tolerances[own, ]
}

test_that("every scenario of the main study is inside its tolerances", {
  tolerances <- stored("inference-tolerances.csv")
  study <- stored("inference.csv")
  expect_gte(min(study$experiments), 2000)
  measured <- setdiff(names(study), c("scenario", "experiments"))
  # Three limits are broken, and vignette("for-statisticians") says so: with a
  # few very large amounts that the treatment multiplies, the interval of the
  # means misses more on one side. validation/mean-tail.R measures it and
  # best2_message_long_tail tells the user. They have bounds of their own here.
  sparse <- study[study$scenario == "revenue_sparse_mean", ]
  expect_lt(sparse$miss_low, 0.07)
  expect_lt(sparse$miss_high, 0.0375)
  # From 0.2.0 the prior on the spreads is half-normal with 2.5 SDs, which
  # holds the truth with one group of 3 rows (validation/one-group.R). With 15
  # rows per arm it leaves the posterior wider than the spread of the
  # estimates, 1.10 in the run of 2026-12-22, by about its Monte Carlo error.
  # Wider is the safe side, and the coverage is inside its limits.
  small <- study[study$scenario == "small", ]
  expect_lt(small$spread_ratio - 2 * small$spread_ratio_mcse, 1.1)
  for (i in seq_len(nrow(study))) {
    for (quantity in measured) {
      known <- quantity %in% c("miss_low", "miss_high")
      if (study$scenario[i] == "revenue_sparse_mean" && known) next
      if (study$scenario[i] == "small" && quantity == "spread_ratio") next
      limits <- limits_for(tolerances, quantity, study$scenario[i])
      if (nrow(limits) == 0) next
      label <- paste(quantity, "of", study$scenario[i])
      expect_gte(study[[quantity]][i], limits$lower, label = label)
      expect_lte(study[[quantity]][i], limits$upper, label = label)
    }
  }
  # The negative control is there and fails by far.
  expect_lt(study$coverage[study$scenario == "wrong_model"], 0.5)
})

test_that("every claim about a function is inside its tolerance", {
  tolerances <- stored("inference-tolerances.csv")
  tolerances <- tolerances[tolerances$scenario == "functions", ]
  study <- stored("inference-functions.csv")
  expect_setequal(study$quantity, tolerances$quantity)
  # One limit is broken, and vignette("inference-tests") says so: the winner of
  # pooled arms keeps a little of its luck. It has a bound of its own here.
  broken <- study$quantity == "pairs_pooled_winner_bias"
  expect_gt(study$value[broken], 0)
  expect_lt(study$value[broken], 0.3)
  for (i in which(!broken)) {
    limits <- limits_for(tolerances, study$quantity[i], "functions")
    expect_gte(study$value[i], limits$lower, label = study$quantity[i])
    expect_lte(study$value[i], limits$upper, label = study$quantity[i])
  }
})

test_that("the prior of pooled arms is the one that does no harm", {
  study <- stored("pooling.csv")
  flat <- study[study$prior == "flat", ]
  expect_gt(min(flat$coverage), 0.93)
  expect_lt(max(flat$error), 1)
  # It never takes away more luck than the winner had.
  expect_gt(min(flat$luck_left), -0.05)
})

test_that("the default prior holds the truth at every size and difference", {
  study <- stored("default-prior.csv")
  default <- study[study$prior == "sd_2.5", ]
  # 1,000 studies per row: two simulation errors below the 92.5% of Bradley.
  expect_gt(min(default$coverage), 0.925)
  # The narrow prior of the first versions did not.
  expect_lt(min(study$coverage[study$prior == "sd_1"]), 0.9)
  one_group <- stored("default-prior-one-group.csv")
  default <- one_group[one_group$prior == "with_distance", ]
  # Below this size best_fit() prints a message (validation/one-group.R).
  enough <- default$rows >= defaults$one_group_rows
  expect_gt(min(default$coverage[enough]), 0.925)
  # The answer does not depend on how far the reference is.
  expect_lt(max(abs(default$bias)), 0.1)
})

test_that("the map of the families has no new holes", {
  map <- stored("stress.csv")
  expect_gte(min(map$experiments[!grepl("rounded", map$condition)]), 500)
  # The classic priors are nearly flat, and with 5 rows per arm 3% to 4% of
  # their fits ask for a longer run.
  expect_gt(min(map$converged[!grepl("classic", map$condition)]), 0.98)
  # Documented in vignette("when-to-trust"): another shape than the family's,
  # a horizon that nobody reached, a small arm with a long tail, and the few
  # fits of ratings that were not refused.
  known <- grepl(
    "^(lognormal|revenue) shape|followed 5-25|sizes 5000|rounded",
    map$condition
  )
  sound <- map[!known, ]
  # 500 experiments: 92.5% minus two simulation errors.
  expect_gt(min(sound$hdi), 0.90)
  expect_lt(max(sound$wrong_ship, sound$wrong_stop), 0.10)
  # The family of means is right where the lognormal ones are not.
  of_means <- grepl("^mean (shape|revenue) [a-z]", map$condition)
  means <- map[of_means & !grepl("sizes", map$condition), ]
  expect_equal(nrow(means), 16)
  expect_gt(min(means$hdi), 0.91)
  expect_lt(max(abs(means$arm_error)), 0.02)
  broken <- map[grepl("^revenue shape gamma_half n20000", map$condition), ]
  expect_gt(broken$arm_error, 1)
})

test_that("every effect size holds its truth", {
  study <- stored("effects.csv")
  expect_gt(min(study$hdi), 0.92)
  expect_gt(min(study$eti), 0.92)
})

test_that("survival holds the truth whatever the hazard does", {
  study <- stored("survival-family.csv")
  expect_true("steep_hazard" %in% study$scenario)
  expect_gt(min(study$coverage, study$survival_coverage), 0.925)
  expect_lt(max(study$coverage, study$survival_coverage), 0.975)
})

test_that("the checks ring when an assumption breaks and not before", {
  study <- stored("violations.csv")
  expect_gte(min(study$data_sets), 1000)
  expect_lt(max(study$alarms_upper), 0.06)
  expect_gt(min(study$detected), 0.8)
})

test_that("lists of launches keep near their promise", {
  study <- stored("launches.csv")
  used <- study[study$rule %in% c("smaller", "t"), ]
  kind <- used$effects %in% c("normal", "tails", "exponential")
  # Asked for at most 10% of useless launches.
  expect_lt(max(used$false[kind]), 0.15)
  # With 80% of useless changes no rule gets there: documented as a caveat.
  expect_lt(max(used$false), 0.25)
  points <- study[study$rule == "points", ]
  smaller <- used[used$rule == "smaller", ]
  expect_true(all(smaller$false < points$false))
})

test_that("published studies of real data give the published answers", {
  study <- stored("published.csv")
  ours <- study[study$call != "family = \"hurdle\"", ]
  expect_equal(nrow(ours), 4)
  # Within a fifth of a standard error, and a spread within 12%: the book
  # rounds to two digits, and the smallest study has eight pairs.
  expect_lt(max(abs(ours$best2 - ours$published) / ours$published_se), 0.25)
  # The small classes have 16 schools for 32 and 36 classes, about 2 rows per
  # covariate in an arm. From 0.2.0 the arms share their slopes there, as up
  # to 0.0.x; in 0.1.0, with a slope per arm, this row was 1.27 times its
  # published standard error. Every row is held to 15% again.
  # With an unknown spread the posterior of the mean of eight pairs is a t with
  # 7 degrees of freedom, whose SD is the standard error times sqrt(7 / 5)
  # (Gelman et al., 2013, sec. 3.2). The others have enough rows for 1.
  pairs <- ours$call == "pair = school"
  expect_equal(sum(pairs), 1)
  ratio <- ours$best2_sd / (ours$published_se * ifelse(pairs, sqrt(7 / 5), 1))
  expect_lt(max(abs(ratio - 1)), 0.15)
})

test_that("intervals shrink as they must in large samples", {
  tolerances <- stored("inference-tolerances.csv")
  limits <- function(quantity) {
    row <- limits_for(tolerances, quantity, "large")
    c(row$lower, row$upper)
  }
  inside <- function(x, quantity, noise = 0) {
    expect_gte(min(x + noise), limits(quantity)[1], label = quantity)
    expect_lte(max(x - noise), limits(quantity)[2], label = quantity)
  }
  inside(stored("large-bins.csv")$error_in_se, "error_in_se")
  width <- stored("large-width.csv")
  width <- width[width$rows >= 1e4 & !is.na(width$over_theory), ]
  expect_gte(max(width$rows), 1e7)
  inside(width$over_theory, "over_theory")

  study <- stored("large-coverage.csv")
  of_best <- grepl("^BEST", study$family)
  expect_lt(max(study$coverage[of_best]), limits("best_model_coverage")[2])
  ours <- study[!of_best, ]
  # Two simulation errors of a share, of a mean and of an SD.
  n <- ours$experiments
  inside(ours$coverage, "coverage", 2 * sqrt(0.95 * 0.05 / n))
  inside(ours$bias_ratio, "bias_ratio", 2 / sqrt(n))
  inside(ours$spread_ratio, "spread_ratio", 2 / sqrt(2 * n))
  inside(ours$converged, "converged", 2 * sqrt(0.99 * 0.01 / n))
})

test_that("best2 does not follow the original BEST into the collapse", {
  study <- stored("large-best.csv")
  # With the same priors both give the same interval, where the model fits.
  # An HDI from the effective draws of one run of each varies by 3% to 4%.
  same <- study[study$data %in% c("normal", "t4", "outliers"), ]
  expect_lt(max(abs(same$width_ratio - 1)), 0.15)
  expect_lt(abs(mean(same$width_ratio) - 1), 0.02)
  # 60% of zeros: BEST gives an interval of nearly no width, best2 refuses.
  collapsed <- study[study$data == "zeros_60", ]
  expect_lt(max(collapsed$best_width), 0.01)
  expect_true(all(is.na(collapsed$best2_width)))
})

# The scenarios of validation/inference.R, with the same arguments.
inference_fit <- function(name, seed = 1, n = NULL) {
  scenario <- switch(name,
    normal = list("normal", n = 500, lift = 0.03),
    skewed = list("skewed", n = 500, lift = 0.15),
    revenue = list("revenue", n = 5000, lift = 0.15),
    conversion = list("conversion", n = 5000, lift = 0.15),
    orders = list("orders", n = 1000, lift = 0.15),
    retention = list("retention", n = 1000, lift = 0.2)
  )
  scenario$n <- n %||% scenario$n
  data <- do.call(best_simulate, c(scenario, seed = seed))
  arguments <- switch(name,
    skewed = list(family = "lognormal"),
    revenue = list(family = "hurdle"),
    conversion = list(family = "binomial"),
    orders = list(family = "count"),
    retention = list(
      outcome = quote(time), family = "survival", event = quote(event),
      horizon = 30
    )
  )
  fit <- suppressMessages(suppressWarnings(
    do.call(best_fit, utils::modifyList(
      list(
        data = data, outcome = quote(y), group = quote(arm), seed = seed,
        sampler = best_sampler(cores = 1)
      ),
      arguments %||% list()
    ))
  ))
  list(
    draws = contrast_draws(fit)$difference,
    truth = attr(data, "truth")$difference[2]
  )
}
live_scenarios <- c(
  "normal", "skewed", "revenue", "conversion", "orders", "retention"
)

test_that("the models still give the answers of the stored study", {
  skip_on_cran()
  answers <- stored("inference-answers.csv")
  for (name in live_scenarios) {
    old <- answers[answers$scenario == name, ]
    draws <- inference_fit(name)$draws
    # On failure: the model changed, so run validation/inference.R again.
    noise <- sqrt(2) * max(old$mcse, posterior::mcse_mean(draws))
    expect_lt(abs(mean(draws) - old$mean) / noise, 4.5, label = name)
    expect_equal(stats::sd(draws), old$sd, tolerance = 0.1, label = name)
  }
})

test_that("intervals hold the truth in new experiments", {
  skip_on_cran()
  skip_on_covr()
  held <- unlist(lapply(live_scenarios, function(name) {
    vapply(101:140, function(seed) {
      x <- inference_fit(name, seed = seed)
      limits <- compute_interval(x$draws, 0.95, "hdi")
      limits[1] <= x$truth && x$truth <= limits[2]
    }, logical(1))
  }))
  # 240 experiments at 95%: fewer than 214 held happens once in 10,000 runs.
  expect_gte(sum(held), stats::qbinom(1e-4, length(held), 0.95))
})

test_that("rates measured on the same units hold the truth", {
  tolerances <- stored("inference-tolerances.csv")
  study <- stored("matched-rates.csv")
  expect_gte(min(study$experiments), 2000)
  for (quantity in c(
    "coverage", "miss_low", "miss_high", "false_ship", "spread_ratio",
    "width_ratio"
  )) {
    for (i in which(!is.na(study[[quantity]]))) {
      # Few units on which the arms differ: best2_message_few_discordant.
      few <- study$discordant[i] < 10 && quantity != "width_ratio"
      scenario <- if (few) "matched_few" else "matched"
      limits <- limits_for(tolerances, quantity, scenario)
      label <- paste(
        quantity, "with", study$units[i], "units, rate", study$reference[i],
        "and rho", study$rho[i]
      )
      expect_gte(study[[quantity]][i], limits$lower, label = label)
      expect_lte(study[[quantity]][i], limits$upper, label = label)
    }
  }
})
