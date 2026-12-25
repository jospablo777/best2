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

# Log Bayes factor of the default model for `s` conversions of `n`: the
# binomial likelihood integrated over the mean of the log odds and over the log
# odds ratio.
exact_log_bf <- function(s, n) {
  center <- stats::qlogis((sum(s) + 0.5) / (sum(n) + 1))
  beta <- seq(center - 12, center + 12, length.out = 601)
  delta <- seq(-7, 7, length.out = 1001)
  joint <- outer(beta, delta, function(b, d) {
    stats::dbinom(s[1], n[1], stats::plogis(b - d / 2), log = TRUE) +
      stats::dbinom(s[2], n[2], stats::plogis(b + d / 2), log = TRUE)
  }) + stats::dnorm(beta, center, 2, log = TRUE)
  marginal <- colSums(exp(joint - max(joint)))
  log(sum(marginal * stats::dnorm(delta)) * diff(delta[1:2]) / marginal[501])
}

rates_fit <- function(s, n, ...) {
  suppressMessages(suppressWarnings(best_fit(
    data.frame(arm = c("old", "new"), hits = s, n = n), hits, arm,
    reference = "old", trials = n, family = "binomial", seed = 1, ...
  )))
}

test_that("uniform rates give the Bayes factor of the default model", {
  # An arm without conversions gave a log Bayes factor of 420,004 until 0.3.2.
  for (case in list(c(20, 30, 40), c(0, 6, 20), c(100, 130, 1000))) {
    fit <- rates_fit(case[1:2], case[3], priors = best_priors("independent"))
    bf <- best_bayes_factor(fit)
    exact <- exact_log_bf(case[1:2], case[c(3, 3)])
    expect_lt(abs(bf$log_bf10 - exact), 0.1 + 3 * bf$log_bf10_mcse)
    expect_lt(bf$log_bf10_mcse, 0.15)
  }
})

test_that("rates of the same units give the Bayes factor of their pairs", {
  # Units that bought with neither page, with the old one only, with the new
  # one only and with both.
  answers <- function(units) {
    old <- rep(c(0, 1, 0, 1), units)
    new <- rep(c(0, 0, 1, 1), units)
    data.frame(
      id = rep(seq_along(old), 2), y = c(old, new),
      page = rep(c("old", "new"), each = length(old))
    )
  }
  log_bf <- function(units) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      answers(units), y, page,
      reference = "old", pair = id, family = "binomial", seed = 1
    )))
    best_bayes_factor(fit)$log_bf10
  }
  # Exact values: the default priors of the two rates, and a uniform prior on
  # the share with both between the limits that the rates leave to it.
  expect_lt(abs(log_bf(c(10, 5, 15, 20)) - 1.452), 0.25)
  # It was 3,909 until 0.3.2.
  expect_lt(abs(log_bf(c(16, 0, 4, 0)) - 1.530), 0.35)
})

test_that("each arm of matched rates has its own Bayes factor", {
  n <- 200
  taste <- withr::with_seed(1, stats::rnorm(n))
  like <- function(shift, seed) {
    withr::with_seed(seed, as.numeric(taste + shift + stats::rnorm(n) > 0))
  }
  data <- data.frame(
    id = rep(seq_len(n), 3), g = rep(c("a", "b", "c"), each = n),
    y = c(like(0, 2), like(0.2, 3), like(0.6, 4))
  )
  log_bf <- function(data) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      data, y, g,
      reference = "a", pair = id, family = "binomial", seed = 1
    )))
    best_bayes_factor(fit)$log_bf10
  }
  all <- log_bf(data)
  expect_equal(all[1], log_bf(data[data$g != "c", ]), tolerance = 0.15)
  expect_equal(all[2], log_bf(data[data$g != "b", ]), tolerance = 0.15)
})

test_that("data that say next to nothing have a finite likelihood", {
  prior <- resolve_prior(prior_normal(0, 1), 1)
  # The likelihood N(0.4, 0.04) under this prior, and back.
  v <- 1 / (1 / 0.04 + 1)
  data <- divide_normal(v * 0.4 / 0.04, v, prior)
  expect_equal(data$estimate, 0.4)
  expect_equal(data$variance, 0.04)
  # A posterior as wide as its prior, or wider by the noise of the draws.
  for (v in c(1, 1.05)) {
    none <- divide_normal(0.02, v, prior)
    expect_equal(none$variance, 100)
    expect_lt(abs(none$estimate), 0.25 * sqrt(none$variance))
  }
})

test_that("a prior that hides the data stays out of the Bayes factor", {
  skip_on_cran()
  data <- withr::with_seed(3, data.frame(
    g = rep(c("a", "b"), each = 100),
    y = stats::rnorm(200, rep(c(10, 10.5), each = 100))
  ))
  under <- function(effect, family) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      data, y, g,
      reference = "a", seed = 1, family = family,
      priors = best_priors(effect = effect)
    )))
    best_bayes_factor(fit, prior = prior_normal(0, 0.5))
  }
  # Narrower than the error of the data, and far from them: dividing these
  # priors out gave log Bayes factors off by up to 13.
  narrow <- list(prior_normal(0, 0.02), prior_normal(-3, 0.3))
  wide <- under(NULL, "mean")
  for (effect in narrow) {
    own <- under(effect, "mean")
    expect_lt(abs(own$estimate - wide$estimate), 0.4 * wide$std_error)
    expect_equal(own$std_error, wide$std_error, tolerance = 0.15)
    expect_equal(own$log_bf10_mcse, 0)
    expect_output(print(own), "from the rows")
  }
  # The t model runs with the default prior first, and that run answers.
  wide <- under(NULL, "student")
  for (effect in narrow) {
    own <- under(effect, "student")
    columns <- c("estimate", "std_error", "log_bf10", "log_bf10_mcse")
    expect_equal(own[columns], wide[columns], tolerance = 0.001)
  }
  # Conversions take exact draws of their counts.
  rates <- rates_fit(c(0, 6), 20,
    priors = best_priors(effect = prior_normal(0, 0.05))
  )
  bf <- best_bayes_factor(rates, prior = prior_normal(0, 1))
  expect_lt(
    abs(bf$log_bf10 - exact_log_bf(c(0, 6), c(20, 20))),
    0.1 + 3 * bf$log_bf10_mcse
  )
})

test_that("a prior far away comes out of the spread of the logs", {
  skip_on_cran()
  # Two of Michelson's experiments of 1879. The means of lognormal values rise
  # with the spread of the logs, which grows when a prior holds the centers away
  # from the rows.
  speed <- datasets::morley
  speed <- data.frame(
    y = speed$Speed, g = paste0("e", speed$Expt)
  )[speed$Expt %in% c(3, 5), ]
  fit <- function(effect) {
    suppressWarnings(suppressMessages(best_fit(
      speed, y, g,
      reference = "e3", family = "lognormal", seed = 1,
      sampler = best_sampler(cores = 1), priors = best_priors(effect = effect)
    )))
  }
  taken_out <- function(fit) {
    difference_of_data(fit, as.numeric(fit$draws$difference), 1)
  }
  free <- fit(NULL)
  logs <- tapply(log(speed$y), speed$g, mean)
  se <- sqrt(sum(tapply(log(speed$y), speed$g, stats::var) / 20))
  own <- fit(prior_normal(diff(logs)[[1]] + 10 * se, 0.5 * se))
  spread <- function(fit) mean(fit$draws$log_sigma_reference)
  expect_gt(spread(own) / spread(free), 1.8)
  before <- taken_out(free)
  after <- taken_out(own)
  expect_lt(
    abs(after$estimate - before$estimate), 0.1 * sqrt(before$variance)
  )
  expect_equal(after$variance, before$variance, tolerance = 0.12)
})

test_that("a prior far away comes out of the difference of uneven arms", {
  skip_on_cran()
  # On the log scale of the prior the change is a shift. In outcome units it is
  # not: a line through the draws, which lie near the prior, missed the
  # difference of these conversions by more than a standard error.
  taken_out <- function(fit) {
    difference_of_data(fit, as.numeric(fit$draws$difference), 1)
  }
  fit <- function(data, ...) {
    suppressWarnings(suppressMessages(best_fit(
      data, ...,
      reference = "a", seed = 1, sampler = best_sampler(cores = 1),
      priors = best_priors(effect = prior_normal(1.5, 0.05))
    )))
  }
  sold <- data.frame(g = c("a", "b"), y = c(90, 6), n = c(900, 50))
  data <- taken_out(fit(sold, y, g, family = "binomial", trials = n))
  share <- sold$y / sold$n
  se <- sqrt(sum(share * (1 - share) / sold$n))
  expect_lt(abs(data$estimate - diff(share)), 0.4 * se)
  expect_equal(sqrt(data$variance), se, tolerance = 0.15)

  counts <- withr::with_seed(3, data.frame(
    g = rep(c("a", "b"), c(900, 50)), y = stats::rnbinom(950, mu = 1, size = 1)
  ))
  data <- taken_out(fit(counts, y, g, family = "count"))
  rows <- tapply(counts$y, counts$g, mean)
  se <- sqrt(sum(tapply(counts$y, counts$g, stats::var) / c(900, 50)))
  expect_lt(abs(data$estimate - diff(rows)[[1]]), 0.4 * se)
  expect_equal(sqrt(data$variance), se, tolerance = 0.15)
})
