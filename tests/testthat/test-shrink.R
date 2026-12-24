test_that("shrinkage reproduces the launch thresholds of Azevedo et al.", {
  # Bing's t distribution of effects (Azevedo et al., 2019, Fig. 1): the
  # posterior mean crosses 0, 0.01 and 0.05 at t = 0.47, 2.39 and 3.61.
  se <- 0.0224
  mean_at <- shrink_mean(c(0.47, 2.39, 3.61) * se, se, -0.0009, 0.0030, 1.309)
  expect_equal(mean_at, c(0, 0.01, 0.05), tolerance = 0.002 / 0.05)
  expect_lt(abs(mean_at[1]), 0.0005)
})

test_that("best_shrink() pulls noisy estimates toward the typical effect", {
  skip_on_cran()
  withr::local_seed(1)
  true <- 0.2 * stats::rt(40, 2)
  past <- data.frame(
    id = 1:40, lift = true + stats::rnorm(40, 0, 0.3),
    se = 0.3
  )
  shrunk <- suppressWarnings(best_shrink(past, lift, se,
    label = id,
    cost = 0.1
  ))
  e <- shrunk$experiments
  expect_s3_class(shrunk, "best2_shrink")
  expect_lt(sqrt(mean((e$mean - true)^2)), sqrt(mean((e$estimate - true)^2)))
  expect_equal(e$launch, e$mean > 0.1)
  expect_s3_class(autoplot(shrunk), "ggplot")
  expect_s3_class(autoplot(shrunk, type = "shrinkage"), "ggplot")
  expect_error(best_shrink(past[1:3, ], lift, se),
    class = "best2_error_too_few_rows"
  )
})

nonparametric_past <- function(seed = 1, n = 80) {
  withr::local_seed(seed)
  true <- ifelse(stats::runif(n) < 0.8, 0, 0.4)
  se <- stats::runif(n, 0.05, 0.15)
  list(
    true = true,
    data = data.frame(
      id = seq_len(n), lift = true + stats::rnorm(n, 0, se),
      se = se
    )
  )
}

test_that("the nonparametric distribution of effects shrinks without Stan", {
  past <- nonparametric_past()
  shrunk <- best_shrink(past$data, lift, se,
    label = id, cost = 0.1,
    effects = "nonparametric"
  )
  e <- shrunk$experiments
  expect_s3_class(shrunk, "best2_shrink")
  expect_true(shrunk$converged)
  expect_lte(shrunk$certificate, 1e-6)
  expect_equal(sum(shrunk$population$mass), 1)
  expect_lt(
    mean((e$mean - past$true)^2),
    mean((e$estimate - past$true)^2)
  )
  expect_true(all(e$lower <= e$upper))
  expect_gte(mean(e$lower <= e$mean & e$mean <= e$upper), 0.95)
  expect_true(all(e$p_above_cost >= 0 & e$p_above_cost <= 1))
  expect_output(print(shrunk), "points of mass")
  expect_s3_class(autoplot(shrunk), "ggplot")
  expect_s3_class(as_prior(shrunk), "best2_prior")
  expect_s3_class(best_assumptions(shrunk), "best2_assumptions")
})

test_that("the nonparametric fit warns with fewer than 50 experiments", {
  past <- nonparametric_past(n = 30)
  shrunk <- best_shrink(past$data, lift, se, effects = "nonparametric")
  checks <- best_assumptions(shrunk)
  row <- grepl("enough experiments", checks$assumption)
  expect_equal(checks$status[row], "warning")
})

test_that("fdr launches the longest list within the false launch share", {
  # Koenker & Gu (2026, prop. 7.4): select in order of the posterior
  # probability until the mean of 1 - P exceeds the target.
  past <- nonparametric_past(2)
  shrunk <- best_shrink(past$data, lift, se,
    cost = 0.1, fdr = 0.1,
    effects = "nonparametric"
  )
  e <- shrunk$experiments
  expect_lte(shrunk$false_launch_rate, 0.1)
  expect_equal(
    shrunk$false_launch_rate,
    mean(1 - e$p_above_cost[e$launch])
  )
  if (any(e$launch) && !all(e$launch)) {
    expect_gte(min(e$p_above_cost[e$launch]), max(e$p_above_cost[!e$launch]))
  }
  expect_output(print(shrunk), "false launches")
})

test_that("launch_rule() keeps adding launches while the share stays low", {
  p <- c(0.99, 0.95, 0.9, 0.5, 0.2)
  expect_equal(launch_rule(p, p, 0, 0.05), c(TRUE, TRUE, FALSE, FALSE, FALSE))
  expect_equal(launch_rule(p, p, 0, 0.015), c(TRUE, FALSE, FALSE, FALSE, FALSE))
  expect_equal(launch_rule(p, p, 0, 0.001), rep(FALSE, 5))
  expect_equal(launch_rule(p, p, 0.6, NULL), p > 0.6)
})

test_that("best_shrink() rejects an fdr outside (0, 1)", {
  past <- nonparametric_past()
  expect_error(
    best_shrink(past$data, lift, se, fdr = 1.5, effects = "nonparametric"),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_shrink(past$data, lift, se, fdr = 0, effects = "nonparametric"),
    class = "best2_error_bad_argument"
  )
})

test_that("the curve and population charts draw every distribution", {
  past <- nonparametric_past()
  shrunk <- best_shrink(past$data, lift, se, effects = "nonparametric")
  expect_s3_class(autoplot(shrunk, type = "curve"), "ggplot")
  expect_s3_class(autoplot(shrunk, type = "population"), "ggplot")
  normal <- shrunk
  normal$effects <- "normal"
  normal$distribution <- tibble::tibble(
    parameter = c("location", "scale", "nu"),
    median = c(0.1, 0.2, Inf), lower = NA_real_, upper = NA_real_
  )
  expect_s3_class(autoplot(normal, type = "population"), "ggplot")
  expect_match(autoplot(normal, type = "curve")$labels$caption, "Koenker")
})

test_that("the normal shrinkage curve is the linear Bayes rule", {
  # With a normal distribution of effects the posterior mean is
  # location + w (x - location), w = scale^2 / (scale^2 + se^2).
  shrink <- list(
    effects = "normal",
    distribution = tibble::tibble(median = c(1, 2, Inf))
  )
  x <- c(-3, 0, 5)
  expect_equal(shrink_curve(shrink, x, 1), 1 + 0.8 * (x - 1))
})

test_that("the t shrinkage curve lets large estimates through", {
  # Bounded shrinkage under heavy tails (Koenker & Gu, 2026, Fig. 3.2).
  shrink <- list(
    effects = "t",
    distribution = tibble::tibble(median = c(0, 1, 2))
  )
  moved <- c(2, 20) - shrink_curve(shrink, c(2, 20), 1)
  expect_lt(moved[2], moved[1])
})

test_that("the nonparametric curve pulls estimates toward its points", {
  shrink <- list(
    effects = "nonparametric",
    population = tibble::tibble(effect = c(0, 3), mass = c(0.75, 0.25))
  )
  curve <- shrink_curve(shrink, c(-1, 0.5, 4), 1)
  expect_true(all(curve >= 0 & curve <= 3))
  expect_lt(curve[2], 0.5)
})

test_that("the certificate chart shows the derivative at or below zero", {
  past <- nonparametric_past()
  shrunk <- best_shrink(past$data, lift, se, effects = "nonparametric")
  expect_lte(max(shrunk$npmle$derivative), 1e-6)
  plot <- autoplot(shrunk, type = "certificate")
  expect_s3_class(plot, "ggplot")
  expect_match(plot$labels$title, "reached its maximum")
  normal <- shrunk
  normal$effects <- "normal"
  expect_error(autoplot(normal, type = "certificate"),
    class = "best2_error_bad_argument"
  )
})

test_that("launches are expected to gain less than raw estimates say", {
  experiments <- tibble::tibble(
    estimate = c(0.5, 0.3, -0.1), mean = c(0.3, 0.2, 0), launch = c(
      TRUE, TRUE,
      FALSE
    )
  )
  gain <- expected_gain(experiments, 0.1)
  expect_equal(gain[["shrunken"]], 0.3)
  expect_equal(gain[["raw"]], 0.6)
  past <- nonparametric_past()
  shrunk <- best_shrink(past$data, lift, se,
    cost = 0.1,
    effects = "nonparametric"
  )
  if (any(shrunk$experiments$launch)) {
    expect_lt(shrunk$expected_gain[["shrunken"]], shrunk$expected_gain[["raw"]])
    expect_output(print(shrunk), "expected total gain")
  }
})

test_that("two fits of the same experiments can be compared", {
  skip_on_cran()
  past <- withr::with_seed(8, data.frame(
    id = paste("test", 1:40),
    lift = 0.2 * stats::rt(40, 2) + stats::rnorm(40, 0, 0.3), se = 0.3
  ))
  flexible <- best_shrink(past, lift, se,
    label = id,
    effects = "nonparametric"
  )
  # The chart is checked here, not the sampler of the normal fit.
  normal <- suppressWarnings(
    best_shrink(past, lift, se, label = id, effects = "normal")
  )
  plot <- autoplot(normal, type = "compare", other = flexible)
  expect_s3_class(plot, "ggplot")
  expect_match(plot$labels$x, "normal effects")
  other <- best_shrink(past[1:20, ], lift, se, effects = "nonparametric")
  expect_error(autoplot(normal, type = "compare", other = other),
    class = "best2_error_bad_argument"
  )
})

test_that("pool_se is TRUE or FALSE and errors are positive", {
  d <- data.frame(x = stats::rnorm(10), s = 0.1)
  expect_error(
    best_shrink(d, x, s, pool_se = 1),
    class = "best2_error_bad_argument"
  )
  d$s[2] <- 0
  expect_error(best_shrink(d, x, s), class = "best2_error_bad_argument")
})

test_that("shrinkage prints its other cases", {
  withr::local_seed(4)
  d <- data.frame(
    id = paste("t", 1:60),
    x = stats::rnorm(60, 0, 0.1) + stats::rnorm(60, 0, 0.05),
    s = 0.05,
    dof = 38
  )
  normal <- suppressWarnings(
    best_shrink(d, x, s, label = id, effects = "normal", cost = 0.05)
  )
  expect_output(print(normal), "typical effect")
  careful <- suppressWarnings(best_shrink(d, x, s, label = id, cost = 0.05))
  expect_output(print(careful), "launch rule")
  pooled <- suppressWarnings(
    best_shrink(d, x, s, label = id, pool_se = TRUE, df = dof)
  )
  expect_output(print(pooled), "standard errors pooled")
  flat <- data.frame(x = rep(0.1, 12), s = 0.05)
  expect_s3_class(
    suppressWarnings(best_shrink(flat, x, s, effects = "normal")),
    "best2_shrink"
  )
})

test_that("the advice of best_shrink() changes once it was followed", {
  tried <- best_sampler("precise", adapt_delta = 0.999)
  expect_match(shrink_advice(best_sampler(adapt_delta = 0.99), "t"), "precise")
  expect_match(shrink_advice(tried, "t"), "effects = \"normal\"",
    fixed = TRUE
  )
  expect_match(shrink_advice(tried, "normal"), "effects = \"nonparametric\"",
    fixed = TRUE
  )
})
