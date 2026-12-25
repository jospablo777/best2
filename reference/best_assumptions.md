# Check the assumptions behind a result

Lists what a result takes for granted, checks each assumption the data
or the object can speak to, and marks the rest for you to confirm. Each
row has a status: `"ok"`, `"warning"` (the check found a problem) or
`"confirm"` (only you can know, such as how units were assigned). A
warning says what to do about it (`fix`) and where to look (`see`): the
chart, check or vignette that shows the problem. The print starts with a
count of each status and lists the warnings first.

## Usage

``` r
best_assumptions(x, ...)

# S3 method for class 'best2_fit'
best_assumptions(x, data = NULL, cluster = NULL, ...)
```

## Arguments

- x:

  A fit, plan, status, shrinkage result, decision, power result or set
  of priors.

- ...:

  For a
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result, optional vectors with one value per experiment, in the order
  given to
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
  that turn questions into checks: `shipped` (logical: whether it
  launched), `time` (when it ended), `program` (team or product area)
  and `metric` (the metric's name). Not used otherwise.

- data:

  For a fit, the data it was fitted to. With it the covariates are
  compared between the arms, and `cluster` can be given.

- cluster:

  For a fit, the column of `data` that says which rows belong together,
  such as the user, the store or the day. Rows that resemble each other
  hold less information than their number says. The variance of the
  difference is then compared with that of independent rows, and a
  warning says how much wider the interval should be.

## Value

A tibble of class `best2_assumptions` with `assumption`, `status`,
`detail`, `fix`, `see` and `source`.

## Details

- For a fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md):
  independent rows, random assignment, a measured (not ordinal) outcome
  without large point masses, symmetric arms with similar tails (the
  arms share `nu`), covariates measured before assignment, no
  interference between arms, convergence and a prior that the data
  dominate, with the number of rows that it is worth (Morita et al.,
  2008). Give `data` and `cluster` to test whether the rows are
  independent.

- For a plan from
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md):
  decisions fixed before the data, a fixed maximum size, estimates close
  to normal at each look (the boundaries come from the normal
  distribution; Pocock, 1977, checked this down to 5 rows per arm and
  look), a prior weak next to the data at the first look (so the
  posterior probability matches the z statistic the boundaries are set
  on), the planned allocation, and several guardrails.

- For a status from
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md):
  the checks of that look (arm shares, drift of the estimate) and the
  assumptions of its fit. Run it on the plan for the assumptions of the
  design.

- For a result of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md):
  independent estimates on one scale, normal with known standard errors,
  not shrunk already, experiments that belong together, true effects
  that do not depend on the standard errors (Koenker & Gu, 2026, sec.
  6.2), standard errors that are not too large (Efron, 2010, ch. 6), how
  much the true effects vary, a normal-looking ensemble when
  `effects = "normal"`, and enough experiments for the chosen
  distribution.

- For a decision from
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md):
  a ROPE and costs fixed before the data, plus the assumptions of its
  fit.

- For a power result from
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md):
  the guesses it rests on (the true difference, the spread and the arm
  sizes) and its Monte Carlo error.

- For priors from
  [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md):
  priors chosen before seeing the outcome, a scale taken from data that
  do not include the test, and past experiments like the new one when
  the prior comes from them.

## References

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
metric analytics: A practical guide with novel ideas. *KDD '18*,
233-242.
[doi:10.1145/3219819.3219919](https://doi.org/10.1145/3219819.3219919)

Efron, B. (2010). *Large-scale inference: Empirical Bayes methods for
estimation, testing, and prediction*. Cambridge University Press.
[doi:10.1017/CBO9780511761362](https://doi.org/10.1017/CBO9780511761362)

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Morita, S., Thall, P. F., & Müller, P. (2008). Determining the effective
sample size of a parametric prior. *Biometrics, 64*(2), 595-602.
[doi:10.1111/j.1541-0420.2007.00888.x](https://doi.org/10.1111/j.1541-0420.2007.00888.x)

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures
for A/B testing: An overview. *arXiv*.
[doi:10.48550/arXiv.2608.12949](https://doi.org/10.48550/arXiv.2608.12949)

Spotify Engineering (2026). Why Spotify is not using Bayesian A/B
testing.
<https://engineering.atspotify.com/2026/9/why-spotify-is-not-using-bayesian-a-b-testing/>

Pocock, S. J. (1977). Group sequential methods in the design and
analysis of clinical trials. *Biometrika, 64*(2), 191-199.
[doi:10.1093/biomet/64.2.191](https://doi.org/10.1093/biomet/64.2.191)

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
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
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
plan <- best_plan(
  minutes, arm,
  reference = "old", rope = 0.25, n = 800, better = "lower",
  looks = best_looks(4), baseline = checkout$minutes_before
)
best_assumptions(plan)
#> 4 hold, 0 need attention, 3 for you to confirm
#> 
#> ? confirm The plan, the ROPE and the rules were fixed before the data.
#>           Plan created 2026-12-25 10:39:27 UTC. Changing them after seeing
#>           results voids the error rates.
#> ? confirm Arms keep their planned shares at every look.
#>           No allocation in the plan, so looks don't test the arm sizes.
#>           See: best_plan(allocation = )
#> ? confirm Every row adds the same information: the outcome's spread and the effect stay the same over the experiment.
#>           Novelty or learning effects change the effect with time. From the
#>           second look on, the status tests it.
#> ✔ ok      The largest number of rows is fixed.
#>           800 rows per arm. Looks may move or be skipped; extending the
#>           experiment beyond this size raises the error rate.
#> ✔ ok      The estimate at each look is close to normal.
#>           The rules come from the normal distribution. Pocock checked them
#>           with unknown variance down to 5 rows per arm between looks; this
#>           plan adds at least 200. Heavy tails need more rows;
#>           validation/plans.R measures the error rates of the t model.
#> ✔ ok      The prior is weak next to the data at the first look.
#>           Standard error at the first look: 0.25; prior SD of the difference:
#>           6.1. The rules treat the posterior probability as the z
#>           statistic's; that holds when the first is well below the second.
#> ✔ ok      The scale of the priors does not move with the data.
#>           Fixed in the plan from the baseline.
# \donttest{
# Three sessions per user, analysed as if they were nine hundred users.
set.seed(1)
users <- data.frame(user = 1:300, page = rep(c("old", "new"), 150))
users$taste <- rnorm(300)
sessions <- users[rep(1:300, each = 3), ]
sessions$minutes <- 10 + sessions$taste + rnorm(900)
fit <- best_fit(sessions, minutes, page, reference = "old", seed = 1)
#> Warning: The rows are not independent: `user` repeats, and its rows are alike.
#> ✖ Each value of `user` has 3 rows on average, all in one group. The intervals
#>   should be about 1.4 times as wide.
#> ℹ Fit one row per `user`: `best_aggregate()` adds them up, and `best_ratio()`
#>   compares a ratio such as revenue per session.
best_assumptions(fit, data = sessions, cluster = user)
#> 8 hold, 1 needs attention, 2 for you to confirm
#> 
#> ! warn    Rows are independent: each unit appears once.
#>           900 rows of 300 values of user. The variance of the difference is
#>           1.9 times that of independent rows. Rows of the same user are
#>           alike, so the interval should be 1.4 times as wide.
#>           What to do: Fit one row per user. best_aggregate(data, user, page,
#>           minutes) adds the rows up, and best_ratio() compares a ratio such
#>           as revenue per session.
#>           See: best_check_data(data, group, unit = )
#> ? confirm Units were assigned to the arms at random, in the planned shares.
#>           Give the planned shares as best_fit(allocation = ) to test the arm
#>           sizes against them.
#> ? confirm Units in one arm don't change the outcomes of the other arm.
#>           Shared resources, markets or social contact between arms bias the
#>           difference (interference).
#> ✔ ok      The outcome is a measurement, not an ordinal rating.
#>           The outcome takes many values, or values that are no rating scale.
#> ✔ ok      No single value holds a large share of an arm.
#>           The most common value holds <1% of old.
#> ✔ ok      Each arm is symmetric around its center.
#>           The largest quantile skewness (0 when symmetric) is -0.03, in new.
#> ✔ ok      The arms have tails of similar weight (they share nu).
#>           Tail-to-middle spread ratios (2.4 for normal data): old 2.3, new
#>           2.2.
#> ✔ ok      The arms may differ in spread.
#>           The model has a scale for each arm, so unequal spread is part of
#>           the model.
#> ✔ ok      The sampler converged.
#>           R-hat below 1.01 and bulk and tail ESS of at least 400.
#> ✔ ok      The prior on the difference is light next to the data.
#>           The prior counts as less than 1 row per arm against 450 in the
#>           smallest arm.
#> ✔ ok      The data, not the prior, decide the difference.
#>           The data dominate the prior for the difference; the prior matters
#>           for nu, which is ancillary.
# }
```
