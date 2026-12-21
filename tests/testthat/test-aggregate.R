test_that("events become one row per unit with sums and counts", {
  sessions <- data.frame(
    user = c(1, 1, 2, 3, 3, 3),
    arm = c("old", "old", "new", "old", "old", "old"),
    revenue = c(0, 12, 5, 0, 0, 30),
    clicks = c(1, 2, 0, 1, 1, 1)
  )
  users <- best_aggregate(sessions, user, arm, revenue, clicks)
  expect_equal(users$user, c(1, 2, 3))
  expect_equal(users$arm, c("old", "new", "old"))
  expect_equal(users$rows, c(2, 1, 3))
  expect_equal(users$revenue, c(12, 5, 30))
  expect_equal(users$clicks, c(3, 0, 3))
  renamed <- best_aggregate(sessions, user, arm, revenue, rows = "sessions")
  expect_named(renamed, c("user", "arm", "sessions", "revenue"))
})

test_that("aggregated data feed best_ratio()", {
  withr::local_seed(1)
  events <- data.frame(user = rep(1:400, times = stats::rpois(400, 3) + 1))
  events$arm <- ifelse(events$user %% 2 == 0, "a", "b")
  events$revenue <- stats::rexp(nrow(events))
  users <- best_aggregate(events, user, arm, revenue)
  r <- best_ratio(users, revenue, rows, arm)
  expect_equal(
    r$reference_ratio,
    mean(events$revenue[events$arm == "a"])
  )
})

test_that("units in two arms and bad input are refused", {
  bad <- data.frame(user = c(1, 1), arm = c("a", "b"), y = c(1, 2))
  expect_error(best_aggregate(bad, user, arm, y),
    class = "best2_error_bad_argument"
  )
  ok <- data.frame(user = 1:2, arm = c("a", "b"), y = c("x", "z"))
  expect_error(best_aggregate(ok, user, arm, y),
    class = "best2_error_outcome_type"
  )
  expect_error(best_aggregate(ok, user, arm),
    class = "best2_error_bad_argument"
  )
})

test_that("identifiers and arms keep their type", {
  visits <- data.frame(
    id = c(9007199254740991, 9007199254740990, 9007199254740991),
    arm = factor(c("b", "a", "b"), levels = c("b", "a")), y = 1:3
  )
  users <- best_aggregate(visits, id, arm, y)
  expect_identical(users$id, visits$id[1:2])
  expect_identical(levels(users$arm), c("b", "a"))
  expect_equal(users$y, c(4, 2))
})

test_that("rows without a unit or an arm are refused", {
  visits <- data.frame(id = c(1, NA, 2), arm = c("a", "a", NA), y = 1:3)
  expect_error(best_aggregate(visits, id, arm, y), "2 rows",
    class = "best2_error_missing_values"
  )
})

test_that("best_aggregate() wants a new name for the count of rows", {
  d <- data.frame(user = 1:4, g = c("a", "b"), y = 1:4)
  expect_error(
    best_aggregate(d, user, g, y, rows = "user"),
    class = "best2_error_bad_argument"
  )
})
