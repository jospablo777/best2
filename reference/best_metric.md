# Make a metric trustworthy and sensitive before the test

Heavy tails make a metric both untrustworthy and insensitive: a few
extreme values decide each test, p-values stop behaving, and the noise
they add hides real effects. `best_metric()` tries the usual fixes on
historical data and says which one to fix in the plan. Each candidate is
checked with simulated A/A tests
([`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md))
and compared with the raw metric on the rows it needs to detect the same
relative lift:

## Usage

``` r
best_metric(
  data,
  outcome,
  caps = c(0.999, 0.99, 0.95),
  log = NULL,
  n_sims = 200,
  alpha = 0.05,
  seed = NULL,
  n = NULL,
  power = 0.8
)
```

## Arguments

- data:

  A data frame with one row per unit, from before the test.

- outcome:

  Numeric column with the metric.

- caps:

  Percentiles to cap at, between 0.5 and 1. Default 0.999, 0.99 and
  0.95.

- log:

  Try `log(1 + y)`. `NULL` (default) tries it when every value is zero
  or more.

- n_sims:

  Number of random splits. Default 200 (Mitchell et al., 2020).

- alpha:

  Significance level of the classical test. Default 0.05.

- seed:

  Integer seed for the splits.

- n:

  Optional planned rows per arm. With it, each version gets its minimum
  detectable effect at that size, the smallest true difference a test at
  level `alpha` finds with probability `power`: \\(z\_{1-\alpha/2} +
  z\_{power})\\ s \sqrt{2/n}\\ for SD \\s\\ (Kohavi et al., 2022, sec.
  4, eq. 1), in the version's units and as a share of its mean.

- power:

  Power for the minimum detectable effect. Default 0.8.

## Value

A tibble of class `best2_metric` with one row per candidate:
`candidate`, `lower` and `upper` (the cap limits, `NA` when none),
`mean_shift` (change of the mean as a share of the raw mean),
`rows_relative`, `false_positive_rate`, `binomial_p`, `uniformity_p`,
`causes`, `passes`, `mde` and `mde_relative` (with `n`) and
`recommended`.

## Details

- the raw metric;

- capped at the 99.9th, 99th and 95th percentiles (and the matching
  lower percentiles when the metric takes negative values), the
  winsorizing that Microsoft and others apply to revenue and counts
  (Mitchell et al., 2020);

- `log(1 + y)` when every value is zero or more.

The recommendation is the least aggressive candidate that passes: the
raw metric if it passes, else the highest cap that does. A cap changes
what is estimated, the mean of the capped values, so the shift in the
mean is shown next to the gain, and a log scale estimates a different
quantity altogether. Fix the cap from these data before the test, and
apply it to every row of both arms: caps chosen arm by arm, or after
seeing the result, raised false positives up to 43% (André, 2022, cited
by Kohavi et al., 2022, sec. 6).

## Formulas

With mean \\\bar y_c\\ and SD \\s_c\\ of candidate \\c\\, the rows
needed to detect a lift of a given share of the mean grow with the
squared coefficient of variation, so relative to the raw metric
\$\$\mathrm{rows}\_c = \frac{(s_c/\bar y_c)^2}{(s\_{\mathrm{raw}}/\bar
y\_{\mathrm{raw}})^2},\$\$ assuming the change moves each candidate by
the same share. It is `NA` for the log scale, whose lifts are not shares
of the mean. A cap at percentile \\p\\ replaces values above the \\p\\
quantile \\q_p\\ of all rows by \\q_p\\, and with negative values those
below \\q\_{1-p}\\ by \\q\_{1-p}\\. A candidate passes when the binomial
test of its A/A false positive rate and the Kolmogorov-Smirnov test of
uniform p-values both give p of at least 0.01 and no single or pair of
values holds most of its spread.

## References

André, Q. (2022). Outlier exclusion procedures must be blind to the
researcher's hypothesis. *Journal of Experimental Psychology: General,
151*(1), 213-223.
[doi:10.1037/xge0001069](https://doi.org/10.1037/xge0001069)

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
[doi:10.1145/3534678.3539160](https://doi.org/10.1145/3534678.3539160)

Mitchell, C., Drake, A., Litz, J., & Vaz, G. (2020, October 21).
p-Values for your p-values: Validating metric trustworthiness by
simulated A/A tests. *Microsoft Research blog, Experimentation
Platform*.
<https://www.microsoft.com/en-us/research/articles/p-values-for-your-p-values-validating-metric-trustworthiness-by-simulated-a-a-tests/>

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
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md),
[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# Revenue per visitor: most visitors buy nothing, a few spend a lot
set.seed(1)
visits <- data.frame(
  revenue = c(rep(0, 4500), stats::rlnorm(500, 3, 1.5))
)
best_metric(visits, revenue, n_sims = 100, seed = 1)
#> Versions of revenue checked with simulated A/A tests (5,000 rows)
#> 
#>   ✖ raw: 1% false positives
#>   ✔ capped at 99.9th percentile: 8% false positives, needs 25% of the rows, mean moved -17.1%  <- recommended
#>   ✔ capped at 99th percentile: 5% false positives, needs 12% of the rows, mean moved -42.2%
#>   ✔ capped at 95th percentile: 7% false positives, needs 6% of the rows, mean moved -80.8%
#>   ✔ log(1 + y): 7% false positives
#> 
#> Rows: needed for the same relative lift as the raw metric. Mean moved: what a cap changes in the quantity estimated.
#> 
#> Fix the cap now and apply it to every row of both arms: values above 682.6 become that limit. Never choose it after seeing the result.
```
