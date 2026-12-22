test_that("methods return the documented shapes", {
  fit <- local_example_fit()
  expect_named(
    tidy(fit),
    c(
      "term", "estimate", "std.error", "conf.low", "conf.high", "rhat",
      "ess_bulk", "ess_tail"
    )
  )
  expect_equal(nrow(glance(fit)), 1)
  expect_true(glance(fit)$converged)
  expect_s3_class(as_draws_df(fit), "draws_df")
  expect_equal(nrow(suppressMessages(summary(fit))), 7)
})

test_that("print shows the direction, the ROPE and the sizes", {
  fit <- local_example_fit()
  out <- capture.output(print(fit))
  expect_equal(out[1], "iq: drug minus placebo")
  expect_true(any(grepl("drug higher with probability", out)))
  expect_true(any(grepl("too small to matter", out)))
  expect_true(any(grepl("placebo: 42 rows, drug: 47 rows", out)))
})

test_that("printed digits follow the interval width", {
  withr::local_seed(1)
  draws <- rnorm(4000, 0.42, 0.42)
  limits <- quantile(draws, c(0.025, 0.975))
  expect_equal(choose_digits(draws, limits), 2)
  draws <- rnorm(4000, 1000, 400)
  expect_equal(choose_digits(draws, quantile(draws, c(0.025, 0.975))), 0)
})

test_that("percentages are rounded and bounded", {
  expect_equal(format_percent(c(0.001, 0.5, 0.999)), c("<1%", "50%", ">99%"))
})

test_that("predictions have one column per row", {
  fit <- local_example_fit()
  yrep <- posterior_predict(fit, ndraws = 20)
  expect_equal(dim(yrep), c(20, 89))
  ll <- log_lik(fit, newdata = smart_drug, ndraws = 10)
  expect_equal(dim(ll), c(10, 89))
  draws <- fit$draws
  i <- round(seq(1, posterior::ndraws(draws), length.out = 10))[3]
  row <- which(smart_drug$group == "drug")[1]
  expected <- dt(
    (smart_drug$iq[row] - draws$mu_treatment[i]) / draws$sigma_treatment[i],
    draws$nu[i],
    log = TRUE
  ) - log(draws$sigma_treatment[i])
  expect_equal(ll[3, row], expected)
  expect_error(log_lik(fit), class = "best2_error_bad_argument")
  expect_s3_class(prior_summary(fit), "best2_priors")
})

test_that("every kind of fit prints its estimate, interval and footer", {
  skip_on_cran()
  footers <- c(
    binomial = "Logistic model", lognormal = "Lognormal model",
    hurdle = "Hurdle model", one_group = "", covariates = "Without covariates",
    classic = "classic"
  )
  for (kind in names(footers)) {
    out <- paste(capture.output(print(local_kind_fit(kind))), collapse = "\n")
    expect_match(out, "95% HDI", label = kind)
    if (nzchar(footers[[kind]])) {
      expect_match(out, footers[[kind]], label = kind)
    }
  }
})

test_that("conversion prints use percentage points", {
  skip_on_cran()
  out <- capture.output(print(local_kind_fit("binomial")))
  expect_true(any(grepl("points", out)))
  expect_true(any(grepl("of 400", out)))
})

test_that("predictions use the covariates of new data", {
  skip_on_cran()
  fit <- local_kind_fit("covariates")
  data <- fit_cache[["data_covariates"]]
  newdata <- data[c(1, 2, nrow(data)), ]
  epred <- posterior_epred(fit, newdata = newdata, ndraws = 50)
  expect_equal(dim(epred), c(50, 3))
  predicted <- posterior_predict(fit, newdata = newdata, ndraws = 50)
  expect_equal(dim(predicted), c(50, 3))
  covariate <- fit$names$covariates[1]
  without <- newdata[, setdiff(names(newdata), covariate)]
  expect_error(posterior_epred(fit, newdata = without),
    class = "best2_error_missing_column"
  )
})

test_that("prints cover failed sampling, priors and other models", {
  stuck <- local_example_fit()
  stuck$diagnostics$converged <- FALSE
  expect_output(print(stuck), "converge")
  expect_output(print(local_extra_fit("prior_only")), "prior only")
  one <- local_kind_fit("one_group")
  one$better <- "lower"
  expect_output(print(one), "below")
  lopsided <- local_example_fit()
  lopsided$rope <- c(-1, 3)
  expect_output(print(lopsided), "\\[-1, 3\\]")
  expect_output(print(local_extra_fit("rates_independent")), "Independent")
  expect_output(print(local_extra_fit("exposure")), "per unit of")
  expect_output(print(local_extra_fit("chosen")), "your own priors")
  three <- local_extra_fit("three")
  three$diagnostics$converged <- FALSE
  expect_output(print(three), "converge")
})

test_that("numbers that round to zero lose their sign", {
  expect_equal(
    format_number(c(-0.0004, 0.0004, -0.06), 1),
    c("0.0", "0.0", "-0.1")
  )
})
