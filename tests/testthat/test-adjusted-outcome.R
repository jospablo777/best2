# With covariates the model describes the outcome at the average covariates,
# so everything that compares data and model must use the adjusted outcome.

adjusted_data <- function(n = 300, seed = 11) {
  withr::with_seed(seed, {
    x <- stats::rnorm(2 * n, 10, 3)
    arm <- rep(c("old", "new"), each = n)
    slope <- ifelse(arm == "old", 2, 2.5)
    data.frame(
      arm = arm, x = x,
      y = 50 + (arm == "new") + slope * (x - 10) + stats::rnorm(2 * n)
    )
  })
}

fit_adjusted <- function(data, ...) {
  suppressMessages(suppressWarnings(best_fit(
    data, y, arm,
    covariates = x, reference = "old", seed = 1,
    sampler = best_sampler(chains = 2, iter = 1000, warmup = 500), ...
  )))
}

local_adjusted_fit <- function() {
  if (is.null(fit_cache$adjusted_outcome)) {
    fit_cache$adjusted_outcome <- fit_adjusted(adjusted_data())
  }
  fit_cache$adjusted_outcome
}

test_that("the stored values are the outcome at the average covariate", {
  skip_on_cran()
  data <- adjusted_data()
  fit <- local_adjusted_fit()
  # Slopes 2 and 2.5, unit noise: the raw spread is 6 to 7.5.
  values <- adjusted_values(fit, data)
  truth <- data$y - ifelse(data$arm == "old", 2, 2.5) *
    (data$x - mean(data$x))
  expect_lt(max(abs(values$value - truth)), 0.6)
  for (a in fit$arms$name) {
    expect_equal(stats::sd(values$value[values$arm == a]), 1,
      tolerance = 0.15
    )
    q <- fit$quantiles[fit$quantiles$arm == a, ]
    expect_equal(
      q$value,
      stats::quantile(values$value[values$arm == a], q$prob, names = FALSE)
    )
    expect_true(all(
      fit$sample$value[fit$sample$arm == a] %in% values$value
    ))
  }
})

test_that("large fits adjust with the slopes estimated before sampling", {
  skip_on_cran()
  data <- adjusted_data(1500, seed = 12)
  fit <- fit_adjusted(data)
  expect_identical(fit$covariates$method, "two_stage")
  slopes <- covariate_slopes(fit)
  expect_equal(as.vector(slopes), c(2, 2.5), tolerance = 0.02)
  expect_equal(
    stats::sd(adjusted_values(fit, data)$value[data$arm == "old"]), 1,
    tolerance = 0.06
  )
})

test_that("a missing covariate adjusts with its indicator", {
  skip_on_cran()
  data <- adjusted_data()
  data$x[c(5, 310, 400)] <- NA
  fit <- fit_adjusted(data, missing_covariate = "indicator")
  values <- adjusted_values(fit, data)
  expect_false(anyNA(values$value))
  expect_false(anyNA(fit$quantiles$value))
})

test_that("the predictive chart agrees with a model that is right", {
  skip_on_cran()
  fit <- local_adjusted_fit()
  ctx <- chart_context(fit, "difference", NULL, 1, resolve_style("modern"))
  chart <- compute_predictive(ctx)
  # Tallest dot stack and predicted height per arm: with the raw outcome the
  # predictions were several times taller than the data.
  for (a in fit$arms$name) {
    data_top <- max(chart$data$y[chart$data$arm == a])
    model_top <- max(chart$predicted$mid[chart$predicted$arm == a])
    expect_lt(model_top / data_top, 1.6)
    expect_gt(model_top / data_top, 0.6)
  }
  plot <- autoplot(fit, type = "predictive")
  expect_match(plot$labels$x, "adjusted")
  expect_match(
    gsub("\n", " ", plot$labels$subtitle),
    "Values are adjusted to the average of x.",
    fixed = TRUE
  )
})

test_that("an extreme value doesn't squeeze the predictive chart", {
  dots <- data.frame(
    arm = rep(c("a", "b"), each = 100),
    value = c(stats::qnorm(stats::ppoints(100)), 1:99, 5000)
  )
  expect_equal(central_range(dots), c(min(dots$value), 99))
  # More than half the values tied: no spread to judge by, so all are kept.
  tied <- data.frame(arm = "a", value = c(rep(0, 90), 1:10))
  expect_equal(central_range(tied), c(0, 10))
})

test_that("the checks of a right adjusted model run and pass", {
  skip_on_cran()
  fit <- local_adjusted_fit()
  check <- suppressMessages(best_check(fit, adjusted_data()))
  predictive <- check[grepl("^predictive", check$check), ]
  expect_gt(nrow(predictive), 4)
  expect_true(all(predictive$status == "ok"))
  expect_match(predictive$detail, "after adjustment", all = TRUE)
  expect_equal(check$status[check$check == "superiority"], "ok")
})

test_that("the assumptions judge the shape after the adjustment", {
  skip_on_cran()
  # A skewed covariate makes the raw outcome skewed and the residuals not.
  data <- withr::with_seed(13, {
    x <- stats::rexp(600)
    data.frame(
      arm = rep(c("old", "new"), 300), x = x,
      y = 4 * x + stats::rnorm(600, sd = 0.5)
    )
  })
  row_of <- function(data) {
    a <- best_assumptions(fit_adjusted(data))
    a[grepl("symmetric", a$assumption), ]
  }
  right <- row_of(data)
  expect_match(right$assumption, "after the adjustment")
  expect_equal(right$status, "ok")
  # Skewed residuals are reported.
  data$y <- 4 * data$x + withr::with_seed(14, stats::rexp(600))
  expect_equal(row_of(data)$status, "warning")
})

test_that("fits of means say nothing about single values", {
  skip_on_cran()
  data <- withr::with_seed(15, {
    x <- stats::rnorm(800)
    data.frame(
      arm = rep(c("old", "new"), 400), x = x,
      y = as.integer(stats::runif(800) < stats::plogis(x - 1))
    )
  })
  fit <- fit_adjusted(data, family = "binomial")
  expect_true(means_only(fit))
  effects <- suppressMessages(best_effects(fit))
  expect_false(any(c("superiority", "overlap") %in% effects$metric))
  expect_error(autoplot(fit, type = "predictive"),
    class = "best2_error_unsupported"
  )
  expect_s3_class(autoplot(fit), "ggplot")
  check <- suppressMessages(suppressWarnings(best_check(fit, data)))
  shape <- check$check %in% c("predictive", "superiority")
  expect_true(all(check$status[shape] == "skipped"))
  a <- best_assumptions(fit)
  expect_false(any(grepl("symmetric|tails", a$assumption)))
  expect_true(any(grepl("close to normal", a$assumption)))
})
