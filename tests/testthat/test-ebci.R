# Robust empirical Bayes confidence intervals (Armstrong et al., 2022;
# Koenker & Gu, 2026, sec. 11.2).

test_that("critical values match the ebci package", {
  # Values from ebci::cva(m2, kappa = Inf, alpha = 0.05), ebci 1.0.0.
  m2 <- c(0.01, 0.1, 0.5, 1, 2, 4, 10)
  reference <- c(
    1.970362, 2.064542, 2.523461, 3.259199, 4.815362, 7.216351, 12.162469
  )
  ours <- vapply(m2, ebci_critical, numeric(1))
  expect_equal(ours, reference, tolerance = 1e-6)
  expect_equal(ebci_critical(0), stats::qnorm(0.975))
})

test_that("the robust critical value is never below the normal one", {
  # Under a normal distribution of effects the normalized bias is normal
  # with variance m2, so the credible interval uses 1.96 sqrt(1 + m2); the
  # robust value guards against every distribution with that moment.
  for (m2 in c(0.2, 1, 3)) {
    expect_gte(ebci_critical(m2), stats::qnorm(0.975) * sqrt(1 + m2) - 1e-8)
  }
})

test_that("robust intervals keep their average coverage for skewed effects", {
  withr::local_seed(11)
  n <- 300
  se <- stats::runif(n, 0.5, 1.5)
  coverage <- replicate(40, {
    theta <- ifelse(stats::runif(n) < 0.8, 0, 3)
    x <- theta + stats::rnorm(n, 0, se)
    r <- ebci_intervals(x, se)
    mean(r$lower <= theta & theta <= r$upper)
  })
  # 40 replications of 300 experiments: the mean has a Monte Carlo SE
  # below 0.003.
  expect_gte(mean(coverage), 0.94)
})

test_that("best_shrink() adds robust intervals on request", {
  withr::local_seed(12)
  data <- data.frame(lift = stats::rnorm(60, 0, 0.2), se = 0.1)
  shrunk <- best_shrink(data, lift, se,
    effects = "nonparametric",
    robust_intervals = TRUE
  )
  e <- shrunk$experiments
  added <- c("robust_center", "robust_lower", "robust_upper")
  expect_true(all(added %in% names(e)))
  ordered <- e$robust_lower < e$robust_center &
    e$robust_center < e$robust_upper
  expect_true(all(ordered))
  expect_output(print(shrunk), "robust EB confidence intervals")
  expect_error(
    best_shrink(data, lift, se,
      effects = "nonparametric",
      robust_intervals = "yes"
    ),
    class = "best2_error_bad_argument"
  )
})
