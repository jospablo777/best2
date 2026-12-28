# Check the data before reading any effect

A broken assignment biases every estimate, and no model can repair it.
`best_check_data()` runs the checks that come before the analysis:

## Usage

``` r
best_check_data(
  data,
  group,
  allocation = NULL,
  unit = NULL,
  segments = NULL,
  time = NULL,
  covariates = NULL,
  trigger = NULL,
  outcome = NULL
)
```

## Arguments

- data:

  A data frame with one row per unit, or several when `unit` says who
  they belong to.

- group:

  Column with the arm of each row.

- allocation:

  Planned share of each arm, in the order of the arms (sorted, or factor
  levels). `NULL` (default) expects equal shares.

- unit:

  Optional column with the unit identifier, such as a user id.

- segments:

  Optional columns to repeat the sample ratio test in, as a tidy
  selection.

- time:

  Optional column with the time of each row; the sample ratio test is
  repeated by day (dates and times) or by value.

- covariates:

  Optional numeric columns measured before assignment, as a tidy
  selection.

- trigger:

  Optional logical column: whether each unit was triggered, that is,
  reached the part of the product that changed.

- outcome:

  Optional numeric column with the metric of the test, to compare the
  units that were not triggered. Needs `trigger`.

## Value

A tibble of class `best2_data_check` with `check`, `status` (`"ok"` or
`"warning"`), `detail` and `value`. The attribute `counts` holds the
observed and expected counts of each arm, and `segments` the sample
ratio test of each segment.

## Details

- **Sample ratio.** One chi-square test of the arm sizes against the
  planned shares over all arms, with the observed and expected counts.
  With `segments`, the same test in each segment, with
  Benjamini-Hochberg adjusted p-values: a mismatch in one segment points
  to a cause in that segment, such as an old browser the treatment does
  not support; with `time`, in each period, where a mismatch on the
  first day only points to caching or a late start (Fabijan et al.,
  2019, sec. 6, rules 2, 3 and 8). With `unit`, it counts units and not
  rows: a change that brings people back adds rows to its arm, and that
  is not a mismatch.

- **Units.** With `unit`, units found in more than one arm (the
  assignment changed for them) and units with more than one row in an
  arm (the model expects one row per unit; aggregate first).

- **Trigger.** With `trigger`, a logical column marking the units that
  reached the changed part of the product (in the reference arm, those
  that would have), the share triggered must be the same in every arm,
  and the sample ratio is tested again among the triggered units. A
  mismatch only among them points to the trigger condition or its
  logging (Fabijan et al., 2019, sec. 6, rule 1). With `outcome` as
  well, the units that were not triggered are compared between the arms:
  they never saw the change, so they must look like an A/A test. A
  difference among them, flagged at p below 0.01, means that the trigger
  misses users the change reached, that the logging differs, or that
  users influence each other, and the triggered analysis can't be
  trusted (Machmouchi & Gupta, 2021, the "triggered-complement"
  analysis).

- **Balance.** With `covariates`, measured before assignment, the
  standardized difference of each between the arms and Welch's test,
  adjusted by Benjamini-Hochberg. Random assignment makes small
  differences common; a difference flagged at adjusted p below 0.001
  points to an assignment that depends on the covariate.

## Formulas

With \\n_k\\ rows in arm \\k\\, \\N = \sum_k n_k\\ and planned shares
\\\pi_k\\, the sample ratio statistic is \\\sum_k (n_k - N\pi_k)^2 /
(N\pi_k)\\, chi-square with \\K - 1\\ degrees of freedom, and a mismatch
is flagged below p = 0.001. The standardized difference of a covariate
between the reference and arm \\k\\ is \\(\bar x_k - \bar x_1) /
\sqrt{(s_1^2 + s_k^2)/2}\\. Benjamini-Hochberg adjusted p-values are
\\\min\_{j \ge i} \min(1, m\\ p\_{(j)}/j)\\ for the \\i\\-th smallest of
\\m\\ p-values (Benjamini & Hochberg, 1995).

## References

Benjamini, Y., & Hochberg, Y. (1995). Controlling the false discovery
rate: A practical and powerful approach to multiple testing. *Journal of
the Royal Statistical Society: Series B, 57*(1), 289-300.
[doi:10.1111/j.2517-6161.1995.tb02031.x](https://doi.org/10.1111/j.2517-6161.1995.tb02031.x)

Fabijan, A., Gupchup, J., Gupta, S., Omhover, J., Qin, W., Vermeer, L.,
& Dmitriev, P. (2019). Diagnosing sample ratio mismatch in online
controlled experiments: A taxonomy and rules of thumb for practitioners.
In *Proceedings of the 25th ACM SIGKDD International Conference on
Knowledge Discovery & Data Mining* (pp. 2156-2164).
[doi:10.1145/3292500.3330722](https://doi.org/10.1145/3292500.3330722)

Machmouchi, W., & Gupta, S. (2021). *Patterns of trustworthy
experimentation: Post-experiment stage*. Microsoft Experimentation
Platform.
<https://www.microsoft.com/en-us/research/articles/patterns-of-trustworthy-experimentation-post-experiment-stage/>

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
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
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
best_check_data(checkout, arm, covariates = minutes_before)
#> The data pass the checks before analysis.
#> 
#>   ✔ Sample ratio: old 800 (expected 800), new 800 (expected 800); p = 1.
#>   ✔ Balance: largest standardized difference -0.018 (minutes_before, new).

# A user who switched arms, and a mismatch in one segment
visits <- data.frame(
  user = c(1:1000, 5),
  arm = c(rep(c("A", "B"), 500), "B"),
  device = rep(c("phone", "desktop"), length.out = 1001)
)
best_check_data(visits, arm, unit = user, segments = device)
#> 2 checks failed: find the cause before reading any effect.
#> 
#>   ✔ Sample ratio by user: A 500 (expected 500), B 501 (expected 500); p = 0.97.
#>   ✖ Sample ratio by segment: mismatch in 2 of 2 values of device. Widespread,
#>     so the cause is likely systemic.
#>   ✖ 1 user value is in more than one arm (<1%), for example 5. The assignment
#>     changed for them; drop them, or find why.
#>   ✔ Each user has one row in its arm.
```
