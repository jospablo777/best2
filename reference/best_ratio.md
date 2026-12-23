# Compare a ratio metric between arms

Many A/B metrics are ratios of two sums over the units that were
randomized: revenue per session or clicks per impression, when the unit
is the user and each user has many sessions or impressions. The ratio is
not an average over independent rows, so the usual standard error is
wrong; the delta method gives the right one from the per-unit sums (Deng
et al., 2018, sec. 3.2). `best_ratio()` takes one row per randomized
unit, with the numerator and the denominator summed for that unit, and
reports each arm's ratio, the difference and the relative lift, with the
probability of each ROPE zone and a decision by the rule of
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md).

## Usage

``` r
best_ratio(
  data,
  numerator,
  denominator,
  group,
  reference = NULL,
  rope = NULL,
  better = c("higher", "lower"),
  threshold = defaults$decision_threshold,
  mass = 0.95
)
```

## Arguments

- data:

  A data frame with one row per randomized unit.

- numerator, denominator:

  Numeric columns with each unit's sums, such as revenue and sessions.

- group:

  Column with the arm of each row.

- reference:

  The reference arm; by default the first level, or the first value in
  sorted order.

- rope:

  Region of practical equivalence for the difference of the ratios, one
  positive number or two limits.

- better:

  `"higher"` or `"lower"`.

- threshold:

  Probability a ROPE zone must exceed for a decision.

- mass:

  Probability of the reported intervals.

## Value

A tibble of class `best2_ratio` with one row per treatment: `contrast`,
`reference_ratio`, `treatment_ratio`, `difference`, `lower`, `upper`,
`lift` (relative, with `lift_lower` and `lift_upper`), the ROPE zone
probabilities, `decision` and `denominator_p`, the p-value of the
comparison of the denominators.

## Details

The posterior is the normal one the delta method implies under a flat
prior, so the interval is also the classical confidence interval. Use it
for large tests, where the approximation is accurate (Deng et al., 2018,
table 1); for small ones, aggregate to a per-unit ratio and use
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

A ratio can move because its denominator did: if the new page brings
more sessions and the extra ones are short, clicks per session fall
while every user clicks as much as before. Machmouchi and Gupta (2021)
advise testing the denominator as a metric of its own. `best_ratio()`
does it with Welch's test and says so when the denominators differ at p
below 0.01; read the numerator per unit then.

## Formulas

With \\K\\ units in an arm, numerator sums \\S_i\\ and denominator sums
\\N_i\\, the ratio is \\R = \bar S / \bar N\\ and \$\$\mathrm{Var}(R)
\approx \frac{1}{K \bar N^2}\left(s_S^2 - 2R\\ s\_{SN} + R^2
s_N^2\right),\$\$ with \\s_S^2\\, \\s_N^2\\ and \\s\_{SN}\\ the sample
variances and covariance of the sums (Deng et al., 2018, eq. 6). The
difference \\\Delta = R_t - R_r\\ has variance \\\mathrm{Var}(R_t) +
\mathrm{Var}(R_r)\\, and the relative lift \\R_t / R_r - 1\\ has, on the
log scale, variance \\\mathrm{Var}(R_t)/R_t^2 +
\mathrm{Var}(R_r)/R_r^2\\.

## References

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
metric analytics: A practical guide with novel ideas. In *Proceedings of
the 24th ACM SIGKDD International Conference on Knowledge Discovery &
Data Mining* (pp. 233-242).
[doi:10.1145/3219819.3219919](https://doi.org/10.1145/3219819.3219919)

Machmouchi, W., & Gupta, S. (2021). *Patterns of trustworthy
experimentation: Post-experiment stage*. Microsoft Experimentation
Platform.
<https://www.microsoft.com/en-us/research/articles/patterns-of-trustworthy-experimentation-post-experiment-stage/>

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md),
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md),
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md),
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md),
[`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md),
[`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md),
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md),
[`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md),
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
set.seed(1)
users <- data.frame(
  arm = rep(c("old", "new"), each = 2000),
  sessions = rpois(4000, 5) + 1
)
users$revenue <- rgamma(4000, shape = users$sessions, rate = 1) *
  ifelse(users$arm == "new", 1.05, 1)
best_ratio(users, revenue, sessions, arm, reference = "old", rope = 0.02)
#> revenue per sessions, by the delta method
#> 
#>   new - old: 1.064 against 1.012, difference 0.052 [0.0262, 0.0778], lift +5.1% [+2.6%, +7.8%]; better
#> 
#> Intervals: 95% under a flat prior, equal to the confidence intervals of the delta method.
```
