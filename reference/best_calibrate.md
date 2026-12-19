# Calibrate predicted effects with follow-up measurements

Shrinkage predicts what each tested change will do after launch, but its
intervals rest on the fitted distribution of effects and on the
likelihood, and either can be wrong. When some past changes were
measured again, for example by a holdback group after launch or by a
replication, those measurements check the predictions.
`best_calibrate()` compares each follow-up with its predictive interval
and widens (or narrows) every interval by the amount that makes the
follow-ups fall inside at the stated level: split-sample conformal
calibration of empirical Bayes intervals (Koenker & Gu, 2026, sec. 11.6,
pp. 222-223; Romano et al., 2019).

## Usage

``` r
best_calibrate(
  shrunk,
  data,
  followup,
  followup_se,
  label,
  level = 0.9,
  future_se = NULL
)
```

## Arguments

- shrunk:

  A result of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

- data:

  A data frame with one row per test that was measured again.

- followup:

  Column with the follow-up estimate of each test, in the units of the
  shrunken estimates.

- followup_se:

  Column with the standard error of each follow-up.

- label:

  Column with the labels of the tests, as given to
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

- level:

  Coverage of the calibrated intervals.

- future_se:

  Standard error of the follow-up of the tests that were not measured
  again, for their predictive intervals. Default: the median of
  `followup_se`.

## Value

A tibble of class `best2_calibration` with one row per test of `shrunk`:
`label`, `mean`, the predictive interval `lower` and `upper` before
calibration, `calibrated_lower` and `calibrated_upper`, and the
`followup` where there is one. The attributes hold `kappa`, the level,
and the share of follow-ups inside the intervals before calibration.

## Details

The guarantee holds in finite samples, whatever the shrinkage model,
when the calibrated tests and the new ones are exchangeable: the same
kind of change, metric and follow-up, from the same program and period.

## Formulas

For test \\i\\ with shrunken mean \\m_i\\, posterior SD \\s_i\\ (from
its 95% interval) and a follow-up \\y_i\\ with standard error \\t_i\\,
the predictive interval at level \\1 - 2\alpha\\ is \\\[q\_{i}^{lo},
q\_{i}^{hi}\] = m_i \mp z\_{1-\alpha}\sqrt{s_i^2 + t_i^2}\\. The
conformal scores are \\c_i = \max(q\_{i}^{lo} - y_i, y_i -
q\_{i}^{hi})\\, negative inside the interval, and with \\n\\ follow-ups
\\\hat\kappa\\ is the \\\lceil (n + 1)(1 - 2\alpha) \rceil\\-th smallest
score. Every interval becomes \\\[q^{lo} - \hat\kappa, q^{hi} +
\hat\kappa\]\\ (Koenker & Gu, 2026, p. 223; Romano et al., 2019).

## References

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Romano, Y., Patterson, E., & Candès, E. (2019). Conformalized quantile
regression. *Advances in Neural Information Processing Systems, 32*.

## See also

Other planning:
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
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
set.seed(1)
true <- rnorm(60, 0.1, 0.3)
past <- data.frame(
  test = paste("test", 1:60),
  lift = true + rnorm(60, 0, 0.3),
  se = 0.3
)
shrunk <- best_shrink(past, lift, se,
  label = test,
  effects = "nonparametric"
)
# Holdbacks measured 40 of the changes again after launch.
holdback <- data.frame(
  test = past$test[1:40],
  lift = true[1:40] + rnorm(40, 0, 0.2),
  se = 0.2
)
best_calibrate(shrunk, holdback, lift, se, label = test)
#> Predictive intervals calibrated with 40 follow-ups (90% level)
#> The shrinkage intervals held 90% of the follow-ups: each interval changes by 0.00509.
#> Coverage holds when the new tests are like the measured ones: the same kind of change, metric and follow-up (Koenker & Gu, 2026, sec. 11.6).
#> 
#> # A tibble: 60 × 5
#>    label    mean calibrated_lower calibrated_upper followup
#>    <chr>   <dbl>            <dbl>            <dbl>    <dbl>
#>  1 test 1  0.232           -0.230            0.694 -0.189  
#>  2 test 2  0.210           -0.240            0.660  0.424  
#>  3 test 3  0.202           -0.251            0.656 -0.194  
#>  4 test 4  0.231           -0.229            0.691  0.543  
#>  5 test 5  0.192           -0.268            0.653  0.179  
#>  6 test 6  0.182           -0.288            0.651 -0.00361
#>  7 test 7  0.107           -0.445            0.660  0.232  
#>  8 test 8  0.234           -0.226            0.695  0.314  
#>  9 test 9  0.222           -0.230            0.673  0.136  
#> 10 test 10 0.233           -0.228            0.693 -0.0565 
#> # ℹ 50 more rows
```
