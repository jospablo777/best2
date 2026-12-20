# Summaries of a fit

[`print()`](https://rdrr.io/r/base/print.html) shows the estimate, its
interval and the probabilities that matter for a decision.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns one
row per parameter,
[`glance()`](https://generics.r-lib.org/reference/glance.html) one row
per fit, and
[`as_draws_df()`](https://mc-stan.org/posterior/reference/draws_df.html)
the posterior draws in outcome units, ready for `posterior`,
`bayesplot`, `tidybayes` and `ggdist`.
[`summary()`](https://rdrr.io/r/base/summary.html) calls
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md).

## Usage

``` r
# S3 method for class 'best2_fit'
print(x, ...)

# S3 method for class 'best2_fit'
summary(object, ...)

# S3 method for class 'best2_fit'
tidy(x, conf.level = 0.95, ...)

# S3 method for class 'best2_fit'
glance(x, ...)

# S3 method for class 'best2_fit'
as_draws_df(x, ...)
```

## Arguments

- x, object:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- ...:

  Passed from [`summary()`](https://rdrr.io/r/base/summary.html) to
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md).
  Unused in the other methods.

- conf.level:

  Probability covered by the equal-tailed interval.

## Value

A tibble.
[`as_draws_df()`](https://mc-stan.org/posterior/reference/draws_df.html)
returns a `draws_df`, and [`print()`](https://rdrr.io/r/base/print.html)
returns its input invisibly.

## Details

With covariates, [`print()`](https://rdrr.io/r/base/print.html) adds
what they bought: the share of the outcome variance they explain, the
variance of the difference relative to no adjustment, and the effective
traffic multiplier, its inverse, the number of times more rows the test
would need without them (Deng et al., 2013; Lin, 2013). When adjustment
moves the estimate by more than its posterior SD, a line says why.
[`glance()`](https://generics.r-lib.org/reference/glance.html) returns
the variance ratio as `variance_ratio`.

Printed digits follow the width of the interval and never go below the
Monte Carlo standard error of the value, so a refit with another seed
does not change what is printed.

## References

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman's critique. *The Annals of Applied
Statistics, 7*(1), 295-318.
[doi:10.1214/12-AOAS583](https://doi.org/10.1214/12-AOAS583)

## See also

Other fitting:
[`best2_fit-predictions`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md),
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
[`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md),
[`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md),
[`best_surrogate_index()`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
fit
#> iq: drug minus placebo
#> 
#>   1.03  95% HDI [0.13, 1.83]
#> 
#>   drug higher with probability >99%
#>   Inside +/-2 (too small to matter): 99%
#>   Higher by more than 2: 1%
#>   Lower by more than 2: <1%
#> 
#> placebo: 42 rows, drug: 47 rows. Student-t model, default priors.
tidy(fit)
#> # A tibble: 6 × 8
#>   term            estimate std.error conf.low conf.high  rhat ess_bulk ess_tail
#>   <chr>              <dbl>     <dbl>    <dbl>     <dbl> <dbl>    <dbl>    <dbl>
#> 1 mu_reference      101.       0.210  100.       101.    1.00    4277.    2976.
#> 2 mu_treatment      102.       0.383  101.       102.    1.00    4158.    2675.
#> 3 sigma_reference     1.03     0.203    0.697      1.48  1.00    3413.    3061.
#> 4 sigma_treatment     2.01     0.410    1.33       2.91  1.00    3556.    2914.
#> 5 difference          1.03     0.434    0.153      1.86  1.00    4270.    2691.
#> 6 nu                  1.75     0.464    1.13       2.93  1.00    2881.    2145.
glance(fit)
#> # A tibble: 1 × 10
#>    nobs n_arms n_points n_draws rhat_max ess_min divergences seconds converged
#>   <int>  <int>    <int>   <int>    <dbl>   <dbl>       <int>   <dbl> <lgl>    
#> 1    89      2       89    4000     1.00   2145.           0   0.441 TRUE     
#> # ℹ 1 more variable: variance_ratio <dbl>
# }
```
