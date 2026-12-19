# Properties of the Kiefer-Wolfowitz NPMLE from Koenker & Gu (2026).

two_point_sample <- function(n, seed) {
  withr::local_seed(seed)
  theta <- ifelse(stats::runif(n) < 0.75, 0, 3)
  list(theta = theta, x = theta + stats::rnorm(n))
}

test_that("the NPMLE passes its optimality certificate", {
  # At the maximum the Gateaux derivative is at most 0 everywhere
  # (Koenker & Gu, 2026, p. 230).
  s <- two_point_sample(500, 1)
  fit <- npmle_fit(s$x, rep(1, 500))
  expect_true(fit$converged)
  expect_lte(fit$certificate, 1e-6)
  expect_equal(sum(fit$mass), 1)
  expect_true(all(fit$mass >= 0))
})

test_that("the NPMLE recovers a two-point distribution of effects", {
  # The design of Koenker & Gu (2026, Fig. 4.1): 3/4 of the effects at 0
  # and 1/4 at 3, with unit noise.
  s <- two_point_sample(1000, 2)
  fit <- npmle_fit(s$x, rep(1, 1000))
  near_zero <- sum(fit$mass[abs(fit$grid) < 1])
  near_three <- sum(fit$mass[abs(fit$grid - 3) < 1])
  expect_lt(abs(near_zero - 0.75), 0.06)
  expect_lt(abs(near_three - 0.25), 0.06)
  posterior <- npmle_posterior(fit, s$x, rep(1, 1000))
  shrunk <- drop(posterior %*% fit$grid)
  expect_lt(mean((shrunk - s$theta)^2), 0.5 * mean((s$x - s$theta)^2))
})

test_that("the mean of the NPMLE posterior means is the sample mean", {
  # Koenker & Gu (2026, exercise 12.2), for equal standard errors. On a grid
  # the posterior means average to the mean of the fitted distribution
  # exactly (its first-order conditions), and that mean matches the sample
  # mean up to the grid spacing.
  s <- two_point_sample(400, 3)
  fit <- npmle_fit(s$x, rep(1, 400))
  posterior <- npmle_posterior(fit, s$x, rep(1, 400))
  average <- mean(posterior %*% fit$grid)
  expect_equal(average, sum(fit$grid * fit$mass), tolerance = 1e-6)
  spacing <- diff(fit$grid[1:2])
  expect_lt(abs(average - mean(s$x)), spacing / 10)
})

test_that("the smooth distribution of effects is close to the true one", {
  withr::local_seed(6)
  se <- stats::runif(2000, 0.3, 0.9)
  x <- stats::rnorm(2000, 1, 0.5) + stats::rnorm(2000, 0, se)
  smooth <- smooth_prior(npmle_fit(x, se), x, se)
  expect_equal(sum(smooth$mass), 1)
  expect_true(all(smooth$mass > 0))
  location <- sum(smooth$grid * smooth$mass)
  spread <- sqrt(sum(smooth$mass * (smooth$grid - location)^2))
  expect_equal(location, 1, tolerance = 0.04)
  expect_equal(spread, 0.5, tolerance = 0.12)
})

test_that("the smooth distribution does not depend on the units or the grid", {
  withr::local_seed(7)
  se <- stats::runif(200, 0.3, 0.9)
  x <- stats::rnorm(200, 0, 0.5) + stats::rnorm(200, 0, se)
  quantiles <- function(x, se, grid_size = 300L) {
    fit <- smooth_prior(npmle_fit(x, se, grid_size = grid_size), x, se)
    discrete_quantile(t(fit$mass), fit$grid, 0.9)
  }
  expect_equal(quantiles(100 * x, 100 * se), 100 * quantiles(x, se),
    tolerance = 1e-3
  )
  expect_equal(quantiles(x, se, 600L), quantiles(x, se), tolerance = 0.03)
})

test_that("nonparametric intervals cover a smooth distribution of effects", {
  skip_on_cran()
  # A narrow kernel on the points of mass covered 80% to 87% here.
  covered <- vapply(1:10, function(seed) {
    withr::local_seed(seed)
    true <- stats::rnorm(200, 0.1, 0.5)
    se <- stats::runif(200, 0.3, 0.9)
    data <- data.frame(x = true + stats::rnorm(200, 0, se), se = se)
    e <- best_shrink(data, x, se, effects = "nonparametric")$experiments
    mean(e$lower <= true & e$upper >= true)
  }, numeric(1))
  expect_gt(mean(covered), 0.93)
  expect_lt(mean(covered), 0.98)
})

test_that("NPMLE posterior means increase with the estimate", {
  # The Bayes rule is monotone (Koenker & Gu, 2026, theorem 4.1).
  s <- two_point_sample(300, 4)
  fit <- npmle_fit(s$x, rep(1, 300))
  x <- sort(s$x)
  shrunk <- drop(npmle_posterior(fit, x, rep(1, 300)) %*% fit$grid)
  expect_true(all(diff(shrunk) >= -1e-8))
})

test_that("NPMLE posterior means shift with the estimates", {
  # Location equivariance (Koenker & Gu, 2026, prop. 12.3).
  withr::local_seed(5)
  x <- stats::rnorm(200, 0, 2)
  se <- stats::runif(200, 0.5, 1.5)
  shrunk <- function(x) {
    fit <- npmle_fit(x, se)
    drop(npmle_posterior(fit, x, se) %*% fit$grid)
  }
  expect_equal(shrunk(x + 5), shrunk(x) + 5, tolerance = 1e-3)
})

test_that("discrete quantiles of the posterior are grid points", {
  posterior <- rbind(c(0.2, 0.3, 0.5), c(0.6, 0.4, 0))
  grid <- c(-1, 0, 1)
  expect_equal(discrete_quantile(posterior, grid, 0.025), c(-1, -1))
  expect_equal(discrete_quantile(posterior, grid, 0.5), c(0, -1))
  expect_equal(discrete_quantile(posterior, grid, 0.975), c(1, 0))
})

test_that("an estimate far from every grid point keeps a posterior", {
  fit <- npmle_fit(stats::qnorm((1:40 - 0.5) / 40), rep(0.3, 40))
  # 200 standard errors away the likelihood underflows at every point.
  posterior <- npmle_posterior(fit, 60, 0.3)
  expect_false(anyNA(posterior))
  expect_equal(sum(posterior), 1)
  # All of it at the upper end: at least the largest point with real mass.
  expect_gte(drop(posterior %*% fit$grid), max(npmle_atoms(fit)$effect) - 0.01)
})
