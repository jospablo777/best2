# Check that the effect is stable over the test

An effect measured over two weeks is an average over those weeks. If it
was large on the first days and faded, as new features often do while
users explore them, or if it changes with the day of the week, the
average says little about the months after launch.
`best_check_stability()` estimates the difference in each period of the
test and checks whether the periods agree:

## Usage

``` r
best_check_stability(data, outcome, group, time, period = c("day", "week"))
```

## Arguments

- data:

  A data frame with one row per unit.

- outcome:

  Numeric column with the outcome.

- group:

  Column with the arm of each row; the first level, or the first value
  in sorted order, is the reference.

- time:

  Column with the time of each row: a date, a date-time, or a number
  such as the day of the test.

- period:

  `"day"` (default) or `"week"` for dates and date-times. Numbers are
  used as they are.

## Value

A tibble of class `best2_stability` with one row per period: `period`,
`rows`, `estimate`, `std_error`, `lower` and `upper` (95%). The
attribute `checks` holds the heterogeneity, trend, halves and duration
checks, each with a status and a sentence.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the estimate of each period.

## Details

- **Heterogeneity.** Cochran's Q test of equal effects across periods,
  and \\I^2\\, the share of the spread of period estimates beyond chance
  (Cochran, 1954; Higgins & Thompson, 2002).

- **Trend.** Kendall's (1938) tau between period and effect, at the 1%
  level, so that all the checks together seldom ring on a healthy test.
  A steady decline points to novelty that is wearing off, a steady rise
  to users learning the change.

- **Halves.** Whether the estimates of the first and second halves of
  the periods differ, by a z test at the 1% level.

- **Duration.** Fewer than 7 days leave weekly cycles out of the
  average.

Each period is compared with Welch's test of the means, so the check
needs no model fit and runs in a moment on large data.

## Formulas

With estimates \\d_j\\ and standard errors \\s_j\\ for the \\J\\
periods, weights \\w_j = 1/s_j^2\\ and the weighted mean \\\bar d\\,
\$\$Q = \sum_j w_j (d_j - \bar d)^2 \sim \chi^2\_{J - 1}, \qquad I^2 =
\max\left(0, \frac{Q - (J - 1)}{Q}\right)\$\$ (Cochran, 1954; Higgins &
Thompson, 2002, sec. 3).

## References

Cochran, W. G. (1954). The combination of estimates from different
experiments. *Biometrics, 10*(1), 101-129.
[doi:10.2307/3001666](https://doi.org/10.2307/3001666)

Higgins, J. P. T., & Thompson, S. G. (2002). Quantifying heterogeneity
in a meta-analysis. *Statistics in Medicine, 21*(11), 1539-1558.
[doi:10.1002/sim.1186](https://doi.org/10.1002/sim.1186)

Kendall, M. G. (1938). A new measure of rank correlation. *Biometrika,
30*(1-2), 81-93. [doi:10.2307/2332226](https://doi.org/10.2307/2332226)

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
set.seed(1)
days <- rep(1:14, each = 200)
arm <- rep(c("old", "new"), length.out = length(days))
# An effect that fades as users get used to the new page
minutes <- 10 - (arm == "new") * 1.5 * exp(-days / 4) + rnorm(length(days))
novelty <- data.frame(day = days, arm = arm, minutes = minutes)
stability <- best_check_stability(novelty, minutes, arm, day)
stability
#> minutes: old minus new in 14 periods. The effect changed.
#> 
#>   ✖ Periods disagree: Q = 102.9 on 13 degrees of freedom (p = 4.6e-16), I^2 = 87%. The effect changed during the test, so its average may not last.
#>   ✖ Trend over the periods: Kendall's tau -0.67 (p = 0.00045). The difference fell steadily: novelty or learning, so the last periods say more about the long run than the average does.
#>   ✖ Second half 0.0516, first half 0.631 (p = 7.7e-14 for the change). The effect moved between the halves.
#> 
#> # A tibble: 14 × 6
#>    period  rows estimate std_error   lower upper
#>    <chr>  <int>    <dbl>     <dbl>   <dbl> <dbl>
#>  1 1        200   1.24       0.132  0.983  1.50 
#>  2 2        200   0.757      0.143  0.477  1.04 
#>  3 3        200   0.579      0.151  0.282  0.875
#>  4 4        200   0.603      0.155  0.300  0.906
#>  5 5        200   0.428      0.152  0.131  0.725
#>  6 6        200   0.497      0.142  0.218  0.777
#>  7 7        200   0.185      0.141 -0.0917 0.462
#>  8 8        200   0.159      0.148 -0.132  0.450
#>  9 9        200  -0.0832     0.153 -0.383  0.217
#> 10 10       200  -0.154      0.149 -0.446  0.139
#> 11 11       200   0.156      0.153 -0.144  0.455
#> 12 12       200  -0.0692     0.140 -0.343  0.204
#> 13 13       200  -0.0742     0.138 -0.345  0.197
#> 14 14       200   0.416      0.141  0.140  0.691
autoplot(stability)
```
