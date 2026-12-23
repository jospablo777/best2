# One number to plan with

Gives a single estimate of each difference for a plan or a forecast,
when overstating the benefit costs more (or less) than understating it.
Under a loss that charges `overstate` for each unit of overstated
benefit and 1 for each unit of understated benefit, the best single
number is the posterior quantile at `1 / (1 + overstate)` on the side of
the benefit (Koenker & Gu, 2026, sec. 2.1.1, p. 19). With
`overstate = 1` it is the median; with `overstate = 3` it is the
quantile that the benefit exceeds with probability 75%.

## Usage

``` r
best_estimate(fit, overstate = 1)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- overstate:

  How many times worse it is to overstate the benefit than to understate
  it, a positive number. Default 1.

## Value

A tibble with one row per contrast: `contrast`, `estimate`, the
posterior `probability` that the benefit is at least as large as the
estimate, and the `median` for comparison.

## Details

The benefit's side comes from `better` in
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md):
with `better = "lower"` a cautious estimate is a smaller reduction, so
it is taken from the upper side of the posterior.

## Formulas

With \\\theta\\ the true difference, \\a\\ the estimate and \\k\\ =
`overstate`, the loss charges \\k\\ per unit of overstated benefit and 1
per unit of understated benefit. When higher is better, \$\$L(\theta, a)
= k\\(a - \theta)\_+ + (\theta - a)\_+,\$\$ and the posterior expected
loss is smallest at the posterior quantile \\a = H^{-1}(1/(1 + k))\\,
with \\H\\ the posterior distribution function of \\\theta\\ (Koenker &
Gu, 2026, sec. 2.1.1, p. 19). When lower is better the roles swap and
the quantile is \\k/(1 + k)\\.

## References

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md),
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md),
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md),
[`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md),
[`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md),
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md),
[`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md),
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, seed = 1)
# Promising too much costs three times as much as promising too little.
best_estimate(fit, overstate = 3)
#> # A tibble: 1 × 4
#>   contrast       estimate probability median
#>   <chr>             <dbl>       <dbl>  <dbl>
#> 1 drug - placebo    0.726        0.75   1.03
# }
```
