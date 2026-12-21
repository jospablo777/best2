interaction_data <- function(n = 4000, effects = c(0.2, 0.2), seed = 1) {
  withr::with_seed(seed, {
    users <- data.frame(
      text = sample(c("black", "red"), n, replace = TRUE),
      background = sample(c("grey", "red"), n, replace = TRUE)
    )
    effect <- ifelse(users$background == "red", effects[2], effects[1])
    users$clicks <- 1 + (users$text == "red") * effect + stats::rnorm(n)
    users$time <- 5 + stats::rnorm(n)
    users
  })
}

test_that("an effect that flips with the other test is flagged", {
  users <- interaction_data(effects = c(0.3, -0.3))
  check <- best_check_interaction(users, clicks, text, background)
  expect_s3_class(check, "best2_interaction")
  expect_true(check$opposite)
  expect_equal(check$status, "harm")
  effects <- attr(check, "effects")
  expect_equal(effects$other_arm, c("grey", "red"))
  grey <- users$background == "grey"
  expected <- mean(users$clicks[grey & users$text == "red"]) -
    mean(users$clicks[grey & users$text == "black"])
  expect_equal(effects$estimate[1], expected)
  printed <- cli::ansi_strip(utils::capture.output(print(check)))
  expect_true(any(grepl("opposite directions", printed)))
})

test_that("Q matches the squared z of the difference for two arms", {
  users <- interaction_data(effects = c(0.2, 0.1))
  check <- best_check_interaction(users, clicks, text, background)
  effects <- attr(check, "effects")
  z <- diff(effects$estimate) / sqrt(sum(effects$std_error^2))
  expect_equal(check$q, z^2)
  expect_equal(check$df, 1)
})

test_that("with no interaction the check holds its level", {
  p <- vapply(1:200, function(seed) {
    users <- interaction_data(n = 400, effects = c(0.2, 0.2), seed = seed)
    best_check_interaction(users, clicks, text, background)$p_value
  }, numeric(1))
  # 200 tests: the share below 0.05 is 0.05 with SD 0.015.
  expect_lt(abs(mean(p < 0.05) - 0.05), 0.04)
})

test_that("several outcomes are adjusted by Benjamini-Hochberg", {
  users <- interaction_data(effects = c(0.3, -0.3))
  check <- best_check_interaction(users, c(clicks, time), text, background)
  expect_equal(check$outcome, c("clicks", "time"))
  expect_equal(check$p_adjusted, stats::p.adjust(check$p_value, "BH"))
  expect_equal(check$status[2], "ok")
})

test_that("dependent assignments are reported", {
  users <- interaction_data()
  move <- users$text == "red" & withr::with_seed(2, stats::runif(4000)) < 0.5
  users$background[move] <- "red"
  check <- best_check_interaction(users, clicks, text, background)
  expect_lt(attr(check, "independence"), 0.001)
  printed <- cli::ansi_strip(utils::capture.output(print(check)))
  expect_true(any(grepl("not independent", printed)))
})

test_that("best_check_interaction() checks its inputs", {
  users <- interaction_data(200)
  users$three <- rep(c("a", "b", "c"), length.out = 200)
  expect_error(best_check_interaction(users, clicks, three, background),
    class = "best2_error_bad_argument"
  )
  users$one <- "x"
  expect_error(best_check_interaction(users, clicks, text, one),
    class = "best2_error_bad_argument"
  )
  users$sparse <- c("x", rep("y", 199))
  expect_error(best_check_interaction(users, clicks, text, sparse),
    class = "best2_error_too_few_rows"
  )
})

test_that("best_check_interaction() needs an outcome", {
  d <- data.frame(y = 1:4, g = c("a", "b"), o = c("x", "x", "y", "y"))
  expect_error(
    best_check_interaction(d, starts_with("none"), g, o),
    class = "best2_error_bad_argument"
  )
})
