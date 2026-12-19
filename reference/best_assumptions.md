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
  dominate.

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
  6.2), how much the true effects vary, a normal-looking ensemble when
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

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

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
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md),
[`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md),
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
#>           Plan created 2026-12-19 05:02:12 UTC. Changing them after seeing
#>           results voids the error rates.
#> ? confirm Arms keep their planned shares at every look.
#>           No allocation in the plan, so looks don't test the arm sizes.
#>           See: best_plan(allocation = )
#> ? confirm Every row adds the same information: the outcome's spread and the effect stay the same over the experiment.
#>           Novelty or learning effects change the effect with time. The status
#>           warns when estimates drift across looks.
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
#>           2.5. The rules treat the posterior probability as the z
#>           statistic's; that holds when the first is well below the second.
#> ✔ ok      The scale of the priors does not move with the data.
#>           Fixed in the plan from the baseline.
```
