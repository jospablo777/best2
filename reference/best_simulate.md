# Simulate an experiment whose answer is known

With real data nobody knows the true effect, so nobody can say whether
an analysis found it. `best_simulate()` draws an experiment from a known
distribution and returns the data together with the truth. Use it to
learn how an analysis behaves before you trust it with your own data, to
try a plan, or to check a whole pipeline from end to end. The inference
tests of best2 use the same scenarios
([`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)).

## Usage

``` r
best_simulate(
  scenario = names(simulation_scenarios),
  n = 1000,
  lift = 0,
  arms = c("control", "treatment"),
  seed = NULL,
  ...
)
```

## Arguments

- scenario:

  One of the names above.

- n:

  Units per arm: one number, or one per arm.

- lift:

  True relative change of the mean: one number, or one per treatment.
  0.05 is 5% more than the first arm.

- arms:

  Names of the arms, the reference first. Two or more.

- seed:

  Seed of the draws. `NULL` uses the current random state.

- ...:

  Settings of the scenario, by name, as listed above.

## Value

A tibble with a factor `arm`, the outcome `y` (`time` and `event` for
`"retention"`), the covariate `before` for `"before_after"`, and the
attribute `truth`.

## Scenarios

Each scenario is a distribution that has been used to describe that kind
of outcome. The defaults are round numbers of a plausible size and not
estimates from any data set; change them with `...`.

- `"normal"`: bell-shaped measurements, such as test scores. `mean` 100,
  `sd` 15. Real measurements are seldom this tidy: of 440 large sets of
  scores none was normal (Micceri, 1989).

- `"heavy_tails"`: a t distribution, where extreme values are more
  common than in a normal. `mean` 100, `scale` 15, `df` 3.

- `"outliers"`: most values are normal, and a share `outliers` (0.1)
  comes from a normal `spread` (5) times as wide: a contaminated normal.
  `mean` 10, `sd` 2.

- `"skewed"`: lognormal values, such as times and amounts, the result of
  many small effects that multiply (Limpert et al., 2001). `mean` 20,
  `log_sd` 0.8.

- `"revenue"`: most visitors spend nothing and the rest a lognormal
  amount. `buyers` 0.1 is the share who buy, `basket` 50 their mean,
  `log_sd` 0.8 its spread. The lift comes from the basket, or from the
  share of buyers with `through = "buyers"`.

- `"conversion"`: each unit converts or not. `rate` 0.1.

- `"orders"`: counts from a negative binomial, where each unit has its
  own rate and the rates follow a gamma distribution (Greenwood & Yule,
  1920), the model that Ehrenberg (1959) used for purchases. `mean` 2
  and `dispersion` 1; the variance is `mean + mean^2 / dispersion`.

- `"retention"`: time until a unit leaves, from a Weibull distribution
  (Weibull, 1951), seen only while the unit is followed. `mean` 40 and
  `shape` 0.8, below 1 when the risk of leaving falls with time. Units
  join during the test, so each one is followed for between `follow[1]`
  and `follow[2]` days, 10 and 60. The truth is the mean time up to
  `horizon`, 30.

- `"before_after"`: a normal outcome and the same measure before the
  test, with correlation `correlation` 0.7, to try covariate adjustment.
  `mean` 100, `sd` 15.

## The truth

`attr(data, "truth")` is a tibble with one row per arm: its size `n`,
the true `mean` and `sd` of the outcome, and the true `difference` and
`lift` of that mean against the first arm. In the symmetric scenarios
the mean is also the center that the Student-t model estimates. `lift`
multiplies the mean of the arm, so `lift = 0` is an A/A test. In
`"retention"` it multiplies the mean time without censoring, and `mean`,
`difference` and `lift` in the truth are those of the time up to the
horizon.

## References

Ehrenberg, A. S. C. (1959). The pattern of consumer purchases. *Applied
Statistics, 8*(1), 26-41.
[doi:10.2307/2985810](https://doi.org/10.2307/2985810)

Greenwood, M., & Yule, G. U. (1920). An inquiry into the nature of
frequency distributions representative of multiple happenings. *Journal
of the Royal Statistical Society, 83*(2), 255-279.
[doi:10.2307/2341080](https://doi.org/10.2307/2341080)

Limpert, E., Stahel, W. A., & Abbt, M. (2001). Log-normal distributions
across the sciences: Keys and clues. *BioScience, 51*(5), 341-352.
[doi:10.1641/0006-3568(2001)051\[0341:LNDATS\]2.0.CO;2](https://doi.org/10.1641/0006-3568%282001%29051%5B0341%3ALNDATS%5D2.0.CO%3B2)

Micceri, T. (1989). The unicorn, the normal curve, and other improbable
creatures. *Psychological Bulletin, 105*(1), 156-166.
[doi:10.1037/0033-2909.105.1.156](https://doi.org/10.1037/0033-2909.105.1.156)

Weibull, W. (1951). A statistical distribution function of wide
applicability. *Journal of Applied Mechanics, 18*(3), 293-297.
[doi:10.1115/1.4010337](https://doi.org/10.1115/1.4010337)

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
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
visits <- best_simulate("revenue", n = 2000, lift = 0.1, seed = 1)
visits
#> # A tibble: 4,000 × 2
#>    arm         y
#>    <fct>   <dbl>
#>  1 control   0  
#>  2 control   0  
#>  3 control   0  
#>  4 control   0  
#>  5 control   0  
#>  6 control   0  
#>  7 control   0  
#>  8 control   0  
#>  9 control   0  
#> 10 control  80.7
#> # ℹ 3,990 more rows
attr(visits, "truth")
#> # A tibble: 2 × 6
#>   arm           n  mean    sd difference  lift
#>   <chr>     <dbl> <dbl> <dbl>      <dbl> <dbl>
#> 1 control    2000   5    21.2      0     0    
#> 2 treatment  2000   5.5  23.3      0.500 0.100

# Four arms, one of them worse.
four <- best_simulate("conversion",
  n = 5000, lift = c(0.05, 0.1, -0.05), rate = 0.2,
  arms = c("old", "red", "green", "blue"), seed = 1
)
attr(four, "truth")
#> # A tibble: 4 × 6
#>   arm       n  mean    sd difference    lift
#>   <chr> <dbl> <dbl> <dbl>      <dbl>   <dbl>
#> 1 old    5000  0.2  0.4       0       0     
#> 2 red    5000  0.21 0.407     0.0100  0.0500
#> 3 green  5000  0.22 0.414     0.0200  0.100 
#> 4 blue   5000  0.19 0.392    -0.0100 -0.0500
```
