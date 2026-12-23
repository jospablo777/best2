# Where in the distribution the treatment acts

A difference in centers says how the typical value moved. Many changes
act on part of the distribution: they cut the slowest load times, or
help the users who struggle most. `best_quantile_effects()` gives the
difference between the arms at each decile, in outcome units, twice:
from the data, and as the fitted t model implies. Where the two
disagree, the arms differ in shape in a way the model can't represent
(Rousselet et al., 2017).

## Usage

``` r
best_quantile_effects(fit, data = NULL, contrast = 1)
```

## Arguments

- fit:

  A two-arm fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  with the Student-t family and no covariates.

- data:

  The data the fit was made from, for Harrell-Davis deciles. Without it,
  the quantiles stored in the fit are used.

- contrast:

  Which treatment to compare with the reference, by position. Default 1.

## Value

A tibble with one row per decile: `prob`, `reference` (the reference
arm's quantile), `difference`, `lower` and `upper` (pointwise 95%),
`band_lower` and `band_upper` (simultaneous 95%), `model`, `model_lower`
and `model_upper` (95% equal-tailed credible interval), and `disagree`.
The attribute `method` names the data method.
`autoplot(fit, type = "shift")` draws it.

## Details

The data side uses Harrell-Davis deciles with bootstrap (Efron, 1979)
intervals up to 5,000 rows per arm, and sample deciles with
order-statistic intervals above that or without `data` (from the
quantiles the fit keeps). Each decile has a pointwise 95% interval and a
simultaneous 95% band, which covers all deciles at once: read the band
when looking for the deciles that moved, since some pointwise intervals
miss by chance. The model side gives the posterior median and the 95%
equal-tailed credible interval of the difference at each decile.

## Formulas

The t model implies a difference at probability \\p\\ of \$\$q_t(p) -
q_r(p) = (\mu_t - \mu_r) + (\sigma_t - \sigma_r)\\ t\_\nu^{-1}(p),\$\$
computed for each posterior draw. The Harrell-Davis estimate of a
quantile is \\\sum_i w_i y\_{(i)}\\ with \\w_i\\ the probability that a
Beta(\\p(n + 1)\\, \\(1 - p)(n + 1)\\) variable falls in \\((i - 1)/n,
i/n\]\\ (Harrell & Davis, 1982). The simultaneous band is \\\hat d_p \pm
c\\ \hat s_p\\, with \\\hat s_p\\ the bootstrap SD at decile \\p\\ and
\\c\\ the 95th percentile of \\\max_p \|d^\*\_p - \hat d_p\| / \hat
s_p\\ over bootstrap draws (the sup-t band of Montiel Olea &
Plagborg-Møller, 2019); with order statistics, \\c\\ is the Bonferroni
quantile \\z\_{1 - 0.025/m}\\ for \\m\\ deciles. A decile disagrees with
the model when the gap exceeds \\z\_{1 - 0.025/m}\\ times the combined
standard error.

## References

Harrell, F. E., & Davis, C. E. (1982). A new distribution-free quantile
estimator. *Biometrika, 69*(3), 635-640.
[doi:10.1093/biomet/69.3.635](https://doi.org/10.1093/biomet/69.3.635)

Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond
differences in means: Robust graphical methods to compare two groups in
neuroscience. *European Journal of Neuroscience, 46*(2), 1738-1748.
[doi:10.1111/ejn.13610](https://doi.org/10.1111/ejn.13610)

Efron, B. (1979). Bootstrap methods: Another look at the jackknife. *The
Annals of Statistics, 7*(1), 1-26.
[doi:10.1214/aos/1176344552](https://doi.org/10.1214/aos/1176344552)

Montiel Olea, J. L., & Plagborg-Møller, M. (2019). Simultaneous
confidence bands: Theory, implementation, and an application to SVARs.
*Journal of Applied Econometrics, 34*(1), 1-17.
[doi:10.1002/jae.2656](https://doi.org/10.1002/jae.2656)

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
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md),
[`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md),
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
# \donttest{
fit <- best_fit(checkout, minutes, arm, reference = "old", seed = 1)
best_quantile_effects(fit, checkout)
#> # A tibble: 9 × 11
#>    prob reference difference  lower   upper band_lower band_upper  model
#>   <dbl>     <dbl>      <dbl>  <dbl>   <dbl>      <dbl>      <dbl>  <dbl>
#> 1   0.1      3.57     -0.224 -0.554  0.0149     -0.587   0.139    -0.434
#> 2   0.2      4.36     -0.295 -0.561 -0.0560     -0.636   0.0473   -0.433
#> 3   0.3      4.97     -0.370 -0.639 -0.108      -0.740   0.000388 -0.426
#> 4   0.4      5.59     -0.404 -0.674 -0.162      -0.768  -0.0392   -0.426
#> 5   0.5      6.17     -0.494 -0.720 -0.248      -0.816  -0.173    -0.423
#> 6   0.6      6.76     -0.517 -0.812 -0.212      -0.905  -0.129    -0.420
#> 7   0.7      7.34     -0.420 -0.771 -0.0186     -0.927   0.0861   -0.420
#> 8   0.8      8.21     -0.274 -0.669  0.139      -0.836   0.287    -0.419
#> 9   0.9      9.89     -0.288 -0.880  0.328      -1.11    0.537    -0.416
#> # ℹ 3 more variables: model_lower <dbl>, model_upper <dbl>, disagree <lgl>
# }
```
