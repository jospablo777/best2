test_that("every block has a mirror with the other arm", {
  s <- best_switchback("2026-03-02", days = 14, hours = 4, seed = 2)
  expect_equal(nrow(s), 84)
  expect_equal(as.vector(table(s$arm)), c(42, 42))
  first <- s[1:42, ]
  second <- s[43:84, ]
  expect_equal(first$pair, second$pair)
  expect_true(all(first$arm != second$arm))
  expect_equal(
    as.numeric(difftime(second$starts, first$starts, units = "days")),
    rep(7, 42)
  )
  expect_equal(format(first$starts, "%a %H"), format(second$starts, "%a %H"))
  expect_equal(s$ends[-84], s$starts[-1])
})

test_that("the seed sets the schedule, and regions switch on their own", {
  s <- best_switchback("2026-03-02", 2, regions = c("north", "south"), seed = 1)
  expect_identical(
    s, best_switchback("2026-03-02", 2, regions = c("north", "south"), seed = 1)
  )
  expect_equal(nrow(s), 96)
  expect_equal(max(s$pair), 48)
  north <- s$arm[s$region == "north"]
  south <- s$arm[s$region == "south"]
  expect_false(identical(north, south))
})

test_that("blocks are the means of their events after the washout", {
  s <- best_switchback("2026-03-02", 2, hours = 6, washout = 1, seed = 3)
  trips <- withr::with_seed(1, data.frame(
    when = s$starts[1] + stats::runif(400, -3600, 2 * 86400 + 3600)
  ))
  trips$y <- seq_len(400)
  out <- best_blocks(trips, y, when, s)
  for (i in seq_len(nrow(out))) {
    value <- function(arm) {
      b <- s[s$pair == out$pair[i] & s$arm == arm, ]
      mean(trips$y[trips$when >= b$reads_from & trips$when < b$ends])
    }
    expect_equal(out$off[i], value("off"))
    expect_equal(out$on[i], value("on"))
  }
  expect_equal(out$difference, out$on - out$off)
  left <- attr(out, "not_read")
  expect_equal(sum(out$events) + sum(left), 400)
  total <- best_blocks(trips, y, when, s, summary = "sum")
  expect_equal(sum(total$on + total$off), sum(trips$y[
    trips$when >= s$starts[1] & trips$when < s$ends[nrow(s)] &
      as.numeric(trips$when - s$starts[1], units = "hours") %% 6 >= 1
  ]))
})

test_that("events are matched to the schedule of their region", {
  s <- best_switchback("2026-03-02", 2,
    hours = 12, regions = c("a", "b"), seed = 4
  )
  trips <- data.frame(
    when = rep(s$starts[1:4] + 60, 2), where = rep(c("a", "b"), each = 4),
    y = 1:8
  )
  out <- best_blocks(trips, y, when, s, region = where)
  on_a <- which(s$arm[1:4] == "on")
  expect_equal(sort(out$on[out$region == "a"]), on_a)
  expect_error(best_blocks(trips, y, when, s),
    class = "best2_error_bad_argument"
  )
})

test_that("an empty block is left out with a message", {
  s <- best_switchback("2026-03-02", 2, hours = 12, seed = 1)
  trips <- data.frame(when = s$starts[1:3] + 60, y = 1:3)
  expect_message(
    out <- best_blocks(trips, y, when, s),
    class = "best2_message_empty_blocks"
  )
  expect_equal(nrow(out), 1)
  expect_equal(nrow(best_blocks(trips, y, when, s, summary = "sum")), 2)
})

test_that("the planner explains wrong input, prints and draws", {
  bad <- "best2_error_bad_argument"
  expect_error(best_switchback("2026-03-02", 3), "even", class = bad)
  expect_error(best_switchback("2026-03-02", 2, hours = 5), class = bad)
  expect_error(best_switchback("2026-03-02", 2, washout = 1), class = bad)
  expect_error(best_switchback("2026-03-02", 2, arms = "a"), class = bad)
  expect_error(best_switchback("2026-03-02", 2, regions = c("a", "a")),
    class = bad
  )
  expect_error(best_switchback("soon", 2), class = bad)
  s <- best_switchback("2026-03-02", 2, washout = 0.5, seed = 1)
  expect_error(best_blocks(data.frame(t = "x", y = 1), y, t, s), class = bad)
  expect_error(
    best_blocks(data.frame(t = s$ends[48] + 10, y = 1), y, t, s),
    class = "best2_error_too_few_rows"
  )
  expect_output(print(s), "first 30 minutes")
  expect_output(print(s), "The pair is the unit: plan with\\s+24 rows")
  expect_no_error(ggplot2::ggplot_build(autoplot(s)))
})
