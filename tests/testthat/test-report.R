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
