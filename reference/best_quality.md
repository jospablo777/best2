# Score the quality of an experiment

Checks an experiment at its three stages from the objects best2 already
keeps: the design (the plan), the execution (the fit) and the decision.
Each row is `"ok"`, `"warning"` or `"confirm"` (something only you can
check), and the score is the share of checkable rows that are ok. Scores
stored with each result in a registry track the quality of a whole
program of experiments over time.

## Usage

``` r
best_quality(plan = NULL, fit = NULL, decision = NULL, power = 0.8)
```

## Arguments

- plan:

  A plan from
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
  or `NULL` when the test had none.

- fit:

  A fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
  or `NULL` before the data.

- decision:

  A decision from
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
  or `NULL` before it.

- power:

  Power below which the design is flagged, for effects of twice the ROPE
  limit in the better direction.

## Value

A tibble of class `best2_quality` with columns `stage`, `check`,
`status` and `detail`, and the score as the attribute `"score"`.

## Details

The three stages follow Booking.com, where the quality of the decisions,
and not the number of tests, is the main measure of the experimentation
platform (Perrin et al., 2021). The score measures how well the process
was followed; that a higher score brings better decisions is sensible
but not proven. A test of its own process found that telling
experimenters their test was underpowered after one week of runtime
raised the share of sufficiently powered tests by 10 points (Mueller,
2024, table 1). The power row here gives the same alert before the test
starts.

## References

Mueller, M. J. I. (2024). *Meta-experiments: Improving experimentation
through experimentation*. arXiv.
[doi:10.48550/arXiv.2406.16629](https://doi.org/10.48550/arXiv.2406.16629)

Perrin, C., Mueller, M., & Vermeer, L. (2021, May 12). [Why we use
experimentation quality as the main KPI for our experimentation
platform](https://medium.com/booking-product/why-we-use-experimentation-quality-as-the-main-kpi-for-our-experimentation-platform-f4c1ce381b81).
*Booking Product blog*.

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
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md),
[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
plan <- best_plan(minutes, arm,
  reference = "old", rope = 0.25, n = 400,
  sd = 1.2
)
best_quality(plan)
#> Quality score 100%: 3 of 3 checks ok, 1 for you to confirm.
#> 
#> Design
#> ✔ ok      A plan was fixed before the data
#>           Plan 94999ab5, created 2026-12-28 07:31:13 UTC, with ROPE [-0.25,
#>           0.25] and 1 look.
#> ✔ ok      Power for effects that matter
#>           Ships an effect of 0.5 (twice the ROPE limit) with probability 90%.
#> ✔ ok      False ships with no effect
#>           With no effect the plan ships in <1% of tests.
#> ? confirm Guardrail metrics named
#>           No guardrails in the plan; confirm that no metric must be
#>           protected.
```
