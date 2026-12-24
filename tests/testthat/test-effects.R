test_that("metrics match closed forms for normal groups", {
  fit <- new_test_fit(difference = 1, sigma = c(1, 2))
  expect_equal(extract_median(fit, "lift_pct"), 10)
  expect_equal(extract_median(fit, "d_scale"), 1 / sqrt(2.5))
  expect_equal(extract_median(fit, "d_sd"), 1 / sqrt(2.5))
  expect_equal(extract_median(fit, "scale_ratio"), 2)
  expect_equal(
    extract_median(fit, "superiority"),
    pnorm(1 / sqrt(5)),
    tolerance = 1e-3
  )
  equal_sigmas <- new_test_fit(difference = 1, sigma = c(1, 1))
  expect_equal(
    extract_median(equal_sigmas, "overlap"),
    2 * pnorm(-0.5),
    tolerance = 5e-3
  )
})

test_that("superiority reproduces McGraw and Wong (1992, Table 1)", {
  # CL x 100 for Cohen's d of 0.67, 1.33, 2.00, 2.67 and 3.33 with equal SDs.
  for (case in list(
    c(0.67, 68), c(1.33, 83), c(2, 92), c(2.67, 97),
    c(3.33, 99)
  )) {
    fit <- new_test_fit(difference = case[1], sigma = c(1, 1))
    expect_equal(round(100 * extract_median(fit, "superiority")), case[2])
  }
  # Height example (p. 361): men 69.7 (SD 2.8), women 64.3 (SD 2.6).
  fit <- new_test_fit(difference = 5.4, sigma = c(2.6, 2.8))
  expect_equal(round(extract_median(fit, "superiority"), 2), 0.92)
})

test_that("superiority and overlap match numerical integration", {
  fit <- new_test_fit(difference = 1.5, sigma = c(1, 2), nu = 3)
  density_reference <- \(y) dt(y, 3)
  density_treatment <- \(y) dt((y - 1.5) / 2, 3) / 2
  superiority <- integrate(\(y) pt(y, 3) * density_treatment(y), -Inf, Inf)
  overlap <- integrate(
    \(y) pmin(density_reference(y), density_treatment(y)), -Inf, Inf,
    subdivisions = 1000
  )
  expect_equal(extract_median(fit, "superiority"), superiority$value,
    tolerance = 2e-3
  )
  expect_equal(extract_median(fit, "overlap"), overlap$value,
    tolerance = 5e-3
  )
})

test_that("d_sd is missing when the SD is infinite", {
  fit <- new_test_fit(nu = 1.5)
  told <- expect_message(effects <- best_effects(fit),
    class = "best2_message_infinite_sd"
  )
  # Its neighbour in the table has a value, which is no Cohen's d.
  expect_match(cli::ansi_strip(conditionMessage(told)), "superiority")
  expect_match(cli::ansi_strip(conditionMessage(told)), "Cohen's d")
  expect_error(autoplot(fit, metric = "d_sd"), "superiority")
  expect_true(is.na(effects$median[effects$metric == "d_sd"]))
})

test_that("the effects of a prior say that they hold no data", {
  fit <- local_example_fit()
  expect_no_match(capture_output(print(best_effects(fit))), "prior alone")
  fit$prior_only <- TRUE
  shown <- capture_output(print(best_effects(fit)))
  expect_match(shown, "sampled the prior alone, without the data")
})

test_that("a metric without a value is told once, with its comparisons", {
  fit <- local_extra_fit("three")
  told <- function(fit) {
    said <- character()
    withCallingHandlers(
      best_effects(fit, metrics = "lift_pct", interval = "eti"),
      message = function(m) {
        said <<- c(said, conditionMessage(m))
        invokeRestart("muffleMessage")
      }
    )
    gsub("\\s+", " ", cli::ansi_strip(said))
  }
  # Without a positive reference no comparison has a lift.
  for (name in grep("^mu", names(fit$draws), value = TRUE)) {
    fit$draws[[name]] <- -abs(fit$draws[[name]])
  }
  said <- told(fit)
  expect_length(said, 1)
  expect_match(said, "lift_pct is `?NA`?\\.")
  expect_match(said, "The reference center is not clearly above zero\\.")

  # The message names the comparisons when others have a value.
  value <- undefined("the reference is negative")
  expect_message(
    report_undefined(value, "lift_pct", c("b - a", "c - a")),
    "for \"b - a\" and \"c - a\""
  )
})

test_that("effects have one row per metric with stable columns", {
  fit <- new_test_fit(difference = rnorm(400), n_draws = 400)
  effects <- best_effects(fit)
  expect_named(effects, c("contrast", "metric", "median", "lower", "upper"))
  other_families <- c("odds_ratio", "rate_ratio", "survival_difference")
  expect_equal(effects$metric, setdiff(names(metric_table), other_families))
  expect_equal(unique(effects$contrast), "b - a")
  expect_error(best_effects(fit, metrics = "other"),
    class = "best2_error_bad_argument"
  )
})

test_that("intervals are equal-tailed or highest density", {
  withr::local_seed(1)
  draws <- rexp(4000)
  expect_equal(
    compute_interval(draws, 0.9, "eti"),
    unname(quantile(draws, c(0.05, 0.95)))
  )
  hdi <- compute_interval(draws, 0.9, "hdi")
  expect_lt(hdi[1], 0.01)
  expect_lt(diff(hdi), diff(compute_interval(draws, 0.9, "eti")))
})

test_that("an HDI of a transformed metric comes with a message", {
  # The message shows once per session; verbose shows it every time.
  withr::local_options(rlib_message_verbosity = "verbose")
  fit <- new_test_fit(difference = rnorm(400, 1), n_draws = 400)
  expect_message(best_effects(fit, interval = "hdi"),
    class = "best2_message_hdi_scale"
  )
})

test_that("fits report the HDI unless the option asks for the ETI", {
  withr::local_seed(1)
  draws <- stats::rexp(4000)
  expect_equal(posterior_interval(draws), compute_interval(draws, 0.95, "hdi"))
  expect_equal(interval_label(), "95% HDI")
  withr::local_options(best2.interval = "eti")
  expect_equal(posterior_interval(draws), compute_interval(draws, 0.95, "eti"))
  expect_equal(interval_label(), "95% ETI")
  withr::local_options(best2.interval = "other")
  expect_error(interval_type(), class = "best2_error_bad_argument")
})

test_that("the print names the interval it shows", {
  fit <- local_example_fit()
  expect_output(print(fit), "95% HDI")
  withr::local_options(best2.interval = "eti")
  expect_output(print(fit), "95% ETI")
})

test_that("each family reports the metrics that apply to it", {
  skip_on_cran()
  binomial <- suppressMessages(best_effects(local_kind_fit("binomial")))
  expect_true("odds_ratio" %in% binomial$metric)
  lognormal <- suppressMessages(best_effects(local_kind_fit("lognormal")))
  expect_false("odds_ratio" %in% lognormal$metric)
  hurdle <- suppressMessages(best_effects(local_kind_fit("hurdle")))
  expect_true(is.na(hurdle$median[hurdle$metric == "overlap"]))
  for (e in list(binomial, lognormal, hurdle)) {
    ok <- !is.na(e$median)
    expect_true(all(e$lower[ok] <= e$median[ok] & e$median[ok] <= e$upper[ok]))
  }
})

test_that("lift from a reference center near zero comes with a message", {
  fit <- new_test_fit(difference = 0.01, mu = 0.02, sigma = c(1, 1))
  expect_message(
    best_effects(fit, metrics = "lift_pct"),
    class = "best2_message_small_reference"
  )
  wide <- new_test_fit(difference = 1, mu = 10, sigma = c(1, 1))
  expect_no_message(
    best_effects(wide, metrics = "lift_pct"),
    class = "best2_message_small_reference"
  )
})

# "Probability of superiority 1 [1, 1]" and "Overlap 9.32e-40", until 0.3.2
# (issue 25).
test_that("probabilities print strictly between 0 and 1", {
  withr::local_seed(1)
  apart <- new_test_fit(stats::rnorm(1000, 30, 0.5), n_draws = 1000)
  out <- suppressMessages(best_effects(apart))
  printed <- cli::ansi_strip(utils::capture.output(print(out)))
  line <- function(name) grep(name, printed, value = TRUE, fixed = TRUE)
  expect_match(line("Probability of superiority"), ">0.999  [>0.999, >0.999]",
    fixed = TRUE
  )
  expect_match(line("Overlap"), "<0.001  [<0.001, <0.001]", fixed = TRUE)
  # The table keeps the numbers.
  expect_lt(out$median[out$metric == "overlap"], 1e-20)
})
