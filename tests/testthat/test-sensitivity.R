test_that("power-scaling finds the data dominate in the smart drug data", {
  skip_if_not_installed("priorsense")
  sensitivity <- best_sensitivity(local_example_fit())
  expect_s3_class(sensitivity, "best2_sensitivity")
  expect_equal(attr(sensitivity, "method"), "powerscale")
  expect_true("difference" %in% sensitivity$variable)
  expect_true(all(sensitivity$prior < 0.05))
  expect_true(all(sensitivity$diagnosis == "data dominate"))
})

test_that("uniform priors are reported, not measured", {
  skip_if_not_installed("priorsense")
  fit <- local_example_fit()
  fit$priors <- best_priors("classic")
  expect_message(powerscale_table(fit),
    class = "best2_message_powerscale_uniform"
  )
})

test_that("refits need the data and a named list of priors", {
  fit <- local_example_fit()
  expect_error(best_sensitivity(fit, method = "refit"),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_sensitivity(fit,
      method = "refit", data = smart_drug,
      priors = list(best_priors())
    ),
    class = "best2_error_bad_argument"
  )
})

test_that("refits report the difference under each prior", {
  skip_on_cran()
  fit <- local_example_fit()
  priors <- list(
    default = best_priors(),
    normal = best_priors(nu = prior_fixed(Inf))
  )
  refits <- best_sensitivity(fit,
    method = "refit", data = smart_drug,
    priors = priors
  )
  expect_equal(refits$prior, c("default", "normal"))
  expect_equal(refits$p_lower + refits$p_inside + refits$p_higher, c(1, 1))
  expect_true(all(refits$lower < refits$median & refits$median < refits$upper))
  expect_s3_class(autoplot(refits), "ggplot")
})

test_that("only refits can be drawn", {
  skip_if_not_installed("priorsense")
  expect_error(autoplot(best_sensitivity(local_example_fit())),
    class = "best2_error_unsupported"
  )
})

test_that("sensitivity prints say when the prior matters", {
  steady <- structure(
    tibble::tibble(prior = "a", median = c(1, 1.01), lower = 0, upper = 2),
    method = "refit", class = c(
      "best2_sensitivity", "tbl_df", "tbl",
      "data.frame"
    )
  )
  expect_output(print(steady), "barely moves")
  moving <- steady
  moving$median <- c(1, 2)
  expect_output(print(moving), "moves by 1")
  scaled <- structure(
    tibble::tibble(
      variable = c("difference", "nu"), prior = c(0.01, 0.2),
      likelihood = c(0.2, 0.1)
    ),
    method = "powerscale", class = c(
      "best2_sensitivity", "tbl_df", "tbl",
      "data.frame"
    )
  )
  expect_output(print(scaled), "The prior matters for nu")
  scaled$prior <- c(0.01, 0.01)
  expect_output(print(scaled), "The data dominate")
})

test_that("refits keep the family of the fit and its settings", {
  skip_on_cran()
  sales <- withr::with_seed(8, {
    n <- 400
    page <- factor(rep(c("old", "new"), each = n), levels = c("old", "new"))
    spend <- stats::rlnorm(2 * n, 3, 0.7)
    days <- sample(1:10, 2 * n, replace = TRUE)
    data.frame(
      page, spend, days,
      revenue = spend * (stats::runif(2 * n) < 0.4),
      bought = stats::runif(2 * n) < 0.4,
      orders = stats::rnbinom(2 * n, mu = 0.3 * days, size = 1)
    )
  })
  quick <- best_sampler(iter = 1500, warmup = 1000)
  refitted <- function(fit) refit_with(fit, sales, best_priors())
  lognormal <- best_fit(sales, spend, page,
    family = "lognormal", sampler = quick, seed = 1
  )
  expect_equal(refitted(lognormal)$family, "lognormal")
  hurdle <- best_fit(sales, revenue, page,
    family = "hurdle", sampler = quick, seed = 1
  )
  expect_equal(refitted(hurdle)$family, "hurdle")
  binomial <- best_fit(sales, bought, page,
    family = "binomial", sampler = quick, seed = 1
  )
  expect_equal(refitted(binomial)$family, "binomial")
  count <- best_fit(sales, orders, page,
    family = "count", exposure = days, sampler = quick, seed = 1
  )
  again <- refitted(count)
  expect_equal(again$family, "count")
  expect_equal(again$names$exposure, "days")
  # The same priors, data and seed give the same draws.
  expect_equal(again$draws$difference, count$draws$difference)
})

test_that("refits keep what the fit did with missing covariates", {
  skip_on_cran()
  # Ozone in May and August, and the solar radiation, which misses in five days.
  days <- datasets::airquality
  days <- days[days$Month %in% c(5, 8) & !is.na(days$Ozone), ]
  days$month <- ifelse(days$Month == 5, "May", "August")
  quick <- best_sampler(chains = 2, iter = 1500, warmup = 500, cores = 1)
  for (family in c("student", "lognormal")) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      days, Ozone, month,
      reference = "May", covariates = Solar.R, family = family,
      missing_covariate = "indicator", seed = 1, sampler = quick
    )))
    again <- suppressMessages(suppressWarnings(
      refit_with(fit, days, fit$priors)
    ))
    expect_equal(again$draws$difference, fit$draws$difference)
  }
})

test_that("refits keep the scale of the plan", {
  skip_on_cran()
  data <- withr::with_seed(3, data.frame(
    g = rep(c("a", "b"), each = 20), y = stats::rnorm(40, 10)
  ))
  quick <- best_sampler(chains = 2, iter = 1500, warmup = 500, cores = 1)
  fit <- suppressMessages(best_fit(data, y, g,
    reference = "a", seed = 1, sampler = quick,
    scaling = list(center = 9, scale = 3)
  ))
  again <- suppressMessages(refit_with(fit, data, best_priors()))
  expect_equal(again$scaling, fit$scaling)
  expect_equal(again$draws$difference, fit$draws$difference)
})

test_that("the likelihood counts every error of the centers", {
  skip_on_cran()
  # Skewed values and the sampling of the covariates move the centers beyond
  # what the likelihood of the rows says. A prior of the user meets those errors
  # in the model, and their density is a part of the likelihood that
  # power-scaling weakens. The expected log likelihood given the difference d is
  # then -(d - estimate)^2 / (2 v), with v the variance without the prior. The
  # likelihood of the rows alone has a bit more than half of that curvature.
  skewed <- withr::with_seed(1, data.frame(
    g = rep(c("a", "b"), each = 300),
    y = stats::rgamma(600, 0.5) + rep(c(0, 0.3), each = 300)
  ))
  slopes <- withr::with_seed(3, {
    x <- stats::rnorm(400)
    g <- rep(c("a", "b"), each = 200)
    data.frame(g, x, y = (g == "b") * 2 * x + stats::rnorm(400))
  })
  curvature <- function(data, ...) {
    fit <- function(effect) {
      suppressMessages(suppressWarnings(best_fit(
        data, y, g, ...,
        reference = "a", seed = 1, priors = best_priors(effect = effect),
        sampler = best_sampler(iter = 6000, warmup = 1000)
      )))
    }
    free <- fit(NULL)$draws$difference
    own <- fit(prior_normal(mean(free), stats::sd(free)))
    away <- own$draws$difference - mean(own$draws$difference)
    square <- away^2
    line <- stats::lm(own$draws$log_lik ~ away + square)
    -2 * stats::var(free) * stats::coef(line)[["square"]]
  }
  # The standard error of this ratio is 0.04.
  expect_lt(abs(curvature(skewed) - 1), 0.2)
  expect_lt(abs(curvature(slopes, covariates = x) - 1), 0.2)
})

test_that("refits of every family compare priors on their own scale", {
  skip_on_cran()
  visits <- withr::with_seed(9, data.frame(
    page = rep(c("old", "new"), each = 500),
    bought = stats::rbinom(1000, 1, rep(c(0.30, 0.36), each = 500))
  ))
  fit <- best_fit(visits, bought, page,
    reference = "old", family = "binomial", rope = 0.01, seed = 1
  )
  table <- best_sensitivity(fit, visits, method = "refit")
  expect_true("independent Beta(1, 1)" %in% table$prior)
  expect_true(all(table$converged))
  # 500 rows per arm outweigh every one of these priors.
  expect_lt(diff(range(table$median)), stats::sd(fit$draws$difference))
})

test_that("refits can look at any treatment", {
  data <- best_simulate("normal",
    n = 60, lift = c(0, 0.4), arms = c("a", "b", "c"), seed = 1
  )
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, arm,
    seed = 1, sampler = best_sampler(chains = 2, iter = 1000, warmup = 500)
  )))
  priors <- list(default = best_priors())
  first <- best_sensitivity(fit, "refit", data, priors)
  second <- best_sensitivity(fit, "refit", data, priors, contrast = 2)
  expect_lt(abs(first$median), 15)
  expect_gt(second$median, 25)
  expect_error(
    best_sensitivity(fit, "refit", data, priors, contrast = 3),
    class = "best2_error_bad_argument"
  )
  expect_error(
    best_sensitivity(fit, "refit", data[-1, ], priors), "not the data",
    class = "best2_error_bad_argument"
  )
})

test_that("fits of means are refitted as means", {
  skip_on_cran()
  data <- withr::with_seed(5, data.frame(
    g = rep(c("a", "b"), each = 400), y = stats::rgamma(800, 0.5)
  ))
  fit <- best_fit(data, y, g, reference = "a", family = "mean", seed = 1)
  refits <- best_sensitivity(fit, method = "refit", data = data)
  expect_false(any(grepl("classic|nu", refits$prior)))
  gap <- mean(data$y[data$g == "b"]) - mean(data$y[data$g == "a"])
  expect_equal(refits$median, rep(gap, 3), tolerance = 0.1)
})

test_that("refits cover the log and count families", {
  skip_on_cran()
  for (kind in "lognormal") {
    fit <- local_kind_fit(kind)
    data <- fit_cache[[paste0("data_", kind)]]
    out <- suppressMessages(suppressWarnings(
      best_sensitivity(fit, method = "refit", data = data)
    ))
    expect_s3_class(out, "best2_sensitivity")
  }
  counts <- local_extra_fit("exposure")
  data <- fit_cache$data_exposure
  out <- suppressMessages(suppressWarnings(
    best_sensitivity(counts, method = "refit", data = data)
  ))
  expect_s3_class(out, "best2_sensitivity")
})

test_that("power-scaling that fails is said to fail", {
  skip_if_not_installed("priorsense")
  local_mocked_bindings(powerscale_table = function(fit) NULL)
  expect_error(
    best_sensitivity(local_example_fit()),
    class = "best2_error_unsupported"
  )
})

test_that("the prior that the user chose is among those compared", {
  skip_on_cran()
  data <- withr::with_seed(2, data.frame(
    g = rep(c("a", "b"), each = 60),
    y = stats::rnorm(120, rep(c(10, 10.8), each = 60)),
    bought = stats::rbinom(120, 1, rep(c(0.3, 0.6), each = 60))
  ))
  fit <- suppressMessages(suppressWarnings(best_fit(
    data, y, g,
    reference = "a", rope = 0.2, seed = 1,
    priors = best_priors(effect = prior_normal(0, 0.1))
  )))
  # The others are wide and agree with each other, so without the first row
  # the table said that the estimate barely moves.
  table <- best_sensitivity(fit, data = data, method = "refit")
  expect_equal(table$prior[1:2], c("yours", "default"))
  expect_equal(table$median[1], stats::median(fit$draws$difference))
  expect_gt(table$median[2] - table$median[1], 0.4)
  expect_output(print(table), "The estimate moves by")
  rates <- suppressMessages(suppressWarnings(best_fit(
    data, bought, g,
    reference = "a", family = "binomial", seed = 1,
    priors = best_priors(effect = prior_normal(0.5, 0.1))
  )))
  others <- alternative_priors(rates, data)
  expect_named(others, c(
    "yours", "default", "effect prior half as wide",
    "effect prior twice as wide", "independent Beta(1, 1)"
  ))
  # Half and twice as wide as the default, as the help says.
  expect_equal(others[["effect prior half as wide"]]$effect$sd, 0.5)
  expect_equal(others[["effect prior twice as wide"]]$effect$sd, 2)
  none <- alternative_priors(local_kind_fit("binomial"), data)
  expect_false("yours" %in% names(none))
})

test_that("a prior on the logs is measured on the logs", {
  skip_on_cran()
  skip_if_not_installed("priorsense")
  spend <- withr::with_seed(4, data.frame(
    g = rep(c("a", "b"), each = 100),
    y = stats::rlnorm(200, rep(c(3, 3.4), each = 100))
  ))
  measured <- function(effect) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      spend, y, g,
      reference = "a", family = "lognormal", seed = 1,
      priors = best_priors(effect = effect)
    )))
    list(table = best_sensitivity(fit), check = check_prior_sensitivity(fit))
  }
  own <- measured(prior_normal(0, 0.03))
  # The difference in means hides it behind the spread of each arm.
  expect_lt(own$table$prior[own$table$variable == "difference"], 0.05)
  expect_gt(own$table$prior[own$table$variable == "log_difference"], 0.05)
  expect_equal(own$check$status, "confirm")
  expect_match(own$check$detail, "the difference of the logs")
  expect_equal(measured(NULL)$check$status, "ok")
})
