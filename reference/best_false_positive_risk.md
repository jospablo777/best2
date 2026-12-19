# Chance that a significant win is a false positive

A test that comes out significant is not right 95% of the time. How
often it is wrong depends on how many of the ideas tested have a real
effect. `best_false_positive_risk()` turns the significance level, the
power and the share of ideas that work (the success rate of your
experimentation program) into the probability that a significant win has
no real effect (Kohavi et al., 2022, sec. 2). With a success rate of
10%, as reported for Booking.com, Google Ads and Netflix, about 22% of
significant wins are false positives at the usual 5% level and 80%
power.

## Usage

``` r
best_false_positive_risk(
  success_rate,
  alpha = 0.05,
  power = 0.8,
  sided = c("two", "one")
)
```

## Arguments

- success_rate:

  Share of tested ideas with a real effect in the desired direction,
  between 0 and 1. One number or a vector.

- alpha:

  Significance level of the test. Default 0.05.

- power:

  Probability of a significant result when the effect is real. Default
  0.8.

- sided:

  `"two"` (default) counts only the wins of a two-sided test, at level
  `alpha / 2`; `"one"` uses `alpha` for a one-sided test.

## Value

A tibble with `success_rate`, `alpha`, `power` and
`false_positive_risk`, one row per success rate.

## Details

Use it with classical rules, such as the plans of
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
and
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
whose error rates are stated as `alpha` and power. For a Bayesian answer
to the same question, put the success rate into the prior:
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
estimates the distribution of effects from past experiments, and
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md)
turns it into a prior for the next one.

## Formulas

With \\\pi\\ the success rate, \\1 - \beta\\ the power and \\a\\ the
level for one direction (\\\alpha/2\\ for a two-sided test, since only
wins are counted, and \\\alpha\\ for a one-sided one), Bayes' rule gives
\$\$\mathrm{FPR} = P(H_0 \mid \text{significant win}) = \frac{a(1 -
\pi)}{a(1 - \pi) + (1 - \beta)\pi}\$\$ (Kohavi et al., 2022, sec. 2,
table 2; Wacholder et al., 2004).

## References

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
[doi:10.1145/3534678.3539160](https://doi.org/10.1145/3534678.3539160)

Wacholder, S., Chanock, S., Garcia-Closas, M., El Ghormli, L., &
Rothman, N. (2004). Assessing the probability that a positive report is
false: An approach for molecular epidemiology studies. *Journal of the
National Cancer Institute, 96*(6), 434-442.
[doi:10.1093/jnci/djh075](https://doi.org/10.1093/jnci/djh075)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md),
[`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
# Success rates reported in Kohavi et al. (2022, table 2)
best_false_positive_risk(c(0.33, 0.20, 0.15, 0.10, 0.08))
#> # A tibble: 5 × 4
#>   success_rate alpha power false_positive_risk
#>          <dbl> <dbl> <dbl>               <dbl>
#> 1         0.33  0.05   0.8              0.0597
#> 2         0.2   0.05   0.8              0.111 
#> 3         0.15  0.05   0.8              0.150 
#> 4         0.1   0.05   0.8              0.220 
#> 5         0.08  0.05   0.8              0.264 

# A stricter level for a program where few ideas work
best_false_positive_risk(0.10, alpha = 0.01)
#> # A tibble: 1 × 4
#>   success_rate alpha power false_positive_risk
#>          <dbl> <dbl> <dbl>               <dbl>
#> 1          0.1  0.01   0.8              0.0533
```
