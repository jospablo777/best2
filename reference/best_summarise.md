# One row per contrast for dashboards and pipelines

An analysis that runs every day, or feeds a dashboard, needs its result
as data, not as printed text. `best_summarise()` flattens a fit, and
optionally its decision, into one row per contrast with the numbers a
report or a monitoring job reads: sizes, the estimate and its interval,
the lift, the probabilities of each ROPE zone, the decision, the sample
ratio check, convergence, and what is needed to repeat the fit (seed and
package version). `format = "json"` returns the same as JSON text,
through the `jsonlite` package.

## Usage

``` r
best_summarise(fit, decision = NULL, format = c("tibble", "json"), mass = 0.95)
```

## Arguments

- fit:

  A fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- decision:

  Optional result of
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  for `fit`.

- format:

  `"tibble"` (default) or `"json"`.

- mass:

  Probability of the interval. Default 0.95.

## Value

A tibble with one row per contrast, or a character string of JSON with
one object per contrast. With one group compared with a value
`n_reference` is `NA`, since no rows stand behind the value.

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
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
# \donttest{
fit <- best_fit(checkout, minutes, arm,
  rope = 0.25, better = "lower", seed = 1
)
best_summarise(fit, decision = best_decide(fit))
#> For new - old, P(lower) is 0.943, within Monte Carlo error of the 0.95
#> threshold (MCSE 0.0062).
#> ℹ Refit with `sampler = best_sampler("precise")` before deciding?
#> # A tibble: 1 × 22
#>   outcome contrast  family  paired n_reference n_treatment median  lower  upper
#>   <chr>   <chr>     <chr>   <lgl>        <int>       <int>  <dbl>  <dbl>  <dbl>
#> 1 minutes new - old student FALSE          800         800 -0.429 -0.661 -0.210
#> # ℹ 13 more variables: interval <chr>, mass <dbl>, lift_pct <dbl>,
#> #   rope_lower <dbl>, rope_upper <dbl>, p_lower <dbl>, p_inside <dbl>,
#> #   p_higher <dbl>, decision <chr>, srm_p <dbl>, converged <lgl>, seed <int>,
#> #   best2 <chr>
# }
```
