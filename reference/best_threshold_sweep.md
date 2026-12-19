# How strict should the launch bar be?

A program that runs many tests chooses a bar for launching: the
posterior probability that a change beats its cost. A strict bar
launches few changes, almost all real; a lenient one launches more, some
of them duds. `best_threshold_sweep()` takes the shrinkage fit of past
tests from
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
and shows, for each bar, how many tests would launch, the expected total
gain of the launches, and the share of them expected to be false
(Koenker & Gu, 2026, pp. 119-121).

## Usage

``` r
best_threshold_sweep(shrink, thresholds = seq(0.5, 0.99, by = 0.01))
```

## Arguments

- shrink:

  A result of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

- thresholds:

  Bars to try, probabilities between 0 and 1. Default 0.5 to 0.99.

## Value

A tibble of class `best2_threshold_sweep` with `threshold`, `launches`,
`gain` (shrunken), `raw_gain` and `false_launch_rate`; the attribute
`best` is the bar with the largest gain.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the gain and the false launch rate against the bar.

## Details

Each launch adds its expected effect minus the cost, so the total gain
is largest when every test with a positive expected net effect launches;
with costs that are small next to the effects, that is a lenient bar,
and the false launch rate it brings is the price. The raw-estimate gain
is shown next to it: the gap is how much the winners' estimates
overstate what the launches would bring.

## Formulas

With \\m_i\\ the shrunken estimate and \\p_i = P(\theta_i \> c \mid y)\\
for test \\i\\ and cost \\c\\, the bar \\t\\ launches \\L_t = \\i : p_i
\ge t\\\\, with \$\$\mathrm{gain}(t) = \sum\_{i \in L_t} (m_i - c),
\qquad \mathrm{FDR}(t) = \frac{1}{\|L_t\|} \sum\_{i \in L_t} (1 -
p_i)\$\$ (Koenker & Gu, 2026, p. 121, for the estimated false discovery
rate of a selection).

## References

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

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
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md)

## Examples

``` r
# \donttest{
set.seed(1)
past <- data.frame(lift = 0.2 * rt(60, 3) + rnorm(60, 0, 0.3), se = 0.3)
shrunk <- best_shrink(past, lift, se, cost = 0.05, effects = "nonparametric")
sweep <- best_threshold_sweep(shrunk)
sweep
#> Launch bars across 60 past tests
#> 
#>   The largest expected gain, 6.83, comes at a bar of 0.5: 25 launches, about 20% of them false.
#> 
#> # A tibble: 3 × 5
#>   threshold launches  gain raw_gain false_launch_rate
#>       <dbl>    <int> <dbl>    <dbl>             <dbl>
#> 1      0.5        25 6.83     10.5           0.199   
#> 2      0.74       16 5.28      8.52          0.131   
#> 3      0.99        1 0.881     1.21          0.000713
autoplot(sweep)

# }
```
