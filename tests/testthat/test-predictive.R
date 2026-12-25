predictive_fit <- function(mean, sd, n = c(200L, 200L), rope = c(-0.25, 0.25),
                           better = "higher") {
  draws <- withr::with_seed(1, stats::rnorm(20000, mean, sd))
  fit <- new_test_fit(
    difference = draws, n_draws = length(draws), rope = rope,
    better = better
  )
  fit$arms$n <- n
  fit
}

test_that("the closed form matches the simulation of Zaidi et al. (2025)", {
  # Algorithm 1 of Zaidi et al. (2025, sec. 2.3): draw the final estimate
  # from its predictive distribution and apply the final rule.
  fit <- predictive_fit(0.3, 0.1)
  exact <- best_predictive_success(fit, n = 800)
  m <- mean(fit$draws$difference)
  s2 <- stats::var(fit$draws$difference)
  withr::local_seed(2)
  f <- exact$fraction
  final <- stats::rnorm(4e5, m, sqrt((1 - f) * s2))
  z <- stats::qnorm(0.95)
  v <- f * s2
  expect_equal(exact$better, mean(final > 0.25 + z * sqrt(v)),
    tolerance = 0.01
  )
  expect_equal(exact$fraction, 0.25, tolerance = 1e-12)
  expect_equal(
    exact$better + exact$worse + exact$equivalent + exact$undecided, 1
  )
})

test_that("direction follows better and a hopeless test shows it", {
  fit <- predictive_fit(-0.6, 0.1, better = "lower")
  p <- best_predictive_success(fit, n = 400)
  expect_gt(p$better, 0.9)
  flat <- predictive_fit(0, 0.4, n = c(20L, 20L), rope = c(-0.05, 0.05))
  hopeless <- best_predictive_success(flat, n = 60)
  expect_equal(hopeless$equivalent, 0)
  expect_gt(hopeless$undecided, 0.5)
})

test_that("predictive probabilities are calibrated when the model holds", {
  # Assumptions: normal estimates, and true effects spread widely next to
  # the interim uncertainty (SD 0.14 here), so a weak prior is right. Draw
  # a true effect, run the first quarter, predict, then run the rest: the
  # share of tests that end "higher" matches the average prediction.
  withr::local_seed(3)
  n1 <- 100
  n2 <- 400
  outcome <- replicate(4000, {
    theta <- stats::rnorm(1, 0.25, 2)
    d1 <- stats::rnorm(1, theta, sqrt(2 / n1))
    d_rest <- stats::rnorm(1, theta, sqrt(2 / (n2 - n1)))
    d2 <- (n1 * d1 + (n2 - n1) * d_rest) / n2
    fit <- predictive_fit(d1, sqrt(2 / n1), n = c(n1, n1))
    p <- best_predictive_success(fit, n = n2)$better
    c(p = p, hit = d2 > 0.25 + stats::qnorm(0.95) * sqrt(2 / n2))
  })
  gap <- mean(outcome["hit", ]) - mean(outcome["p", ])
  expect_lt(abs(gap), 4 * stats::sd(outcome["hit", ]) / sqrt(4000))
})

test_that("best_predictive_success() refuses a finished test", {
  fit <- predictive_fit(0, 0.1)
  expect_error(best_predictive_success(fit, n = 100),
    class = "best2_error_bad_argument"
  )
  fit$rope <- NULL
  expect_error(best_predictive_success(fit, n = 800),
    class = "best2_error_no_rope"
  )
})

test_that("best_predictive_success() needs two arms", {
  expect_error(
    best_predictive_success(local_kind_fit("one_group"), n = 100),
    class = "best2_error_unsupported"
  )
})

test_that("a prior that the user chose doesn't grow with the rows", {
  # The rows so far give 0.3 with variance 0.01, a quarter of the final
  # information, and the prior is N(0, 0.15^2).
  rows <- 0.01
  prior <- 0.15^2
  now <- 1 / (1 / rows + 1 / prior)
  fit <- predictive_fit(now * 0.3 / rows, sqrt(now))
  fit$priors <- best_priors(effect = prior_normal(0, sqrt(prior)))
  fit$scaling <- list(center = 0, scale = 1)
  predicted <- best_predictive_success(fit, n = 800)
  expect_equal(predicted$fraction, 0.25)
  # The same by simulation: true effects from the posterior, the other three
  # quarters of the rows, and the decision of a fit with the same prior.
  final <- withr::with_seed(5, {
    truth <- stats::rnorm(4e5, now * 0.3 / rows, sqrt(now))
    rest <- stats::rnorm(4e5, truth, sqrt(rows / 3))
    v <- 1 / (4 / rows + 1 / prior)
    m <- v * (0.3 / rows + rest * 3 / rows)
    mean(stats::pnorm(0.25, m, sqrt(v), lower.tail = FALSE) > 0.95)
  })
  expect_equal(predicted$better / final, 1, tolerance = 0.05)
})
