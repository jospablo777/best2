# The data of the Stan models, and the other forms that the models take to
# sample faster. Evaluating the density of a model needs a compiled model with
# its data, which a chain of a few draws gives.

short_run <- function() {
  best_sampler(chains = 1, iter = 20, warmup = 10, cores = 1)
}

student_data <- function(data, effect, covariates = character(), group = "g",
                         reference = "a", extra = NULL) {
  priors <- best_priors(effect = effect)
  prepared <- prepare_data(
    data,
    outcome = "y", group = group, reference = reference,
    covariates = covariates, missing_covariate = "drop", allocation = NULL,
    max_points = Inf, nu_lower = nu_lower_limit(priors)
  )
  prepared$extra <- extra
  as_stan_data(prepared, priors, prior_only = FALSE)
}

# How far the difference between the log densities of two models moves over
# `n` random points. `same_point()` turns the parameters of the first model
# into those of the second and gives the log Jacobian between them.
density_gap <- function(first, second, same_point, n = 50) {
  gaps <- vapply(seq_len(n), function(i) {
    u <- withr::with_seed(i, stats::rnorm(rstan::get_num_upars(first)))
    moved <- same_point(rstan::constrain_pars(first, u))
    v <- rstan::unconstrain_pars(second, moved$parameters)
    rstan::log_prob(first, u) - rstan::log_prob(second, v) - moved$jacobian
  }, numeric(1))
  diff(range(gaps))
}

test_that("distances to the reference leave the posterior as it is", {
  skip_on_cran()
  data <- withr::with_seed(1, data.frame(
    g = rep(c("a", "b", "c"), each = 30), x = stats::rnorm(90),
    y = stats::rt(90, 4)
  ))
  stan_data <- student_data(data, prior_normal(0.2, 0.01), "x")
  expect_equal(as.vector(stan_data$tied), c(0, 1, 1))
  expect_equal(stan_data$moves, 1)
  # The third arm keeps its center as parameter: the rule goes arm by arm.
  stan_data$tied[3] <- 0L
  apart <- stan_data
  apart$tied[2] <- 0L
  suppressWarnings({
    by_distance <- run_sampler(stan_data, short_run(), 1)
    by_center <- run_sampler(apart, short_run(), 1)
  })
  step <- stan_data$s_hat / sqrt(stan_data$n_arm)
  gap <- density_gap(by_distance, by_center, function(at) {
    unit <- step * at$sigma / stan_data$s_hat
    list(
      parameters = list(
        mu_raw = as.array((at$mu - stan_data$m_hat) / unit),
        sigma_raw = as.array(at$sigma_raw), nu_free = as.array(at$nu_free),
        beta_raw = at$beta_raw, move_raw = as.array(at$move_raw)
      ),
      # The step of a center follows its sigma, and that of a distance is
      # fixed.
      jacobian = -log(at$sigma[2])
    )
  })
  expect_lt(gap, 1e-8)
})

test_that("log rate ratios leave the posterior of the rates as it is", {
  skip_on_cran()
  data <- withr::with_seed(1, data.frame(
    g = rep(c("a", "b", "c"), each = 40), y = stats::rnbinom(120, 1, mu = 2)
  ))
  index <- match(data$g, letters)
  arms <- data.frame(
    events = as.vector(tapply(data$y, data$g, sum)), exposure = 40
  )
  stan_data <- count_stan_data(
    count_points(index, data$y, rep(0, 120)), arms,
    best_priors(effect = prior_normal(0, 0.01)), FALSE
  )
  expect_equal(as.vector(stan_data$tied), c(0, 1, 1))
  apart <- stan_data
  apart$tied <- as.array(c(0L, 0L, 0L))
  suppressWarnings({
    by_ratio <- run_count(stan_data, short_run(), 1)
    by_rate <- run_count(apart, short_run(), 1)
  })
  gap <- density_gap(by_ratio, by_rate, function(at) {
    raw <- (at$eta - stan_data$eta_hat) / stan_data$eta_step
    list(
      parameters = list(
        eta_raw = as.array(raw), over_raw = as.array(at$over_raw)
      ),
      jacobian = 0
    )
  })
  expect_lt(gap, 1e-8)
})

test_that("a center with its own error leaves the posterior as it is", {
  skip_on_cran()
  # One group of skewed values: the prior holds the center plus an error that
  # the rows don't show. The parameter is the sum of the two or the center.
  data <- withr::with_seed(1, data.frame(y = stats::rexp(40)))
  stan_data <- student_data(
    data, prior_normal(0.2, 0.01),
    group = NULL, reference = 0, extra = matrix(0.03)
  )
  expect_equal(as.vector(stan_data$tied), 1)
  expect_equal(stan_data$moves, 1)
  apart <- stan_data
  apart$tied[1] <- 0L
  suppressWarnings({
    by_sum <- run_sampler(stan_data, short_run(), 1)
    by_center <- run_sampler(apart, short_run(), 1)
  })
  step <- stan_data$s_hat / sqrt(stan_data$n_arm)
  gap <- density_gap(by_sum, by_center, function(at) {
    unit <- step * at$sigma / stan_data$s_hat
    list(
      parameters = list(
        mu_raw = as.array((at$mu - stan_data$m_hat) / unit),
        sigma_raw = as.array(at$sigma_raw), nu_free = as.array(at$nu_free),
        beta_raw = at$beta_raw, move_raw = as.array(at$move_raw)
      ),
      jacobian = -log(at$sigma[1])
    )
  })
  expect_lt(gap, 1e-8)
})

test_that("a prior that fixes the effect takes few steps and converges", {
  skip_on_cran()
  # Ten rows per arm and a prior a thousand times narrower than the standard
  # error: with the centers as parameters a draw took 989 steps and the
  # largest R-hat was 1.025.
  data <- withr::with_seed(3, data.frame(
    g = rep(c("a", "b"), each = 10), y = stats::rnorm(20)
  ))
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, g,
    reference = "a", seed = 1, sampler = best_sampler(keep_stanfit = TRUE),
    priors = best_priors(effect = prior_normal(1, 0.0004))
  )))
  expect_lt(max(fit$diagnostics$table$rhat, na.rm = TRUE), 1.02)
  steps <- unlist(lapply(
    rstan::get_sampler_params(fit$stanfit, inc_warmup = FALSE),
    function(chain) chain[, "n_leapfrog__"]
  ))
  expect_lt(mean(steps), 60)
  expect_equal(mean(fit$draws$difference), 1, tolerance = 0.001)
  expect_equal(stats::sd(fit$draws$difference) / 0.0004, 1, tolerance = 0.1)
})

test_that("fits of a narrow prior alone converge to that prior", {
  skip_on_cran()
  # The picture of what a prior expects comes from these fits. With the
  # centers as parameters the largest R-hat of the first was 1.93.
  only <- function(...) {
    suppressMessages(suppressWarnings(
      best_fit(..., prior_only = TRUE, seed = 1)
    ))
  }
  narrow <- best_priors(effect = prior_normal(2, 0.1))
  feeds <- only(chickwts, weight, feed, reference = "casein", priors = narrow)
  expect_lt(max(feeds$diagnostics$table$rhat, na.rm = TRUE), 1.02)
  for (k in 2:6) {
    draws <- feeds$draws[[paste0("difference[", k, "]")]]
    expect_equal(c(mean(draws) - 2, stats::sd(draws)), c(0, 0.1),
      tolerance = 0.15
    )
  }
  # The spread of the reference is that of the default prior: one SD of the
  # outcome.
  expect_equal(
    stats::sd(feeds$draws[["mu[1]"]]) / stats::sd(chickwts$weight), 1,
    tolerance = 0.1
  )
  visits <- withr::with_seed(2, data.frame(
    g = rep(c("a", "b"), each = 50), y = stats::rpois(100, 3)
  ))
  counts <- only(visits, y, g,
    reference = "a", family = "count",
    priors = best_priors(effect = prior_normal(0, 0.001))
  )
  expect_lt(max(counts$diagnostics$table$rhat, na.rm = TRUE), 1.02)
  expect_equal(
    stats::sd(log(counts$draws$rate_ratio)) / 0.001, 1,
    tolerance = 0.1
  )
})

test_that("a distance starts at its posterior under a normal prior", {
  center <- c(1, 1.5, 3)
  step <- c(0.2, 0.3, 0.1)
  got <- tied_arms(center, step, prior_normal(0, 0.05))
  se <- sqrt(step[1]^2 + step[-1]^2)
  spread <- 1 / sqrt(1 / 0.05^2 + 1 / se^2)
  expect_equal(as.vector(got$gap_step)[-1], spread, tolerance = 0.01)
  expect_equal(
    as.vector(got$gap_hat)[-1], (center[-1] - 1) * spread^2 / se^2,
    tolerance = 0.01
  )
  expect_equal(as.vector(got$tied), c(0, 1, 1))
  # A prior as wide as the standard error of the third arm.
  wide <- tied_arms(center, step, prior_normal(0, 0.1))
  expect_equal(as.vector(wide$tied), c(0, 1, 0))
  expect_equal(as.vector(tied_arms(center, step, NULL)$tied), c(0, 0, 0))
  expect_equal(as.vector(tied_arms(2, 0.3, prior_normal(0, 0.05))$tied), 1)
  # Without data the prior is all there is.
  alone <- tied_arms(center, Inf, prior_normal(0.4, 5))
  expect_equal(as.vector(alone$tied), c(0, 1, 1))
  expect_equal(as.vector(alone$gap_hat)[-1], c(0.4, 0.4))
  expect_equal(as.vector(alone$gap_step)[-1], c(5, 5), tolerance = 0.001)
})

test_that("a prior very far from the rows still gives a step", {
  far <- tied_arms(c(0, 1e4), c(1, 1), prior_normal(0, 0.5))
  expect_gte(far$gap_step[2], 1 / sqrt(1 / 0.5^2 + 1 / 2) * 0.999)
})
