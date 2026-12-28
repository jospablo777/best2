# From question to chart

best2 compares groups, wherever they come from: two versions of a page,
a drug and a placebo, two ways of teaching a class. It is an alternative
to hypothesis tests based on p-values: it gives the size of the
difference, the probability that it goes one way, and the probability
that it is too small to matter, and it draws them.

In this vignette we follow one analysis from start to end, the way we
run them ourselves: a team changed its checkout page and wants to know
whether people finish faster. The steps are the same for any two groups,
and section 10 repeats them with data from a study. best2 runs on Linux,
macOS and Windows; the README lists what each needs to install it.

``` r

library(best2)
head(checkout)
#> # A tibble: 6 × 3
#>   arm   minutes minutes_before
#>   <fct>   <dbl>          <dbl>
#> 1 old      7.59           6.79
#> 2 old      3.82           3.71
#> 3 old      6.36           7   
#> 4 old      7.04           6.35
#> 5 old      3.17           4.7 
#> 6 old      2.25           2.56
```

## 1. Decide what matters before looking

We always start here, before touching the data. A difference of a few
seconds does not justify the cost of the change, so the team decides,
before seeing the results, that differences within a quarter of a minute
are too small to matter. That range is the *region of practical
equivalence*, or ROPE. Shorter times are better.

The ROPE is set in the units of the outcome. It must come from what the
difference means for the product, before you look at the spread of the
data you are about to analyse; a ROPE derived from the observed standard
deviation changes the error rates of the decision (Campbell & Gustafson,
2024).

## 2. Fit

``` r

fit <- best_fit(checkout, minutes, arm, rope = 0.25, better = "lower", seed = 1)
```

`arm` is a factor whose first level, `old`, is the reference, so the
effect is `new` minus `old`. With a character column you name the
reference with `reference = "old"`.

The model gives each arm its own center and spread and uses t
distributions, so the few very slow sessions in the data do not pull the
estimate. This is the part of the model of Kruschke (2013) we like most:
we don’t have to remove outliers by hand and then defend the choice.

## 3. Read the result

``` r

fit
#> minutes: new minus old
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   -0.43  95% HDI [-0.66, -0.21]
#> 
#>   new lower with probability >99%
#>   Inside +/-0.25 (too small to matter): 6%
#>   Higher by more than 0.25: <1%
#>   Lower by more than 0.25: 94%
#> 
#> old: 800 rows, new: 800 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.0097.
```

The first number is what we read first: the estimate of the difference
in minutes, with its 95% highest density interval (HDI): the narrowest
range that holds the difference with 95% probability given the data and
the model. It is a Bayesian credible interval; the confidence intervals
of classical tests come later in this vignette.
`options(best2.interval = "eti")` reports the equal-tailed interval
instead, from the 2.5% to the 97.5% posterior quantile. The lines below
say how likely it is that the difference is too small to matter, and how
likely it is that it goes either way by more than that.

## 4. Decide

``` r

best_decide(fit)
#> For new - old, P(lower) is 0.943, within Monte Carlo error of the 0.95
#> threshold (MCSE 0.0062).
#> ℹ Refit with `sampler = best_sampler("precise")` before deciding?
#> ! Undecided: no zone holds more than 95% (below 94%, inside 6%, above <1%).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 new - old rope       -0.25       0.25   0.943   0.0572        0 undecided
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

We let the decision rule speak before we do. The default rule decides
when more than 95% of the posterior lies in one zone. With that
threshold the rule decides only when the same decision would follow for
any ratio of the costs of the two possible errors between 1/19 and 19
(Schwaferts & Augustin, 2020). When no zone holds more than 95% the
answer is “undecided”, and
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
says whether more data could change that.

## 5. Show it

``` r

autoplot(fit)
```

![Posterior of the difference in checkout
time](best2_files/figure-html/unnamed-chunk-5-1.png)

For readers who do not read densities, the same result as 20 equally
likely outcomes:

``` r

autoplot(fit, type = "dots")
```

![Twenty dots, one per equally likely
outcome](best2_files/figure-html/unnamed-chunk-6-1.png)

The charts are laid out for about 7 inches. For one column of a paper or
a phone, tell the style the width you will save at, and the text wraps
and shrinks to fit:

``` r

narrow <- autoplot(fit, style = best_style(width = 3.5))
ggplot2::ggsave("checkout.png", narrow, width = 3.5, height = 2.8)
```

## 6. Use what was measured before the test

Each user’s checkout time in the week before the test predicts their
time during it. Adjusting for it narrows the interval without changing
what is estimated, because the covariate was measured before assignment.

``` r

adjusted <- best_fit(
  checkout, minutes, arm,
  covariates = minutes_before,
  rope = 0.25, better = "lower", seed = 1
)
adjusted
#> minutes: new minus old, adjusted for minutes_before
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric, at equal covariates, for
#> the population that the rows come from.
#> 
#>   -0.38  95% HDI [-0.50, -0.27]
#> 
#>   Without covariates: -0.43 [-0.66, -0.21]
#>   Covariates explain 36% of the outcome variance: the difference has 70% of its unadjusted variance, worth 1.44 times the rows.
#> 
#>   new lower with probability >99%
#>   Inside +/-0.25 (too small to matter): 1%
#>   Higher by more than 0.25: <1%
#>   Lower by more than 0.25: 99%
#> 
#> old: 800 rows, new: 800 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.0039.
```

The print shows the unadjusted estimate next to the adjusted one, so the
effect of the adjustment is visible (Freedman, 2008). When there are
several covariates, the next question is which of them did it:

``` r

autoplot(adjusted, type = "adjustment")
```

![From the difference without covariates to the one with
them](best2_files/figure-html/unnamed-chunk-9-1.png)

Each bar is what one covariate adds or takes because the arms were not
equal in it, and the order of the bars doesn’t change their size
(Gelbach, 2016). Covariates can be numbers or categories, such as the
device or the country.

There is one rule we can’t bend: a covariate must be measured before the
test. If the new page changes it, the adjustment takes away part of the
effect we are looking for.
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
warns when the adjusted estimate leaves the interval of the raw one,
which is how that mistake usually looks.

## 7. Other measures of the effect

``` r

best_effects(adjusted)
#> new - old  median and 95% HDI of minutes
#>   Difference                      -0.38  [-0.495, -0.266]
#>   Lift (%)                        -5.95  [-7.73, -4.23]
#>   Effect size (by scale)         -0.417  [-0.55, -0.294]
#>   Effect size (by SD)            -0.246  [-0.327, -0.168]
#>   Ratio of scales                  1.03  [0.939, 1.13]
#>   Probability of superiority      0.405  [0.377, 0.432]
#>   Overlap                         0.847  [0.801, 0.89]
#>   Difference without covariates  -0.429  [-0.661, -0.21]
#> 
#> The difference is the difference in centers, the location of a Student-t
#> distribution, which are the means only if the values are symmetric, at equal
#> covariates, for the population that the rows come from.
#> Another seed would move each limit by about 2% of the width of its interval.
#> The HDI of a ratio or a percentage depends on its scale, and the equal-tailed
#> interval doesn't (Etz et al., 2024): `interval = "eti"`.
#> The columns are contrast, metric, median, lower and upper; see ?best_effects for what each metric means.
```

`lift_pct` is the difference as a percentage of the reference center.
`superiority` is the probability that a random user of the new page
takes longer than a random user of the old one; one minus it is the
chance they are faster. Since this fit is adjusted, the two users are
ones with the same checkout time in the week before.

## 8. Check the fit

``` r

glance(adjusted)
#> # A tibble: 1 × 10
#>    nobs n_arms n_points n_draws rhat_max ess_min divergences seconds converged
#>   <int>  <int>    <int>   <int>    <dbl>   <dbl>       <int>   <dbl> <lgl>    
#> 1  1600      2     1600    4000     1.00   2968.           0    4.50 TRUE     
#> # ℹ 1 more variable: variance_ratio <dbl>
```

`converged` reports whether every parameter passed the convergence rules
(R-hat below 1.01, effective sample sizes of at least 400). When a check
fails,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns, names the parameter and suggests the fix.

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
also looks at the data and at the design: users with several rows,
groups with a strange size, many equal values. The fit keeps those
warnings, so they don’t get lost:

``` r

best_notes(adjusted)
#> ✔ No warnings and no notes. best_check() and best_assumptions() look deeper.
```

``` r

autoplot(adjusted, type = "predictive")
```

![Data of each arm and the model's
predictions](best2_files/figure-html/unnamed-chunk-13-1.png)

Where the black ticks sit on top of the dots, the model reproduces the
data. The fit is adjusted, so the dots show each user’s time at the
average `minutes_before`, the outcome this model describes.

## 9. Compare with classical results

Many readers will ask for the p-value, and that’s fine.
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
puts the classical results next to the posterior: Welch’s t test, Yuen’s
test of trimmed means (the closest classical match to the centers of the
t model), and two one-sided tests against the ROPE.

``` r

best_frequentist(adjusted, checkout)
#> Frequentist results next to the Bayesian ones
#> A second view of the same data, not independent confirmation.
#> The Bayesian row estimates the difference in centers, the location of a
#> Student-t distribution, which are the means only if the values are symmetric,
#> at equal covariates, for the population that the rows come from.
#> 
#> new - old
#>   Bayesian, 95% HDI                  -0.38  [-0.50, -0.27]  decision: better
#>   Welch t, 95% CI                    -0.21  [-0.58, 0.16]  p = 0.26, TOST p = 0.42  decision: undecided
#>   Yuen trimmed, 95% CI               -0.42  [-0.65, -0.18]  p < 0.001, TOST p = 0.91  decision: undecided
#>   Lin regression (HC2), 95% CI       -0.18  [-0.48, 0.13]  p = 0.26, TOST p = 0.32  decision: undecided
#>   Yuen trimmed, CUPED, 95% CI        -0.36  [-0.48, -0.24]  p < 0.001, TOST p = 0.97  decision: better
#> 
#> TOST p below 0.05 means the 90% CI lies inside the ROPE (Schuirmann, 1987).
```

Read each row by what it estimates. The Bayesian fit and Yuen’s test
estimate the difference in centers, the typical checkout time; for this
adjusted fit the row to compare is Yuen’s test on the CUPED-adjusted
outcome, and the two are close. Welch’s test and Lin’s regression
estimate the difference in means, which is smaller here, because
checkout times have a long right tail and a few very slow checkouts pull
the means. That gap comes from the question (centers or means), and both
kinds of method show it;
[`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
shows how to choose, and `family = "lognormal"` gives a Bayesian
estimate of the means.

When both kinds of method estimate the same thing, they should agree:
Campbell and Gustafson (2024) show that the HDI and ROPE rule and
frequentist equivalence tests can be reverse engineered from one another
almost exactly. So we read the classical results as a second view of the
same data; they can’t confirm the first one the way a new experiment
would. Their real use is as a diagnostic.
`best_check(adjusted, data = checkout)` compares the Bayesian estimate
with its matching classical one and warns when they drift apart by more
than one standard error, which in the package’s simulations happened in
fewer than 1% of fits where the model was right. When it warns, look at
the prior and at the predictive checks first, since a prior that
dominates or a model that misses the tails are the usual causes.

One thing we recommend against: picking the Bayesian or the classical
answer after seeing which one you like. Decide which rule makes the call
before the test starts (the plan in
[`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
does this), and report the other one as context.

## 10. The same steps for a study

Nothing above needs a product or a website. `smart_drug` holds the
fictitious IQ scores of 47 people who took a drug and 42 who took a
placebo, the example of Kruschke (2013). Before looking, we take
differences under one IQ point as too small to matter:

``` r

iq_fit <- best_fit(smart_drug, iq, group, rope = 1, seed = 1)
iq_fit
#> iq: drug minus placebo
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   1.03  95% HDI [0.12, 1.90]
#> 
#>   drug higher with probability 99%
#>   Inside +/-1 (too small to matter): 48%
#>   Higher by more than 1: 52%
#>   Lower by more than 1: <1%
#> 
#> placebo: 42 rows, drug: 47 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.035.
```

``` r

autoplot(iq_fit, type = "estimation")
```

![IQ scores of both groups next to the posterior of their
difference](best2_files/figure-html/unnamed-chunk-16-1.png)

On the left, each dot is a person and each line the center of a group.
On the right, the posterior of the difference, on the same scale and
enlarged. The drug group scores higher with 99% probability, and the
difference is about one point. Whether one point matters is still open,
since about half of the posterior lies inside the ROPE.

Welch’s *t* test gives p = 0.11 for the same data, and many reports
would end there with “no significant difference”. The size of the
difference and what we still don’t know about it are more useful to
whoever plans the next study.

### Before and after: pairs

Often the two groups are the same people measured twice, or come in
pairs: twins, two eyes, two stores of the same street. Around 1970 a
study chose two classes in each of eight schools, and one of the two
watched *The Electric Company*, a television program that teaches to
read. These are the reading scores of the classes at the end (Imbens &
Rubin, 2015, table 10.1):

``` r

reading <- data.frame(
  school = rep(1:8, 2),
  television = rep(c("no", "yes"), each = 8),
  score = c(
    54.6, 56.5, 75.2, 75.6, 55.3, 59.3, 87.0, 73.7,
    60.6, 55.5, 84.8, 101.9, 70.6, 78.4, 84.2, 108.6
  )
)
paired <- best_fit(reading, score, television,
  reference = "no", pair = school, seed = 1
)
paired
#> score: yes minus no, within pairs
#> Estimates the mean difference within pairs, as the center of the differences.
#> 
#>   13  95% HDI [1, 25]
#> 
#>   The two values of a pair correlate 0.71: the pairs are worth 2.9 times as many rows in two separate groups.
#> 
#>   yes higher with probability 98%
#> 
#> 8 pairs. Student-t model of the differences, default priors. Another seed would
#> move the limits by about 0.78.
#> 
#> Few rows: an estimate that stands out here is often larger than the truth. Read
#>   the whole interval.
```

With `pair = school` each school is compared with itself. If we forget
it, the good schools and the bad ones go into the same bag, and the
differences between schools hide the effect of the program:

``` r

apart <- best_fit(reading, score, television, reference = "no", seed = 1)
apart
#> score: yes minus no
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   12  95% HDI [-8, 30]
#> 
#>   yes higher with probability 90%
#> 
#> no: 8 rows, yes: 8 rows. Student-t model, default priors. Another seed would
#> move the limits by about 0.95.
```

Same data, same model, and an interval 1.6 times as wide that now
includes zero. If your rows come in pairs, say so.

## 11. Other kinds of data

Minutes and IQ scores are measurements, and the default model compares
their typical values. For other questions we change one word, `family`:

``` r

# The mean, or a total: revenue, cost, time. Zeros and long tails welcome.
best_fit(visits, revenue, page, family = "mean")
# A yes or no: did the visitor buy?
best_fit(visits, bought, page, family = "binomial")
# How many: orders, errors, visits per user.
best_fit(users, orders, page, family = "count")
# How long until it happens, with people still waiting.
best_fit(users, days, page, family = "survival", event = left, horizon = 30)
```

The typical value and the mean are different things when a few values
are very large. If somebody will multiply your result by the number of
customers, they need the mean.
[`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.md)
helps you choose, and shows where each family works and where it stops
working.

## Where to go next

For a real A/B test we do more before and after this analysis: we check
the metric with simulated A/A tests, plan the size and the looks, and
check the data before reading any effect.
[`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
walks through that, and
[`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.md)
covers what the verdicts mean and what a test assumes about the people
in it.

Before the first analysis that matters, read
[`vignette("good-practices")`](https://jospablo777.github.io/best2/articles/good-practices.md).
It shows the mistakes that people make with a tool like this one, with
charts, and it ends in a checklist. If you prefer to learn by finding
the mistakes yourself, try the exercise of
[`vignette("troubled-test")`](https://jospablo777.github.io/best2/articles/troubled-test.md).

## References

Campbell, H., & Gustafson, P. (2024). The Bayes factor, HDI-ROPE, and
frequentist equivalence tests can all be reverse engineered, almost
exactly, from one another. *Psychological Methods, 29*(3), 613-623.
<https://doi.org/10.1037/met0000507>

Freedman, D. A. (2008). On regression adjustments in experiments with
several treatments. *The Annals of Applied Statistics, 2*(1), 176-196.
<https://doi.org/10.1214/07-AOAS143>

Gelbach, J. B. (2016). When do covariates matter? And which ones, and
how much? *Journal of Labor Economics, 34*(2), 509-543.
https://doi.org/10.1086/683668

Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
social, and biomedical sciences*. Cambridge University Press.
<https://doi.org/10.1017/CBO9781139025751>

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
<https://doi.org/10.1037/a0029146>

Schwaferts, P., & Augustin, T. (2020). *Bayesian decisions using regions
of practical equivalence (ROPE): Foundations*. Technical Report 235,
Department of Statistics, LMU Munich.
