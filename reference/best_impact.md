# What a test, or a year of tests, brings in total

A test reports a difference per unit. The people who decide ask for the
total: how many minutes saved, how much revenue, what share of the whole
business. `best_impact()` answers for one test, from a
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
and for a program of launches, from a
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
and carries the uncertainty of the effect into the answer.

## Usage

``` r
best_impact(x, ...)

# S3 method for class 'best2_fit'
best_impact(
  x,
  reach = NULL,
  coverage = NULL,
  persistence = 1,
  value = 1,
  cost = 0,
  contrast = 1,
  mass = 0.95,
  interval = interval_type(),
  seed = 1,
  ...
)

# S3 method for class 'best2_shrink'
best_impact(
  x,
  reach = NULL,
  coverage = NULL,
  persistence = 1,
  launched = NULL,
  date = NULL,
  mass = 0.95,
  interval = interval_type(),
  seed = 1,
  ...
)
```

## Arguments

- x:

  A fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  with two or more arms, or the result of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

- ...:

  Not used.

- reach:

  Units that the change reaches over the period you care about, such as
  the visitors of one year. For a program, one number or one per test,
  in the order of `x$experiments`.

- coverage:

  Share of the metric's total that comes from the units in the test,
  between 0 and 1. For a program whose estimates are relative lifts,
  give `coverage` in place of `reach`, one number or one per test, to
  get the lift of the whole business.

- persistence:

  Average share of the effect that lasts over the period: one number, or
  two for a range within which every value is equally likely. The
  default 1 keeps the whole effect.

- value:

  Worth of one unit of the outcome, such as the cost of one minute.

- cost:

  One-time cost of the change, in the units of `value`.

- contrast:

  Which treatment to compare with the reference, for fits with more than
  two arms.

- mass, interval:

  As in
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md).

- seed:

  Seed for the draws of `persistence` and for the replays of
  nonparametric shrinkage fits.

- launched:

  Which tests shipped: `TRUE` or `FALSE` per test. Default, the launch
  rule of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

- date:

  Optional launch date of each test, for the curve over time.

## Value

An object of class `best2_impact`: a tibble `summary` with one row per
`quantity`, its `median` and interval `lower` and `upper`, and
`p_positive`, the probability that it is above zero; the posterior
`draws` of each quantity; `raw_total`, the total that the raw estimates
promise; and for a program a tibble `timeline` with the sum after each
launch.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the posterior of one test or the curve of a program.

## Details

*One test.* With `reach`, the units that will meet the change, the total
is the difference per unit times `reach`. With `coverage`, the share of
the metric's total that comes from the units in the test, the global
lift is the relative lift of the test times `coverage`: a checkout that
lifts its own revenue by 10% and brings 20% of all the revenue lifts the
whole by 2% (Datadog, 2026; Ye, 2025). Coverage is a share of the metric
and not of the users, and it holds for metrics that add up over units.
Ratio metrics, such as revenue per session, do not dilute this way (Deng
& Hu, 2015); compute those on everyone with
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md).

A total is a sum, so it needs means. The default Student-t model
estimates the center of each arm, which is the mean only when the
outcome is symmetric. With skewed outcomes, such as revenue,
`best_impact()` warns when the two disagree; fit those with
`family = "mean"`.

*A program of launches.* Adding up the raw estimates of the winners
gives too much, since the winners were partly lucky. `best_impact()`
adds up the shrunken effects of the launched tests and shows the raw sum
next to it. With `date` it adds them up over time, and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the two curves. The tests that were not launched are reported on
their own line, as what the program avoided. That number takes for
granted that every one of them would have shipped without a test, which
is seldom true (Stotz et al., 2026), so it is never added to the gain.

Shrinking removes most of the winner's curse and not all of it: the
tests are launched because their shrunken effects came out high, with a
distribution of effects that was itself estimated from them. With
`effects = "nonparametric"`, `best_impact()` replays the whole program
200 times from the fitted distribution, with the same launch rule, and
takes away the optimism that it finds. This takes a few seconds, and
needs the launches to be those of the rule. A `"t"` or `"normal"` fit
carries the uncertainty of the distribution and gives intervals that
hold the truth, and its total still runs high when most changes do
nothing: by 20% in our simulations
([`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)).
With 50 tests or more, prefer the nonparametric fit for this question.

Three assumptions do most of the work, and no data of the test can check
them. The effect lasts (`persistence`), the units to come are like the
units of the test, and the effects of several launches add up. The only
direct check is a holdback: a group that gets none of the changes.

## Formulas

With \\\Delta\\ the difference per unit, \\R\\ the reach, \\h\\ the
persistence, \\v\\ the value of one outcome unit and \\C\\ the cost,
\$\$\mathrm{total} = h R \Delta, \quad \mathrm{net} = \pm v h R \Delta -
C, \quad \mathrm{global\\ lift} = h\\ q\\ \Delta / \mu_r,\$\$ where the
sign is negative when lower is better, \\\mu_r\\ is the mean of the
reference and \\q\\ the coverage: the metric's total over the units in
the test, divided by its total over everyone, both without the change.
The formulas are applied to every posterior draw. For a program with
launched set \\L\\ and effects \\\theta_j\\, \$\$\mathrm{total} = h
\sum\_{j \in L} R_j \theta_j, \quad \mathrm{avoided} = -h \sum\_{j
\notin L} R_j \theta_j.\$\$

## References

Datadog. (2026). *Global lift* and *Cumulative impact*. Datadog
documentation. Retrieved December 18, 2026, from
<https://docs.datadoghq.com/experiments/statistics/global_lift/> and
<https://docs.datadoghq.com/experiments/concepts/cumulative_impact/>

Deng, A., & Hu, V. (2015). Diluted treatment effect estimation for
trigger analysis in online controlled experiments. In *Proceedings of
the Eighth ACM International Conference on Web Search and Data Mining*
(pp. 349-358).
[doi:10.1145/2684822.2685307](https://doi.org/10.1145/2684822.2685307)

Laird, N. M., & Louis, T. A. (1987). Empirical Bayes confidence
intervals based on bootstrap samples. *Journal of the American
Statistical Association, 82*(399), 739-750.
[doi:10.1080/01621459.1987.10478490](https://doi.org/10.1080/01621459.1987.10478490)

Stotz, N., Müller, M. J. I., Alvarez, A., Anderson, K., Filev, R.,
Gregory, D., Haydon, M., et al. (2026). *Top challenges in online
experimentation: Insights from the 2026 Booking.com Experimentation
Conference*.

Ye, J. (2025, June 20). Measuring commercial impact at scale at Canva.
*Canva Engineering Blog*.
<https://www.canva.dev/blog/engineering/measuring-commerical-impact-at-scale/>

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md),
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md),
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
fit <- best_fit(checkout, minutes, arm, better = "lower", seed = 1)
# 200,000 checkouts a year, a minute of waiting costs 0.10 dollars, the
# change costs 5,000, and between half and all of the effect will last.
impact <- best_impact(fit,
  reach = 200000, value = 0.1, cost = 5000, persistence = c(0.5, 1)
)
impact
#> Impact of new against old
#>   minutes over 200,000 units: -62,500, 95% HDI [-108,000, -25,200]
#>   from the centers of the arms; the raw means, which outliers can move, give -32,000. For a total of means refit with family = "mean".
#>   net value after a cost of 5,000: 1,250, 95% HDI [-2,480, 5,790]; it pays off with probability 72%
#>   Assumes that between 50% and 100% of the effect lasts.
autoplot(impact)


set.seed(1)
true <- 0.2 * rt(40, 3)
past <- data.frame(
  id = 1:40, lift = true + rnorm(40, 0, 0.3), se = 0.3,
  day = as.Date("2026-01-05") + 7 * (1:40)
)
shrunk <- best_shrink(past, lift, se, label = id)
#> Warning: The fit of the distribution of effects did not converge.
#> ℹ Refit with `sampler = best_sampler("precise", adapt_delta = 0.999)`?
year <- best_impact(shrunk, date = past$day)
year
#> Impact of 23 launches out of 40 tests
#>   total: 3.62, 95% HDI [0.915, 6.5]
#>   the raw estimates add up to 7.15, 2 times as much: the winner's curse
#>   avoided, if every other test had shipped: 2.44, 95% HDI [0.0421, 5.1]
#>   Assumes that the whole effect lasts (see `persistence`). The effects of the launches are taken to add up; only a holdback can check that.
autoplot(year)

# }
```
