# Size of the effect

Summarizes the posterior of several measures of the difference between
each treatment and the reference.

## Usage

``` r
best_effects(fit, mass = 0.95, interval = interval_type(), metrics = NULL)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- mass:

  Probability covered by the interval.

- interval:

  `"hdi"` for highest density intervals or `"eti"` for equal-tailed
  intervals. The default comes from `getOption("best2.interval")`, which
  is `"hdi"` unless set. Equal-tailed limits keep their meaning when a
  metric is transformed, and HDI limits do not (Etz et al., 2024).

- metrics:

  Metrics to report, or `NULL` for all that apply.

## Value

A tibble with one row per contrast and metric:

- `difference`: treatment minus reference, in outcome units.

- `lift_pct`: difference as a percentage of the reference center, which
  in a paired fit is the mean of the reference rows of the pairs, with
  its uncertainty and its relation to the differences. `NA` when more
  than 1% of the draws have a reference center of zero or less. A
  message says when the center is below 5% of the spread of the outcome,
  where a small change in the center moves the lift by many points.

- `d_scale`: difference divided by the root mean square of the two t
  scales (Kruschke, 2013, p. 579). The `BEST` package called this effect
  size. The scale of a t distribution is smaller than its standard
  deviation, so `d_scale` is farther from 0 than Cohen's d, and the
  usual words for a small or a large d don't apply to it. With heavy
  tails the two are far apart: in
  [smart_drug](https://jospablo777.github.io/best2/reference/smart_drug.md)
  `d_scale` is 0.63 and Cohen's d of the rows is 0.33.

- `d_sd`: difference divided by the root mean square of the two standard
  deviations. `NA` when more than 1% of the draws have `nu` of 2 or
  less, where the standard deviation is infinite. `superiority` has a
  value there.

- `scale_ratio`: treatment scale divided by reference scale.

- `superiority`: probability that a random treatment value is larger
  than a random reference value, the common language effect size of
  McGraw and Wong (1992). Cliff's delta is `2 * superiority - 1`. With
  one group, the share of values above the comparison value.

- `overlap`: area shared by the two fitted distributions.

- `odds_ratio` (conversions): odds of the treatment over odds of the
  reference.

- `rate_ratio` (counts): mean count of the treatment over that of the
  reference.

With covariates, the scales are residual scales, so the last four
metrics compare values at equal covariate values, and a row
`difference_unadjusted` gives the difference without covariates
(Freedman, 2008). Conversions, counts and revenue with covariates are
fitted with a normal model of the means, which says nothing about two
random values, so `superiority` and `overlap` are left out.

## Formulas

Each metric is computed draw by draw and summarized by its median and
credible interval. With centers \\\mu_r, \mu_t\\, scales \\\sigma_r,
\sigma_t\\, shared normality \\\nu\\ and \\\Delta = \mu_t - \mu_r\\:
\$\$\mathrm{lift} = 100\\\Delta/\mu_r, \qquad d\_{\mathrm{scale}} =
\Delta \Big/ \sqrt{(\sigma_r^2 + \sigma_t^2)/2}, \qquad d\_{\mathrm{sd}}
= d\_{\mathrm{scale}} \sqrt{(\nu - 2)/\nu},\$\$ since a t distribution
with scale \\\sigma\\ has SD \\\sigma\sqrt{\nu/(\nu - 2)}\\ for \\\nu \>
2\\ (Kruschke, 2013, p. 579, for \\d\_{\mathrm{scale}}\\). The ratio of
scales is \\\sigma_t/\sigma_r\\. With \\F\\ and \\f\\ the distribution
and density functions of each arm, \$\$\mathrm{superiority} = P(Y_t \>
Y_r) = \int F_r(y)\\ f_t(y)\\ dy, \qquad \mathrm{overlap} = \int
\min(f_r(y), f_t(y))\\ dy,\$\$ computed on a grid of quantiles of the
treatment arm (McGraw & Wong, 1992). For conversion rates \\p\\
(treatment) and \\q\\ (reference), superiority is \\p(1 - q) + (pq +
(1 - p)(1 - q))/2\\, ties counted half (Vargha & Delaney, 2000), overlap
is \\\min(p, q) + \min(1 - p, 1 - q)\\ and the odds ratio is \\\[p/(1 -
p)\] / \[q/(1 - q)\]\\. For the lognormal family, with log centers \\m\\
and log scales \\s\\, superiority is \\\Phi\left((m_t -
m_r)/\sqrt{s_t^2 + s_r^2}\right)\\.

## References

Etz, A., Chávez de la Peña, A. F., Baroja, L., Medriano, K., &
Vandekerckhove, J. (2024). The HDI + ROPE decision rule is logically
incoherent but we can fix it. *Psychological Methods*.
[doi:10.1037/met0000660](https://doi.org/10.1037/met0000660)

Kruschke, J. K. (2013). Bayesian estimation supersedes the t test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

McGraw, K. O., & Wong, S. P. (1992). A common language effect size
statistic. *Psychological Bulletin, 111*(2), 361-365.
[doi:10.1037/0033-2909.111.2.361](https://doi.org/10.1037/0033-2909.111.2.361)

Vargha, A., & Delaney, H. D. (2000). A critique and improvement of the
CL common language effect size statistics of McGraw and Wong. *Journal
of Educational and Behavioral Statistics, 25*(2), 101-132.
[doi:10.3102/10769986025002101](https://doi.org/10.3102/10769986025002101)

Freedman, D. A. (2008). On regression adjustments in experiments with
several treatments. *The Annals of Applied Statistics, 2*(1), 176-196.
[doi:10.1214/07-AOAS143](https://doi.org/10.1214/07-AOAS143)

Chen, M.-H., & Shao, Q.-M. (1999). Monte Carlo estimation of Bayesian
credible and HPD intervals. *Journal of Computational and Graphical
Statistics, 8*(1), 69-92.
[doi:10.1080/10618600.1999.10474802](https://doi.org/10.1080/10618600.1999.10474802)

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md),
[`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md),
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
best_effects(fit)
#> d_sd is `NA`.
#> ℹ 69% of the draws have nu of 2 or less, where the standard deviation is
#>   infinite.
#> ℹ superiority doesn't need the SD. d_scale has a value too, but it isn't
#>   comparable to Cohen's d.
#> drug - placebo  median and 95% HDI of iq
#>   Difference                       1.03  [0.123, 1.9]
#>   Lift (%)                         1.02  [0.122, 1.89]
#>   Effect size (by scale)          0.638  [0.0599, 1.26]
#>   Effect size (by SD)         undefined  
#>   Ratio of scales                  1.95  [1.1, 3.08]
#>   Probability of superiority       0.63  [0.515, 0.72]
#>   Overlap                         0.661  [0.511, 0.824]
#> 
#> The difference is the difference in centers, the location of a Student-t
#> distribution, which are the means only if the values are symmetric.
#> Another seed would move each limit by about 2% of the width of its interval.
#> The HDI of a ratio or a percentage depends on its scale, and the equal-tailed
#> interval doesn't (Etz et al., 2024): `interval = "eti"`.
#> The columns are contrast, metric, median, lower and upper; see ?best_effects for what each metric means.
best_effects(fit, metrics = c("difference", "superiority"))
#> drug - placebo  median and 95% HDI of iq
#>   Difference                  1.03  [0.123, 1.9]
#>   Probability of superiority  0.63  [0.515, 0.72]
#> 
#> The difference is the difference in centers, the location of a Student-t
#> distribution, which are the means only if the values are symmetric.
#> Another seed would move each limit by about 2% of the width of its interval.
#> The HDI of a ratio or a percentage depends on its scale, and the equal-tailed
#> interval doesn't (Etz et al., 2024): `interval = "eti"`.
#> The columns are contrast, metric, median, lower and upper; see ?best_effects for what each metric means.
# }
```
