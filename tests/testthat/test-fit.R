test_that("the classic priors reproduce the posterior of BEST", {
  skip_on_cran()
  # BEST 0.5.4. The fixture is created by data-raw/best_reference.R.
  cases <- readRDS(test_path("fixtures", "best_reference.rds"))
  for (name in names(cases)) {
    case <- cases[[name]]
    data <- tibble::tibble(
      g = rep(c("a", "b"), c(length(case$reference), length(case$treatment))),
      y = c(case$reference, case$treatment)
    )
    fit <- best_fit(
      data, y, g,
      reference = "a",
      priors = best_priors("classic"),
      sampler = best_sampler("precise"),
      seed = 2
    )
    for (i in seq_len(nrow(case$summary))) {
      expected <- case$summary[i, ]
      draws <- posterior::extract_variable_matrix(fit$draws, expected$variable)
      # A statistic agrees when it is within 4 combined Monte Carlo standard
      # errors, or when its gap is below 2% of a posterior SD. The reference
      # averages 16 runs of BEST. Against 16 seeds of best2 the largest of
      # the 48 gaps was 2% of a posterior SD, as Monte Carlo error allows.
      z <- compute_z_scores(draws, expected)
      gap <- compute_gaps(draws, expected) / stats::sd(draws)
      agree <- abs(gap) < 0.02 | abs(z) < 4
      expect_true(
        all(agree),
        label = paste(
          expected$variable, "in", name, ": z", paste(round(z, 2),
            collapse = ", "
          ), "gap", paste(round(gap, 3), collapse = ", ")
        )
      )
    }
  }
})

test_that("the effect is treatment minus reference", {
  fit <- local_example_fit()
  expect_equal(fit$arms$name, c("placebo", "drug"))
  expect_equal(fit$arms$n, c(42L, 47L))
  expect_gt(median(fit$draws$difference), 0)
  expect_equal(
    fit$draws$mu_treatment - fit$draws$mu_reference,
    fit$draws$difference
  )

  skip_on_cran()
  flipped <- best_fit(smart_drug, iq, group, reference = "drug", seed = 1)
  expect_lt(median(flipped$draws$difference), 0)
})

test_that("a character group needs a reference", {
  data <- transform(smart_drug, group = as.character(group))
  expect_input_error(best_fit(data, iq, group))
  expect_input_error(best_fit(data, iq, group, reference = "other"))
})

test_that("invalid arguments are rejected before sampling", {
  d <- tibble::tibble(y = c(1, 2, 3, 4), g = factor(c("a", "a", "b", "b")))
  expect_input_error(best_fit(d))
  expect_input_error(best_fit(d, y, g, priors = list()))
  expect_input_error(best_fit(d, y, g, sampler = list()))
  expect_input_error(best_fit(d, y, g, seed = 1.5))
})

test_that("more than two arms are fitted against the reference", {
  skip_on_cran()
  withr::local_seed(5)
  d <- tibble::tibble(
    y = c(rnorm(40), rnorm(40, 1), rnorm(40, 2)),
    g = factor(rep(c("A", "B", "C"), each = 40))
  )
  fit <- best_fit(d, y, g, seed = 1)
  expect_equal(fit$contrasts$variable, c("difference[2]", "difference[3]"))
  expect_equal(
    fit$draws[["mu[3]"]] - fit$draws[["mu[1]"]],
    fit$draws[["difference[3]"]]
  )
  expect_gt(median(fit$draws[["difference[3]"]]), 1.3)
  expect_output(print(fit), "3 arms against A")
})

test_that("a covariate narrows the interval and recovers its slope", {
  skip_on_cran()
  withr::local_seed(3)
  n <- 300
  x <- rnorm(2 * n, 50, 10)
  data <- tibble::tibble(
    x = x,
    arm = rep(c("A", "B"), each = n),
    y = 5 + 0.7 * x + rep(c(0, 2), each = n) + rnorm(2 * n, sd = 7)
  )
  raw <- best_fit(data, y, arm, reference = "A", seed = 1)
  adjusted <- best_fit(data, y, arm, reference = "A", covariates = x, seed = 1)
  expect_lt(sd(adjusted$draws$difference), 0.85 * sd(raw$draws$difference))

  # Per-arm slopes with the covariate centred at the pooled mean (Lin, 2013)
  ols <- summary(lm(y ~ arm * I(x - mean(x)), data))$coefficients
  expect_equal(
    median(adjusted$draws$b_x_reference),
    ols["I(x - mean(x))", "Estimate"],
    tolerance = 0.05
  )
  error <- median(adjusted$draws$difference) - ols["armB", "Estimate"]
  expect_lt(abs(error), 0.3 * ols["armB", "Std. Error"])
})

test_that("results follow the units of the outcome", {
  skip_on_cran()
  data <- transform(smart_drug, scaled = 1000 * iq - 5)
  precise <- best_sampler(iter = 6000)
  a <- best_fit(smart_drug, iq, group, seed = 1, sampler = precise)
  b <- best_fit(data, scaled, group, seed = 1, sampler = precise)
  expect_equal(
    1000 * median(a$draws$difference),
    median(b$draws$difference),
    tolerance = 0.02
  )
})

test_that("a normal likelihood with classic priors matches the normal theory", {
  skip_on_cran()
  withr::local_seed(4)
  data <- tibble::tibble(g = factor(rep(1:2, each = 200)), y = rnorm(400))
  fit <- best_fit(
    data, y, g,
    seed = 1,
    sampler = best_sampler(iter = 6000),
    priors = best_priors("classic", nu = prior_fixed(Inf))
  )
  welch <- t.test(y ~ g, data)
  expect_true(all(is.infinite(fit$draws$nu)))
  expect_equal(
    mean(fit$draws$difference),
    unname(diff(welch$estimate)),
    tolerance = 0.03
  )
  expect_equal(sd(fit$draws$difference), welch$stderr, tolerance = 0.03)
})

test_that("prior_only samples the prior on the effect in outcome units", {
  skip_on_cran()
  fit <- best_fit(
    smart_drug, iq, group,
    prior_only = TRUE,
    seed = 1,
    sampler = best_sampler(iter = 6000),
    priors = best_priors(effect = prior_normal(1, 3))
  )
  expect_equal(mean(fit$draws$difference), 1, tolerance = 0.15)
  expect_equal(sd(fit$draws$difference), 3, tolerance = 0.05)
})

test_that("large arms are compressed and give the same answer", {
  skip_on_cran()
  withr::local_seed(6)
  n <- 3000
  d <- tibble::tibble(
    g = rep(c("a", "b"), each = n),
    y = c(rt(n, 4), 0.2 + rt(n, 4))
  )
  compressed <- best_fit(
    d, y, g,
    reference = "a", seed = 1,
    sampler = best_sampler(iter = 5000)
  )
  full <- best_fit(
    d, y, g,
    reference = "a", seed = 1,
    sampler = best_sampler(iter = 5000, max_points = Inf)
  )
  expect_equal(unname(compressed$compression), c("bins", "bins"))
  expect_lt(nrow(compressed$points), 2 * defaults$n_bins + 1)
  # Agreement within 5% of a posterior SD, the limit of
  # validation/compression.R, plus 4 combined Monte Carlo standard errors:
  # a tail quantile of 16,000 draws moves by about 2% of an SD on its own.
  a <- compressed$draws$difference
  b <- full$draws$difference
  summaries <- list(
    list(value = mean, se = posterior::mcse_mean),
    list(
      value = \(x) quantile(x, 0.025, names = FALSE),
      se = \(x) posterior::mcse_quantile(x, 0.025, names = FALSE)
    ),
    list(
      value = \(x) quantile(x, 0.975, names = FALSE),
      se = \(x) posterior::mcse_quantile(x, 0.975, names = FALSE)
    )
  )
  for (s in summaries) {
    noise <- sqrt(s$se(a)^2 + s$se(b)^2)
    expect_lt(abs(s$value(a) - s$value(b)), 0.05 * sd(b) + 4 * noise)
  }
})

test_that("covariates in large arms use the two-stage path", {
  skip_on_cran()
  withr::local_seed(7)
  n <- 2000
  d <- tibble::tibble(g = rep(c("a", "b"), each = n), x = rnorm(2 * n))
  d$y <- 1 + 0.3 * (d$g == "b") + 2 * d$x + rnorm(2 * n)
  expect_message(
    fit <- best_fit(d, y, g, reference = "a", covariates = x, seed = 1),
    class = "best2_message_two_stage"
  )
  expect_equal(fit$covariates$method, "two_stage")
  expect_equal(fit$covariates$slopes$slope, c(2, 2), tolerance = 0.05)
  expect_equal(median(fit$draws$difference), 0.3, tolerance = 0.2)
})

test_that("the fit records how to repeat it", {
  fit <- local_example_fit()
  expect_equal(fit$seed, 1L)
  expect_named(fit$version, c(
    "best2", "rstan", "stan", "r", "stanheaders", "rstan_built_under_r",
    "stanheaders_built_under_r", "platform"
  ))
  expect_equal(fit$schema, fit_schema)
  expect_no_error(validate_best2_fit(fit))
})

test_that("one group is compared with a reference value", {
  skip_on_cran()
  d <- subset(smart_drug, group == "drug")
  fit <- best_fit(d, iq, reference = 100, rope = 2, seed = 1)
  expect_equal(nrow(fit$arms), 1)
  expect_equal(fit$draws$difference, fit$draws$mu - 100)
  expect_gt(mean(fit$draws$difference > 0), 0.99)
  out <- capture.output(print(fit))
  expect_equal(out[1], "iq: center minus 100")
  expect_true(any(grepl("Inside +/-2 ", out, fixed = TRUE)))
})

test_that("the one-group prior is centred on the reference value", {
  skip_on_cran()
  d <- subset(smart_drug, group == "drug")
  fit <- suppressWarnings(
    best_fit(d, iq,
      reference = 100, prior_only = TRUE, seed = 1,
      sampler = best_sampler(iter = 6000)
    ),
    classes = "best2_warning_divergences"
  )
  expect_lt(abs(mean(fit$draws$difference)), 0.6)
  # 2.5 times the spread around the reference, which adds the distance to it.
  spread <- sqrt(stats::var(d$iq) + (mean(d$iq) - 100)^2)
  expect_equal(sd(fit$draws$difference), 2.5 * spread, tolerance = 0.05)
})

test_that("a distant reference does not pull one group toward it", {
  # With the prior 1 SD wide, 10 values around 102 gave a center of 50
  # against a reference of 0.
  data <- data.frame(y = withr::with_seed(1, stats::rnorm(10, 100, 15)))
  center <- vapply(c(0, 100, 1000), function(reference) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      data, y,
      reference = reference, seed = 1
    )))
    stats::median(fit$draws$mu)
  }, numeric(1))
  se <- stats::sd(data$y) / sqrt(10)
  expect_true(all(abs(center - mean(data$y)) < 0.5 * se))
})

test_that("a small study keeps a large difference", {
  # 5 rows per arm, 3 SD apart.
  data <- data.frame(
    g = rep(c("a", "b"), each = 5),
    y = c(-1, -0.5, 0, 0.5, 1, 2, 2.5, 3, 3.5, 4)
  )
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, g,
    reference = "a", seed = 1
  )))
  expect_gt(stats::median(fit$draws$difference), 2.7)
})

test_that("one-group mode rejects arguments that need arms", {
  d <- subset(smart_drug, group == "drug")
  expect_error(best_fit(d, iq, reference = "a"),
    class = "best2_error_bad_argument"
  )
  expect_error(best_fit(d, iq, covariates = iq),
    class = "best2_error_bad_argument"
  )
})

test_that("a covariate that predicts the outcome exactly is refused", {
  d <- data.frame(g = rep(c("a", "b"), each = 30), x = stats::rnorm(60))
  d$y <- 2 * d$x + (d$g == "b")
  expect_error(
    best_fit(d, y, g, reference = "a", covariates = x),
    class = "best2_error_exact_covariate"
  )
})

test_that("chains that never move fail the convergence check", {
  draws <- posterior::draws_df(
    mu_reference = rep(1, 400), mu_treatment = rep(2, 400),
    sigma_reference = rep(1, 400), sigma_treatment = rep(1, 400),
    difference = rep(1, 400), nu = rep(30, 400)
  )
  diagnostics <- diagnose_fit(draws, NULL, 2)
  expect_false(diagnostics$converged)
  failed <- diagnostics$failed$variable
  expect_true(all(c("mu_reference", "difference") %in% failed))
})

test_that("a fit with every chain frozen warns without failing", {
  draws <- posterior::draws_df(
    mu_reference = rep(1, 400), mu_treatment = rep(2, 400),
    sigma_reference = rep(1, 400), sigma_treatment = rep(1, 400),
    difference = rep(1, 400), nu = rep(30, 400)
  )
  fit <- list(
    diagnostics = diagnose_fit(draws, NULL, 2),
    sampler = best_sampler()
  )
  expect_warning(
    warn_diagnostics(fit),
    "never change",
    class = "best2_warning_not_converged"
  )
})

test_that("the covariate gain matches 1 - rho^2", {
  # Deng et al. (2013, sec. 3.2): a covariate with correlation rho leaves
  # 1 - rho^2 of the variance of the difference.
  withr::local_seed(21)
  n <- 20000
  arms <- tibble::tibble(arm = 1:2, name = c("a", "b"), n = c(n, n))
  index <- rep(1:2, each = n)
  x <- matrix(stats::rnorm(2 * n))
  rho <- 0.6
  z <- rho * x[, 1] + sqrt(1 - rho^2) * stats::rnorm(2 * n)
  gain <- adjustment_gain(z, x, index, arms)
  expect_equal(gain$variance_ratio, 1 - rho^2, tolerance = 0.05)
  expect_equal(unname(gain$r2), rep(rho^2, 2), tolerance = 0.05)
  expect_equal(gain$multiplier, 1 / gain$variance_ratio)
})

test_that("shared slopes charge each arm its share of the degrees of freedom", {
  withr::local_seed(22)
  arms <- tibble::tibble(arm = 1:2, name = c("a", "b"), n = c(6, 10))
  index <- rep(1:2, c(6, 10))
  x <- matrix(stats::rnorm(16))
  z <- index + 2 * x[, 1] + stats::rnorm(16)
  gain <- adjustment_gain(z, x, index, arms, common = TRUE)
  raw <- tapply(z, index, stats::var)
  residual_var <- (1 - gain$r2) * raw
  # Summed over the arms, the residual variances times their degrees of
  # freedom give the residual sum of squares of least squares, which has
  # 16 - 2 - 1 degrees of freedom.
  df <- c(6, 10) - 1 - c(6, 10) / 16
  ls <- stats::lm(z ~ factor(index) + x[, 1])
  expect_equal(sum(residual_var * df), stats::deviance(ls))
  expect_equal(sum(df), stats::df.residual(ls))
})

test_that("a variance ratio above 100% prints as it is", {
  fit <- list(
    notes = tibble::tibble(class = character()),
    covariates = list(gain = list(
      r2 = c(a = 0, b = 0), variance_ratio = 1.02, multiplier = 1 / 1.02
    ))
  )
  lines <- format_adjustment(fit, c(0, 1), c(0, 1))
  expect_match(lines[1], "102% of its unadjusted variance")
  expect_match(lines[1], "worth 0.98 times the rows")
})

test_that("fits with covariates print and glance their gain", {
  skip_on_cran()
  fit <- local_kind_fit("covariates")
  expect_output(print(fit), "times the rows")
  expect_true(is.finite(glance(fit)$variance_ratio))
  expect_lt(glance(fit)$variance_ratio, 1)
})

test_that("a table of counts fits like the rows it stands for", {
  skip_on_cran()
  counts <- data.frame(
    arm = rep(c("a", "b"), each = 6),
    minutes = c(1:6, 2:7),
    n = c(5, 9, 14, 9, 5, 2, 3, 8, 15, 10, 6, 2)
  )
  rows <- counts[rep(seq_len(nrow(counts)), counts$n), ]
  # Seven distinct values look ordinal, which the fit rightly says.
  weighted <- suppressWarnings(best_fit(counts, minutes, arm,
    reference = "a", weights = n, seed = 4
  ))
  expanded <- suppressWarnings(
    best_fit(rows, minutes, arm, reference = "a", seed = 4)
  )
  expect_equal(weighted$arms$n, expanded$arms$n)
  expect_equal(weighted$draws$difference, expanded$draws$difference)
  bad <- counts
  bad$n[1] <- 1.5
  expect_error(best_fit(bad, minutes, arm, reference = "a", weights = n),
    class = "best2_error_bad_argument"
  )
})

test_that("a group of two different values can be fitted", {
  data <- data.frame(g = c("a", "a", "b", "b", "b"), y = c(1, 3, 2, 5, 3))
  fit <- suppressWarnings(best_fit(data, y, g, reference = "a", seed = 1))
  expect_lt(abs(mean(fit$draws$difference) - 1.3), 0.7)
})

test_that("nearly equal values don't stop the chains of the classic priors", {
  # The start of sigma, from the MAD, was below the lower limit of its prior.
  data <- data.frame(
    g = rep(c("a", "b"), each = 3), y = c(0.08, 0.23, 0.43, -2.2, 1.15, 1.1501)
  )
  fit <- suppressWarnings(best_fit(
    data, y, g,
    reference = "a", priors = best_priors("classic"), seed = 1
  ))
  expect_s3_class(fit, "best2_fit")
})

test_that("chains move well with three rows per group", {
  skip_on_cran()
  # With a fixed step for the centers this fit had an effective sample size of
  # 50 in the tail.
  ess <- vapply(1:5, function(i) {
    data <- withr::with_seed(i, data.frame(
      g = rep(c("a", "b"), each = 3), y = stats::rnorm(6)
    ))
    fit <- suppressWarnings(best_fit(
      data, y, g,
      reference = "a", priors = best_priors("classic"), seed = 1
    ))
    posterior::ess_tail(posterior::extract_variable_matrix(
      fit$draws, "difference"
    ))
  }, numeric(1))
  expect_gt(min(ess), 200)
})

test_that("the normal model gets the same likelihood from one point per arm", {
  points <- tibble::tibble(
    arm = rep(1:2, c(5, 4)),
    value = c(0.2, -1, 2, 0.4, 1.1, 3, -0.5, 0.7, 1.9),
    weight = c(1, 4, 2, 1, 1, 3, 1, 1, 2),
    ss = c(0, 0.3, 0.1, 0, 0, 0.5, 0, 0, 0)
  )
  log_lik <- function(p, center, sigma) {
    sum(p$weight * stats::dnorm(p$value, center[p$arm], sigma[p$arm], TRUE)) -
      sum(p$ss / (2 * sigma[p$arm]^2))
  }
  one <- one_point_per_arm(points)
  expect_length(one$value, 2)
  for (center in list(c(0, 1), c(-2, 0.3))) {
    expect_equal(
      log_lik(one, center, c(0.7, 2)), log_lik(points, center, c(0.7, 2))
    )
  }
})

test_that("families without a group say what they need", {
  d <- data.frame(y = stats::rexp(20) + 1, n = 20L, k = 5L)
  expect_error(
    best_fit(d, y, family = "survival"),
    class = "best2_error_unsupported"
  )
  expect_error(
    best_fit(d, y, family = "lognormal"),
    class = "best2_error_unsupported"
  )
  expect_error(
    best_fit(d, k, family = "binomial"),
    class = "best2_error_bad_argument"
  )
})

test_that("counts with trials can't take covariates", {
  d <- data.frame(g = c("a", "b"), k = c(5, 7), n = c(50, 50), x = 1:2)
  expect_error(
    best_fit(d, k, g,
      reference = "a", trials = n, covariates = x,
      family = "binomial"
    ),
    class = "best2_error_unsupported"
  )
})

test_that("scaling needs a finite center and a positive scale", {
  expect_error(
    best_fit(smart_drug, iq, group, scaling = list(center = 100, scale = 0)),
    class = "best2_error_bad_argument"
  )
})

test_that("weights select one column", {
  d <- data.frame(g = c("a", "b"), y = 1:2, w = 1, v = 2)
  expect_error(
    best_fit(d, y, g, reference = "a", weights = c(w, v)),
    class = "best2_error_bad_argument"
  )
})

test_that("a fit is checked before methods read it", {
  fit <- local_example_fit()
  expect_error(validate_best2_fit(list()), class = "best2_error_bad_fit")
  old <- fit
  old$schema <- "0"
  expect_error(validate_best2_fit(old), class = "best2_error_old_fit")
  short <- fit
  short$draws <- posterior::subset_draws(fit$draws, variable = "nu")
  expect_error(validate_best2_fit(short), class = "best2_error_bad_fit")
})

test_that("keep_stanfit keeps the stanfit", {
  skip_on_cran()
  fit <- suppressMessages(best_fit(smart_drug, iq, group,
    seed = 1,
    sampler = best_sampler(
      chains = 1, iter = 400, warmup = 200,
      keep_stanfit = TRUE
    )
  ))
  expect_s4_class(fit$stanfit, "stanfit")
})

test_that("many arms bring a hint to pool them", {
  skip_on_cran()
  d <- data.frame(
    g = rep(sprintf("arm%02d", 1:21), each = 3), y = stats::rnorm(63)
  )
  expect_message(
    suppressWarnings(best_fit(d, y, g,
      reference = "arm01", seed = 1,
      sampler = best_sampler(chains = 1, iter = 300, warmup = 150)
    )),
    class = "best2_message_many_arms"
  )
})

test_that("divergences are warned about", {
  fit <- local_example_fit()
  fit$diagnostics$divergences <- 5
  expect_warning(warn_diagnostics(fit), class = "best2_warning_divergences")
})

test_that("a gamma prior on nu and a t prior on the difference reach Stan", {
  skip_on_cran()
  fit <- suppressMessages(suppressWarnings(best_fit(smart_drug, iq, group,
    seed = 1,
    priors = best_priors(
      nu = prior_gamma(2, 0.1), effect = prior_student_t(0, 2, 3)
    ),
    sampler = best_sampler(chains = 1, iter = 400, warmup = 200)
  )))
  expect_s3_class(fit, "best2_fit")
})

test_that("the two-arm check names the function from its frame or its call", {
  three <- local_extra_fit("three")
  wrapper <- function(fit) check_two_arms(fit)
  expect_error(
    wrapper(three), "wrapper\\(\\)",
    class = "best2_error_two_arms_only"
  )
  expect_error(
    check_two_arms(three, call = quote(best_power())),
    "best_power",
    class = "best2_error_two_arms_only"
  )
})

# Until 0.3.2 the draws of the prior passed for a result: a decision, a row of
# the registry, a ranking (issue 52).
test_that("functions that need the data refuse a fit of the prior alone", {
  skip_on_cran()
  fit <- local_extra_fit("prior_only")
  data <- fit_cache[["data_prior_only"]]
  path <- withr::local_tempfile(fileext = ".csv")
  calls <- list(
    \() best_decide(fit), \() best_assumptions(fit),
    \() best_sensitivity(fit), \() best_frequentist(fit, data),
    \() best_bayes_factor(fit), \() best_more_data(fit),
    \() best_predictive_success(fit, n = 100), \() best_quality(fit = fit),
    \() best_estimate(fit), \() best_summarise(fit), \() best_rank(fit),
    \() best_pairs(fit), \() best_impact(fit, reach = 10),
    \() best_quantile_effects(fit, data),
    \() best_registry_add(path, fit, experiment = "e", metric = "m")
  )
  for (call in calls) {
    expect_error(call(), class = "best2_error_prior_only")
  }
  expect_false(file.exists(path))
  # What describes the draws stays, and says what they are.
  expect_no_error(best_effects(fit))
  expect_no_error(best_diagnose(fit))
  report <- suppressMessages(best_report(fit))
  expect_match(report[["priors"]], "^The fit sampled the prior alone")
  expect_match(report[["results"]], "^Prior median")
  expect_match(autoplot(fit)$labels$caption, "prior alone, without the data")
  expect_null(autoplot(local_example_fit())$labels$caption)
})
