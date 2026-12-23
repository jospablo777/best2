# The effect on the people who took the treatment

We offer a new feature to half of the users, and only some of them try
it.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
gives the effect of the *offer*, on everybody who got it. To know what
the feature did for the people who used it, it is tempting to compare
the users who tried it with those who didn't. That comparison is wrong:
the people who try new things were different before the test. In the
trial of the example it doubles the effect.

## Usage

``` r
best_uptake(
  data,
  outcome,
  group,
  took,
  reference = NULL,
  mass = 0.95,
  interval = interval_type(),
  draws = 10000,
  seed = 1
)
```

## Arguments

- data:

  A data frame with one row per unit.

- outcome:

  Numeric or logical column with the outcome.

- group:

  Column with the arm each unit was *assigned* to.

- took:

  Logical or 0/1 column: whether the unit *took* the treatment.

- reference:

  Value of `group` that was not offered the treatment. `NULL` takes the
  first.

- mass, interval:

  Probability and kind of the credible interval, as in
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md).

- draws:

  Posterior draws.

- seed:

  Integer seed.

## Value

A tibble of class `best2_uptake` with three rows per treatment: `offer`
(the effect of being offered the treatment), `uptake` (the share of
people the offer moved to take it) and `takers` (the effect on them),
each with `median`, `lower`, `upper` and `p_positive`. The attribute
`naive` holds the comparison between those who took the treatment and
those who didn't, which the print shows as a warning.

## Details

`best_uptake()` uses the random offer instead. The offer can only change
the outcome of the people who took the treatment because of it, so the
effect on them is the effect of the offer divided by the share of people
it moved (Angrist et al., 1996; Imbens & Rubin, 2015, ch. 23). It is the
average over those people, and says nothing about the ones who would
never take the treatment.

## What it assumes

- The offer was random.
  [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
  tests the arm sizes.

- The offer does nothing by itself to the people who don't take the
  treatment. A message that annoys those who ignore it breaks this, and
  the data can't tell.

- Nobody does the opposite of the offer: no one takes the treatment only
  because it was not offered.

Use it to learn how well the treatment works. To decide on a launch, the
effect of the offer is usually the right number, because after the
launch people will also be free not to use it.

## Formulas

With \\\bar y_k\\ the mean outcome of arm \\k\\ and \\\bar w_k\\ the
share that took the treatment, the effect on the takers is \$\$\tau =
\frac{\bar y_t - \bar y_r}{\bar w_t - \bar w_r}.\$\$ The two means of
each arm are drawn together from their joint posterior, a bivariate t
distribution around the sample means with their covariance matrix over
\\n_k\\, so the uncertainty of the uptake and its correlation with the
outcome enter the interval.

## References

Angrist, J. D., Imbens, G. W., & Rubin, D. B. (1996). Identification of
causal effects using instrumental variables. *Journal of the American
Statistical Association, 91*(434), 444-455.
[doi:10.1080/01621459.1996.10476902](https://doi.org/10.1080/01621459.1996.10476902)

Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
social, and biomedical sciences*. Cambridge University Press.
[doi:10.1017/CBO9781139025751](https://doi.org/10.1017/CBO9781139025751)

Sommer, A., & Zeger, S. L. (1991). On estimating efficacy from clinical
trials. *Statistics in Medicine, 10*(1), 45-52.
[doi:10.1002/sim.4780100110](https://doi.org/10.1002/sim.4780100110)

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
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md)

## Examples

``` r
# Vitamin A was offered to the children of some villages in Indonesia, and
# one in five did not get it (Sommer & Zeger, 1991). Did it save lives?
children <- data.frame(
  offered = rep(c("no", "yes"), c(11588, 12094)),
  took = rep(c(FALSE, FALSE, TRUE), c(11588, 2419, 9675)),
  survived = rep(
    c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE),
    c(11514, 74, 2385, 34, 9663, 12)
  )
)
best_uptake(children, survived, offered, took)
#> survived: the offer and the people who took it (took)
#> 
#> yes - no
#>   Everybody who was offered it:  0.00258  95% HDI [0.000728, 0.0044]
#>   People the offer moved:        80%
#>   Those people:                  0.00323  95% HDI [0.000969, 0.00556]
#> 
#> ! Comparing who took it with who didn't would say 0.00647. Don't: they chose,
#> and they were different before the test.
```
