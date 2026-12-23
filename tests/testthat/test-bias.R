aa_tests <- function(k, sd, se = 0.1, seed = 1) {
  withr::with_seed(seed, data.frame(
    x = stats::rnorm(k, 0, sqrt(se^2 + sd^2)), s = se
  ))
}

test_that("best_bias() finds the spread that the noise doesn't explain", {
  bias <- best_bias(aa_tests(2000, 0.5), x, s)
  expect_equal(bias$median, 0.5, tolerance = 0.05)
  # With many tests the narrowest interval is that of a known SD.
  expect_equal(bias$floor, 1.96 * 0.5, tolerance = 0.05)
  none <- best_bias(aa_tests(2000, 0), x, s)
  expect_lt(none$median, 0.04)
})

test_that("the posterior matches a direct integral", {
  data <- aa_tests(8, 0.3)
  bias <- best_bias(data, x, s)
  density <- function(sd) {
    vapply(sd, function(one) {
      prod(stats::dnorm(data$x, 0, sqrt(data$s^2 + one^2)))
    }, numeric(1))
  }
  total <- stats::integrate(density, 0, Inf, rel.tol = 1e-8)$value
  below <- stats::integrate(density, 0, bias$median, rel.tol = 1e-8)$value
  expect_equal(below / total, 0.5, tolerance = 0.002)
})

test_that("tests that ran twice count the bias of both runs", {
  data <- withr::with_seed(3, data.frame(
    x = stats::rnorm(3000, 0, sqrt(0.1^2 + 2 * 0.4^2)), s = 0.1
  ))
  bias <- best_bias(data, x, s, repeated = TRUE)
  expect_equal(bias$median, 0.4, tolerance = 0.05)
  expect_output(print(bias), "ran twice")
})

test_that("best_bias() checks its input", {
  expect_error(best_bias(aa_tests(4, 0.1), x, s),
    class = "best2_error_too_few_rows"
  )
  bad <- aa_tests(6, 0.1)
  bad$s[2] <- 0
  expect_error(best_bias(bad, x, s), class = "best2_error_bad_argument")
  expect_error(best_bias(aa_tests(6, 0.1), x, s, repeated = NA),
    class = "best2_error_bad_argument"
  )
  fit <- new_test_fit(rope = 1)
  expect_error(best_decide(fit, bias = -1), class = "best2_error_bad_argument")
  expect_error(best_decide(fit, bias = "a"), class = "best2_error_bad_argument")
})

# A fit whose posterior is normal, exact to the draws.
normal_fit <- function(mean, sd, better = "higher", rope = c(-1, 1)) {
  difference <- withr::with_seed(
    1, sample(stats::qnorm(stats::ppoints(4000), mean, sd))
  )
  new_test_fit(
    difference = difference, n_draws = 4000, rope = rope, better = better
  )
}

test_that("the bias adds its variance to the difference", {
  fit <- normal_fit(1.2, 0.05)
  sure <- best_decide(fit)
  biased <- best_decide(fit, bias = 0.5)
  expect_equal(sure$decision, "better")
  expect_equal(biased$decision, "undecided")
  expect_equal(
    biased$p_higher, stats::pnorm(1, 1.2, sqrt(0.05^2 + 0.5^2), FALSE),
    tolerance = 0.03
  )
  # The same call gives the same decision, and leaves the seed alone.
  withr::local_seed(9)
  before <- .Random.seed
  expect_equal(best_decide(fit, bias = 0.5), biased)
  expect_identical(.Random.seed, before)
  expect_equal(best_decide(fit, bias = 0)$p_higher, sure$p_higher)
  expect_output(print(biased), "bias that more rows don't remove")
})

test_that("a bias wider than the ROPE is told: no rows show equivalence", {
  expect_message(
    best_decide(normal_fit(0, 0.05), bias = 2),
    "no number of rows",
    class = "best2_message_equivalence_unreachable"
  )
})
