# Read the warnings of a fit again

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
looks for problems in the data and in the design, and tells you. Those
messages scroll away, or are lost in a script that runs at night, so the
fit keeps a copy. `best_notes(fit)` shows them again, with what each one
means and what to do. `best_notes()` without a fit gives the whole list
of warnings and notes of the package.

## Usage

``` r
best_notes(fit = NULL)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
  or nothing for the list of all the warnings and notes.

## Value

A tibble of class `best2_notes` with the columns `type` (`warning` or
`note`), `class`, `message` (what it said in this fit), `means`, `do`
and `read`, the article or help page that explains it.

## Details

A warning says that a number can be wrong. A note says something that
you should know to read it. No notes means that we didn't find a
problem, not that there is none:
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
and
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
look deeper.

Scripts can react to one of them by its `class`, for example with
`tryCatch(best_fit(...), best2_warning_repeated_units = function(w) ...)`.
`options(best2.quiet = TRUE)` silences the notes on the console, and the
fit still keeps them.

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md),
[`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md),
[`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md),
[`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md),
[`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md),
[`best_diagnose()`](https://jospablo777.github.io/best2/reference/best_diagnose.md),
[`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md),
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md),
[`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md),
[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# \donttest{
fit <- best_fit(checkout, minutes, arm, seed = 1)
best_notes(fit)
#> ✔ No warnings and no notes. best_check() and best_assumptions() look deeper.
# }

# Every warning and note that best2 can give
best_notes()
#> ! best2_warning_repeated_units
#>     Means: Several rows come from the same user, store or day, and they
#>       look alike. The fit counts each row as a new unit, so it is too
#>       sure.
#>     Do: Fit one row per unit, with best_aggregate(), or a ratio with
#>       best_ratio().
#>     Read: vignette("good-practices")
#> 
#> ! best2_warning_srm
#>     Means: The groups don't have the sizes of the plan. Something adds
#>       or loses units in one of them, and those units are seldom like
#>       the rest.
#>     Do: Find the cause before reading the effect. best_check_data()
#>       looks by segment and by day.
#>     Read: ?best_check_data
#> 
#> ! best2_warning_large_mass
#>     Means: One value holds a quarter of a group or more, and the
#>       interval of the center misses the center of the other rows.
#>     Do: For revenue or cost per unit use family = "mean". Or compare
#>       the share at that value and the other rows apart.
#>     Read: vignette("large-samples")
#> 
#> ! best2_warning_ordinal
#>     Means: The outcome has a few whole values, like the stars of a
#>       rating. The distance between two of them means nothing.
#>     Do: Compare ratings with best_ratings(), and counts with family =
#>       "count".
#>     Read: vignette("skewed-outcomes")
#> 
#> ! best2_warning_skew
#>     Means: The difference in centers is not the difference in means,
#>       because the values are skewed.
#>     Do: Decide which one answers your question. For means use family =
#>       "mean".
#>     Read: vignette("skewed-outcomes")
#> 
#> ! best2_warning_lognormal_mean
#>     Means: The mean that the model computes is not the mean of the
#>       data, because they are not lognormal.
#>     Do: Use family = "mean".
#>     Read: vignette("when-to-trust")
#> 
#> ! best2_warning_mean_skewness
#>     Means: A small group with a long tail: its mean looks too low most
#>       of the time, because the large values are rare.
#>     Do: Collect more rows in the small group, or use groups of equal
#>       size.
#>     Read: vignette("when-to-trust")
#> 
#> ! best2_warning_exposure_rate
#>     Means: The units with more exposure have another rate, and the
#>       model takes one rate for all of them. Its rate is then different
#>       from the total count over the total exposure.
#>     Do: Compare the totals with best_ratio().
#>     Read: vignette("skewed-outcomes")
#> 
#> ! best2_warning_influential
#>     Means: A few rows move the result.
#>     Do: Look at those rows. Correct the errors, keep the true values,
#>       and say what you did.
#>     Read: ?best_check
#> 
#> ! best2_warning_horizon
#>     Means: Nobody in one group was followed up to the horizon, so the
#>       end of its curve is a guess.
#>     Do: Use a shorter horizon, or wait.
#>     Read: vignette("retention")
#> 
#> ! best2_warning_few_rows_per_covariate
#>     Means: There are few rows for so many covariates, and the
#>       adjustment can do more harm than good.
#>     Do: Keep one or two: the same metric before the test is the best
#>       one.
#>     Read: ?best_fit
#> 
#> ! best2_warning_covariate_no_overlap
#>     Means: One arm has a single value of a covariate that varies in the
#>       others, so the adjustment guesses outside the data.
#>     Do: Compare the rows the arms share, or leave the covariate out.
#>     Read: ?best_fit
#> 
#> ! best2_warning_peeking
#>     Means: The same test was decided before with fewer rows. Deciding
#>       again and again finds winners where there are none.
#>     Do: Plan the looks with best_plan() and follow them with
#>       best_monitor().
#>     Read: vignette("ab-testing")
#> 
#> ! best2_warning_early_look
#>     Means: The test has not reached its planned size.
#>     Do: Wait, or plan early looks with best_looks().
#>     Read: vignette("ab-testing")
#> 
#> ! best2_warning_trend
#>     Means: The effect is not the same at each look.
#>     Do: Look at the timeline. best_exposure() separates a first
#>       impression from what stays.
#>     Read: vignette("ab-testing")
#> 
#> ! best2_warning_prior_conflict
#>     Means: Your prior and the data contradict each other, and the
#>       result is a compromise that neither of them supports. With few
#>       rows it can sit on the prior and ignore the data.
#>     Do: Fit without `effect` in best_priors() to see what the data say.
#>       Then look for the mistake: the units of the prior are a common
#>       one.
#>     Read: vignette("priors")
#> 
#> ! best2_warning_prior_sensitive
#>     Means: The answer depends on the prior as much as on the data.
#>     Do: Report the result with both priors, or collect more data.
#>     Read: vignette("priors")
#> 
#> ! best2_warning_only_winners
#>     Means: The record has only significant results. The lost ones are
#>       what teaches how often a change does nothing.
#>     Do: Add every finished test to the record.
#>     Read: ?best_shrink
#> 
#> ! best2_warning_weak_surrogate
#>     Means: The early metrics say little about the long-term one.
#>     Do: Find better ones, or wait for the long-term metric.
#>     Read: ?best_surrogate_index
#> 
#> ! best2_warning_not_converged
#>     Means: The chains don't agree yet, so the numbers can change with
#>       another run.
#>     Do: Refit with sampler = best_sampler("precise"), and don't use
#>       this fit. If the warning comes back, leave out the covariates or
#>       use the normal model.
#>     Read: ?best_diagnose
#> 
#> ! best2_warning_divergences
#>     Means: The sampler failed in some corner of the model, and the
#>       interval can be wrong there.
#>     Do: Refit with sampler = best_sampler(adapt_delta = 0.999). If the
#>       warning comes back, leave out the covariates or use the normal
#>       model.
#>     Read: ?best_diagnose
#> 
#> i best2_message_group_sizes
#>     Means: The groups are nearly equal, and not equal enough for a
#>       split in equal parts.
#>     Do: If they were assigned in equal parts, look for the lost units.
#>       If not, give the plan in `allocation`.
#>     Read: ?best_check_data
#> 
#> i best2_message_arms_apart
#>     Means: One group comes after the other in time, so a trend, a
#>       season or any other event of those dates is part of the
#>       difference.
#>     Do: Compare with a group that did not have the change. Without one,
#>       repeat the comparison at earlier dates with best_placebo().
#>     Read: vignette("before-and-after")
#> 
#> i best2_message_covariate_moved
#>     Means: A covariate is different in each group. The test moved it,
#>       or the groups were different from the start.
#>     Do: Keep only covariates measured before the assignment.
#>     Read: vignette("reading-results")
#> 
#> i best2_message_pairs_dropped
#>     Means: Some pairs had only one of their two rows, so they can't be
#>       compared.
#>     Do: See why they are missing. If the treatment caused it, the pairs
#>       that stay are not a fair sample.
#>     Read: ?best_fit
#> 
#> i best2_message_many_arms
#>     Means: With many groups, the best one is partly the luckiest one.
#>     Do: Pool them with best_pairs(pool = TRUE) before you name a
#>       winner.
#>     Read: vignette("many-groups")
#> 
#> i best2_message_point_mass
#>     Means: One value repeats a lot, such as the zeros of revenue. The t
#>       model sees a smooth curve and not that step.
#>     Do: For revenue or cost per unit use family = "mean".
#>     Read: vignette("large-samples")
#> 
#> i best2_message_ties
#>     Means: Many values are equal in both groups.
#>     Do: Use the probability of superiority of best_check(), which
#>       counts the ties as half.
#>     Read: ?best_check
#> 
#> i best2_message_centers_widened
#>     Means: The values are skewed. The t model alone was too sure about
#>       the centers, so the fit uses the spread that the data support.
#>     Do: Nothing for the typical value. For the mean or the total use
#>       family = "mean".
#>     Read: vignette("large-samples")
#> 
#> i best2_message_long_tail
#>     Means: One value holds a large part of the spread, so it decides
#>       much of the comparison of means. Small changes are missed, and
#>       large ones look smaller.
#>     Do: Cap the values at a limit fixed before the test, or use a
#>       family that fits them.
#>     Read: vignette("skewed-outcomes")
#> 
#> i best2_message_small_arm
#>     Means: There are so few rows that the answer leans on the prior.
#>     Do: Collect more rows, or say what difference you could believe in
#>       with best_priors().
#>     Read: vignette("for-statisticians")
#> 
#> i best2_message_lognormal_rows
#>     Means: The mean of lognormal values depends on the spread of their
#>       logs, and so few rows leave room for a very large one. The
#>       interval can reach values that no row is near.
#>     Do: Compare the medians (ratio_medians in the draws), or collect
#>       more rows.
#>     Read: vignette("skewed-outcomes")
#> 
#> i best2_message_count_widened
#>     Means: The counts vary more than the model allows, so the fit uses
#>       the spread of the data.
#>     Do: If a few units have most of the events, look at them. With
#>       fewer than 200 units per arm the interval can still be too
#>       narrow.
#>     Read: vignette("skewed-outcomes")
#> 
#> i best2_message_count_too_wide
#>     Means: The counts vary less than the model says, and the interval
#>       is wider than it needs to be.
#>     Do: Use family = "mean" for a narrower one.
#>     Read: vignette("skewed-outcomes")
#> 
#> i best2_message_few_discordant
#>     Means: Few units have different values in the two arms, and only
#>       they inform the difference.
#>     Do: Read the interval as wide on purpose; more units, or units on
#>       which the arms disagree more often, narrow it.
#>     Read: ?best_fit
#> 
#> i best2_message_missing_covariate
#>     Means: Some rows have no value of a covariate. They take the mean
#>       and a column that marks them.
#>     Do: Nothing, if the values were missing before the assignment.
#>     Read: ?best_fit
#> 
#> i best2_message_two_stage
#>     Means: With many rows the slopes are estimated first and the groups
#>       after.
#>     Do: Nothing. The error of the slopes is in the result.
#>     Read: vignette("model")
#> 
#> i best2_message_linear_probability
#>     Means: Conversions with covariates use a model of the means, as
#>       CUPED does.
#>     Do: Nothing in a large test. In a small one fit without covariates.
#>     Read: vignette("model")
#> 
#> i best2_message_linear_count
#>     Means: Counts with covariates use a model of the means, as CUPED
#>       does.
#>     Do: Nothing in a large test. In a small one fit without covariates.
#>     Read: vignette("model")
#> 
#> i best2_message_linear_hurdle
#>     Means: Revenue with covariates uses a model of the means, as CUPED
#>       does.
#>     Do: Nothing in a large test. In a small one fit without covariates.
#>     Read: vignette("model")
#> 
#> i best2_message_decision_unstable
#>     Means: The probability is so close to the limit that another run of
#>       the sampler could change the decision.
#>     Do: Refit with best_sampler("precise"). If the note comes back it
#>       is a close call: report the probability next to the decision.
#>     Read: ?best_decide
#> 
#> i best2_message_equivalence_unreachable
#>     Means: The interval is wider than the ROPE, so the data can't show
#>       that the groups are equal.
#>     Do: Say "we don't know yet" and not "there is no effect".
#>     Read: vignette("reading-results")
#> 
#> i best2_message_no_decision
#>     Means: The report has no decision rule, so each reader will use a
#>       different one.
#>     Do: Run best_decide() and give its result to best_report().
#>     Read: ?best_report
#> 
#> i best2_message_scaling_first_look
#>     Means: Without a baseline the prior takes its scale from the first
#>       look.
#>     Do: Give the outcome from before the test as `baseline`.
#>     Read: ?best_plan
#> 
#> i best2_message_monitor_time
#>     Means: This run will take a while.
#>     Do: Nothing.
#>     Read: ?best_monitor
#> 
#> i best2_message_time
#>     Means: This run will take a while.
#>     Do: Wait, or use fewer simulations with n_sims.
#>     Read: ?best_power
#> 
#> i best2_message_small_reference
#>     Means: The reference is close to zero, so a lift in percent is huge
#>       and jumps with each new row.
#>     Do: Read the difference in the units of the outcome.
#>     Read: ?best_effects
#> 
#> i best2_message_denominator_moved
#>     Means: The change moved the number of sessions, so revenue per
#>       session can rise while revenue falls.
#>     Do: Compare the numerator per user first.
#>     Read: ?best_ratio
#> 
#> i best2_message_infinite_sd
#>     Means: The tails are so heavy that the SD has no finite value.
#>     Do: Read the probability of superiority. d_scale isn't comparable
#>       to Cohen's d.
#>     Read: ?best_effects
#> 
#> i best2_message_small_yuen
#>     Means: The classical comparison is not reliable with so few rows.
#>     Do: Read the Bayesian interval.
#>     Read: ?best_frequentist
#> 
#> i best2_message_shift_small_n
#>     Means: There are too few rows to compare the tails of the groups.
#>     Do: Read the middle quantiles only.
#>     Read: ?best_quantile_effects
#> 
#> i best2_message_lower_bound
#>     Means: The number is a lower limit of the true one.
#>     Do: Read it as "at least".
#>     Read: ?best_effects
#> 
#> i best2_message_demand_rises
#>     Means: More people bought at a higher price than at a lower one.
#>     Do: Check how the prices were assigned.
#>     Read: ?best_price
#> 
#> i best2_message_empty_blocks
#>     Means: Some blocks of the switchback had no events.
#>     Do: Use longer blocks if there are many of them.
#>     Read: ?best_switchback
#> 
#> i best2_message_powerscale_uniform
#>     Means: This check can't see the effect of a flat prior.
#>     Do: Use best_sensitivity(method = "refit").
#>     Read: ?best_sensitivity
#> 
#> i best2_message_powerscale_unreliable
#>     Means: The quick check of the prior is not reliable for this fit.
#>     Do: Use best_sensitivity(method = "refit").
#>     Read: ?best_sensitivity
#> 
#> i best2_message_few_tests
#>     Means: With so few tests the spread of the true effects is nearly a
#>       guess.
#>     Do: Use it as a careful correction, and keep adding tests with
#>       best_registry_add().
#>     Read: ?best_shrink
#> 
#> i best2_message_robust_known_se
#>     Means: These intervals trust the standard errors of small tests too
#>       much.
#>     Do: Read `lower` and `upper`, which use the degrees of freedom.
#>     Read: ?best_shrink
#> 
#> i best2_message_loo_skipped
#>     Means: The check of single rows takes too long with this much data.
#>     Do: Run it on a sample of rows.
#>     Read: ?best_check
#> 
```
