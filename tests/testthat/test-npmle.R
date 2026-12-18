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

test_that("smoothing keeps the mass and widens a single point", {
  fit <- list(grid = seq(-1, 1, length.out = 201), mass = rep(0, 201))
  fit$mass[101] <- 1
  smooth <- npmle_smooth(fit, rep(0.5, 100))
  expect_equal(sum(smooth$mass), 1)
  expect_gt(sum(smooth$mass > 1e-6), 1)
  expect_equal(sum(smooth$grid * smooth$mass), 0, tolerance = 1e-10)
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
