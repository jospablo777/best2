test_that("the closed form matches numerical integration", {
  estimate <- 0.3
  variance <- 0.01
  tau <- 0.5
  marginal_1 <- stats::integrate(function(d) {
    stats::dnorm(estimate, d, sqrt(variance)) * stats::dnorm(d, 0, tau)
  }, -Inf, Inf)$value
  marginal_0 <- stats::dnorm(estimate, 0, sqrt(variance))
  expect_equal(
    log_bf10_normal(estimate, variance, tau),
    log(marginal_1 / marginal_0),
    tolerance = 1e-8
  )
  # One-sided: the half-normal prior above 0.
  above <- stats::integrate(function(d) {
    stats::dnorm(estimate, d, sqrt(variance)) * 2 * stats::dnorm(d, 0, tau)
  }, 0, Inf)$value
  expect_equal(
    log_bf10_normal(estimate, variance, tau, side = 1),
    log(above / marginal_0),
    tolerance = 1e-8
  )
})

test_that("the grid agrees with the closed form", {
  for (z in c(0, 1, 3, 8)) {
    variance <- 0.04
    estimate <- z * sqrt(variance)
    # A normal prior off zero goes through the grid.
    shifted <- resolve_prior(prior_normal(1e-12, 0.7), 1)
    expect_equal(
      log_bf10(estimate, variance, shifted),
      log_bf10_normal(estimate, variance, 0.7),
      tolerance = 1e-5, label = paste("z =", z)
    )
    for (side in c(-1, 1)) {
      expect_equal(
        log_bf10(estimate, variance, shifted, side = side),
        log_bf10_normal(estimate, variance, 0.7, side = side),
        tolerance = 1e-4, label = paste("z =", z, "side", side)
      )
    }
  }
})

test_that("large z values stay finite", {
  t_prior <- resolve_prior(prior_student_t(0, 1, df = 3), 1)
  expect_true(is.finite(log_bf10(5, 0.0001, t_prior)))
  expect_true(is.finite(log_bf10_normal(5, 0.0001, 1)))
})

test_that("the likelihood is recovered by dividing out the fitted prior", {
  # Normal prior N(0, 1) and likelihood N(0.4, 0.2^2): the posterior is
  # normal, and the weights recover the likelihood.
  withr::local_seed(3)
  v_post <- 1 / (1 / 0.04 + 1)
  m_post <- v_post * 0.4 / 0.04
  draws <- stats::rnorm(2e5, m_post, sqrt(v_post))
  fitted <- resolve_prior(prior_normal(0, 1), 1)
  recovered <- likelihood_from_draws(draws, fitted)
  expect_equal(recovered$estimate, 0.4, tolerance = 0.01)
  expect_equal(recovered$variance, 0.04, tolerance = 0.03)
})

test_that("Bayes factors come out for a fitted effect", {
  skip_on_cran()
  fit <- local_example_fit()
  bf <- best_bayes_factor(fit, prior = prior_normal(0, 5))
  expect_s3_class(bf, "best2_bayes_factor")
  expect_named(bf, c(
    "contrast", "direction", "estimate", "std_error", "bf10", "log_bf10",
    "log_bf10_mcse", "prior_needed",
    "prior"
  ))
  expect_equal(bf$bf10, exp(bf$log_bf10))
  expect_equal(
    bf$log_bf10,
    log_bf10_normal(bf$estimate, bf$std_error^2, 5)
  )
  better <- best_bayes_factor(fit, prior = prior_normal(0, 5), "better")
  worse <- best_bayes_factor(fit, prior = prior_normal(0, 5), "worse")
  # The two halves average to the two-sided factor.
  expect_equal((better$bf10 + worse$bf10) / 2, bf$bf10, tolerance = 1e-8)
  expect_output(print(bf), "BF10 = ")
})

test_that("the fitted estimate matches the classical one", {
  skip_on_cran()
  fit <- local_example_fit()
  bf <- best_bayes_factor(fit, prior = prior_normal(0, 5))
  draws <- contrast_draws(fit, 1)$difference
  # With a wide default prior the weights barely move the draws.
  expect_equal(bf$estimate, mean(draws), tolerance = 0.05)
  expect_equal(bf$std_error, stats::sd(draws), tolerance = 0.1)
})

test_that("classic priors and transformed families are refused", {
  fit <- new_test_fit(difference = stats::rnorm(400, 1, 0.2), n_draws = 400)
  fit$scaling <- list(center = 0, scale = 1)
  fit$priors <- best_priors("classic")
  expect_error(best_bayes_factor(fit), class = "best2_error_bad_argument")
  expect_s3_class(
    best_bayes_factor(fit, prior = prior_normal(0, 1)),
    "best2_bayes_factor"
  )
  fit$family <- "lognormal"
  expect_error(
    best_bayes_factor(fit, prior = prior_normal(0, 1)),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_bayes_factor(fit, prior = prior_gamma()),
    class = "best2_error_bad_argument"
  )
})

test_that("Bayes factors work for conversions on the log odds ratio", {
  skip_on_cran()
  fit <- local_kind_fit("binomial")
  bf <- best_bayes_factor(fit)
  expect_true(is.finite(bf$bf10))
  expect_equal(attr(bf, "scale"), "log odds ratio")
})

test_that("under no effect the Bayes factor rarely passes 20", {
  # Ville's inequality bounds P(BF10 >= 1/alpha | H0) by alpha; with one
  # look it holds by Markov's inequality, since E[BF10 | H0] = 1.
  withr::local_seed(8)
  variance <- 0.01
  bf <- exp(log_bf10_normal(
    stats::rnorm(20000, 0, sqrt(variance)), variance, 0.3
  ))
  expect_lt(mean(bf >= 20), 0.05)
  mcse <- stats::sd(bf) / sqrt(length(bf))
  expect_lt(abs(mean(bf) - 1), 4 * mcse)
})

test_that("the prior that a conclusion needs is the one of Kruschke (2021)", {
  skip_on_cran()
  fit <- best_fit(smart_drug, iq, group, seed = 1)
  bf <- best_bayes_factor(fit, prior = prior_normal(0, 5))
  odds <- bf$prior_needed / (1 - bf$prior_needed) * exp(abs(bf$log_bf10))
  expect_equal(odds / (1 + odds), 0.95)
  # His figure 2: a Bayes factor of 10 needs 0.655.
  expect_equal(19 / (19 + 10), 0.655, tolerance = 1e-3)
})

test_that("the prior of a Bayes factor must be normal, t or a mixture", {
  expect_error(
    best_bayes_factor(local_example_fit(), prior = prior_gamma(2, 1)),
    class = "best2_error_bad_argument"
  )
})

test_that("Bayes factors take the fit's prior, a given prior or a default", {
  skip_on_cran()
  chosen <- best_bayes_factor(local_extra_fit("chosen"))
  expect_s3_class(chosen, "best2_bayes_factor")
  rates <- best_bayes_factor(local_kind_fit("binomial"))
  expect_s3_class(rates, "best2_bayes_factor")
  given <- best_bayes_factor(local_example_fit(), prior = prior_normal(0, 2))
  lower <- local_example_fit()
  lower$better <- "lower"
  for (direction in c("better", "worse")) {
    one_sided <- best_bayes_factor(lower, direction = direction)
    expect_output(print(one_sided), "direction")
  }
  expect_output(print(given), "BF10")
})

test_that("ratios are written in full or in scientific notation", {
  expect_equal(format_ratio(Inf), "Inf")
  expect_match(format_ratio(2.5e7), "e\\+07")
  expect_match(format_ratio(1e-5), "e-05")
})

test_that("the Monte Carlo SE of the log Bayes factor matches its spread", {
  skip_on_cran()
  quick <- best_sampler(chains = 2, iter = 1500, warmup = 500)
  log_bf <- vapply(1:12, function(seed) {
    fit <- suppressMessages(suppressWarnings(
      best_fit(smart_drug, iq, group, seed = seed, sampler = quick)
    ))
    best_bayes_factor(fit)$log_bf10
  }, numeric(1))
  fit <- suppressMessages(suppressWarnings(
    best_fit(smart_drug, iq, group, seed = 1, sampler = quick)
  ))
  out <- best_bayes_factor(fit)
  # Twelve fits give the spread to within about a fifth of its value.
  expect_gt(out$log_bf10_mcse, 0.4 * stats::sd(log_bf))
  expect_lt(out$log_bf10_mcse, 2.5 * stats::sd(log_bf))
  expect_output(print(out), "Monte Carlo SE")
})

test_that("the probability needed before the data keeps its digits", {
  # "a probability of at least <1%", until 0.3.2.
  expect_equal(needed_text(1 / 4321), "1 in 4,300")
  expect_equal(needed_text(0.34), "34%")
  expect_equal(needed_text(0.99968), "99.968%")
  expect_equal(needed_text(2.3e-9), "1 in 4.3e+08")
})
