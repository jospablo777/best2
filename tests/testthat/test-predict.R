skewed_data <- function(n = 900) {
  withr::with_seed(12, {
    d <- data.frame(
      page = factor(rep(c("old", "new"), each = n), levels = c("old", "new")),
      before = stats::rnorm(2 * n)
    )
    d$spend <- stats::rlnorm(2 * n, 1 + 0.5 * d$before, 0.8)
    d$revenue <- d$spend * (stats::runif(2 * n) < 0.4)
    d
  })
}

arm_parameter <- function(fit, name, page, draw) {
  ifelse(page == "old",
    fit$draws[[paste0(name, "_reference")]][draw],
    fit$draws[[paste0(name, "_treatment")]][draw]
  )
}

test_that("lognormal predictions follow the lognormal distribution", {
  skip_on_cran()
  d <- skewed_data()
  fit <- best_fit(d, spend, page, family = "lognormal", seed = 1)
  yrep <- withr::with_seed(1, posterior_predict(fit, ndraws = 60))
  expect_true(all(yrep > 0))
  expect_equal(median(yrep), median(d$spend), tolerance = 0.1)
  pointwise <- log_lik(fit, d, ndraws = 3)
  expected <- stats::dlnorm(d$spend, arm_parameter(fit, "log_mu", d$page, 1),
    arm_parameter(fit, "log_sigma", d$page, 1),
    log = TRUE
  )
  expect_equal(pointwise[1, ], expected)
  means <- posterior_epred(fit, d[c(1, 901), ])
  expect_equal(means[, 1], fit$draws$mu_reference)
  expect_equal(means[, 2], fit$draws$mu_treatment)
})

test_that("lognormal predictions use the slopes of the log scale", {
  skip_on_cran()
  d <- skewed_data()
  fit <- suppressMessages(best_fit(d, spend, page,
    family = "lognormal", covariates = before, seed = 1
  ))
  expect_true("b_before_reference" %in% posterior::variables(fit$draws))
  low <- data.frame(page = "old", before = -1)
  high <- data.frame(page = "old", before = 1)
  ratio <- posterior_epred(fit, high) / posterior_epred(fit, low)
  # Two units of the covariate multiply the mean by exp(2 b), with b the
  # least squares slope of log(spend) in the arm.
  old <- d[d$page == "old", ]
  slope <- stats::coef(stats::lm(log(spend) ~ before, old))[["before"]]
  expect_equal(median(ratio), exp(2 * slope), tolerance = 0.02)
  expect_error(posterior_predict(fit), class = "best2_error_bad_argument")
})

test_that("hurdle predictions keep the zeros", {
  skip_on_cran()
  d <- skewed_data()
  fit <- best_fit(d, revenue, page, family = "hurdle", seed = 1)
  yrep <- withr::with_seed(1, posterior_predict(fit, ndraws = 60))
  expect_equal(mean(yrep == 0), mean(d$revenue == 0), tolerance = 0.05)
  expect_true(all(yrep >= 0))
  rate <- arm_parameter(fit, "rate", d$page, 1)
  density <- stats::dlnorm(
    d$revenue, arm_parameter(fit, "log_mu", d$page, 1),
    arm_parameter(fit, "log_sigma", d$page, 1),
    log = TRUE
  )
  expected <- ifelse(d$revenue == 0, log(1 - rate), log(rate) + density)
  expect_equal(log_lik(fit, d, ndraws = 3)[1, ], expected)
  expect_equal(
    posterior_epred(fit, d[1, ])[, 1], fit$draws$mu_reference
  )
})

test_that("predictions reject unknown arms and huge matrices", {
  d <- data.frame(g = "c")
  fit <- new_test_fit(n_draws = 4000)
  expect_error(posterior_predict(fit, d), class = "best2_error_bad_argument")
  big <- data.frame(g = rep("a", 30000))
  expect_error(posterior_predict(fit, big), class = "best2_error_bad_argument")
})

test_that("one-group fits predict and check with data", {
  skip_on_cran()
  data <- withr::with_seed(1, data.frame(y = stats::rnorm(40, 3)))
  fit <- best_fit(data, y, reference = 0, seed = 1)
  expect_equal(dim(log_lik(fit, data, ndraws = 20)), c(20, 40))
  expect_equal(dim(posterior_predict(fit, data[1:5, , drop = FALSE])[1:2, ]), c(
    2, 5
  ))
  expect_s3_class(best_check(fit, data), "best2_check")
})

test_that("fits of means give means and no single values", {
  skip_on_cran()
  data <- withr::with_seed(1, data.frame(
    g = rep(c("a", "b"), each = 50), y = stats::rgamma(100, 0.5)
  ))
  fit <- best_fit(data, y, g, reference = "a", family = "mean", seed = 1)
  expect_error(posterior_predict(fit), class = "best2_error_unsupported")
  expect_error(best_quantile_effects(fit), class = "best2_error_unsupported")
  expect_equal(
    colMeans(posterior_epred(fit, data))[c(1, 100)],
    c(mean(fit$draws$mu_reference), mean(fit$draws$mu_treatment))
  )
  expect_error(posterior_epred(fit, data["y"]),
    class = "best2_error_missing_column"
  )
})

test_that("log_lik() needs the outcome in newdata", {
  expect_error(
    log_lik(local_example_fit(), newdata = data.frame(group = "drug")),
    class = "best2_error_missing_column"
  )
})

test_that("predictions of conversions and normal tails", {
  rates <- local_kind_fit("binomial")
  draws <- posterior_predict(rates, ndraws = 5)
  expect_true(all(draws %in% c(0, 1)))
  new <- data.frame(arm = c("old", "new"), bought = c(1, 0))
  expect_equal(dim(log_lik(rates, newdata = new, ndraws = 5)), c(5L, 2L))
  gaussian <- local_extra_fit("gaussian_two")
  expect_equal(nrow(posterior_predict(gaussian, ndraws = 3)), 3)
})
