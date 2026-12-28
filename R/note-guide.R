# What each warning and note means, what to do, and where to read more. One row
# per class of R/conditions.R; tests/testthat/test-notes.R checks that none is
# missing. best_notes() and vignette("good-practices") read it.

# One sentence per line, so the texts are easy to read and to change.
# nolint start: line_length_linter.
note_guide <- function() {
  article <- function(name) paste0("vignette(\"", name, "\")")
  trust <- article("when-to-trust")
  skewed <- article("skewed-outcomes")
  rows <- list(
    # The design
    c(
      "warning", "best2_warning_repeated_units",
      "Several rows come from the same user, store or day, and they look alike. The fit counts each row as a new unit, so it is too sure.",
      "Fit one row per unit, with best_aggregate(), or a ratio with best_ratio().",
      article("good-practices")
    ),
    c(
      "warning", "best2_warning_srm",
      "The groups don't have the sizes of the plan. Something adds or loses units in one of them, and those units are seldom like the rest.",
      "Find the cause before reading the effect. best_check_data() looks by segment and by day.",
      "?best_check_data"
    ),
    c(
      "note", "best2_message_group_sizes",
      "The groups are nearly equal, and not equal enough for a split in equal parts.",
      "If they were assigned in equal parts, look for the lost units. If not, give the plan in `allocation`.",
      "?best_check_data"
    ),
    c(
      "note", "best2_message_arms_apart",
      "One group comes after the other in time, so a trend, a season or any other event of those dates is part of the difference.",
      "Compare with a group that did not have the change. Without one, repeat the comparison at earlier dates with best_placebo().",
      article("before-and-after")
    ),
    c(
      "note", "best2_message_covariate_moved",
      "A covariate is different in each group. The test moved it, or the groups were different from the start.",
      "Keep only covariates measured before the assignment.",
      article("reading-results")
    ),
    c(
      "note", "best2_message_pairs_dropped",
      "Some pairs had only one of their two rows, so they can't be compared.",
      "See why they are missing. If the treatment caused it, the pairs that stay are not a fair sample.",
      "?best_fit"
    ),
    c(
      "note", "best2_message_many_arms",
      "With many groups, the best one is partly the luckiest one.",
      "Pool them with best_pairs(pool = TRUE) before you name a winner.",
      article("many-groups")
    ),
    # The shape of the data
    c(
      "note", "best2_message_point_mass",
      "One value repeats a lot, such as the zeros of revenue. The t model sees a smooth curve and not that step.",
      "For revenue or cost per unit use family = \"mean\".",
      article("large-samples")
    ),
    c(
      "warning", "best2_warning_large_mass",
      "One value holds a quarter of a group or more, and the interval of the center misses the center of the other rows.",
      "For revenue or cost per unit use family = \"mean\". Or compare the share at that value and the other rows apart.",
      article("large-samples")
    ),
    c(
      "warning", "best2_warning_ordinal",
      "The outcome has a few whole values, like the stars of a rating. The distance between two of them means nothing.",
      "Compare ratings with best_ratings(), and counts with family = \"count\".",
      skewed
    ),
    c(
      "note", "best2_message_ties",
      "Many values are equal in both groups.",
      "Use the probability of superiority of best_check(), which counts the ties as half.",
      "?best_check"
    ),
    c(
      "note", "best2_message_centers_widened",
      "The values are skewed. The t model alone was too sure about the centers, so the fit uses the spread that the data support.",
      "Nothing for the typical value. For the mean or the total use family = \"mean\".",
      article("large-samples")
    ),
    c(
      "warning", "best2_warning_skew",
      "The difference in centers is not the difference in means, because the values are skewed.",
      "Decide which one answers your question. For means use family = \"mean\".",
      skewed
    ),
    c(
      "warning", "best2_warning_lognormal_mean",
      "The mean that the model computes is not the mean of the data, because they are not lognormal.",
      "Use family = \"mean\".",
      trust
    ),
    c(
      "warning", "best2_warning_mean_skewness",
      "A small group with a long tail: its mean looks too low most of the time, because the large values are rare.",
      "Collect more rows in the small group, or use groups of equal size.",
      trust
    ),
    c(
      "note", "best2_message_long_tail",
      "One value holds a large part of the spread, so it decides much of the comparison of means. Small changes are missed, and large ones look smaller.",
      "Cap the values at a limit fixed before the test, or use a family that fits them.",
      "vignette(\"skewed-outcomes\")"
    ),
    c(
      "note", "best2_message_small_arm",
      "There are so few rows that the answer leans on the prior.",
      "Collect more rows, or say what difference you could believe in with best_priors().",
      "vignette(\"for-statisticians\")"
    ),
    c(
      "note", "best2_message_lognormal_rows",
      "The mean of lognormal values depends on the spread of their logs, and so few rows leave room for a very large one. The interval can reach values that no row is near.",
      "Compare the medians (ratio_medians in the draws), or collect more rows.",
      skewed
    ),
    c(
      "note", "best2_message_count_widened",
      "The counts vary more than the model allows, so the fit uses the spread of the data.",
      "If a few units have most of the events, look at them. With fewer than 200 units per arm the interval can still be too narrow.",
      skewed
    ),
    c(
      "warning", "best2_warning_exposure_rate",
      "The units with more exposure have another rate, and the model takes one rate for all of them. Its rate is then different from the total count over the total exposure.",
      "Compare the totals with best_ratio().",
      skewed
    ),
    c(
      "note", "best2_message_count_too_wide",
      "The counts vary less than the model says, and the interval is wider than it needs to be.",
      "Use family = \"mean\" for a narrower one.",
      skewed
    ),
    c(
      "warning", "best2_warning_influential",
      "A few rows move the result.",
      "Look at those rows. Correct the errors, keep the true values, and say what you did.",
      "?best_check"
    ),
    c(
      "warning", "best2_warning_horizon",
      "Nobody in one group was followed up to the horizon, so the end of its curve is a guess.",
      "Use a shorter horizon, or wait.",
      article("retention")
    ),
    # Covariates
    c(
      "warning", "best2_warning_few_rows_per_covariate",
      "There are few rows for so many covariates, and the adjustment can do more harm than good.",
      "Keep one or two: the same metric before the test is the best one.",
      "?best_fit"
    ),
    c(
      "warning", "best2_warning_covariate_no_overlap",
      "One arm has a single value of a covariate that varies in the others, so the adjustment guesses outside the data.",
      "Compare the rows the arms share, or leave the covariate out.",
      "?best_fit"
    ),
    c(
      "note", "best2_message_few_discordant",
      "Few units have different values in the two arms, and only they inform the difference.",
      "Read the interval as wide on purpose; more units, or units on which the arms disagree more often, narrow it.",
      "?best_fit"
    ),
    c(
      "note", "best2_message_missing_covariate",
      "Some rows have no value of a covariate. They take the mean and a column that marks them.",
      "Nothing, if the values were missing before the assignment.",
      "?best_fit"
    ),
    c(
      "note", "best2_message_two_stage",
      "With many rows the slopes are estimated first and the groups after.",
      "Nothing. The error of the slopes is in the result.",
      article("model")
    ),
    c(
      "note", "best2_message_linear_probability",
      "Conversions with covariates use a model of the means, as CUPED does.",
      "Nothing in a large test. In a small one fit without covariates.",
      article("model")
    ),
    c(
      "note", "best2_message_linear_count",
      "Counts with covariates use a model of the means, as CUPED does.",
      "Nothing in a large test. In a small one fit without covariates.",
      article("model")
    ),
    c(
      "note", "best2_message_linear_hurdle",
      "Revenue with covariates uses a model of the means, as CUPED does.",
      "Nothing in a large test. In a small one fit without covariates.",
      article("model")
    ),
    # Looks and decisions
    c(
      "warning", "best2_warning_peeking",
      "The same test was decided before with fewer rows. Deciding again and again finds winners where there are none.",
      "Plan the looks with best_plan() and follow them with best_monitor().",
      article("ab-testing")
    ),
    c(
      "warning", "best2_warning_early_look",
      "The test has not reached its planned size.",
      "Wait, or plan early looks with best_looks().",
      article("ab-testing")
    ),
    c(
      "warning", "best2_warning_trend",
      "The effect is not the same at each look.",
      "Look at the timeline. best_exposure() separates a first impression from what stays.",
      article("ab-testing")
    ),
    c(
      "note", "best2_message_decision_unstable",
      "The probability is so close to the limit that another run of the sampler could change the decision.",
      "Refit with best_sampler(\"precise\"). If the note comes back it is a close call: report the probability next to the decision.",
      "?best_decide"
    ),
    c(
      "note", "best2_message_equivalence_unreachable",
      "The interval is wider than the ROPE, so the data can't show that the groups are equal.",
      "Say \"we don't know yet\" and not \"there is no effect\".",
      article("reading-results")
    ),
    c(
      "note", "best2_message_no_decision",
      "The report has no decision rule, so each reader will use a different one.",
      "Run best_decide() and give its result to best_report().",
      "?best_report"
    ),
    c(
      "note", "best2_message_scaling_first_look",
      "Without a baseline the prior takes its scale from the first look.",
      "Give the outcome from before the test as `baseline`.",
      "?best_plan"
    ),
    c(
      "note", "best2_message_monitor_time",
      "This run will take a while.",
      "Nothing.",
      "?best_monitor"
    ),
    c(
      "note", "best2_message_time",
      "This run will take a while.",
      "Wait, or use fewer simulations with n_sims.",
      "?best_power"
    ),
    # Derived numbers
    c(
      "note", "best2_message_small_reference",
      "The reference is close to zero, so a lift in percent is huge and jumps with each new row.",
      "Read the difference in the units of the outcome.",
      "?best_effects"
    ),
    c(
      "note", "best2_message_denominator_moved",
      "The change moved the number of sessions, so revenue per session can rise while revenue falls.",
      "Compare the numerator per user first.",
      "?best_ratio"
    ),
    c(
      "note", "best2_message_infinite_sd",
      "The tails are so heavy that the SD has no finite value.",
      "Read the probability of superiority. d_scale isn't comparable to Cohen's d.",
      "?best_effects"
    ),
    c(
      "note", "best2_message_small_yuen",
      "The classical comparison is not reliable with so few rows.",
      "Read the Bayesian interval.",
      "?best_frequentist"
    ),
    c(
      "note", "best2_message_shift_small_n",
      "There are too few rows to compare the tails of the groups.",
      "Read the middle quantiles only.",
      "?best_quantile_effects"
    ),
    c(
      "note", "best2_message_lower_bound",
      "The number is a lower limit of the true one.",
      "Read it as \"at least\".",
      "?best_effects"
    ),
    c(
      "note", "best2_message_demand_rises",
      "More people bought at a higher price than at a lower one.",
      "Check how the prices were assigned.",
      "?best_price"
    ),
    c(
      "note", "best2_message_empty_blocks",
      "Some blocks of the switchback had no events.",
      "Use longer blocks if there are many of them.",
      "?best_switchback"
    ),
    # Priors and past tests
    c(
      "warning", "best2_warning_prior_conflict",
      "Your prior and the data contradict each other, and the result is a compromise that neither of them supports. With few rows it can sit on the prior and ignore the data.",
      "Fit without `effect` in best_priors() to see what the data say. Then look for the mistake: the units of the prior are a common one.",
      article("priors")
    ),
    c(
      "warning", "best2_warning_prior_sensitive",
      "The answer depends on the prior as much as on the data.",
      "Report the result with both priors, or collect more data.",
      article("priors")
    ),
    c(
      "note", "best2_message_powerscale_uniform",
      "This check can't see the effect of a flat prior.",
      "Use best_sensitivity(method = \"refit\").",
      "?best_sensitivity"
    ),
    c(
      "note", "best2_message_powerscale_unreliable",
      "The quick check of the prior is not reliable for this fit.",
      "Use best_sensitivity(method = \"refit\").",
      "?best_sensitivity"
    ),
    c(
      "warning", "best2_warning_only_winners",
      "The record has only significant results. The lost ones are what teaches how often a change does nothing.",
      "Add every finished test to the record.",
      "?best_shrink"
    ),
    c(
      "note", "best2_message_few_tests",
      "With so few tests the spread of the true effects is nearly a guess.",
      "Use it as a careful correction, and keep adding tests with best_registry_add().",
      "?best_shrink"
    ),
    c(
      "note", "best2_message_robust_known_se",
      "These intervals trust the standard errors of small tests too much.",
      "Read `lower` and `upper`, which use the degrees of freedom.",
      "?best_shrink"
    ),
    c(
      "warning", "best2_warning_weak_surrogate",
      "The early metrics say little about the long-term one.",
      "Find better ones, or wait for the long-term metric.",
      "?best_surrogate_index"
    ),
    # The sampler
    c(
      "warning", "best2_warning_not_converged",
      "The chains don't agree yet, so the numbers can change with another run.",
      "Refit with sampler = best_sampler(\"precise\"), and don't use this fit. If the warning comes back, leave out the covariates or use the normal model.",
      "?best_diagnose"
    ),
    c(
      "warning", "best2_warning_divergences",
      "The sampler failed in some corner of the model, and the interval can be wrong there.",
      "Refit with sampler = best_sampler(adapt_delta = 0.999). If the warning comes back, leave out the covariates or use the normal model.",
      "?best_diagnose"
    ),
    c(
      "note", "best2_message_loo_skipped",
      "The check of single rows takes too long with this much data.",
      "Run it on a sample of rows.",
      "?best_check"
    )
  )
  out <- as.data.frame(do.call(rbind, rows))
  names(out) <- c("type", "class", "means", "do", "read")
  tibble::as_tibble(out)
}
# nolint end
