checkout_plan <- function(...) {
  best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, better = "lower",
    looks = best_looks(4), baseline = checkout$minutes_before, ...
  )
}

first_rows <- function(k) checkout[c(seq_len(k), 800 + seq_len(k)), ]

test_that("looks follow the plan and keep a history", {
  skip_on_cran()
  plan <- checkout_plan()
  s1 <- best_monitor(plan, first_rows(200))
  expect_s3_class(s1, "best2_status")
  expect_equal(s1$action, "continue")
  expect_equal(s1$fraction, 0.25)
  expect_equal(s1$threshold, plan$rule$threshold[1], tolerance = 1e-6)
  expect_equal(s1$scaling, plan$scaling)
  s2 <- best_monitor(plan, first_rows(400), s1)
  expect_equal(nrow(s2$history), 2)
  expect_equal(s2$fit$scaling, plan$scaling)
  again <- best_monitor(plan, first_rows(400), s1)
  expect_equal(again$probabilities, s2$probabilities)
  expect_s3_class(autoplot(s2), "ggplot")
})

test_that("an unplanned or empty look is refused", {
  plan <- checkout_plan()
  fixed <- best_plan(minutes, arm, reference = "old", rope = 0.25, n = 800)
  expect_error(best_monitor(fixed, first_rows(400)),
    class = "best2_error_unplanned_look"
  )
  constant <- best_plan(minutes, arm,
    reference = "old", rope = 0.25,
    n = 800, looks = best_looks(4, type = "constant"),
    baseline = checkout$minutes_before
  )
  expect_error(best_monitor(constant, first_rows(300)),
    class = "best2_error_unplanned_look"
  )
  expect_error(best_monitor(plan, first_rows(100)[, "minutes", drop = FALSE]),
    class = "best2_error_missing_column"
  )
})

test_that("a sample ratio mismatch stops before the effect is read", {
  plan <- checkout_plan(allocation = c(0.5, 0.5))
  status <- best_monitor(plan, checkout[c(1:300, 801:1000), ])
  expect_equal(status$action, "stop_srm")
  expect_null(status$fit)
})

test_that("the decision follows the rule of the look", {
  expect_equal(
    look_action(
      above = 0, below = 0.999, threshold = 0.99, sided = "two",
      better = "lower", final = FALSE, equivalence = TRUE
    ),
    "ship"
  )
  expect_equal(
    look_action(
      above = 0.999, below = 0, threshold = 0.99, sided = "two",
      better = "lower", final = FALSE, equivalence = TRUE
    ),
    "stop_harm"
  )
  expect_equal(
    look_action(
      above = 0.999, below = 0, threshold = 0.99, sided = "one",
      better = "lower", final = FALSE, equivalence = TRUE
    ),
    "continue"
  )
  expect_equal(
    look_action(
      above = 0.001, below = 0.001, threshold = 0.99,
      sided = "two", better = "higher", final = FALSE,
      equivalence = TRUE
    ),
    "stop_equivalent"
  )
  expect_equal(
    look_action(
      above = 0.5, below = 0.1, threshold = 0.99, sided = "two",
      better = "higher", final = TRUE, equivalence = TRUE
    ),
    "stop_undecided"
  )
})

test_that("the looks chart draws", {
  expect_s3_class(autoplot(best_looks(5)), "ggplot")
  plan <- checkout_plan()
  expect_s3_class(autoplot(plan), "ggplot")
})

test_that("a retried look is replaced on the same data and kept after", {
  history <- tibble::tibble(look = 1:2, fraction = c(0.25, 0.5))
  retry <- list(action = "retry", history = history)
  expect_equal(nrow(past_looks(retry, 0.5)), 1)
  expect_equal(nrow(past_looks(retry, 0.75)), 2)
  done <- list(action = "continue", history = history)
  expect_equal(nrow(past_looks(done, 0.75)), 2)
})

test_that("Bayes factor plans look at any time and report the factor", {
  skip_on_cran()
  plan <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, better = "lower",
    looks = best_looks(4, type = "bayes_factor"),
    baseline = checkout$minutes_before
  )
  # 30% of the rows: not a planned fraction, which this type allows.
  s1 <- best_monitor(plan, first_rows(240))
  expect_true(all(is.finite(s1$bayes_factor)))
  expect_true(s1$action %in% c("continue", "ship", "stop_harm", "retry"))
  expect_output(print(s1), "Bayes factor above 40")
  # Shipping lowers minutes, so the ship side tests the lower ROPE limit.
  shifted <- s1$fit
  shifted$draws$difference <- shifted$draws$difference + 0.25
  fit_bf <- suppressWarnings(best_bayes_factor(shifted,
    prior = attr(plan$looks, "prior"), direction = "better"
  ))
  expect_equal(log(s1$bayes_factor[["ship"]]), fit_bf$log_bf10,
    tolerance = 0.05
  )
})

test_that("an interim look says how the test is likely to end", {
  skip_on_cran()
  plan <- checkout_plan()
  s1 <- best_monitor(plan, first_rows(200))
  p <- s1$predictive
  expect_equal(p$better + p$worse + p$equivalent + p$undecided, 1)
  expect_match(s1$explanation, "If it runs to the planned size")
  last <- best_monitor(plan, checkout, s1)
  expect_null(last$predictive)
})

test_that("a previous status must belong to the plan and be running", {
  skip_on_cran()
  plan <- checkout_plan()
  s1 <- best_monitor(plan, first_rows(200))
  expect_error(best_monitor(plan, first_rows(400), previous = list()),
    class = "best2_error_bad_argument"
  )
  other <- checkout_plan(seed = 2)
  expect_error(best_monitor(other, first_rows(400), previous = s1),
    class = "best2_error_plan_mismatch"
  )
  stopped <- s1
  stopped$action <- "ship"
  expect_error(best_monitor(plan, first_rows(400), previous = stopped),
    class = "best2_error_plan_mismatch"
  )
  expect_error(best_monitor(list(), first_rows(200)),
    class = "best2_error_bad_argument"
  )
})

test_that("a status lists its looks and its assumptions", {
  skip_on_cran()
  plan <- checkout_plan(allocation = c(0.5, 0.5))
  s1 <- best_monitor(plan, first_rows(200))
  s2 <- best_monitor(plan, first_rows(400), s1)
  s3 <- best_monitor(plan, first_rows(600), s2)
  expect_output(print(s3), "Looks so far")
  checks <- best_assumptions(s3)
  expect_s3_class(checks, "best2_assumptions")
  shares <- "Arms have their planned shares at this look."
  expect_true(shares %in% checks$assumption)
  expect_true("The effect is stable across looks." %in% checks$assumption)
})
