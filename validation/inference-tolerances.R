# Tolerances of the inference tests, written before any of the studies ran.
# Change one only with a reason that does not come from a result. A limit that is
# changed after its result was seen keeps the old value and the reason in the
# column `changed`. `scenario` "all" holds unless a row names the scenario.
#
#   Rscript validation/inference-tolerances.R
# Results: inst/validation/inference-tolerances.csv
#
# Depends: validation/inference-tolerances.R

# `changed` is empty, or holds the old limit, the new one and the reason when a
# limit was changed after its result was seen.
row <- function(quantity, scenario, lower, upper, why, changed = "") {
  data.frame(quantity, scenario, lower, upper, why, changed)
}

tolerances <- rbind(
  row(
    "coverage", "all", 0.925, 0.975,
    paste(
      "Bradley's (1978) liberal criterion: an error rate of 5% may lie",
      "between 2.5% and 7.5%."
    )
  ),
  row(
    "miss_low", "all", 0.0125, 0.0375,
    paste(
      "Each side of a 95% interval should miss in 2.5% of the tests; the same",
      "criterion, half to one and a half times the rate."
    )
  ),
  row(
    "miss_high", "all", 0.0125, 0.0375,
    "As on the other side."
  ),
  row(
    "false_ship", "all", 0, 0.075,
    paste(
      "With the true effect on the limit of the ROPE, shipping is an error and",
      "the 95% rule allows 5%. An upper limit only: shipping less is safe."
    )
  ),
  row(
    "bias_ratio", "all", -0.1, 0.1,
    paste(
      "Bias over the spread of the estimates. At 0.1 a 95% normal interval",
      "still covers 94.9%, so the bias cannot be noticed."
    )
  ),
  row(
    "spread_ratio", "all", 0.9, 1.1,
    paste(
      "Posterior SD over the real spread of the estimates. At 0.9 an interval",
      "meant to cover 95% covers 92.2%, the edge of the first criterion."
    )
  ),
  row(
    "converged", "all", 0.99, 1,
    "The sampler must work without help in at least 99 of 100 tests."
  ),
  row(
    "bias_ratio", "small", -0.3, 0.1,
    paste(
      "With 15 rows per arm the prior pulls a difference of 0.5 SD toward",
      "zero by design; about -0.18 is expected."
    )
  ),
  row(
    "spread_ratio", "small", 0.9, 1.3,
    paste(
      "The same pull makes the estimates vary less than the posterior says;",
      "a wider interval is the safe side."
    )
  ),
  row(
    "coverage", "small", 0.925, 1,
    "Covering too often is the safe side of the same pull."
  ),
  row(
    "miss_low", "small", 0, 0.05,
    paste(
      "Upper limit only; the true difference is positive, so intervals pulled",
      "toward zero miss more often below it."
    )
  ),
  row(
    "miss_high", "small", 0, 0.0375,
    "Upper limit only, for the same reason."
  ),
  row(
    "coverage", "wrong_model", 0, 0.5,
    paste(
      "Negative control: the Student-t center is not the mean of revenue, so",
      "this must fail. If it passed, the tests could not detect an error."
    )
  )
)

# One row per claim of validation/inference-functions.R, also written before
# its first run. Alarms that use a 1% level may ring in up to 5% of healthy
# experiments all together; a real problem of four standard errors must ring
# in at least 90%.
claim <- function(quantity, lower, upper, why) {
  row(quantity, "functions", lower, upper, why)
}
interval <- "Bradley's (1978) liberal criterion for a 95% interval."
error_rate <- "An error rate of 5%, with Bradley's (1978) upper limit."
calibrated <- paste(
  "Largest gap between a stated probability and how often the event happened,",
  "over five bins of 800 or more cases. The noise alone reaches about 0.04."
)
tolerances <- rbind(
  tolerances,
  claim("ratio_coverage", 0.925, 0.975, interval),
  claim("aggregate_coverage", 0.925, 0.975, interval),
  claim(
    "raw_rows_coverage", 0, 0.9,
    paste(
      "Negative control: several rows per user without best_aggregate() must",
      "fail."
    )
  ),
  claim("uptake_coverage", 0.925, 0.975, interval),
  claim("pair_coverage", 0.925, 0.975, interval),
  claim("ratings_coverage", 0.925, 0.975, interval),
  claim(
    "cluster_false_alarm", 0, 0.02,
    paste(
      "The test of independent rows works at the 0.1% level; revenue has",
      "longer tails than its normal approximation."
    )
  ),
  claim(
    "notes_false_alarm", 0, 0.01,
    paste(
      "Any warning or note of best_fit() about healthy data. Three tests at",
      "the 0.1% level."
    )
  ),
  claim(
    "notes_units_false_alarm", 0, 0.01,
    "The test of independent rows works at the 0.1% level."
  ),
  claim(
    "notes_units_detected", 0.9, 1,
    "400 users with five rows each, with a correlation of 0.2."
  ),
  claim(
    "notes_sizes_detected", 0.9, 1, "One group of 5,000 lost 10% of its users."
  ),
  claim(
    "notes_covariate_detected", 0.9, 1,
    "The treatment moves the covariate by about 0.3 SD, 1,000 rows per group."
  ),
  claim(
    "sample_ratio_by_unit_false_alarm", 0, 0.005,
    paste(
      "The change adds visits and no users are missing; the test works at the",
      "0.1% level."
    )
  ),
  claim(
    "drift_false_alarm", 0, 0.02,
    "The test of a changing effect between looks works at the 1% level."
  ),
  claim("surrogate_coverage", 0.925, 0.975, interval),
  claim("quantile_model_coverage", 0.925, 0.975, interval),
  claim("quantile_data_coverage", 0.925, 0.975, interval),
  claim(
    "quantile_band_coverage", 0.925, 1,
    "The band must hold all nine deciles together; wider is safe."
  ),
  claim("welch_coverage", 0.925, 0.975, interval),
  claim("yuen_coverage", 0.925, 0.975, interval),
  claim("tost_error", 0, 0.075, error_rate),
  claim("predictive_interval_coverage", 0.925, 0.975, interval),
  claim("rank_calibration", 0, 0.07, calibrated),
  claim(
    "rank_false_share", 0, 0.3,
    "Asked for at most 20% false arms; one and a half times the target."
  ),
  claim(
    "pairs_band_coverage", 0.925, 1,
    "The band must hold all six differences of four arms together."
  ),
  claim(
    "pairs_pooled_coverage", 0.925, 0.975,
    paste(
      "Intervals of best_pairs(pool = TRUE) over arms drawn from a normal",
      "distribution;", "Bradley's (1978) liberal criterion."
    )
  ),
  claim(
    "pairs_pooled_error", 0, 1,
    paste(
      "Mean squared error with pooling over that without it. Above 1 pooling",
      "would do harm where it is meant to help."
    )
  ),
  claim(
    "pairs_pooled_winner_bias", -0.1, 0.1,
    paste(
      "Mean error of the best arm's estimate against the others, over the",
      "posterior SD, with pooling: the winner's curse must be gone."
    )
  ),
  claim("predictive_success_calibration", 0, 0.07, calibrated),
  claim(
    "power_gap_student", 0, 0.06,
    paste(
      "Gap between best_power() and 1,000 experiments made by other code; its",
      "Monte Carlo standard error is 0.022."
    )
  ),
  claim("power_gap_binomial", 0, 0.06, "As for the Student-t model."),
  claim("power_gap_count", 0, 0.06, "As for the Student-t model."),
  claim(
    "power_gap_arms", 0, 0.06,
    "The same for three treatments, the largest gap of the three."
  ),
  claim(
    "power_gap_best", 0, 0.06,
    "The same for the chance to pick the best of four arms."
  ),
  claim(
    "plan_binomial_false_ship", 0, 0.0375,
    "Four looks that spend 2.5% on this side; one and a half times that."
  ),
  claim(
    "plan_arms_false_ship", 0, 0.0375,
    paste(
      "Three treatments exactly on the ROPE limit and three looks: the chance",
      "that any of them ships, under the 2.5% of one side, one and a half",
      "times."
    )
  ),
  claim("metrics_false_win", 0, 0.075, error_rate),
  claim("metrics_false_guardrail", 0, 0.075, error_rate),
  claim(
    "calibrate_coverage", 0.925, 1,
    "The guarantee is at least 95% (Koenker & Gu, 2026, sec. 11.6)."
  ),
  claim(
    "false_launch_gap", 0, 0.05,
    "Gap between the stated and the real share of false launches."
  ),
  claim(
    "launch_fdr", 0, 0.15,
    "Asked for at most 10% false launches; one and a half times the target."
  ),
  claim(
    "design_gap", 0, 0.05,
    paste(
      "Largest relative gap of power, Type S and Type M errors against a",
      "simulation."
    )
  ),
  claim("interaction_false_alarm", 0, 0.075, error_rate),
  claim(
    "exposure_false_alarm", 0, 0.075,
    "best_exposure() on an effect that never moves says that it moved."
  ),
  claim(
    "exposure_before_false_alarm", 0, 0.015,
    "A level of 1%, one and a half times."
  ),
  claim(
    "exposure_detected", 0.9, 1,
    "A first impression that fades must be noticed."
  ),
  claim(
    "exposure_settled_coverage", 0.925, 0.975,
    paste(
      "The interval after the settling day against the effect that stays;",
      "Bradley's (1978) liberal criterion."
    )
  ),
  claim(
    "rare_rate_error", -0.05, 0.05,
    paste(
      "Mean relative error of the conversion rate with 20 events per arm and a",
      "rate of 0.1%. Written after a trial showed 18% with the old prior."
    )
  ),
  claim(
    "rare_coverage", 0.925, 0.975,
    "The difference of those rates; Bradley's (1978) liberal criterion."
  ),
  claim(
    "switchback_coverage", 0.925, 0.975,
    paste(
      "Pairs of mirrored blocks with a daily pattern, correlated blocks and an",
      "effect that takes minutes to fade; Bradley's (1978) criterion."
    )
  ),
  claim(
    "switchback_events_coverage", 0, 0.9,
    "Negative control: events read as if they were independent must fail."
  ),
  claim(
    "switchback_no_washout_coverage", 0, 0.9,
    "Negative control: without a washout, what carries over must bias it."
  ),
  claim("interference_false_alarm", 0, 0.075, error_rate),
  claim(
    "overlap_false_alarm", 0, 0.015,
    "A level of 1%, one and a half times."
  ),
  claim("stability_false_alarm", 0, 0.05, "All its checks together."),
  claim("data_false_alarm", 0, 0.05, "All its checks together."),
  claim("interaction_detected", 0.9, 1, "A problem of four standard errors."),
  claim("overlap_detected", 0.9, 1, "A problem of four standard errors."),
  claim("stability_detected", 0.9, 1, "An effect that fades to nothing."),
  claim("data_detected", 0.9, 1, "47% against 53% of 10,000 units."),
  claim(
    "check_false_alarm", 0, 0.1,
    paste(
      "Share of healthy fits where any of the checks of best_check() warns,",
      "in the worst scenario."
    )
  ),
  claim(
    "assumptions_false_alarm", 0, 0.1,
    "The same for best_assumptions()."
  ),
  claim(
    "aa_false_positive", 0.025, 0.075,
    "Healthy metrics must pass their A/A tests."
  )
)

# Large samples, validation/large-samples.R. The limits of coverage, bias and
# spread are those of the main study, plus two simulation errors, since each
# case has fewer experiments. They were written before the repeated experiments
# ran, and after a first run of one fit per size.
large <- function(quantity, lower, upper, why) {
  row(quantity, "large", lower, upper, why)
}
tolerances <- rbind(
  tolerances,
  large(
    "coverage", 0.925, 0.975,
    "Bradley's (1978) liberal criterion, whatever the size."
  ),
  large("spread_ratio", 0.9, 1.1, "As in the main study."),
  large(
    "bias_ratio", -0.1, 0.1,
    paste(
      "As in the main study. A fixed error grows against the spread with the",
      "square root of the rows, so large samples are its hardest test."
    )
  ),
  large("converged", 0.99, 1, "As in the main study."),
  large(
    "over_theory", 0.9, 1.1,
    paste(
      "Width of the 95% HDI over that of theory, from 10,000 rows per arm. One",
      "fit: 4,000 draws give the width of an HDI within about 3%."
    )
  ),
  large(
    "error_in_se", -0.01, 0.01,
    "Error of the bins in standard errors: it must not be seen at any size."
  ),
  large(
    "best_model_coverage", 0, 0.925,
    paste(
      "Negative control: the model of BEST without the correction of the",
      "spread must fail with skewed data."
    )
  )
)

utils::write.csv(
  tolerances, "inst/validation/inference-tolerances.csv",
  row.names = FALSE
)
print(tolerances[, 1:4], row.names = FALSE)
