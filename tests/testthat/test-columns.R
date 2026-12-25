# The arguments that take columns of the data. The first three groups failed
# with errors about something else until 0.3.2, and a quotient fitted its
# numerator (issue 31).

visits <- function() {
  data.frame(
    before = c(3, 5, 4, 6, 2, 7), after = c(4, 7, 6, 6, 4, 9),
    arm = rep(c("a", "b"), 3), age = c(31, 45, 28, 52, 39, 61)
  )
}

bad <- "best2_error_bad_argument"

test_that("a calculation is refused with the line that adds the column", {
  d <- visits()
  expect_snapshot(best_fit(d, log(after), arm), error = TRUE)
  expect_error(best_fit(d, after, age > 40), class = bad)
  expect_error(best_fit(d, after - before, arm), class = bad)
  expect_error(best_fit(d, after, arm, covariates = log(age)), class = bad)
  expect_error(
    best_fit(d, after, arm, covariates = c(before, log(age))),
    class = bad
  )
  expect_error(
    best_fit(d, after, arm,
      family = "survival", event = before == 3, horizon = 5
    ),
    "before == 3",
    class = bad
  )
})

test_that("a quotient is no longer read as its numerator", {
  d <- visits()
  expect_snapshot(best_fit(d, after / before, arm), error = TRUE)
  expect_error(best_fit(d, after / 2, arm), class = bad)
  expect_error(best_metric(d, after / before), class = bad)
  expect_error(best_aa(d, after / before), class = bad)
  expect_error(best_aggregate(d, age, arm, after / before), class = bad)
  expect_error(best_check_data(d, arm, covariates = after / before),
    class = bad
  )
  # A column whose name has the bar is a column.
  d[["after/before"]] <- d$after / d$before
  expect_equal(
    select_column(d, rlang::quo(`after/before`), "outcome"), "after/before"
  )
})

test_that("a formula is refused with the arguments to give", {
  d <- visits()
  expect_snapshot(best_fit(d, after ~ arm), error = TRUE)
  expect_error(
    best_fit(d, after, arm, covariates = ~ age + before), "c\\(age, before\\)",
    class = bad
  )
  expect_error(
    best_fit(d, after, arm, covariates = age + before), "c\\(age, before\\)",
    class = bad
  )
})

test_that("a column written as data$y is asked for by its name", {
  d <- visits()
  expect_snapshot(best_fit(d, d$after, d$arm), error = TRUE)
  expect_error(best_fit(d, after, d[["arm"]]), "Write `arm`", class = bad)
  # A vector from elsewhere has no name in the data.
  other <- list(score = d$after + 1)
  expect_error(best_fit(d, other$score, arm), "Add `other\\$score`",
    class = bad
  )
})

test_that("names kept in a vector or a list still select", {
  d <- visits()
  settings <- list(outcome = "after", covariates = c("age", "before"))
  one <- rlang::quo(settings$outcome)
  expect_equal(select_column(d, one, "outcome"), "after")
  several <- function(quo) columns_of(d, quo, "covariates", several = TRUE)
  expect_equal(
    several(rlang::quo(settings$covariates)), c("age", "before")
  )
  expect_equal(
    several(rlang::quo(tidyselect::all_of(settings$covariates))),
    c("age", "before")
  )
  expect_equal(several(rlang::quo(c(age, before))), c("age", "before"))
  expect_equal(several(rlang::quo(!arm)), c("before", "after", "age"))
  expect_length(several(rlang::quo(NULL)), 0)
})

test_that("a missing column is named, and a new name is refused", {
  d <- visits()
  missing <- "best2_error_missing_column"
  expect_error(best_fit(d, aftr, arm), "`aftr` doesn't exist", class = missing)
  expect_error(best_fit(d, after, arm, covariates = c(age, agee)),
    "`agee` doesn't exist",
    class = missing
  )
  expect_error(
    best_fit(d, after, arm, covariates = tidyselect::all_of(c("x", "z"))),
    "Columns `x` and `z` don't exist",
    class = missing
  )
  expect_error(best_check_data(d, armm), class = missing)
  expect_error(select_column(d, rlang::quo(9), "outcome"), class = missing)
  expect_error(best_fit(d, c(y = after), arm), "rename")
})

test_that("a plan takes the names of columns", {
  expect_error(best_plan(200, rope = c(-1, 1)), "`200` isn't a name",
    class = bad
  )
  expect_error(best_plan(log(y), rope = c(-1, 1)), class = bad)
  expect_error(best_plan(), "missing, with no default", class = bad)
  expect_error(best_guardrail(errors / visits, harm = 1), class = bad)
  expect_equal(best_guardrail(errors, harm = 1)$outcome, "errors")
  expect_equal(best_guardrail("errors", harm = 1)$outcome, "errors")
})
