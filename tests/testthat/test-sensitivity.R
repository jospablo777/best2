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
    data.frame(
      page, spend,
      revenue = spend * (stats::runif(2 * n) < 0.4),
      bought = stats::runif(2 * n) < 0.4,
      orders = stats::rnbinom(2 * n, mu = 1.2, size = 1),
      days = sample(1:10, 2 * n, replace = TRUE)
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
