# Size of the effect

Summarizes the posterior of several measures of the difference between
each treatment and the reference.

## Usage

``` r
best_effects(fit, mass = 0.95, interval = c("eti", "hdi"), metrics = NULL)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- mass:

  Probability covered by the interval.

- interval:

  `"eti"` for equal-tailed intervals or `"hdi"` for highest density
  intervals. Equal-tailed limits keep their meaning when a metric is
  transformed, and HDI limits do not (Etz et al., 2024).

- metrics:

  Metrics to report, or `NULL` for all that apply.

## Value

A tibble with one row per contrast and metric:

- `difference`: treatment minus reference, in outcome units.

- `lift_pct`: difference as a percentage of the reference center. `NA`
  when more than 1% of the draws have a reference center of zero or
  less.

- `d_scale`: difference divided by the root mean square of the two t
  scales (Kruschke, 2013, p. 579). The `BEST` package called this effect
  size.

- `d_sd`: difference divided by the root mean square of the two standard
  deviations. `NA` when more than 1% of the draws have `nu` of 2 or
  less, where the standard deviation is infinite.

- `scale_ratio`: treatment scale divided by reference scale.

- `superiority`: probability that a random treatment value is larger
  than a random reference value, the common language effect size of
  McGraw and Wong (1992). Cliff's delta is `2 * superiority - 1`. With
  one group, the share of values above the comparison value.

- `overlap`: area shared by the two fitted distributions.

With covariates, the scales are residual scales, so the last four
metrics compare values at equal covariate values, and a row
`difference_unadjusted` gives the difference without covariates
(Freedman, 2008).

## References

Etz, A., Chávez de la Peña, A. F., Baroja, L., Medriano, K., &
Vandekerckhove, J. (2024). The HDI + ROPE decision rule is logically
incoherent but we can fix it. *Psychological Methods*.
[doi:10.1037/met0000660](https://doi.org/10.1037/met0000660)

McGraw, K. O., & Wong, S. P. (1992). A common language effect size
statistic. *Psychological Bulletin, 111*(2), 361-365.
[doi:10.1037/0033-2909.111.2.361](https://doi.org/10.1037/0033-2909.111.2.361)

Freedman, D. A. (2008). On regression adjustments in experiments with
several treatments. *The Annals of Applied Statistics, 2*(1), 176-196.
[doi:10.1214/07-AOAS143](https://doi.org/10.1214/07-AOAS143)

## See also

Other effects and decisions:
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, seed = 1)
best_effects(fit)
#> d_sd is `NA`.
#> ℹ 71% of the draws have nu of 2 or less, where the standard deviation is
#>   infinite.
#> # A tibble: 7 × 5
#>   contrast       metric      median   lower  upper
#>   <chr>          <chr>        <dbl>   <dbl>  <dbl>
#> 1 drug - placebo difference   1.01   0.155   1.87 
#> 2 drug - placebo lift_pct     1.00   0.154   1.86 
#> 3 drug - placebo d_scale      0.622  0.0879  1.24 
#> 4 drug - placebo d_sd        NA     NA      NA    
#> 5 drug - placebo scale_ratio  1.96   1.16    3.15 
#> 6 drug - placebo superiority  0.624  0.520   0.721
#> 7 drug - placebo overlap      0.659  0.514   0.832
best_effects(fit, metrics = c("difference", "superiority"))
#> # A tibble: 2 × 5
#>   contrast       metric      median lower upper
#>   <chr>          <chr>        <dbl> <dbl> <dbl>
#> 1 drug - placebo difference   1.01  0.155 1.87 
#> 2 drug - placebo superiority  0.624 0.520 0.721
# }
```
