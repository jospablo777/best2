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

test_that("the prior of a plan is no evidence for its Bayes factors", {
  skip_on_cran()
  # The arms are the same, and the prior of the plan expects more sales.
  visits <- data.frame(
    arm = rep(c("old", "new"), each = 300), sold = rep(rep(0:1, c(210, 90)), 2)
  )
  evidence <- function(effect) {
    plan <- suppressMessages(best_plan(sold, arm,
      reference = "old", family = "binomial", rope = 0.02, n = 600,
      looks = best_looks(2,
        type = "bayes_factor", prior = prior_normal(0, 0.1)
      ),
      priors = best_priors(effect = effect)
    ))
    status <- suppressMessages(suppressWarnings(best_monitor(plan, visits)))
    log(status$bayes_factor)
  }
  alone <- evidence(NULL)
  # Until 0.3.2 the prior took the log Bayes factor of a launch from -1.5 to
  # 23.5, and the action was to ship.
  expect_equal(evidence(prior_normal(0.5, 0.05)), alone, tolerance = 0.2)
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
  expect_true("The effect is the same over the test." %in% checks$assumption)
})

test_that("the estimates between looks come from those of the looks", {
  # Looks at 100, 200 and 400 rows per arm of known data.
  data <- withr::with_seed(1, list(
    a = stats::rnorm(400), b = stats::rnorm(400, 0.2)
  ))
  looks <- c(100, 200, 400)
  median <- vapply(looks, function(n) {
    mean(data$b[1:n]) - mean(data$a[1:n])
  }, numeric(1))
  se <- sqrt(2 / looks)
  history <- tibble::tibble(
    median = median, lower = median - stats::qnorm(0.975) * se,
    upper = median + stats::qnorm(0.975) * se, fraction = looks / 400,
    arm = NA_character_
  )
  drift <- look_drift(history)
  pieces <- list(1:100, 101:200, 201:400)
  expect_equal(drift$estimate, vapply(pieces, function(rows) {
    mean(data$b[rows]) - mean(data$a[rows])
  }, numeric(1)))
  expect_equal(drift$se, sqrt(2 / c(100, 100, 200)))
  # The weighted regression gives the same p-value.
  line <- stats::lm(drift$estimate ~ c(0.125, 0.375, 0.75),
    weights = 1 / drift$se^2
  )
  unscaled <- summary(line)$cov.unscaled[2, 2]
  expect_equal(drift$p, 2 * stats::pnorm(
    -abs(stats::coef(line)[[2]]) / sqrt(unscaled)
  ))
  expect_null(look_drift(history[1, ]))
})

test_that("a constant effect seldom rings and a fading one does", {
  one <- function(slope) {
    estimate <- stats::rnorm(4, 0.2 + slope * (0:3), 0.05)
    se <- 0.05 / sqrt(1:4)
    median <- cumsum(estimate) / 1:4
    look_drift(tibble::tibble(
      median = median, lower = median - 1.96 * se,
      upper = median + 1.96 * se, fraction = 1:4 / 4, arm = NA_character_
    ))$p < 0.01
  }
  share <- function(slope) {
    withr::with_seed(3, mean(replicate(1000, one(slope))))
  }
  expect_lt(share(0), 0.02)
  expect_gt(share(-0.1), 0.95)
})

# Several treatments -----------------------------------------------------------

arms_plan <- function(...) {
  suppressMessages(best_plan(y, arm,
    reference = "a", rope = 1, n = 200, sd = 15, treatments = 3,
    looks = best_looks(2),
    baseline = c(85, 100, 115), ...
  ))
}

arms_data <- function(lift, n = 200, seed = 4) {
  best_simulate("normal",
    n = n, lift = lift, arms = c("a", "b", "c", "d"), seed = seed
  )
}

test_that("several treatments share the error rate of the plan", {
  plan <- arms_plan()
  one <- best_looks(2, alpha = 0.05 / 3)
  expect_equal(plan$rule$threshold, one$threshold)
  alone <- suppressMessages(best_plan(y, arm,
    reference = "a", rope = 1, n = 200, sd = 15, treatments = 2
  ))
  expect_equal(alone$rule$threshold, 0.975)
  expect_output(print(plan), "3 treatments, which share the error rate of 0.05")
  expect_true("ship_other" %in% names(plan$operating))
  # Nobody is better: the chance to ship any is below the one-sided rate.
  null <- plan$operating[plan$operating$difference == 0, ]
  expect_lt(null$ship + null$ship_other, 0.025)
})

test_that("the best of the treatments that pass ships", {
  status <- suppressMessages(
    best_monitor(arms_plan(), arms_data(c(0.15, 0.3, 0)))
  )
  expect_equal(status$action, "ship")
  expect_equal(status$arm, "c")
  expect_equal(status$arms$action[1:2], c("ship", "ship"))
  expect_match(status$explanation, "Ship c, the best of those that pass")
  expect_output(print(status), "Treatments:")
  expect_match(autoplot(status)$labels$subtitle, "leading\\s+treatment")
})

test_that("a test with several treatments stops only when all are done", {
  status <- suppressMessages(
    best_monitor(arms_plan(), arms_data(c(-0.3, -0.3, 0), n = 100))
  )
  expect_equal(status$arms$action[1:2], c("stop_harm", "stop_harm"))
  expect_equal(status$action, "continue")
  expect_equal(status$arm, "d")
  status <- suppressMessages(
    best_monitor(arms_plan(), arms_data(c(-0.3, -0.3, -0.3), n = 100))
  )
  expect_equal(status$action, "stop_harm")
  expect_match(status$explanation, "every treatment is worse")
})

test_that("a harmed guardrail takes out its treatment and no other", {
  data <- arms_data(c(0.15, 0.3, 0))
  data$errors <- ifelse(data$arm == "c", 5, 1) +
    withr::with_seed(1, stats::rnorm(nrow(data), 0, 0.3))
  plan <- arms_plan(guardrails = list(
    best_guardrail("errors", harm = 1, better = "lower")
  ))
  status <- suppressMessages(best_monitor(plan, data))
  expect_equal(status$action, "ship")
  expect_equal(status$arm, "b")
})

test_that("data with another number of treatments break the plan", {
  expect_error(
    best_monitor(
      arms_plan(),
      best_simulate("normal", n = 200, arms = c("a", "b"), seed = 1)
    ),
    "for 3 treatments",
    class = "best2_error_plan_mismatch"
  )
})

test_that("actions of several treatments combine into one", {
  each <- rbind(
    c("ship", "ship"), c("continue", "stop_harm"),
    c("stop_harm", "stop_harm"), c("stop_equivalent", "stop_harm")
  )
  out <- combine_actions(each, matrix(1:8, 4), final = FALSE)
  expect_equal(
    out$action, c("ship", "continue", "stop_harm", "stop_equivalent")
  )
  expect_equal(out$arm, c(2, NA, NA, NA))
  final <- combine_actions(each[2, , drop = FALSE], matrix(1:2, 1), TRUE)
  expect_equal(final$action, "stop_undecided")
})

test_that("best_power() runs a plan with several treatments", {
  out <- best_power(
    difference = c(0, 30), sd = 15, n_sims = 4,
    plan = suppressMessages(best_plan(y, arm,
      reference = "a", rope = 1, n = 100, sd = 15, treatments = 2,
      looks = best_looks(2),
      sampler = best_sampler(chains = 2, iter = 1500)
    ))
  )
  win <- out$probability[out$decision == "better"]
  expect_equal(win, c(0, 1))
  expect_equal(attr(out, "rows")[["expected"]], 50)
  expect_output(print(out), "50 expected")
  expect_error(
    best_power(difference = 1, sd = 15, plan = arms_plan()),
    class = "best2_error_bad_argument"
  )
})

test_that("guardrails take the family of their metric and default priors", {
  skip_on_cran()
  data <- withr::with_seed(4, {
    arm <- rep(c("old", "new"), each = 1500)
    data.frame(
      arm = arm, spend = stats::rgamma(3000, 0.5) * 20,
      failed = stats::rbinom(3000, 1, ifelse(arm == "new", 0.06, 0.02)),
      wait = stats::rlnorm(3000)
    )
  })
  plan <- best_plan(spend, arm,
    reference = "old", rope = 1, n = 1500, family = "mean", sd = 14,
    # A prior in units of spend must not reach the guardrails.
    priors = best_priors(effect = prior_normal(0, 0.001)),
    guardrails = list(
      best_guardrail(failed, harm = 0.01, better = "lower"),
      best_guardrail(wait, harm = 0.5, better = "lower", family = "mean")
    )
  )
  status <- best_monitor(plan, data)
  expect_true(means_only(status$fit))
  expect_equal(status$guardrails$harmed, c(TRUE, FALSE))
  expect_equal(status$action, "stop_harm")
  expect_error(best_guardrail(failed, 0.1, family = "normal"))
})

test_that("the always valid interval inverts the Bayes factor rule", {
  for (estimate in c(-0.2, 0.31)) {
    limits <- always_valid_interval(estimate, 0.01, 0.2, 0.05)
    at_limits <- log_bf10_normal(estimate - limits, 0.01, 0.2)
    expect_equal(unname(exp(at_limits)), c(20, 20))
  }
})

test_that("the always valid interval holds the truth at all the looks", {
  withr::local_seed(4)
  missed <- replicate(1000, {
    n <- 1:500
    estimate <- cumsum(stats::rnorm(500, 0.1, sqrt(2))) / n
    limits <- always_valid_interval(estimate, 2 / n, 0.2, 0.05)
    any(limits[1:500] > 0.1 | limits[501:1000] < 0.1)
  })
  # At most 5%; three Monte Carlo errors on top.
  expect_lt(mean(missed), 0.05 + 3 * sqrt(0.05 * 0.95 / 1000))
})

test_that("a Bayes factor plan shows the interval valid at every look", {
  skip_on_cran()
  plan <- best_plan(
    minutes, arm,
    reference = "old", rope = 0.25, n = 800, better = "lower",
    looks = best_looks(
      4,
      type = "bayes_factor", prior = prior_normal(0, 0.5)
    ),
    baseline = checkout$minutes_before
  )
  status <- best_monitor(plan, checkout[c(1:200, 801:1000), ])
  expect_length(status$always_valid, 2)
  expect_lt(status$always_valid[["lower"]], status$estimate[["lower"]])
  expect_gt(status$always_valid[["upper"]], status$estimate[["upper"]])
  expect_output(print(status), "Valid at every look")
})

one_plan <- function(rope = 1, ...) {
  suppressMessages(best_plan(y, arm,
    reference = "a", rope = rope, n = 200, sd = 15,
    looks = best_looks(2), baseline = c(85, 100, 115), ...
  ))
}

one_data <- function(lift, n = 200, seed = 4) {
  best_simulate("normal", n = n, lift = lift, arms = c("a", "b"), seed = seed)
}

test_that("one treatment stops for harm or for equivalence", {
  skip_on_cran()
  harm <- suppressMessages(best_monitor(one_plan(), one_data(-0.3)))
  expect_equal(harm$action, "stop_harm")
  expect_match(harm$explanation, "worse than")
  same <- suppressMessages(
    best_monitor(one_plan(rope = 20), one_data(0, n = 200))
  )
  expect_equal(same$action, "stop_equivalent")
  expect_match(same$explanation, "too small to matter")
})

test_that("several treatments stop as equivalent together", {
  skip_on_cran()
  status <- suppressMessages(
    best_monitor(
      suppressMessages(best_plan(y, arm,
        reference = "a", rope = 20, n = 200, sd = 15, treatments = 3,
        looks = best_looks(2), baseline = c(85, 100, 115)
      )),
      arms_data(c(0, 0, 0))
    )
  )
  expect_equal(status$action, "stop_equivalent")
  expect_match(status$explanation, "each one is either equivalent or worse")
})

test_that("guardrails print, and a capped plan caps the data", {
  skip_on_cran()
  data <- one_data(0.2)
  data$speed <- 10 + withr::with_seed(2, stats::rnorm(nrow(data)))
  plan <- one_plan(
    guardrails = list(best_guardrail("speed", harm = 1, better = "higher")),
    cap = c(NA, 150)
  )
  status <- suppressMessages(best_monitor(plan, data))
  expect_output(print(status), "Guardrails:")
  lower <- suppressMessages(best_plan(y, arm,
    reference = "a", rope = 1, n = 200, sd = 15, treatments = 3,
    looks = best_looks(2), baseline = c(85, 100, 115), better = "lower"
  ))
  arms <- suppressMessages(best_monitor(lower, arms_data(c(-0.2, 0, 0))))
  expect_output(print(arms), "Treatments:")
})

# Until 0.3.2 a look was repeated for probabilities that could not change the
# action, and the last look of a plan could end in "retry" (issue 26).
test_that("the last look decides, and says when it was close", {
  close_fit <- function(p, n) {
    draws <- withr::with_seed(
      1, sample(rep(c(1, 0), round(n * c(p, 1 - p))))
    )
    fit <- new_test_fit(draws, n_draws = n, rope = c(-0.5, 0.5))
    fit$sampler <- best_sampler("precise")
    fit
  }
  plan <- suppressMessages(best_plan(y, g,
    reference = "a", rope = 0.5, n = 50, looks = best_looks(2)
  ))
  data <- function(n) data.frame(g = rep(c("a", "b"), each = n), y = 0)
  look <- function(p, n, draws = 40000) {
    local_mocked_bindings(best_fit = function(...) close_fit(p, draws))
    best_monitor(plan, data(n), sampler = best_sampler("precise"))
  }
  limit <- look(0.5, 50)$threshold
  last <- look(limit + 2e-4, 50)
  expect_equal(last$action, "ship")
  expect_true(last$close_call)
  expect_match(last$explanation, "A close call")
  expect_equal(look(limit - 2e-4, 50)$action, "stop_undecided")
  clear <- look(0.999, 50)
  expect_false(clear$close_call)
  expect_no_match(clear$explanation, "close call")
  # Before the last look there is time to wait.
  early <- look(look(0.5, 25)$threshold - 1e-4, 25)
  expect_equal(early$action, "retry")
  expect_match(early$explanation, "on the edge of the rule")
})

test_that("only a probability that could change the action makes it close", {
  plan <- list(rope = c(-0.5, 0.5), better = "higher")
  look <- list(threshold = 0.975, sided = "two", final = TRUE)
  judge <- function(p_below, p_inside, p_above) {
    draws <- rep(c(-1, 0, 1), round(4000 * c(p_below, p_inside, p_above)))
    fit <- new_test_fit(withr::with_seed(1, sample(draws)), n_draws = 4000)
    judge_arm(fit, 1, look, plan)
  }
  # P(difference >= -0.5) is 0.976, next to the rule, but only an equivalence
  # needs it and P(difference <= 0.5) is far from one.
  far <- judge(0.024, 0.2535, 0.7225)
  expect_equal(far$action, "stop_undecided")
  expect_false(far$close)
  near <- judge(0.001, 0.025, 0.974)
  expect_true(near$close)
  both <- judge(0.024, 0.953, 0.023)
  expect_equal(both$action, "stop_equivalent")
  expect_true(both$close)
})
