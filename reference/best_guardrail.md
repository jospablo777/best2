# Guardrail metrics

A guardrail is a metric that must not get worse while the experiment
runs, such as errors or page load time.
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
fits it at each look and stops the experiment when it is worse by more
than `harm` with posterior probability above the rule of the look.

## Usage

``` r
best_guardrail(outcome, harm, better = c("higher", "lower"), family = NULL)
```

## Arguments

- outcome:

  Name of the guardrail column.

- harm:

  Smallest worsening that matters, in the guardrail's units.

- better:

  `"higher"` or `"lower"`: which direction is an improvement.

- family:

  The model of the metric, as in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
  `NULL` (default) takes `"binomial"` for 0/1 and logical values and
  `"student"` for the others. The t model of `"student"` pays little
  attention to rare large values; give `"mean"` when those are the harm
  you fear, such as a few very slow pages.

## Value

An object of class `best2_guardrail`.

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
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
best_guardrail(errors, harm = 0.5, better = "lower")
#> $outcome
#> [1] "errors"
#> 
#> $harm
#> [1] 0.5
#> 
#> $better
#> [1] "lower"
#> 
#> $family
#> NULL
#> 
#> attr(,"class")
#> [1] "best2_guardrail"
```
