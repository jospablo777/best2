surrogate_world <- function(n, seed) {
  withr::with_seed(seed, {
    history <- data.frame(week1 = stats::rnorm(n), week2 = stats::rnorm(n))
    history$year <- 3 + 2 * history$week1 + history$week2 +
      stats::rnorm(n, 0, 0.5)
    history
  })
}

test_that("the index carries an effect that acts through the surrogates", {
  # Surrogacy holds by construction: the change moves week1 by 0.2, and the
  # year responds with slope 2, so the effect on the year is 0.4.
  history <- surrogate_world(5000, 1)
  test <- withr::with_seed(2, data.frame(
    arm = rep(c("old", "new"), each = 5000),
    week1 = stats::rnorm(10000, rep(c(0, 0.2), each = 5000)),
    week2 = stats::rnorm(10000)
  ))
  out <- best_surrogate_index(history, test, "year", c("week1", "week2"))
  effect <- mean(out$surrogate_index[out$arm == "new"]) -
    mean(out$surrogate_index[out$arm == "old"])
  # The index is about 2 week1 + week2, with variance 5 per user, so the
  # difference of arm means has a standard error near sqrt(2 * 5 / 5000).
  expect_lt(abs(effect - 0.4), 4 * sqrt(2 * 5 / 5000))
  expect_gt(attr(out, "r2"), 0.9)
})

test_that("a weak index warns and bad names are refused", {
  history <- surrogate_world(500, 3)
  history$noise <- withr::with_seed(4, stats::rnorm(500))
  test <- data.frame(noise = stats::rnorm(10), week1 = 0, week2 = 0)
  expect_warning(
    best_surrogate_index(history, test, "year", "noise"),
    class = "best2_warning_weak_surrogate"
  )
  expect_error(best_surrogate_index(history, test, "years", "week1"),
    class = "best2_error_missing_column"
  )
  expect_error(best_surrogate_index(history, test, "year", "week3"),
    class = "best2_error_missing_column"
  )
  history$copy <- history$week1
  test$copy <- test$week1
  expect_error(
    best_surrogate_index(history, test, "year", c("week1", "copy")),
    class = "best2_error_bad_argument"
  )
})
