# Check the assumptions behind a result

Lists what a result takes for granted, checks each assumption the data
or the object can speak to, and marks the rest for you to confirm. Each
row has a status: `"ok"`, `"warning"` (the check found a problem) or
`"confirm"` (only you can know, such as how units were assigned).

## Usage

``` r
best_assumptions(x, ...)
```

## Arguments

- x:

  A fit, plan, status or shrinkage result.

- ...:

  Not used.

## Value

A tibble of class `best2_assumptions` with `assumption`, `status`,
`detail` and `source`.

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
  not shrunk already, and enough experiments to fit the tails.

## References

Pocock, S. J. (1977). Group sequential methods in the design and
analysis of clinical trials. *Biometrika, 64*(2), 191-199.
[doi:10.1093/biomet/64.2.191](https://doi.org/10.1093/biomet/64.2.191)

## See also

Other checks:
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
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
#> ? confirm The plan, the ROPE and the rules were fixed before the data.
#>           Plan created 2026-12-18 07:13:59 UTC. Changing them after seeing
#>           results voids the error rates.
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
#> ? confirm Arms keep their planned shares at every look.
#>           No allocation in the plan, so looks don't test the arm sizes.
#> ? confirm Every row adds the same information: the outcome's spread and the effect stay the same over the experiment.
#>           Novelty or learning effects change the effect with time. The status
#>           warns when estimates drift across looks.
#> 
#> 0 warnings, 3 to confirm.
```
