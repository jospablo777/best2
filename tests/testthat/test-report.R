# Every item of the Bayesian analysis reporting guidelines (Kruschke, 2021)
# that best2 can fill must appear in the text.
test_that("the report covers the reporting guidelines", {
  fit <- local_example_fit()
  report <- suppressMessages(best_report(fit))
  text <- paste(report, collapse = " ")
  expect_s3_class(report, "best2_report")
  items <- c(
    "iq", "drug", "placebo", # data and question
    "t distribution", "nu", "ancillary", # likelihood and parameters
    "priors", "Normal", "half-normal", # priors
    "Stan", "rstan", "best2", "seed 1", # software and seed
    "R-hat", "effective sample", "divergent", # diagnostics
    "median", "equal-tailed", "95%", # summary type and mass
    "ROPE", "-2", "2", # region of practical equivalence
    "Sensitivity", "References"
  )
  for (item in items) {
    expect_true(grepl(item, text, fixed = TRUE), label = item)
  }
})

test_that("a report without a decision says so", {
  fit <- local_example_fit()
  expect_message(best_report(fit), class = "best2_message_no_decision")
  report <- suppressMessages(best_report(fit))
  expect_match(report[["decision"]], "No decision rule was applied")
  expect_match(report[["decision"]], "below")
})

test_that("a decision, its rule and its loss enter the report", {
  fit <- local_example_fit()
  report <- best_report(fit, decision = best_decide(fit))
  expect_match(report[["decision"]], "95% of the posterior")
  expect_match(report[["decision"]], "expected loss")
})

test_that("the report refuses objects of the wrong kind", {
  fit <- local_example_fit()
  expect_error(best_report(fit, decision = "better"),
    class = "best2_error_bad_argument"
  )
})

test_that("the report prints as wrapped paragraphs", {
  fit <- local_example_fit()
  report <- suppressMessages(best_report(fit))
  lines <- strsplit(
    paste(format(report, width = 60), collapse = "\n"),
    "\n"
  )[[1]]
  expect_true(all(nchar(lines) <= 60 | grepl("https://", lines)))
})

test_that("every kind of fit gets a report that describes its model", {
  skip_on_cran()
  expected <- list(
    binomial = "binomial",
    lognormal = "log of the outcome",
    hurdle = "two parts",
    one_group = "",
    covariates = "",
    classic = ""
  )
  for (kind in names(expected)) {
    fit <- local_kind_fit(kind)
    report <- suppressMessages(best_report(fit))
    expect_s3_class(report, "best2_report")
    sections <- c("data", "model", "priors", "results")
    expect_true(all(sections %in% names(report)), label = kind)
    if (nzchar(expected[[kind]])) {
      expect_match(report[["model"]], expected[[kind]], label = kind)
    }
    expect_match(report[["references"]], "References:")
    expect_output(print(report))
  }
})

test_that("a conversion report cites Gronau et al. and states the prior", {
  skip_on_cran()
  report <- suppressMessages(best_report(local_kind_fit("binomial")))
  expect_match(report[["references"]], "Gronau")
  expect_match(report[["priors"]], "odds ratio")
})

test_that("sensitivity and checks enter the report", {
  skip_on_cran()
  fit <- local_example_fit()
  sensitivity <- suppressMessages(best_sensitivity(fit))
  check <- suppressMessages(suppressWarnings(best_check(fit)))
  report <- suppressMessages(best_report(fit,
    sensitivity = sensitivity,
    check = check
  ))
  expect_true(all(c("sensitivity", "check") %in% names(report)))
  expect_error(best_report(fit, sensitivity = "no"),
    class = "best2_error_bad_argument"
  )
  expect_error(best_report(fit, check = 1),
    class = "best2_error_bad_argument"
  )
})

test_that("the report states the interval it reports", {
  fit <- local_example_fit()
  report <- suppressMessages(best_report(fit, mass = 0.9))
  expect_match(report[["results"]], "90%")
})

test_that("the report states the plan the test followed", {
  skip_on_cran()
  plan <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, better = "lower",
    looks = best_looks(4), baseline = checkout$minutes_before
  )
  fit <- best_fit(checkout, minutes, arm,
    reference = "old", rope = 0.25, better = "lower", seed = 1
  )
  report <- best_report(fit, plan = plan)
  expect_match(report[["plan"]], substr(plan$hash, 1, 8))
  expect_match(report[["plan"]], "reached the planned 800 rows per arm")
  expect_match(report[["plan"]], "O'Brien-Fleming")
  expect_match(report[["references"]], "Lan, K. K. G.")
  expect_error(best_report(fit, plan = list()),
    class = "best2_error_bad_argument"
  )
})
