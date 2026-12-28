# Simulated A/A tests on your own data

Before an A/B test, check that the metric behaves when there is no
effect. `best_aa()` splits historical data (or the control arm of a past
test) into two random arms many times, runs the test on each split, and
checks what must hold when the arms are the same: tests come out
significant at the rate `alpha`, and p-values are spread evenly between
0 and 1. A metric that fails is a metric whose A/B results can't be
trusted as they are. Microsoft found 10% to 15% of metrics failing such
checks in a typical product (Mitchell et al., 2020), and Twitch runs
them before experiments on skewed metrics (Sherman & Singh, 2021).

## Usage

``` r
best_aa(
  data,
  outcome,
  n_sims = 200,
  split = 0.5,
  alpha = 0.05,
  method = c("welch", "model"),
  rope = NULL,
  seed = NULL
)
```

## Arguments

- data:

  A data frame with one row per unit, from before the test.

- outcome:

  Numeric column with the metric.

- n_sims:

  Number of random splits. Default 200 (Mitchell et al., 2020).

- split:

  Share of rows in the second arm. Default 0.5.

- alpha:

  Significance level of the classical test. Default 0.05.

- method:

  `"welch"` (default) runs Welch's t test on each split, in a fraction
  of a second for most data. `"model"` also fits best2's Student-t model
  and applies
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  with `rope`, which takes a second or more per split; the fits are
  shared out among the cores.

- rope:

  Region of practical equivalence for `method = "model"`.

- seed:

  Integer seed for the splits.

## Value

An object of class `best2_aa`: a list with `sims` (a tibble with one row
per split: `estimate`, `p_value`, and with `method = "model"` the
`decision` and `p_higher`), `false_positive_rate`, its `interval` (95%
HDI), `binomial_p` (against `alpha`), `uniformity_p`
(Kolmogorov-Smirnov), `causes` (a tibble of the causes found) and the
settings.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the p-values against the uniform.

## Details

All the splits use the same rows. Given those rows the splits are
independent, so the binomial and the uniformity tests are valid for one
question: does Welch's test keep its level when *these* rows are
assigned at random? They say nothing about other samples of the same
metric. With light tails that makes no difference: over 120 data sets of
each kind, the rates differed by what independent tests would give. With
a long tail the rate depends on the few largest values of the sample,
and it differed by three to four times as much (`validation/zeros.R`).
There, repeat the check on data of another period.

The data themselves explain most failures, and `best_aa()` names the
cause it finds:

- One value holds most of the spread. Whichever arm it falls in, the
  difference and its standard error both come from that value, so the t
  statistic is near 1 in size and the p-values gather near \\2(1 -
  \Phi(1)) = 0.32\\: tests never fire, and real effects are hidden.

- Two values hold most of the spread: the p-values form two clusters.

- Rare events: few rows differ from the most common value, so the
  p-values take few distinct values.

Capping extreme values, a log scale, or the Student-t model of
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
which gives outliers little weight, are the usual fixes; run `best_aa()`
again on the changed metric. Cap at a percentile of all rows together,
fixed before the test, never within each arm: removing outliers arm by
arm gave false positive rates up to 43% (André, 2022, cited by Kohavi et
al., 2022, sec. 6). `method = "model"` runs best2's own fit and
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
on each split, which checks the rate of false decisions of the rule you
will use.

## Formulas

Each split assigns `round(split * n)` rows, chosen at random, to arm B.
With arm means \\\bar y_A, \bar y_B\\, variances \\s_A^2, s_B^2\\ and
sizes \\n_A, n_B\\, Welch's statistic is \\t = (\bar y_B - \bar
y_A)/\sqrt{s_A^2/n_A + s_B^2/n_B}\\ (Welch, 1947). Under no effect the
p-values are uniform: the Kolmogorov-Smirnov test compares them with the
uniform distribution, and with \\k\\ of \\S\\ splits significant, the
false positive rate has posterior \\\mathrm{Beta}(1 + k, 1 + S - k)\\
under a uniform prior, reported with its 95% HDI, and a binomial test
against `alpha`. The share of the spread held by the largest values is
\\\max_i (y_i - \bar y)^2 / \sum_i (y_i - \bar y)^2\\; when it nears 1,
the value \\v\\ dominates both the difference, about \\\pm v/n\_{arm}\\,
and its standard error, about \\\|v\|/n\_{arm}\\, so \\\|t\| \approx
1\\.

## References

Mitchell, C., Drake, A., Litz, J., & Vaz, G. (2020, October 21).
p-Values for your p-values: Validating metric trustworthiness by
simulated A/A tests. *Microsoft Research blog, Experimentation
Platform*.
<https://www.microsoft.com/en-us/research/articles/p-values-for-your-p-values-validating-metric-trustworthiness-by-simulated-a-a-tests/>

André, Q. (2022). Outlier exclusion procedures must be blind to the
researcher's hypothesis. *Journal of Experimental Psychology: General,
151*(1), 213-223.
[doi:10.1037/xge0001069](https://doi.org/10.1037/xge0001069)

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
[doi:10.1145/3534678.3539160](https://doi.org/10.1145/3534678.3539160)

Sherman, J., & Singh, J. (2021, November 4). Simulated bootstrapped A/A
tests. *Twitch blog*.
<https://blog.twitch.tv/en/2021/11/04/simulated-bootstrapped-aa-tests-1/>

Welch, B. L. (1947). The generalization of "Student's" problem when
several different population variances are involved. *Biometrika,
34*(1-2), 28-35.
[doi:10.1093/biomet/34.1-2.28](https://doi.org/10.1093/biomet/34.1-2.28)

## See also

Other checks:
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
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# Minutes to check out, before the test
aa <- best_aa(checkout, minutes_before, n_sims = 100, seed = 1)
aa
#> Simulated A/A tests of minutes_before: 100 random splits of 1,600 rows
#> 
#>   Significant at 0.05: 4% (95% HDI 1% to 9%), expected 5%; binomial test p = 0.82
#>   Uniform p-values (Kolmogorov-Smirnov): p = 0.38
#>   All the splits use these rows; another sample can behave differently.
#> 
#> ✔ The metric behaves as it should when there is no effect.
autoplot(aa)


# One extreme value: tests never fire
spiky <- data.frame(y = c(stats::rnorm(999), 500))
best_aa(spiky, y, n_sims = 100, seed = 1)
#> Simulated A/A tests of y: 100 random splits of 1,000 rows
#> 
#>   Significant at 0.05: 0% (95% HDI <1% to 3%), expected 5%; binomial test p = 0.01
#>   Uniform p-values (Kolmogorov-Smirnov): p = 1.6e-31
#>   All the splits use these rows; another sample can behave differently.
#> 
#> ! The metric does not behave as it should when there is no effect, so A/B results on it can't be trusted as they are.
#> ! One value holds >99% of the spread, so every split's t statistic is near 1 in size and p-values gather near 0.32. Cap extreme values or use a log scale.
```
