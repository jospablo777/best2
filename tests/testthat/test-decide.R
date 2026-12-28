constructed_fit <- function(p_lower, p_inside, p_higher, n = 1000,
                            better = "higher") {
  difference <- c(
    rep(-1, round(n * p_lower)),
    rep(0, round(n * p_inside)),
    rep(1, round(n * p_higher))
  )
  # Shuffled, so the draws are not autocorrelated.
  difference <- withr::with_seed(1, sample(difference))
  new_test_fit(
    difference = difference, n_draws = length(difference),
    rope = c(-0.5, 0.5), better = better
  )
}

test_that("zone probabilities are exact on constructed draws", {
  decision <- best_decide(constructed_fit(0.1, 0.3, 0.6))
  expect_equal(decision$p_lower, 0.1)
  expect_equal(decision$p_inside, 0.3)
  expect_equal(decision$p_higher, 0.6)
  expect_equal(decision$decision, "undecided")
})

test_that("the ROPE-only rule decides above the threshold", {
  expect_equal(best_decide(constructed_fit(0, 0.03, 0.97))$decision, "better")
  expect_equal(
    best_decide(constructed_fit(0.01, 0.98, 0.01))$decision,
    "equivalent"
  )
  expect_equal(best_decide(constructed_fit(0.97, 0.03, 0))$decision, "worse")
  expect_equal(
    best_decide(constructed_fit(0, 0.03, 0.97, better = "lower"))$decision,
    "worse"
  )
})

test_that("the threshold of 0.95 is exact (Schwaferts & Augustin, 2020)", {
  at <- best_decide(constructed_fit(0, 0.05, 0.95, n = 2000))
  expect_equal(at$decision, "undecided")
  above <- best_decide(constructed_fit(0, 0.049, 0.951, n = 2000))
  expect_equal(above$decision, "better")
})

test_that("the HDI rule decides when the interval is inside a zone", {
  withr::local_seed(1)
  fit <- new_test_fit(
    difference = rnorm(4000, 2, 0.3), n_draws = 4000,
    rope = c(-0.5, 0.5)
  )
  expect_equal(best_decide(fit, rule = "hdi_rope")$decision, "better")
  fit <- new_test_fit(
    difference = rnorm(4000, 0, 0.1), n_draws = 4000,
    rope = c(-0.5, 0.5)
  )
  expect_equal(best_decide(fit, rule = "hdi_rope")$decision, "equivalent")
})

test_that("a ROPE is required", {
  fit <- new_test_fit()
  expect_error(best_decide(fit), class = "best2_error_no_rope")
  expect_snapshot(best_decide(fit), error = TRUE)
})

test_that("decisions within Monte Carlo error are reported as unstable", {
  withr::local_seed(2)
  # P(higher) near 0.95 with draws that are autocorrelated within chains.
  difference <- ifelse(runif(4000) < 0.951, 1, 0)
  fit <- new_test_fit(
    difference = difference, n_draws = 4000,
    rope = c(-0.5, 0.5)
  )
  expect_message(best_decide(fit), "best_sampler\\(\"precise\"\\)",
    class = "best2_message_decision_unstable"
  )
  # The advice is of no use to a fit that has the draws (issue 26).
  many <- new_test_fit(
    difference = ifelse(runif(40000) < 0.9505, 1, 0), n_draws = 40000,
    rope = c(-0.5, 0.5)
  )
  expect_message(best_decide(many), "40,000 draws already.*close call",
    class = "best2_message_decision_unstable"
  )
})

test_that("unreachable equivalence is explained (Linde et al., 2023)", {
  withr::local_seed(3)
  fit <- new_test_fit(
    difference = rnorm(4000, 0, 1), n_draws = 4000,
    rope = c(-0.1, 0.1)
  )
  expect_message(d <- best_decide(fit),
    class = "best2_message_equivalence_unreachable"
  )
  expect_equal(d$decision, "undecided")
})

test_that("rows needed for equivalence count both arms when they differ", {
  withr::local_seed(3)
  fit <- new_test_fit(
    difference = rnorm(4000, 0, 1), n_draws = 4000,
    rope = c(-0.1, 0.1)
  )
  fit$arms$n <- c(150L, 50L)
  message <- tryCatch(
    best_decide(fit),
    best2_message_equivalence_unreachable = conditionMessage
  )
  expect_match(message, "there are 150 and 50", fixed = TRUE)
  # Equal spreads: two arms of 75 give the variance of 150 and 50.
  half_width <- diff(posterior_interval(fit$draws$difference)) / 2
  needed <- ceiling(75 * (half_width / 0.1)^2)
  expect_match(message, format(needed, big.mark = ","), fixed = TRUE)
})

test_that("the statement states the decision in words", {
  decision <- best_decide(constructed_fit(0, 0.03, 0.97))
  expect_equal(
    decision$statement,
    "b is higher than a by more than 0.5 (probability 97%)."
  )
  expect_output(print(decision), "b is higher than a")
})

test_that("cost_ratio sets the threshold to k / (1 + k)", {
  # Koenker & Gu (2026, sec. 7.1): act when the posterior probability is at
  # least k / (1 + k).
  fit <- local_example_fit()
  expect_equal(
    best_decide(fit, rope = 1, cost_ratio = 19),
    best_decide(fit, rope = 1, threshold = 0.95)
  )
  expect_equal(
    attr(best_decide(fit, rope = 1, cost_ratio = 4), "threshold"),
    0.8
  )
  expect_error(best_decide(fit, rope = 1, cost_ratio = 0.5),
    class = "best2_error_bad_argument"
  )
  expect_error(best_decide(fit, rope = 1, threshold = 0.9, cost_ratio = 4),
    class = "best2_error_bad_argument"
  )
})

test_that("decisions work for every kind of fit", {
  skip_on_cran()
  for (kind in c(
    "binomial", "lognormal", "hurdle", "one_group", "covariates",
    "classic"
  )) {
    d <- suppressMessages(best_decide(local_kind_fit(kind)))
    expect_s3_class(d, "best2_decision")
    outcomes <- c("better", "worse", "equivalent", "undecided")
    expect_true(d$decision[1] %in% outcomes, label = kind)
    expect_equal(d$p_lower + d$p_inside + d$p_higher, 1, tolerance = 1e-8)
  }
})

test_that("a failed sample ratio check makes the decision invalid", {
  fit <- constructed_fit(0, 0.03, 0.97)
  fit$srm_p <- 1e-6
  decision <- best_decide(fit)
  expect_equal(decision$decision, "invalid")
  expect_match(decision$statement, "allocation")
  expect_equal(best_decide(fit, ignore_srm = TRUE)$decision, "better")
  fit$srm_p <- 0.2
  expect_equal(best_decide(fit)$decision, "better")
})

test_that("deciding again with more rows warns about peeking", {
  rm(list = ls(look_log), envir = look_log)
  withr::defer(rm(list = ls(look_log), envir = look_log))
  first <- constructed_fit(0, 0.03, 0.97)
  expect_no_warning(best_decide(first))
  # The same fit again is a repeat, not a new look.
  expect_no_warning(best_decide(first))
  later <- first
  later$arms$n <- c(80L, 80L)
  expect_warning(
    decision <- best_decide(later),
    class = "best2_warning_peeking"
  )
  expect_equal(attr(decision, "looks"), 1L)
  expect_output(print(decision), "Decided 2 times")
  other <- later
  other$names$outcome <- "revenue"
  expect_no_warning(best_decide(other))
})

test_that("the peeking check can be turned off", {
  rm(list = ls(look_log), envir = look_log)
  withr::defer(rm(list = ls(look_log), envir = look_log))
  withr::local_options(best2.peeking = FALSE)
  first <- constructed_fit(0, 0.03, 0.97)
  best_decide(first)
  later <- first
  later$arms$n <- c(80L, 80L)
  expect_no_warning(decision <- best_decide(later))
  expect_equal(attr(decision, "looks"), 0L)
})

test_that("a single decision says what its error rates assume", {
  rm(list = ls(look_log), envir = look_log)
  withr::defer(rm(list = ls(look_log), envir = look_log))
  expect_output(
    print(best_decide(constructed_fit(0, 0.03, 0.97))),
    "one analysis, at a size chosen before the data"
  )
})

test_that("a result far beyond past effects is called surprising", {
  skip_on_cran()
  past <- withr::with_seed(5, data.frame(
    estimate = stats::rnorm(60, 0, 0.1), std.error = 0.05
  ))
  history <- best_shrink(past, estimate, std.error, effects = "nonparametric")
  rm(list = ls(look_log), envir = look_log)
  withr::defer(rm(list = ls(look_log), envir = look_log))
  big <- constructed_fit(0, 0.03, 0.97)
  decision <- best_decide(big, history = history)
  expect_lt(decision$p_as_large, 0.01)
  expect_output(print(decision), "Surprising")
  ordinary <- new_test_fit(difference = 0.05, n_draws = 100, rope = 0.5)
  expect_gt(best_decide(ordinary, history = history)$p_as_large, 0.1)
  expect_error(best_decide(big, history = list()),
    class = "best2_error_bad_argument"
  )
})

test_that("a decision before the planned size warns of an early look", {
  rm(list = ls(look_log), envir = look_log)
  withr::defer(rm(list = ls(look_log), envir = look_log))
  fit <- constructed_fit(0, 0.03, 0.97)
  expect_warning(best_decide(fit, planned_n = 200),
    class = "best2_warning_early_look"
  )
  expect_no_warning(best_decide(fit, planned_n = 50))
})

test_that("two cost ratios ask different certainty of each answer", {
  fit <- constructed_fit(0.02, 0.85, 0.13)
  expect_equal(best_decide(fit)$decision, "undecided")
  # 80% is enough for equivalence when a wrong one costs 4 times as much as
  # waiting (Schwaferts & Augustin, 2020, eqs. 11 and 12).
  expect_equal(best_decide(fit, cost_ratio = c(19, 4))$decision, "equivalent")
  fit <- constructed_fit(0, 0.15, 0.85)
  expect_equal(best_decide(fit, cost_ratio = c(19, 4))$decision, "undecided")
  expect_equal(best_decide(fit, cost_ratio = c(4, 19))$decision, "better")
  expect_error(
    best_decide(fit, cost_ratio = c(19, 0.5)),
    class = "best2_error_bad_argument"
  )
})

test_that("the decision of a skeptical reader uses the prior of the guide", {
  withr::local_options(best2.peeking = FALSE)
  # Estimate 0.9 with SE 0.2 and a ROPE of 0.5: the skeptical posterior is
  # normal with variance 1 / (25 + 4) and mean 0.9 * 25 / 29.
  draws <- stats::qnorm(stats::ppoints(4000), 0.9, 0.2)
  fit <- new_test_fit(
    difference = withr::with_seed(1, sample(draws)), n_draws = 4000,
    rope = c(-0.5, 0.5)
  )
  fit$priors <- best_priors("classic")
  reader <- skeptical_reader(fit, fit$draws$difference, c(-0.5, 0.5), 1)
  p <- reader$probabilities
  exact <- stats::pnorm(0.5, 0.9 * 25 / 29, 1 / sqrt(29), lower.tail = FALSE)
  expect_equal(p[["higher"]], exact, tolerance = 0.01)
  decision <- best_decide(fit)
  expect_equal(decision$decision, "better")
  expect_equal(decision$skeptical, "undecided")
  # The estimate against 0 under that prior: 0.9 with an SD of 0.539.
  expect_equal(
    decision$skeptical_p, 2 * stats::pnorm(-0.9 / sqrt(0.2^2 + 0.5^2)),
    tolerance = 0.02
  )
  expect_gt(decision$skeptical_p, 0.01)
  expect_output(print(decision), "A skeptical reader would not say so yet")
  # The HDI rule has no posterior of a skeptical reader to compare with.
  expect_true(is.na(best_decide(fit, rule = "hdi_rope")$skeptical))
  expect_true(is.na(best_decide(fit, rule = "hdi_rope")$skeptical_p))
})

test_that("Kruschke's rule names each zone", {
  fit <- new_test_fit(difference = -5, rope = c(-1, 1))
  expect_equal(best_decide(fit, rule = "hdi_rope")$decision, "worse")
  wide <- new_test_fit(
    difference = withr::with_seed(2, stats::rnorm(4000, 0, 3)),
    n_draws = 4000, rope = c(-1, 1)
  )
  expect_equal(
    suppressMessages(best_decide(wide, rule = "hdi_rope"))$decision,
    "undecided"
  )
  expect_output(print(best_decide(fit)), "lower")
})

test_that("a surprise counts the past tests at least as far out", {
  withr::local_seed(6)
  past <- data.frame(estimate = stats::rnorm(40, 0, 0.5), std.error = 0.2)
  history <- suppressWarnings(best_shrink(past, estimate, std.error))
  fit <- new_test_fit(difference = -2, rope = c(-0.1, 0.1))
  expect_s3_class(best_decide(fit, history = history), "best2_decision")
})

# A fit whose posterior is normal, exact to the draws.
normal_decision_fit <- function(mean, sd, better = "higher") {
  difference <- withr::with_seed(
    1, sample(stats::qnorm(stats::ppoints(4000), mean, sd))
  )
  new_test_fit(
    difference = difference, n_draws = 4000, rope = c(-1, 1), better = better
  )
}

test_that("rope_distance is the gap to the nearer limit in ROPE widths", {
  # 95% HDI of N(3, 0.5): 2.02 to 3.98, 1.02 above the limit; the width is 2.
  far <- best_decide(normal_decision_fit(3, 0.5))
  expect_equal(far$rope_distance, (3 - 1.96 * 0.5 - 1) / 2, tolerance = 0.02)
  expect_false(far$at_edge)
  below <- best_decide(normal_decision_fit(-3, 0.5))
  expect_equal(below$rope_distance, far$rope_distance, tolerance = 0.02)
  inside <- best_decide(normal_decision_fit(0.2, 0.1))
  expect_equal(inside$rope_distance, (1 - 0.2 - 0.196) / 2, tolerance = 0.02)
  crossing <- suppressMessages(best_decide(normal_decision_fit(1, 0.5)))
  expect_equal(crossing$rope_distance, 0)
  expect_output(print(far), "ROPE widths beyond the limit")
  expect_output(print(inside), "ROPE widths inside the limit")
})

test_that("a sure decision about a borderline effect says so", {
  edge <- best_decide(normal_decision_fit(1.1, 0.01))
  expect_equal(edge$decision, "better")
  expect_true(edge$at_edge)
  expect_output(print(edge), "Right at the limit")
  expect_true(best_decide(normal_decision_fit(0.9, 0.01))$at_edge)
  # Also when the interval touches the limit.
  touching <- best_decide(normal_decision_fit(1.02, 0.0115))
  expect_equal(touching$decision, "better")
  expect_equal(touching$rope_distance, 0)
  expect_true(touching$at_edge)
  # Past a tenth of the width of the ROPE, it is a clear difference.
  expect_false(best_decide(normal_decision_fit(1.3, 0.01))$at_edge)
  # A wide interval says nothing about the edge.
  expect_false(best_decide(normal_decision_fit(1.6, 0.3))$at_edge)
})

test_that("the expected value follows the normal closed form", {
  mean <- 1.1
  sd <- 0.3
  cost <- 1
  out <- suppressMessages(
    best_decide(normal_decision_fit(mean, sd), cost = cost)
  )
  z <- (mean - cost) / sd
  expect_equal(out$net_gain, mean - cost, tolerance = 0.01)
  expect_equal(out$action, "act")
  # The unit normal loss integral (Raiffa & Schlaifer, 1961).
  loss <- sd * (stats::dnorm(z) - z * stats::pnorm(-z))
  expect_equal(out$expected_regret, loss, tolerance = 0.01)
  keep <- suppressMessages(best_decide(normal_decision_fit(0.8, sd), cost = 1))
  expect_equal(keep$action, "keep")
  # When lower is better, a fall is a gain.
  lower <- best_decide(normal_decision_fit(-3, 0.3, "lower"), cost = 1)
  expect_equal(lower$action, "act")
  expect_equal(lower$net_gain, 2, tolerance = 0.01)
  expect_false(lower$break_even)
  expect_output(print(lower), "Expected value")
})

test_that("near the cost, either choice gives nearly the same", {
  out <- best_decide(normal_decision_fit(1.05, 0.02), cost = 1)
  expect_true(out$break_even)
  expect_output(print(out), "It barely matters")
  expect_error(best_decide(normal_decision_fit(1, 1), cost = "a"))
})

test_that("a failed sample ratio check leaves no action", {
  fit <- normal_decision_fit(3, 0.5)
  fit$srm_p <- 1e-6
  out <- best_decide(fit, cost = 1)
  expect_equal(out$decision, "invalid")
  expect_true(is.na(out$action))
  expect_output(print(out), "Invalid")
})

test_that("acting on luck with the default prior is told", {
  luck <- suppressMessages(best_decide(normal_decision_fit(1.2, 0.5), cost = 1))
  expect_output(print(luck), "acts\\s+on\\s+luck")
  fall <- suppressMessages(
    best_decide(normal_decision_fit(-1.2, 0.5, "lower"), cost = 1)
  )
  expect_output(print(fall), "acts\\s+on\\s+luck")
  sure <- best_decide(normal_decision_fit(3, 0.3), cost = 1)
  expect_no_match(capture_output(print(sure)), "acts\\s+on\\s+luck")
  # A prior chosen by the user is not the default one.
  chosen <- normal_decision_fit(1.2, 0.5)
  chosen$priors$effect <- prior_normal(0, 2)
  chosen <- suppressMessages(best_decide(chosen, cost = 1))
  expect_no_match(capture_output(print(chosen)), "acts\\s+on\\s+luck")
})

test_that("some columns of a decision print as a table", {
  decision <- best_decide(normal_decision_fit(3, 0.5), cost = 1)
  some <- decision[, c("net_gain", "action")]
  expect_false(inherits(some, "best2_decision"))
  expect_output(print(some), "act")
  expect_s3_class(decision[1, ], "best2_decision")
  expect_output(print(decision[1, ]), "Expected value")
})

# Until 0.3.2 a probability of 0.946 was printed as "no zone reaches 95%
# (above 95%)", and a threshold of 0.975 as 98% (issue 25).
test_that("the statement never contradicts itself", {
  near <- best_decide(constructed_fit(0.017, 0.037, 0.946)) |>
    suppressMessages()
  expect_equal(near$statement, paste(
    "Undecided: no zone holds more than 95% (below 2%, inside 4%, above",
    "94.6%)."
  ))
  strict <- best_decide(constructed_fit(0, 0.04, 0.96), threshold = 0.975)
  expect_match(strict$statement, "no zone holds more than 97.5%", fixed = TRUE)
  two <- best_decide(constructed_fit(0.2, 0.4, 0.4), threshold = c(0.975, 0.9))
  expect_match(two$statement, "97.5% or 90%", fixed = TRUE)
  just <- best_decide(constructed_fit(0, 0.049, 0.951, n = 2000)) |>
    suppressMessages()
  expect_match(just$statement, "probability 95.1%", fixed = TRUE)
  hdi <- best_decide(constructed_fit(0.2, 0.4, 0.4),
    rule = "hdi_rope", mass = 0.975
  )
  expect_match(hdi$statement, "the 97.5% HDI crosses", fixed = TRUE)
})

# Until 0.3.2 the print said that a skeptic would not believe it yet, whatever
# the size of the difference (issue 27).
test_that("a skeptical prior that the data contradict gets its own text", {
  withr::local_seed(8)
  fit <- new_test_fit(
    difference = stats::rnorm(4000, 100, 15), n_draws = 4000, rope = 5
  )
  fit$priors <- best_priors("classic")
  withr::local_options(best2.peeking = FALSE)
  decision <- best_decide(fit)
  expect_equal(decision$decision, "better")
  expect_equal(decision$skeptical, "undecided")
  expect_lt(decision$skeptical_p, 1e-6)
  text <- paste(utils::capture.output(print(decision)), collapse = " ")
  expect_match(text, "The data contradict that prior")
  expect_match(text, "(p < 0.001)", fixed = TRUE)
  expect_no_match(text, "would not say so yet")
})

test_that("a skeptical reader takes no prior of the fit for data", {
  skip_on_cran()
  withr::local_options(best2.peeking = FALSE)
  # The two arms are the same, and the prior expects an effect. Until 0.3.2
  # the skeptical reader found the effect too, with p-values of 0.0009 and
  # 1e-07.
  same <- data.frame(
    g = rep(c("a", "b"), each = 300), bought = rep(rep(0:1, c(210, 90)), 2),
    orders = rep(rep(c(0, 1, 2, 5), c(100, 80, 70, 50)), 2)
  )
  reader <- function(...) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      same, ...,
      group = g, reference = "a", seed = 1
    )))
    suppressMessages(best_decide(fit))
  }
  rates <- reader(
    outcome = bought, family = "binomial", rope = 0.02,
    priors = best_priors(effect = prior_normal(0.5, 0.05))
  )
  counts <- reader(
    outcome = orders, family = "count", rope = 0.1,
    priors = best_priors(effect = prior_normal(0.4, 0.04))
  )
  for (decision in list(rates, counts)) {
    expect_equal(decision$decision, "better")
    expect_false(decision$skeptical == "better")
    expect_gt(decision$skeptical_p, 0.5)
  }
})

# Until 0.3.2 the sentences of several arms were the same, "Undecided: no zone
# holds more than 95%", without saying of what (issue 55).
test_that("an undecided comparison among several is named", {
  fit <- local_extra_fit("three")
  difference <- fit$draws[["difference[2]"]]
  rope <- abs(stats::median(difference)) + 1
  decision <- suppressMessages(best_decide(fit, rope = rope, threshold = 0.99))
  undecided <- decision$decision == "undecided"
  expect_true(any(undecided))
  expect_match(
    decision$statement[undecided],
    paste0("^Undecided for ", decision$contrast[undecided], ": no zone")
  )
  hdi <- suppressMessages(best_decide(fit, rope = rope, rule = "hdi_rope"))
  expect_match(hdi$statement[1], "^Undecided for [A-Za-z]+ - Adelie: the 95%")
})
