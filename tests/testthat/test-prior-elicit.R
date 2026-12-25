test_that("the weight of a mixture is at most 1", {
  expect_error(
    prior_mixture(prior_normal(0, 1), weight = 1.5),
    class = "best2_error_bad_argument"
  )
})

test_that("the log density holds where the density is 0", {
  narrow <- resolve_prior(prior_mixture(
    prior_normal(0, 0.01), prior_normal(0, 0.02),
    weight = 0.3
  ), 1)
  expect_equal(prior_density(narrow, 1), 0)
  # So far out only the wider part counts.
  expect_equal(
    log_prior_density(narrow, 1),
    log(0.7) + stats::dnorm(1, 0, 0.02, log = TRUE)
  )
  x <- c(-0.03, 0, 0.01, 0.05)
  expect_equal(
    prior_density(narrow, x),
    0.3 * stats::dnorm(x, 0, 0.01) + 0.7 * stats::dnorm(x, 0, 0.02)
  )
  expect_equal(log_prior_density(narrow, c(-Inf, Inf)), c(-Inf, -Inf))
  t3 <- resolve_prior(prior_student_t(1, 2, df = 3), 1)
  expect_equal(prior_density(t3, x), stats::dt((x - 1) / 2, 3) / 2)
})
