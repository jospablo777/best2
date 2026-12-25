# Until 0.3.2 the noise of the stretch for skewed values was in no error (issue
# 57).
test_that("the noise of the stretch is that of repeated runs", {
  # Draws of two centers and one more parameter, and rows whose scores vary 1.5
  # times as much as the model says.
  spread <- matrix(c(1, 0.2, 0.3, 0.2, 1, 0.1, 0.3, 0.1, 1), 3)
  products <- 1.5 * solve(spread)
  compared <- cbind(-1, 1)
  map_of <- function(covariance) stretch_map(covariance, products, 1:2, 1.1)
  runs <- withr::with_seed(1, vapply(1:300, function(i) {
    draws <- matrix(stats::rnorm(6000), ncol = 3) %*% chol(spread)
    new <- draws[, 1:2] %*% t(map_of(stats::cov(draws)))
    difference <- drop(new %*% t(compared))
    noise <- stretch_noise(draws, map_of, compared)$draws
    seen <- draws_moments(difference)
    c(
      seen$variance, moments_mcse(difference, seen, noise = noise)[2],
      moments_mcse(difference, seen)[2]
    )
  }, numeric(3)))
  of_runs <- stats::sd(runs[1, ])
  # The SD of 300 runs has a standard error of 4%.
  expect_equal(sqrt(mean(runs[2, ]^2)) / of_runs, 1, tolerance = 0.15)
  expect_lt(sqrt(mean(runs[3, ]^2)) / of_runs, 0.65)
})

test_that("a stretched fit counts that noise in every Monte Carlo error", {
  draws <- withr::with_seed(1, stats::rnorm(4000, 1.7))
  fit <- new_test_fit(draws, n_draws = 4000)
  noisy <- fit
  noisy$stretch_noise <- 0.1
  difference <- contrast_draws(fit, 1)$difference
  above <- function(x) x > 0
  plain <- zone_mcse(fit, 1, difference, above)
  expect_equal(plain, chain_mcse(fit, above(difference)))
  # dP = z phi(z) times the relative change of the SD, 0.05 here.
  z <- mean(difference) / stats::sd(difference)
  added <- z * stats::dnorm(z) * 0.1 / (2 * stats::var(difference))
  expect_equal(
    zone_mcse(noisy, 1, difference, above), sqrt(plain^2 + added^2),
    tolerance = 0.05
  )
  mcse <- function(fit) {
    suppressMessages(best_bayes_factor(fit, prior_normal(0, 1)))$log_bf10_mcse
  }
  # The log Bayes factor for a variance of the draws 0.1 larger and smaller.
  ends <- vapply(c(-0.1, 0.1), function(change) {
    data <- divide_normal(
      mean(difference), stats::var(difference) + change, fit_effect_prior(fit)
    )
    log_bf10_normal(data$estimate, data$variance, 1)
  }, numeric(1))
  expect_equal(
    sqrt(mcse(noisy)^2 - mcse(fit)^2), abs(diff(ends)) / 2,
    tolerance = 0.05
  )
  # A probability that never changes has no error.
  expect_equal(zone_mcse(fit, 1, difference, function(x) x > 1e6), 0)
})
