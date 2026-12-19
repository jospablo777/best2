# Candidate regions of practical equivalence

The ROPE is the range of differences too small to matter. It must come
from the consequences of the decision and be fixed before the data are
seen (Kruschke, 2018). `best_rope()` turns what you know into
candidates, each with the sentence that explains it, so the choice and
its origin can go into the plan and the report.

## Usage

``` r
best_rope(baseline = NULL, cost = NULL, margin = NULL, past = NULL, n = NULL)
```

## Arguments

- baseline:

  Outcome values from before the experiment, for the mean and SD.

- cost:

  Cost of the change per unit, in outcome units.

- margin:

  Relative margin, a proportion of the baseline mean.

- past:

  A data frame of earlier experiments with columns `estimate` and
  `std.error`, in outcome units.

- n:

  Planned rows per arm.

## Value

A tibble of class `best2_rope_candidates` with `source`, `lower`,
`upper`, `n_needed` and `meaning`.

## Details

- `cost`: a change that costs `cost` per unit, in outcome units, is
  worth shipping only when it gains more than that (Azevedo et al.,
  2019).

- `margin`: a relative margin, such as 0.01 for 1% of the baseline mean.

- `past`: earlier experiments on the same metric. The candidate is the
  middle half of the distribution of true effects fitted by
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
  so half of past ideas moved the metric by less.

- The fallback, 0.1 baseline SD, is a convention for when nothing else
  is known (Kruschke, 2018, p. 276).

Each candidate gets the smallest number of rows per arm at which a 95%
interval centred on zero fits inside it, n = 2 (1.96 s / m)^2 for a
half-width m and baseline SD s. Below it, equivalence can't be decided
at all, as Linde et al. (2023) found for small samples; with a true
difference other than zero, more rows are needed. With `n`, a ROPE the
experiment can't decide is flagged; the ROPE is never derived from n.

## References

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
[doi:10.1257/pandp.20191003](https://doi.org/10.1257/pandp.20191003)

Kruschke, J. K. (2018). Rejecting or accepting parameter values in
Bayesian estimation. *Advances in Methods and Practices in Psychological
Science, 1*(2), 270-280.
[doi:10.1177/2515245918771304](https://doi.org/10.1177/2515245918771304)

Linde, M., Tendeiro, J. N., Selker, R., Wagenmakers, E.-J., & van
Ravenzwaaij, D. (2023). Decisions about equivalence: A comparison of
TOST, HDI-ROPE, and the Bayes factor. *Psychological Methods, 28*(3),
740-755. [doi:10.1037/met0000402](https://doi.org/10.1037/met0000402)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md),
[`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
baseline <- checkout$minutes_before
best_rope(baseline, cost = 0.2, margin = 0.05, n = 800)
#> Candidate ROPEs
#> 
#> cost      +/-0.2  A gain below 0.2 doesn't pay for the change.
#>           ! Deciding equivalence needs at least 1,159 rows per arm; the plan has 800, so only a difference beyond the ROPE can be decided.
#> margin    +/-0.32  Changes within 5% of the baseline mean (6.35) are too small to matter.
#>           ✔ Deciding equivalence needs at least 453 rows per arm; the plan has 800.
#> fallback  +/-0.25  A tenth of the baseline SD: a convention, for when nothing else is known.
#>           ✔ Deciding equivalence needs at least 742 rows per arm; the plan has 800.
#> 
#> Choose one before the data arrive and give it to best_plan().
```
