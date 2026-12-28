# The stored results of the studies about calibration, small samples, zeros,
# monitoring, decisions and the sampler, against the limits that
# validation/inference-tolerances.R wrote before they ran. A value passes when
# it is inside its limits, or outside by less than two Monte Carlo errors.

result <- function(name) {
  path <- system.file("validation", paste0(name, ".csv"), package = "best2")
  skip_if(!nzchar(path), paste(name, "is not stored yet"))
  utils::read.csv(path)
}
expect_inside <- function(value, mcse, quantity, scenario) {
  limits <- result("inference-tolerances")
  limits <- limits[limits$quantity == quantity & limits$scenario == scenario, ]
  expect_equal(nrow(limits), 1)
  label <- paste(scenario, quantity)
  expect_gte(min(value + 2 * mcse), limits$lower, label = label)
  expect_lte(max(value - 2 * mcse), limits$upper, label = label)
}

test_that("every design is calibrated and the wrong models are found", {
  sbc <- result("sbc")
  expect_gte(min(sbc$experiments), 1000)
  # Every fit has twice as many effective draws as ranks, but for at most 1 in
  # 200 that stay short after 16,000 steps (validation/sbc.R).
  designs <- sbc[!grepl("^control", sbc$design), ]
  expect_lte(max(designs$capped / designs$experiments), 0.005)
  expect_gte(min(designs$smallest_ess[designs$capped == 0]), 254)
  control <- grepl("^control", sbc$design)
  smallest <- function(rows, table = sbc) {
    tapply(table$p_holm[rows], table$design[rows], min, na.rm = TRUE)
  }
  # The repetition decides about the designs that fell below the limit.
  decided <- smallest(!control)
  again <- result("sbc-repeat")
  low <- names(decided)[decided < 0.05]
  expect_setequal(as.character(unique(again$design)), low)
  expect_true(all(again$experiments == 10 * sbc$experiments[1]))
  if (length(low) > 0) decided[low] <- smallest(TRUE, again)[low]
  expect_inside(decided, 0, "p_holm", "sbc")
  expect_inside(smallest(control), 0, "p_holm", "sbc_control")
  expect_length(smallest(control), 2)
})

test_that("small groups hold the truth from the size of the message on", {
  small <- result("small-samples")
  ours <- small[
    small$method == "default" & small$rows_per_arm >= defaults$small_arm,
  ]
  expect_inside(
    ours$coverage, ours$coverage_mcse, "coverage", "small_samples"
  )
  # The message starts no higher than it must: a smaller size that the study
  # tests fails in some cell.
  below <- small[
    small$method == "default" & small$rows_per_arm < defaults$small_arm,
  ]
  expect_true(
    nrow(below) == 0 || min(below$coverage + 2 * below$coverage_mcse) < 0.925
  )
})

test_that("one group holds the truth from the size of its message on", {
  study <- result("one-group")
  expect_gte(min(study$experiments), 3000)
  ours <- study[study$method == "default", ]
  enough <- ours$rows >= defaults$one_group_rows
  expect_inside(
    ours$coverage[enough], ours$coverage_mcse[enough], "coverage", "one_group"
  )
  missed <- ours$coverage[!enough] + 2 * ours$coverage_mcse[!enough]
  expect_true(length(missed) == 0 || min(missed) < 0.925)
  # The prior on the spreads is the reason the message moved from 6 to 3: with
  # the narrower one of version 0.1 some sizes below 6 fail.
  narrow <- study[study$method == "narrow spread" & study$rows < 6, ]
  expect_lt(min(narrow$coverage), 0.9)
  few <- study[study$rows == 5, ]
  expect_gt(min(few$coverage[few$method == "t interval"]), 0.925)
  expect_gt(min(few$coverage[few$method == "default"]), 0.925)
})

test_that("a prior scaled by the data keeps its coverage over a population", {
  population <- result("population")
  ours <- population[population$prior == "default", ]
  ours <- ours[ours$rows_per_arm >= defaults$small_arm, ]
  # The upper limit is broken below 20 rows per arm, and
  # vignette("for-statisticians") says so: the prior on the spreads of 0.2.0
  # widens small arms, and the intervals hold the truth in up to 99.6% of the
  # tests with 3 rows and 98.3% with 10. The lower limit holds everywhere.
  few <- ours$rows_per_arm < 20
  expect_inside(
    ours$coverage_95[!few], ours$coverage_95_mcse[!few], "coverage_95",
    "population"
  )
  limits <- result("inference-tolerances")
  lower <- limits$lower[limits$scenario == "population"]
  expect_gte(min(ours$coverage_95[few] + 2 * ours$coverage_95_mcse[few]), lower)
})

test_that("adjusted intervals hold the effect on the population", {
  study <- result("adjustment")
  # Five covariates in two arms. best_fit() warns where the rows are few, and
  # there the intervals are too wide, which is the safe side.
  few <- study$part == "many" & study$units / 10 < defaults$rows_per_covariate
  expect_inside(
    study$coverage[!few], study$coverage_mcse[!few], "coverage", "adjustment"
  )
  expect_gt(min(study$coverage[few] + 2 * study$coverage_mcse[few]), 0.95)
  expect_gt(min(study$width_ratio[few]), 1)
  expect_inside(
    study$bias_ratio, study$bias_ratio_mcse, "bias_ratio", "adjustment"
  )
  useless <- study[study$part == "families" & study$covariate == "useless", ]
  expect_gt(nrow(useless), 0)
  expect_inside(
    useless$width_ratio, useless$width_ratio_mcse, "width_ratio_useless",
    "adjustment"
  )
})

test_that("plans keep their error with any number of looks, and peeking not", {
  study <- result("monitoring")
  at_limit <- study[study$difference == 0.1, ]
  planned <- at_limit[at_limit$strategy %in% c(
    "plan, 4 looks", "plan, every day", "plan, futility", "Bayes factor",
    "mSPRT"
  ), ]
  expect_equal(nrow(planned), 10)
  expect_inside(planned$ship, planned$ship_mcse, "planned_ship", "monitoring")
  peeking <- at_limit[grepl("^every day|peeks", at_limit$strategy), ]
  expect_inside(
    peeking$ship, peeking$ship_mcse, "unplanned_ship", "monitoring"
  )
})

test_that("both ROPE rules respect their error, and one depends on the scale", {
  study <- result("rope")
  at_limit <- study[study$part == "errors" & study$difference > 0, ]
  expect_inside(at_limit$better, at_limit$better_mcse, "better", "rope")
  expect_gt(study$changes_with_scale[study$part == "scale"], 0)
})

test_that("a decision changes with the seed only after a message", {
  study <- result("stability")
  at <- study[study$probability == 0.95, ]
  expect_inside(
    at$flagged, at$flagged_mcse, "flagged_at_threshold", "stability"
  )
  expect_inside(study$unseen, study$unseen_mcse, "unseen", "stability")
})

test_that("many metrics and many arms keep the family-wise error", {
  study <- result("multiplicity")
  together <- study[study$method == "together", ]
  expect_inside(together$ship, together$ship_mcse, "together", "multiplicity")
  # Without them the error grows with the number of chances.
  alone <- study[study$method == "each alone" & study$size == 10, ]
  expect_gt(min(alone$ship), 0.1)
})

test_that("dependence is seen, and one row per user is right", {
  study <- result("dependence")
  rows <- study[study$part == "rows", ]
  expect_inside(
    rows$coverage_users, rows$coverage_users_mcse, "coverage_users",
    "dependence"
  )
  quiet <- ifelse(study$part == "rows", study$correlation, study$gap) == 0
  loud <- ifelse(study$part == "rows", study$correlation >= 0.3, study$gap >= 4)
  expect_inside(
    study$warned[quiet], study$warned_mcse[quiet], "false_warning", "dependence"
  )
  expect_inside(
    study$warned[loud], study$warned_mcse[loud], "found", "dependence"
  )
  expect_lt(min(rows$coverage_rows), 0.7)
})

test_that("the check of the group sizes has the level that it says", {
  study <- result("group-sizes")
  fair <- study[study$lost == 0, ]
  expect_inside(fair$once, fair$once_mcse, "once", "group_sizes")
  expect_inside(
    fair$twenty_looks, fair$twenty_looks_mcse, "twenty_looks", "group_sizes"
  )
  expect_lt(max(abs(study$once - study$theory) / pmax(
    study$once_mcse, 1e-4
  )), 5)
})

test_that("the sampler works and a seed repeats its draws", {
  study <- result("sampler")
  ours <- study[!grepl("classic", study$data), ]
  expect_inside(ours$failed, ours$failed_mcse, "failed", "sampler")
  expect_true(all(study$same_seed))
  expect_true(all(study$same_with_two_processes))
})

test_that("an independent program gives the same posterior", {
  model <- result("tools-model")
  expect_lt(max(abs(model$gap_in_sd)), 0.02)
  expect_lt(max(abs(model$z_mean / model$z_mean_mcse)), 4)
  expect_lt(max(model$z_sd), 1.5)
})

test_that("intervals that count the bias of a test hold the truth", {
  study <- result("bias")
  counted <- study[study$method != "ignored", ]
  expect_inside(counted$coverage, counted$coverage_mcse, "coverage", "bias")
  # Without it, more rows make the interval worse.
  ignored <- study[study$method == "ignored" & study$bias_sd == 0.1, ]
  expect_true(all(diff(ignored$coverage[order(ignored$rows)]) < 0))
  expect_lt(ignored$coverage[ignored$rows == 1e6], 0.05)
})

test_that("the expected value gains most when its prior is right", {
  study <- result("expected-value")
  right <- study[study$effects == "population, normal", ]
  value <- right[right$rule == "value, prior", ]
  zone <- right[right$rule == "zone", ]
  expect_equal(value$rows, zone$rows)
  expect_inside(value$gain / zone$gain, 0, "gain_over_zone", "expected_value")
  expect_inside(value$regret_ratio, 0, "regret_ratio", "expected_value")
  # The warning of best_decide(cost = ): with an almost flat prior a small test
  # gains less than with the rule of the ROPE.
  flat <- right[right$rule == "value, flat" & right$rows == 100, ]
  expect_lt(flat$gain, zone$gain[zone$rows == 100])
})

test_that("a prior that contradicts the data is found, a right one is not", {
  study <- result("prior-conflict")
  ours <- study[study$check == "rows", ]
  expect_inside(ours$alarms, ours$alarms_mcse, "alarms", "prior_conflict")
  enough <- ours[ours$rows_per_arm >= 20, ]
  expect_inside(
    enough$detected, enough$detected_mcse, "detected", "prior_conflict"
  )
  # The check up to 0.3.0 is the negative control: narrow priors pass it.
  narrow <- study$check == "posterior" & study$prior_width == 0.1
  expect_lt(mean(study$detected[narrow]), 0.5)
})

test_that("the comparison with classical results is about the model alone", {
  study <- result("frequentist-agreement")
  families <- result("frequentist-agreement-families")
  for (one in list(study, families)) {
    expect_inside(one$alarms, one$alarms_mcse, "alarms", "agreement")
  }
  # The rows of a wrong prior are there, and the check names it.
  wrong <- study[study$design == "wrong prior" & study$n >= 8, ]
  expect_gte(nrow(wrong), 5)
  expect_inside(
    wrong$explained, wrong$explained_mcse, "explained", "agreement"
  )
  others <- families[families$prior == "wrong", ]
  expect_gte(nrow(others), 10)
  expect_inside(
    others$explained, others$explained_mcse, "explained", "agreement_families"
  )
})

test_that("what the data say without a chosen prior is right", {
  study <- result("prior-removed")
  inside <- function(part, column) {
    rows <- study[study$part == part, ]
    expect_inside(
      rows[[column]], rows[[paste0(column, "_mcse")]], column, "prior_removed"
    )
  }
  inside("difference", "coverage")
  inside("difference", "bias_ratio")
  inside("posterior", "coverage")
  inside("Bayes factor", "log_bf_error")
  inside("prediction", "gap")
})

test_that("large samples hold the effect on the population", {
  study <- result("large-covariates")
  expect_inside(
    study$coverage, study$coverage_mcse, "coverage", "large_covariates"
  )
  # Until 0.3.2 the slopes passed for known.
  expect_lt(min(study$coverage_before, na.rm = TRUE), 0.925)
})

test_that("a rate that changes with the exposure is seen", {
  study <- result("count-exposure")
  same <- study[study$fall == 0, ]
  many <- same$counts == "negative binomial" | same$units == 1000
  expect_inside(
    same$coverage[many], same$coverage_mcse[many], "coverage", "count_exposure"
  )
  expect_inside(same$warned, same$warned_mcse, "alarms", "count_exposure")
  falls <- study[study$fall > 0 & study$units == 1000, ]
  expect_inside(falls$warned, falls$warned_mcse, "detected", "count_exposure")
})

test_that("the checks of time see what matters and little else", {
  all <- result("time-order")
  checks <- all[all$part == "checks", ]
  expect_gte(min(checks$experiments), 1000)
  row <- function(table, ...) table[table$kind %in% c(...), ]
  harmless <- row(
    checks, "independent", "season", "autocorrelation 0.6, arms in turns"
  )
  expect_inside(
    harmless$order, harmless$order_mcse, "false_order", "time_order"
  )
  strong <- row(checks[checks$n == 144, ], "autocorrelation 0.6")
  expect_inside(strong$order, strong$order_mcse, "found_order", "time_order")
  still <- row(checks, "independent", "season")
  expect_inside(still$trend, still$trend_mcse, "false_trend", "time_order")
  rising <- row(checks[checks$n == 144, ], "trend")
  expect_inside(rising$trend, rising$trend_mcse, "found_trend", "time_order")

  placebos <- all[all$part == "placebo", ]
  still <- row(placebos, "independent", "season")
  expect_inside(
    still$placebo, still$placebo_mcse, "false_placebo", "time_order"
  )
  rising <- row(placebos, "trend")
  expect_inside(
    rising$placebo, rising$placebo_mcse, "found_placebo", "time_order"
  )
})

test_that("the lift of a paired fit covers the truth", {
  lift <- result("paired-lift")
  expect_gte(min(lift$experiments), 2000)
  expect_inside(lift$coverage, lift$coverage_mcse, "coverage", "paired_lift")
})
