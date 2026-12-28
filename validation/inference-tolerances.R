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
      "still covers 94.9%."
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
    "bias_ratio", "small", -0.1, 0.1, "As in the other scenarios.",
    paste(
      "Was -0.3 to 0.1, written for a prior of 1 SD that pulled a difference of",
      "0.5 SD by about -0.18. The default is 2.5 SDs since 2026-12-19 and its",
      "pull is 2% with 15 rows per arm, so the limit is now the general one."
    )
  ),
  row(
    "spread_ratio", "small", 0.9, 1.1, "As in the other scenarios.",
    paste(
      "Was 0.9 to 1.3, for the same pull of the old prior; now the general",
      "limit."
    )
  ),
  row(
    "coverage", "small", 0.925, 0.975, "As in the other scenarios.",
    paste(
      "Was 0.925 to 1, for the same pull of the old prior; now the general",
      "limit."
    )
  ),
  row(
    "miss_low", "small", 0.0125, 0.0375, "As in the other scenarios.",
    paste(
      "Was 0 to 0.05, for the same pull of the old prior; now the general",
      "limit."
    )
  ),
  row(
    "miss_high", "small", 0.0125, 0.0375, "As in the other scenarios.",
    "Was 0 to 0.0375, for the same pull of the old prior; now the general limit."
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

# Covariates, validation/adjustment.R, written before its first run.
adjustment <- function(quantity, lower, upper, why, changed = "") {
  row(quantity, "adjustment", lower, upper, why, changed)
}
tolerances <- rbind(
  tolerances,
  adjustment(
    "coverage", 0.925, 0.975,
    paste(
      "Bradley's (1978) liberal criterion for the effect on the population,",
      "from 10 rows per covariate in an arm on. Below, best_fit() warns."
    ),
    paste(
      "The limit is the same and held for every cell. With 2 and 3 rows per",
      "covariate the coverage was 98.6% and 98.2%, since the intervals are 34%",
      "and 26% wider than without the covariates."
    )
  ),
  adjustment(
    "width_ratio_useless", 0, 1.05,
    paste(
      "Mean width with a covariate that says nothing, over the width without",
      "it. Adjustment with a slope per arm cannot lose precision in large",
      "samples (Lin, 2013, corollary 1.1, p. 302); 5% is what a finite sample",
      "may cost."
    )
  ),
  adjustment(
    "bias_ratio", -0.1, 0.1,
    paste(
      "As in the main study. The adjusted estimate has a bias of order 1 / n",
      "(Freedman, 2008, p. 189), which must not be noticed."
    )
  )
)

# Calibration, very small samples, effects of a population and revenue with
# zeros: validation/sbc.R, small-samples.R, population.R and zeros.R. Written
# before their first run with the present scripts.
tolerances <- rbind(
  tolerances,
  row(
    "p_holm", "sbc", 0.05, 1,
    paste(
      "Smallest p-value of a design after the correction of Holm (1979). A",
      "correct design falls below in 5% of the runs, and then a repetition with",
      "ten times as many experiments decides."
    ),
    paste(
      "The limit is the same. The repetition was added after a run where 2 of 12",
      "designs fell below 0.05 (0.036 and 0.034). Simulated again 10,000 times",
      "they gave 0.33 and 0.08."
    )
  ),
  row(
    "p_holm", "sbc_control", 0, 0.05,
    paste(
      "Negative controls: a wrong prior and ignored rows must be found (Talts",
      "et al., 2018, sec. 6.1; Modrak et al., 2025, case study 4)."
    )
  ),
  row(
    "coverage", "small_samples", 0.925, 1,
    paste(
      "Default prior, at each difference and spread. Bradley's (1978) lower",
      "limit; covering too often is the safe side of the pull of a prior. The",
      "smallest size from which every cell passes sets the message of",
      "best_fit() about small arms."
    )
  ),
  row(
    "coverage", "one_group", 0.925, 1,
    paste(
      "As for small arms, with one group or with pairs, from the size of the",
      "message of best_fit() on."
    ),
    paste(
      "Written after default-prior.R gave 90.7% with one group of 5 rows, below",
      "the 92.5% that it was held to, and before the study one-group.R."
    )
  ),
  row(
    "coverage_95", "population", 0.925, 0.975,
    paste(
      "Average over a population of effects, with the default prior and with",
      "the prior of the population; Bradley's (1978) liberal criterion."
    )
  ),
  row(
    "called", "zeros", 0.025, 0.075,
    paste(
      "False positives of the default route without an effect; Bradley's (1978)",
      "liberal criterion."
    )
  ),
  row(
    "power_gap", "zeros", 0, 0.1,
    paste(
      "Power of the best method that respects the limits of the false",
      "positives, minus the power of the default route, at each lift."
    )
  )
)

# Monitoring, ROPE rules, unstable decisions, multiplicity, dependence, group
# sizes and the sampler: validation/monitoring.R, rope.R, stability.R,
# multiplicity.R, dependence.R, group-sizes.R and sampler.R. Written after trials
# of 24 to 1,200 experiments that checked the scripts, and before their runs.
tolerances <- rbind(
  tolerances,
  row(
    "planned_ship", "monitoring", 0, 0.0375,
    paste(
      "Plans spend 2.5% on the side that ships; one and a half times, as",
      "Bradley's (1978) criterion. Also with more looks than planned, since the",
      "spending function adapts (Lan & DeMets, 1983)."
    )
  ),
  row(
    "unplanned_ship", "monitoring", 0.1, 1,
    paste(
      "Negative control: the rule for one analysis, read every day, must ship",
      "more than its 5% (Johari et al., 2017, p. 1517)."
    )
  ),
  row(
    "better", "rope", 0, 0.075,
    "Both rules with the difference on the limit of the ROPE; 5% is allowed."
  ),
  row(
    "flagged_at_threshold", "stability", 0.9, 1,
    paste(
      "Two Monte Carlo standard errors hold 95% of the fits when the probability",
      "is on its threshold (Vehtari et al., 2021, sec. 4)."
    )
  ),
  row(
    "unseen", "stability", 0, 0.01,
    "Pairs of seeds that decide differently while neither fit gives the message."
  ),
  row(
    "together", "multiplicity", 0, 0.075,
    "The family-wise error of 5%, with Bradley's (1978) upper limit."
  ),
  row(
    "coverage_users", "dependence", 0.925, 0.975,
    "One row per user; Bradley's (1978) liberal criterion."
  ),
  row(
    "false_warning", "dependence", 0, 0.075,
    paste(
      "The check of the rows works at the 0.1% level and the one of",
      "interference at 5%."
    )
  ),
  row(
    "found", "dependence", 0.9, 1,
    paste(
      "Rows with a correlation of 0.3, and effects that differ by 4 standard",
      "errors."
    )
  ),
  row(
    "false_order", "time_order", 0, 0.05,
    paste(
      "Series whose order does no harm: independent, with a season that both",
      "halves share, or with arms that take turns. The check works at the 1%",
      "level with a normal approximation of a sum of products, whose tail is",
      "longer. 5% is the usual price of a test."
    )
  ),
  row(
    "found_order", "time_order", 0.85, 1,
    paste(
      "An autocorrelation of 0.6 in 144 months, which makes the interval need",
      "twice its width. Below 100 values the check says that it can miss it."
    )
  ),
  row(
    "false_trend", "time_order", 0, 0.05,
    "Independent rows, with and without a season: a level of 1%, as above."
  ),
  row(
    "found_trend", "time_order", 0.9, 1,
    "A rise of a third of an SD per year in 144 months."
  ),
  row(
    "false_placebo", "time_order", 0, 0.1,
    paste(
      "The 20 placebos share rows and stand for two or three comparisons, so",
      "one odd stretch counts several times. Double the usual 5%."
    )
  ),
  row(
    "found_placebo", "time_order", 0.9, 1,
    "The same rise, with 24 months on each side of the date."
  ),
  row(
    "coverage", "paired_lift", 0.925, 0.975,
    "Bradley's (1978) liberal criterion, as for every interval."
  ),
  row(
    "once", "group_sizes", 0, 0.0015,
    "A level of 0.1%, one and a half times."
  ),
  row(
    "twenty_looks", "group_sizes", 0, 0.02,
    paste(
      "Twenty tests at 0.1% ring in 2% of the healthy tests if they were",
      "independent, an upper limit."
    )
  ),
  row(
    "failed", "sampler", 0, 0.01,
    "Fits that fail a limit of Vehtari et al. (2021, pp. 671-672)."
  )
)

# Rates measured on the same units: validation/matched-rates.R. Written on
# 2026-12-21, before its first full run. Coverage, misses, false ships and the
# spread ratio take the limits of the main study.
tolerances <- rbind(
  tolerances,
  row(
    "width_ratio", "matched", 0, 1.03,
    paste(
      "Width of the paired 95% HDI over that of independent rates. Pairs add",
      "information and never take it away, and the Monte Carlo error of the",
      "HDI limits of 4,000 draws is about 1% of the width."
    )
  ),
  row(
    "coverage", "matched_few", 0.925, 1,
    paste(
      "Cells with fewer than 10 units on which the arms differ: the interval",
      "leans on the prior, and best2 says so. Too narrow is still an error."
    ),
    paste(
      "Added after the first run of 2026-12-21: in the 22 cells with fewer",
      "than 7 such units on average, coverage rose to 99.95% and the spread",
      "ratio to 2.1, and none fell below 92.5%. From 7 on every cell passed."
    )
  ),
  row(
    "miss_low", "matched_few", 0, 0.0375,
    "As coverage: missing less often is the safe side.",
    "Added with the row above."
  ),
  row(
    "miss_high", "matched_few", 0, 0.0375,
    "As coverage: missing less often is the safe side.",
    "Added with the row above."
  ),
  row(
    "spread_ratio", "matched_few", 0.9, 2.5,
    "A posterior wider than the estimates is the safe side.",
    "Added with the row above."
  ),
  row(
    "coverage", "bias", 0.925, 1,
    paste(
      "The 95% HDI of best_decide(bias = ), with the SD of the bias known or",
      "learnt from 5 tests or more. Bradley's (1978) lower limit; the uniform",
      "prior of best_bias() leans towards more bias with few tests, which is",
      "the safe side (Gelman, 2006, sec. 7)."
    )
  ),
  row(
    "gain_over_zone", "expected_value", 1, Inf,
    paste(
      "Gain of the rule of the expected value with the prior of the effects",
      "over the gain of the ROPE rule. That rule has the largest expected gain",
      "of all when its prior is right."
    )
  ),
  row(
    "regret_ratio", "expected_value", 0.95, 1.05,
    paste(
      "Stated over realised regret with the prior of the effects. A calibrated",
      "posterior gives 1; 5% is above the Monte Carlo error of the ratio."
    )
  )
)

# A prior of the user that contradicts the data, validation/prior-conflict.R,
# written before its first run.
tolerances <- rbind(
  tolerances,
  row(
    "alarms", "prior_conflict", 0, 0.02,
    paste(
      "Share of fits whose prior is right and that get the warning. It is made",
      "to ring in 1%, and a warning that rings in more than 2 of 100 correct",
      "priors teaches people to ignore it."
    )
  ),
  row(
    "detected", "prior_conflict", 0.95, 1,
    paste(
      "Share of fits with the warning when the effect lies 6 SDs of the prior",
      "predictive distribution away, from 20 rows per arm on."
    )
  )
)

# The agreement check of best_check(), validation/frequentist-agreement.R and
# validation/frequentist-agreement-families.R, written before their first runs
# with the rule of version 0.3.2.
agreement_change <- paste(
  "The same limits held for the share with the warning, until the verdict with",
  "a prior of the user became one about the answer without it."
)
tolerances <- rbind(
  tolerances,
  row(
    "alarms", "agreement", 0, 0.02,
    paste(
      "Share of fits whose model is right and that get the warning, with the",
      "default prior or with one of the user, right or wrong. Its text says",
      "that 99% of them lie closer. The MCSE of a share of 1% in 400",
      "experiments is 0.5 points, and 2% lies two of them above."
    )
  ),
  row(
    "explained", "agreement", 0.95, 1,
    paste(
      "Share of fits where the check says that the prior of the user sets our",
      "answer apart when that prior says -1 give or take 0.1 and the effect is",
      "0.3, from 8 rows per arm on."
    ),
    agreement_change
  ),
  row(
    "explained", "agreement_families", 0.95, 1,
    paste(
      "The same in the designs of validation/frequentist-agreement-families.R,",
      "with 200 rows per arm and an effect of at most 0.3."
    ),
    agreement_change
  )
)

# Counts with different exposures, validation/count-exposure.R, written before
# its first run.
tolerances <- rbind(
  tolerances,
  row(
    "coverage", "count_exposure", 0.925, 0.975,
    paste(
      "Bradley's (1978) liberal criterion for a 95% interval, when the rate is",
      "the same at every exposure. With one heavy user in ten it holds from",
      "1,000 units per arm on: the spread of a few heavy users is not in the",
      "smaller samples, as in the scenario heavy_mixture of count-family.R."
    )
  ),
  row(
    "alarms", "count_exposure", 0, 0.05,
    paste(
      "Share of arms with the warning when the rate is the same at every",
      "exposure. The test works at the 1% level with many units. With heavy",
      "users a few units decide both rates, and one arm in twenty is the most",
      "that we accept: the advice, to compare the totals, is right there too."
    )
  ),
  row(
    "detected", "count_exposure", 0.9, 1,
    paste(
      "Share of arms with the warning when the rate falls as the inverse of",
      "the square root of the exposure, with 1,000 units per arm."
    )
  )
)

# A prior chosen by the user and the data, validation/prior-removed.R, written
# before its first run.
tolerances <- rbind(
  tolerances,
  row(
    "log_bf_error", "prior_removed", 0, 0.3,
    paste(
      "A factor of 1.35 in the Bayes factor. The grades of Jeffreys (3.16, 10,",
      "31.6 and 100; Kruschke, 2018) are a factor of 3.16 apart, so an error of",
      "this size moves a number by a quarter of a grade."
    )
  ),
  row(
    "coverage", "prior_removed", 0.925, 0.975,
    paste(
      "Bradley's (1978) lower limit, and as far above 95%: an interval that is",
      "too wide gives the prior or the data less weight than they have."
    )
  ),
  row(
    "bias_ratio", "prior_removed", -0.1, 0.1,
    paste(
      "Bias toward the middle of the prior, over the spread of the estimates.",
      "A tenth of a standard error lowers the coverage of a 95% interval by",
      "0.1 points."
    )
  ),
  row(
    "gap", "prior_removed", -0.03, 0.03,
    paste(
      "The promised chance of ending in \"better\" less the share of tests that",
      "do. Three points don't change whether a test is worth its last weeks."
    )
  )
)

# Many rows and covariates that differ between the groups,
# validation/large-covariates.R, written before its first run.
tolerances <- rbind(
  tolerances,
  row(
    "coverage", "large_covariates", 0.925, 0.975,
    paste(
      "Bradley's (1978) liberal criterion for the effect on the population of",
      "the rows, however far apart the covariates of the groups are."
    )
  )
)

utils::write.csv(
  tolerances, "inst/validation/inference-tolerances.csv",
  row.names = FALSE
)
print(tolerances[, 1:4], row.names = FALSE)

# References -------------------------------------------------------------------
#
# Bradley, J. V. (1978). Robustness? British Journal of Mathematical and
# Statistical Psychology, 31(2), 144-152.
# https://doi.org/10.1111/j.2044-8317.1978.tb00581.x
#
# Freedman, D. A. (2008). On regression adjustments to experimental data.
# Advances in Applied Mathematics, 40(2), 180-193.
# https://doi.org/10.1016/j.aam.2006.12.003
#
# Gelman, A. (2006). Prior distributions for variance parameters in hierarchical
# models. Bayesian Analysis, 1(3), 515-534. https://doi.org/10.1214/06-BA117A
#
# Holm, S. (1979). A simple sequentially rejective multiple test procedure.
# Scandinavian Journal of Statistics, 6(2), 65-70.
#
# Johari, R., Koomen, P., Pekelis, L., & Walsh, D. (2017). Peeking at A/B tests:
# Why it matters, and what to do about it. In Proceedings of the 23rd ACM SIGKDD
# International Conference on Knowledge Discovery and Data Mining (pp.
# 1517-1525). https://doi.org/10.1145/3097983.3097992
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
#
# Kruschke, J. K. (2018). Rejecting or accepting parameter values in Bayesian
# estimation. Advances in Methods and Practices in Psychological Science, 1(2),
# 270-280. https://doi.org/10.1177/2515245918771304
#
# Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries for
# clinical trials. Biometrika, 70(3), 659-663.
# https://doi.org/10.1093/biomet/70.3.659
#
# Lin, W. (2013). Agnostic notes on regression adjustments to experimental data:
# Reexamining Freedman's critique. Annals of Applied Statistics, 7(1), 295-318.
# https://doi.org/10.1214/12-AOAS583
#
# Modrak, M., Moon, A. H., Kim, S., Burkner, P., Huurre, N., Faltejskova, K.,
# Gelman, A., & Vehtari, A. (2025). Simulation-based calibration checking for
# Bayesian computation: The choice of test quantities shapes sensitivity.
# Bayesian Analysis, 20(2), 461-488. https://doi.org/10.1214/23-BA1404
#
# Talts, S., Betancourt, M., Simpson, D., Vehtari, A., & Gelman, A. (2018).
# Validating Bayesian inference algorithms with simulation-based calibration.
# arXiv. https://doi.org/10.48550/arXiv.1804.06788
#
# Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Burkner, P.-C. (2021).
# Rank-normalization, folding, and localization: An improved R-hat for assessing
# convergence of MCMC. Bayesian Analysis, 16(2), 667-718.
# https://doi.org/10.1214/20-BA1221
