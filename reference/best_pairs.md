# Compare every arm with every other arm

[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
and
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
compare each treatment with the reference. With three or more arms the
question is often another one: is green better than blue? `best_pairs()`
gives the difference of every pair, its interval, the probability that
it is above zero and, with a ROPE, the decision.

## Usage

``` r
best_pairs(
  fit,
  rope = fit$rope,
  pool = FALSE,
  threshold = defaults$decision_threshold,
  mass = 0.95,
  interval = interval_type(),
  seed = 1
)
```

## Arguments

- fit:

  A fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  with two or more arms.

- rope:

  Region of practical equivalence for every difference, as in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
  Defaults to the fit's.

- pool:

  `TRUE` pulls the arms toward each other; needs three or more. Give it
  a fit with the default priors: a prior of yours on the effect already
  pulls every arm toward the reference, and the pooling would pull them
  again.

- threshold:

  Probability a ROPE zone must exceed for a decision.

- mass, interval:

  As in
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md).

- seed:

  Seed for the draws of `pool = TRUE`.

## Value

A tibble of class `best2_pairs` with one row per pair: `arm`, `versus`,
the `median` of `arm` minus `versus`, its interval `lower` and `upper`,
the simultaneous `band_lower` and `band_upper`, `p_higher` (the
probability that the difference is above zero), and with a ROPE
`p_below`, `p_inside`, `p_above` and the `decision` about `arm`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the pairs. With `pool = TRUE` the attribute `pulled` is the median
share of the way that the arms moved to their common mean.

## Details

Looking at many pairs gives luck more chances. Two things here help, and
they answer different worries.

- `band_lower` and `band_upper` hold *all* the differences at once with
  probability `mass`. Read the band when you go through the list looking
  for the pairs that differ, and the interval when you asked about one
  pair before the test.

- `pool = TRUE` pulls the arms toward their common mean, as much as
  their spread suggests. When the arms look alike, the best of them was
  probably lucky, and its estimate moves the most. It takes away most of
  that luck and not all of it
  ([`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)).
  Gelman, Hill, and Yajima (2012) show that this deals with many
  comparisons better than making every interval wider. It suits arms
  that are versions of the same idea, such as five colors of a button,
  and not a list of unrelated treatments with a control.

## Formulas

With \\\theta_k\\ the center or mean of arm \\k\\, each row summarises
the draws of \\\theta_j - \theta_k\\. The band is \\m \pm c\\ s\\, with
\\m\\ and \\s\\ the mean and SD of each difference and \\c\\ the `mass`
quantile over the draws of the largest \\\|\theta_j - \theta_k - m\| /
s\\ over the pairs (Montiel Olea & Plagborg-Møller, 2019).

With `pool = TRUE` each arm enters with the mean \\y_k\\ and SD \\s_k\\
of its posterior, and \$\$y_k \sim N(\theta_k, s_k^2), \quad \theta_k
\sim N(\mu, \tau^2), \$\$ with flat priors on \\\mu\\ and on \\\tau\\
(Gelman, 2006). The posterior is drawn directly, with \\\tau\\ on a
grid.

## References

Gelman, A. (2006). Prior distributions for variance parameters in
hierarchical models. *Bayesian Analysis, 1*(3), 515-534.
[doi:10.1214/06-BA117A](https://doi.org/10.1214/06-BA117A)

Gelman, A., Hill, J., & Yajima, M. (2012). Why we (usually) don't have
to worry about multiple comparisons. *Journal of Research on Educational
Effectiveness, 5*(2), 189-211.
[doi:10.1080/19345747.2011.618213](https://doi.org/10.1080/19345747.2011.618213)

Montiel Olea, J. L., & Plagborg-Møller, M. (2019). Simultaneous
confidence bands: Theory, implementation, and an application to SVARs.
*Journal of Applied Econometrics, 34*(1), 1-17.
[doi:10.1002/jae.2656](https://doi.org/10.1002/jae.2656)

## See also

[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
for the probability that each arm is the best.

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md),
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md),
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md),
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
colors <- best_simulate("normal",
  n = 300, lift = c(0, 0.03, 0.05),
  arms = c("grey", "red", "green", "blue"), seed = 1
)
fit <- best_fit(colors, y, arm, rope = 1, seed = 1)
pairs <- best_pairs(fit)
pairs
#> 6 pairs by y
#>   median, 95% HDI and chance that the first is higher
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#>   red - grey    -0.7  [-3.1, 1.6]   30%  undecided
#>   green - grey   1.6  [-0.9, 4.1]   89%  undecided
#>   blue - grey    3.7  [1.5, 6.2]   >99%  better
#>   green - red    2.2  [-0.6, 4.7]   95%  undecided
#>   blue - red     4.4  [1.7, 6.9]   >99%  better
#>   blue - green   2.2  [-0.3, 4.9]   95%  undecided
#>   2 of 6 differ from zero when all are judged at once (95% band).
autoplot(pairs)

best_pairs(fit, pool = TRUE)
#> 6 pairs by y
#>   median, 95% HDI and chance that the first is higher
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#>   red - grey    -0.5  [-2.6, 1.9]   34%  undecided
#>   green - grey   1.3  [-0.9, 3.6]   87%  undecided
#>   blue - grey    3.1  [0.5, 5.5]   >99%  better
#>   green - red    1.8  [-0.6, 4.2]   93%  undecided
#>   blue - red     3.6  [0.8, 6.2]   >99%  better
#>   blue - green   1.8  [-0.5, 4.3]   93%  undecided
#>   1 of 6 differs from zero when all are judged at once (95% band).
#>   Pooled: the arms moved 16% of the way to their common mean.
#>   The one that looks best keeps a part of its luck.
# }
```
