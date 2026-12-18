# Shrink the estimates of many experiments

The experiment that looks best among many is partly lucky, so its
estimate is too large: the winner's curse. Fitting the distribution of
true effects across experiments and pulling each estimate toward it
corrects this (Azevedo et al., 2019). Effects of experiments at Bing,
Facebook and eBay were fat-tailed (p. 44), so the default distribution
is a t: small estimates are pulled hard toward the typical effect, large
ones barely, because a large true effect is rare but not impossible. A
normal distribution pulls every estimate by the same share and can bias
the large ones (Azevedo et al., 2019, p. 44).

## Usage

``` r
best_shrink(
  data,
  estimate,
  std_error,
  label = NULL,
  cost = 0,
  effects = c("t", "normal"),
  sampler = best_sampler(adapt_delta = 0.95),
  seed = 1
)
```

## Arguments

- data:

  A data frame with one row per experiment.

- estimate, std_error:

  Columns of the estimates and their standard errors.

- label:

  Optional column naming each experiment.

- cost:

  Cost of a launch in the units of the estimates.

- effects:

  `"t"` (default) or `"normal"` distribution of true effects.

- sampler:

  As in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
  The default takes `adapt_delta = 0.95`, since hierarchical models need
  small steps where the scale is small.

- seed:

  Seed of the fit.

## Value

An object of class `best2_shrink`: a tibble `experiments` with `label`,
`estimate`, `std.error`, the shrunken `mean`, its 95% interval `lower`
and `upper`, `p_above_cost` and `launch`; a tibble `distribution` with
the location, scale and `nu` of the fitted distribution of effects; and
the draws.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the `"forest"` and `"shrinkage"` charts.

## Details

With `cost`, each experiment gets a launch rule: launch when the
shrunken estimate exceeds the cost of the change.

The estimates must not be shrunk already: take them from tests analysed
one at a time with flat or weak priors, on a common scale such as
percent lift. Shrinkage improves the estimates as a group; it does not
control the rate of false positives of any one test (Kruschke &
Vanpaemel, 2015).

## References

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
[doi:10.1257/pandp.20191003](https://doi.org/10.1257/pandp.20191003)

Kruschke, J. K., & Vanpaemel, W. (2015). Bayesian estimation in
hierarchical models. In J. R. Busemeyer, Z. Wang, J. T. Townsend, & A.
Eidels (Eds.), *The Oxford handbook of computational and mathematical
psychology* (pp. 279-299). Oxford University Press.
[doi:10.1093/oxfordhb/9780199957996.013.13](https://doi.org/10.1093/oxfordhb/9780199957996.013.13)

## See also

Other planning:
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md)

## Examples

``` r
# \donttest{
set.seed(1)
true <- 0.2 * rt(40, 2)
past <- data.frame(id = 1:40, lift = true + rnorm(40, 0, 0.3), se = 0.3)
shrunk <- best_shrink(past, lift, se, label = id, cost = 0.1)
shrunk
#> 40 experiments, t distribution of true effects
#>   typical effect 0.0439, scale 0.153, nu 1.51
#>   estimates moved a median 66% of the way to the typical effect
#>   launch rule (shrunken estimate above 0.1): 9 of 40 (1, 12, 14, 16, 19, 25, 27, 28, 39)
#> 
#> # A tibble: 40 × 8
#>    label estimate std.error     mean  lower upper p_above_cost launch
#>    <chr>    <dbl>     <dbl>    <dbl>  <dbl> <dbl>        <dbl> <lgl> 
#>  1 1      0.319         0.3  0.142   -0.191 0.598        0.546 TRUE  
#>  2 2      0.0565        0.3  0.0485  -0.315 0.415        0.366 FALSE 
#>  3 3     -0.161         0.3 -0.0235  -0.473 0.309        0.248 FALSE 
#>  4 4     -0.256         0.3 -0.0550  -0.523 0.279        0.206 FALSE 
#>  5 5     -0.409         0.3 -0.120   -0.625 0.235        0.126 FALSE 
#>  6 6      0.0546        0.3  0.0487  -0.315 0.413        0.374 FALSE 
#>  7 7     -0.305         0.3 -0.0739  -0.558 0.276        0.172 FALSE 
#>  8 8      0.00989       0.3  0.0391  -0.334 0.397        0.344 FALSE 
#>  9 9     -0.110         0.3 -0.00448 -0.399 0.339        0.266 FALSE 
#> 10 10     0.215         0.3  0.0973  -0.233 0.482        0.463 FALSE 
#> # ℹ 30 more rows
autoplot(shrunk)

# }
```
