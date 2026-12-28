# One row per unit from event data

The model of
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
treats each row as an independent observation, which holds only for the
unit that was randomized, usually the user. Data logged per session, per
page view or per order have many rows per user, and treating them as
independent understates the uncertainty. `best_aggregate()` sums each
outcome over each unit's rows and counts the rows, so every unit becomes
one row. Analyse a per-unit total, such as revenue per user, with
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md);
analyse a ratio over events, such as revenue per session, with
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
giving it the summed outcome and the count of rows (Deng et al., 2018,
sec. 3). A summed count of events, such as errors, goes to
`best_fit(family = "count", exposure = rows)`, which compares events per
session.

## Usage

``` r
best_aggregate(data, unit, group, ..., rows = "rows")
```

## Arguments

- data:

  A data frame with one row per event.

- unit:

  Column with the identifier of the randomized unit.

- group:

  Column with the arm of each row.

- ...:

  Numeric columns to sum per unit, as a tidy selection.

- rows:

  Name of the column that counts each unit's rows. Default `"rows"`.

## Value

A tibble with one row per unit: the unit, its arm, the count of rows,
and the sum of each selected column.

## Details

A unit found in more than one arm is an error: its assignment changed,
and its rows can't be given to either arm.
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
finds such units first.

## References

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
metric analytics: A practical guide with novel ideas. In *Proceedings of
the 24th ACM SIGKDD International Conference on Knowledge Discovery &
Data Mining* (pp. 233-242).
[doi:10.1145/3219819.3219919](https://doi.org/10.1145/3219819.3219919)

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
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
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
sessions <- data.frame(
  user = c(1, 1, 2, 3, 3, 3),
  arm = c("old", "old", "new", "old", "old", "old"),
  revenue = c(0, 12, 5, 0, 0, 30)
)
users <- best_aggregate(sessions, user, arm, revenue)
users
#> # A tibble: 3 × 4
#>    user arm    rows revenue
#>   <dbl> <chr> <dbl>   <dbl>
#> 1     1 old       2      12
#> 2     2 new       1       5
#> 3     3 old       3      30
# Revenue per session, with the session count as the denominator:
# best_ratio(users, revenue, rows, arm)
```
