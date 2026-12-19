# Small tests whose standard errors come from few rows.

small_tests <- function(j = 400, rows = 5, seed = 21, spread = 0.5) {
  withr::with_seed(seed, {
    true <- stats::rnorm(j, 0.1, spread)
    old <- matrix(stats::rnorm(j * rows), j)
    new <- matrix(stats::rnorm(j * rows, true), j)
    s2 <- (apply(old, 1, stats::var) + apply(new, 1, stats::var)) / 2
    data.frame(
      true = true, lift = rowMeans(new) - rowMeans(old),
      se = sqrt(s2 * 2 / rows), df = 2 * rows - 2
    )
  })
}

test_that("the trigamma inverse is exact over its range", {
  for (y in c(1e-3, 0.1, 1, 7, 500, 1e5)) {
    expect_equal(inverse_trigamma(trigamma(y)), y, tolerance = 1e-8)
  }
})

test_that("pooling recovers the prior of the variances", {
  # Smyth (2004, sec. 3): 1 / sigma^2 ~ chi^2(d0) / (d0 s0^2).
  withr::local_seed(22)
  g <- 20000
  d <- sample(c(4, 10, 30), g, replace = TRUE)
  sigma2 <- 8 * 4 / stats::rchisq(g, 8)
  s2 <- sigma2 * stats::rchisq(g, d) / d
  pooled <- pool_variances(sqrt(s2 * 4 / (d + 2)), d)
  expect_equal(pooled$prior_df, 8, tolerance = 0.08)
  expect_equal(pooled$prior_sd, 2, tolerance = 0.02)
  expect_equal(pooled$df, d + pooled$prior_df)
  # The pooled variances are closer to the true ones.
  error <- function(v) mean((log(v) - log(sigma2))^2)
  expect_lt(error(pooled$se^2 * (d + 2) / 4), 0.6 * error(s2))
})

test_that("equal variances are pooled completely or almost so", {
  past <- small_tests(j = 2000)
  pooled <- pool_variances(past$se, past$df)
  expect_gt(pooled$prior_df, 50)
  expect_equal(pooled$prior_sd, 1, tolerance = 0.02)
  # Identical variances can't differ less: the common variance, known.
  same <- pool_variances(rep(0.3, 10), rep(8, 10))
  expect_identical(same$prior_df, Inf)
  expect_identical(same$df, rep(Inf, 10))
})

test_that("large tests give the same result with and without df", {
  withr::local_seed(23)
  past <- data.frame(lift = stats::rnorm(60, 0, 0.3), se = 0.1, df = 1e5)
  known <- best_shrink(past, lift, se, effects = "nonparametric")
  given <- best_shrink(past, lift, se, df = df, effects = "nonparametric")
  expect_equal(
    given$experiments$mean, known$experiments$mean,
    tolerance = 1e-3
  )
})

test_that("a noisy standard error no longer holds a lucky estimate", {
  # Averages over data sets: in validation/small-tests.R pooling wins in
  # about 8 of 10.
  errors <- rowMeans(vapply(1:6, function(seed) {
    past <- small_tests(rows = 3, seed = seed)
    mse <- function(...) {
      fit <- best_shrink(past, lift, se, effects = "nonparametric", ...)
      mean((fit$experiments$mean - past$true)^2)
    }
    c(mse(), mse(df = df), mse(df = df, pool_se = TRUE))
  }, numeric(3)))
  expect_lt(errors[2], 0.9 * errors[1])
  expect_lt(errors[3], errors[2])
})

test_that("pooled fits print, draw and store what they used", {
  past <- small_tests(j = 60)
  pooled <- best_shrink(past, lift, se,
    df = df, pool_se = TRUE,
    effects = "nonparametric"
  )
  expect_named(pooled$experiments, c(
    "label", "estimate", "std.error", "pooled_se", "df", "mean", "lower",
    "upper", "p_above_cost", "launch"
  ))
  expect_output(print(pooled), "pooled")
  for (type in c("forest", "shrinkage", "curve")) {
    expect_no_warning(
      ggplot2::ggplot_build(autoplot(pooled, type = type))
    )
  }
})

test_that("the t likelihood of Stan matches numerical integration", {
  skip_on_cran()
  past <- small_tests(j = 40, rows = 3)
  fit <- suppressWarnings(best_shrink(past, lift, se,
    df = df, effects = "normal", seed = 2
  ))
  h <- fit$hyper[round(seq(1, nrow(fit$hyper), length.out = 100)), ]
  # Average of the exact posterior mean over the draws of the distribution.
  exact <- rowMeans(vapply(seq_len(nrow(h)), function(i) {
    vapply(1:6, function(j) {
      shrink_mean(past$lift[j], past$se[j], h$location[i], h$scale[i], Inf,
        df = past$df[j]
      )
    }, numeric(1))
  }, numeric(6)))
  expect_equal(fit$experiments$mean[1:6], exact, tolerance = 0.06)
})

test_that("small tests are not taken for an archive of winners", {
  # Without effects, 5 rows per arm pass 1.96 standard errors 8.6% of the
  # time; judged by their df they pass 5%.
  past <- small_tests(j = 3000, rows = 3, spread = 1e-6, seed = 24)
  past$lift <- past$lift - 0.1
  fit <- best_shrink(past, lift, se, df = df, effects = "nonparametric")
  row <- shrink_selection_row(fit)
  expect_equal(row$status, "ok")
})

test_that("df is checked and robust intervals say what they assume", {
  past <- small_tests(j = 60)
  expect_error(best_shrink(past, lift, se, pool_se = TRUE),
    class = "best2_error_bad_argument"
  )
  bad <- past
  bad$df[3] <- 0
  expect_error(best_shrink(bad, lift, se, df = df),
    class = "best2_error_bad_argument"
  )
  expect_message(
    best_shrink(past, lift, se,
      df = df, effects = "nonparametric",
      robust_intervals = TRUE
    ),
    class = "best2_message_robust_known_se"
  )
})
