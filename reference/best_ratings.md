# Compare ratings

Stars, satisfaction from 1 to 5, pain from 0 to 10: a rating says which
answer is better and not by how much. The step from 1 to 2 stars need
not be the step from 4 to 5. Models that take ratings as measurements
can get the effect wrong, even its sign (Liddell & Kruschke, 2018).

## Usage

``` r
best_ratings(
  data,
  rating,
  group,
  reference = NULL,
  top = NULL,
  mass = 0.95,
  interval = interval_type(),
  draws = 10000,
  seed = 1
)
```

## Arguments

- data:

  A data frame with one row per rating. When one person gives several
  ratings they are not independent: keep one per person.

- rating:

  Column with the rating: whole numbers, or a factor whose levels go
  from the worst to the best.

- group:

  Column with the arm of each row.

- reference:

  Value of `group` used as reference. `NULL` takes the first.

- top:

  The lowest rating that counts as a good one, for the share of good
  ratings. `NULL` takes the highest rating.

- mass, interval:

  Probability and kind of the credible interval, as in
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md).

- draws:

  Posterior draws.

- seed:

  Integer seed.

## Value

A tibble of class `best2_ratings` with four rows per treatment: `net`
(the net share), `higher` and `lower` (the chance that a random rating
of the treatment is higher, or lower, than one of the reference) and
`top` (the difference in the share of good ratings), each with `median`,
`lower_limit`, `upper_limit` and `p_positive`. The attribute `shares`
holds the share of each rating in each arm with its interval.

## Details

`best_ratings()` uses only the order. It takes a random rating of each
arm and asks which one is higher, the question of the Mann-Whitney test
(Chechile, 2020), and gives the share of each answer. The net share, the
chance that the new one is higher minus the chance that it is lower, is
Cliff's delta (Cliff, 1993): 0 when no arm tends to be rated higher, 1
when every rating of the treatment beats every rating of the reference.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the share of each rating in the arms.

## Formulas

The ratings of arm \\k\\ follow the categories with shares \\p\_{kj}\\.
With \\n\_{kj}\\ ratings in category \\j\\ and \\\bar p_j\\ the pooled
shares, a Dirichlet prior worth half a rating gives \$\$(p\_{k1}, \dots,
p\_{kJ}) \sim \mathrm{Dirichlet}\left(n\_{k1} + \tfrac{1}{2} \bar p_1,
\dots, n\_{kJ} + \tfrac{1}{2} \bar p_J\right),\$\$ drawn exactly. The
chance that a rating of the treatment is higher is \\\sum\_{i \< j}
p\_{ri}\\ p\_{tj}\\, and the net share takes away the sum over \\i \>
j\\.

## References

Chechile, R. A. (2020). A Bayesian analysis for the Mann-Whitney
statistic. *Communications in Statistics - Theory and Methods, 49*(3),
670-696.
[doi:10.1080/03610926.2018.1549247](https://doi.org/10.1080/03610926.2018.1549247)

Cliff, N. (1993). Dominance statistics: Ordinal analyses to answer
ordinal questions. *Psychological Bulletin, 114*(3), 494-509.
[doi:10.1037/0033-2909.114.3.494](https://doi.org/10.1037/0033-2909.114.3.494)

Liddell, T. M., & Kruschke, J. K. (2018). Analyzing ordinal data with
metric models: What could possibly go wrong? *Journal of Experimental
Social Psychology, 79*, 328-348.
[doi:10.1016/j.jesp.2018.08.009](https://doi.org/10.1016/j.jesp.2018.08.009)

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
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
set.seed(1)
reviews <- data.frame(
  packaging = rep(c("old", "new"), each = 400),
  stars = c(
    sample(1:5, 400, TRUE, c(0.10, 0.10, 0.20, 0.35, 0.25)),
    sample(1:5, 400, TRUE, c(0.12, 0.06, 0.12, 0.30, 0.40))
  )
)
ratings <- best_ratings(reviews, stars, packaging,
  reference = "old", top = 4
)
ratings
#> stars  ratings from 1 to 5
#> 
#> A random rating of new against one of old:
#>   higher 41%, the same 25%, lower 33%
#>   net +8 points, 95% HDI [+1, +16]
#>   new tends to be rated higher with probability 98%
#>   ratings of 4 or more: +5 points, 95% HDI [-2, +12]
autoplot(ratings)
```
