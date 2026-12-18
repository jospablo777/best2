# best2

best2 estimates how much two groups differ, with the Bayesian model of
Kruschke (2013) fitted by Stan. I built it for A/B tests and
experiments: it takes a data frame, tells you the size of the difference
in the units of your outcome with its uncertainty, says whether the
difference is large enough to matter, and draws charts that a reader
understands without a statistics course.

The model uses a t distribution for each group, so a few extreme values
do not distort the result, and it gives each group its own spread.
Around it, best2 carries the checks that make an A/B result trustworthy:
the metric before the test, the data before the effect, the plan before
the looks, and the classical tests next to the posterior for anyone who
wants a second view.

## Installation

``` r

# Development version
pak::pak("jospablo777/best2")
```

The compiled model ships with the package, so no compiler or extra
system library is needed on Windows or macOS.

## Example

`checkout` holds checkout times from a simulated test of a new page.
Shorter is better, and differences under a quarter of a minute are too
small to matter.

``` r

library(best2)

fit <- best_fit(
  checkout, minutes, arm,
  covariates = minutes_before,
  rope = 0.25,
  better = "lower",
  seed = 1
)
fit
#> minutes: new minus old, adjusted for minutes_before
#> 
#>   -0.38  95% HDI [-0.49, -0.27]
#> 
#>   Without covariates: -0.43 [-0.65, -0.22]
#>   Covariates explain 36% of the outcome variance: the difference has 70% of its unadjusted variance, worth 1.44 times the rows.
#> 
#>   new lower with probability >99%
#>   Inside +/-0.25 (too small to matter): 1%
#>   Higher by more than 0.25: <1%
#>   Lower by more than 0.25: 99%
#> 
#> old: 800 rows, new: 800 rows. Student-t model, default priors.
```

The checkout time in the week before the test is a covariate: it narrows
the interval to about half of the unadjusted one, which the print shows
next to it.

``` r

best_decide(fit)
#> ✔ new is lower than old by more than 0.25 (probability 99%).
#> A single analysis at the planned size. Deciding again as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 10
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 new - old rope       -0.25       0.25   0.987   0.0127        0 better  
#> # ℹ 2 more variables: loss_treatment <dbl>, loss_reference <dbl>
```

``` r

autoplot(fit, type = "overview")
```

![Overview of the effect of the new checkout
page](reference/figures/README-overview-light.png)

[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
gives the percent lift, standardized effect sizes and the probability
that a random user of one page is faster than a random user of the
other.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws eleven charts; `type = "dots"` shows the result as 20 equally
likely outcomes, which most readers estimate more precisely than a
density.

## Before, during and after a test

I wrote best2 to cover a test from start to end, with the checks I want
at each step:

- **Before:**
  [`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
  runs simulated A/A tests on your historical data to see if the metric
  behaves when nothing changes, and
  [`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md)
  tries caps and a log scale on a heavy-tailed metric and recommends the
  least aggressive version that passes.
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  fixes the ROPE, the size, the looks, the cap and the priors, and
  reports the error rates of the plan.
- **During:**
  [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
  tests the arm sizes, units that switched arms, triggered units and
  covariate balance before any effect is read;
  [`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
  turns event logs into one row per user.
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  applies the plan at each look, with spending boundaries or a Bayes
  factor rule that allows looks at any time.
  [`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md)
  says how the test is likely to end.
- **After:**
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  for one metric and
  [`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md)
  for success metrics and guardrails;
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  and
  [`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md)
  for the fit and for effects that fade;
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  for the classical tests next to the posterior;
  [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
  for ratio metrics such as revenue per session;
  [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
  [`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md)
  and
  [`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md)
  for the questions that come next;
  [`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md)
  and
  [`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md)
  for users who affect each other and tests that run together.
- **Across tests:**
  [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  keeps every result,
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  learns what effects to expect, and
  [`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)
  shows how strict the launch bar should be.

## Compared with BEST

best2 succeeds the `BEST` package by John Kruschke and Mike Meredith,
archived on CRAN in 2023. It reproduces the posterior of `BEST` when its
priors are requested (`best_priors("classic")`), and adds:

|  | BEST | best2 |
|----|----|----|
| Sampler | JAGS, a separate installation | Stan, compiled with the package |
| Time for 89 rows | 24.7 s | 0.3 s |
| One million rows per group | not practical | about 2 s |
| Groups | two | two or more, ranked, or one against a value |
| Outcomes | measured | measured, conversions, counts per unit or per exposure (negative binomial), skewed positive (lognormal), zeros and positive values (hurdle), ratio metrics |
| Covariates | none | one slope per group, as CUPED does, also for conversions and counts |
| Decision | HDI and ROPE | ROPE rule with stated costs, HDI rule on request, Bayes factors, several metrics with guardrails, a warning when the same test is decided again |
| Checks | posterior predictive plot | [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md): convergence, predictive statistics, influence, prior sensitivity, agreement with classical tests; checks of the data, of the metric and of stability over time; shift and PIT charts |
| Reporting | none | [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md) writes the items of the Bayesian analysis reporting guidelines |
| Planning | power by simulation | ROPE candidates, plans with interim looks or looks at any time, CUPED, monitoring with actions, power with looks, predictive probability of success, shrinkage across tests |
| Output | lists and base graphics | tibbles, `broom` methods, `ggplot2` charts, JSON for pipelines, SQL that aggregates in the database, a registry of results |

## Learn more

- [`vignette("best2")`](https://jospablo777.github.io/best2/articles/best2.md)
  walks through one analysis from question to chart.
- [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
  checks the metric, plans, monitors and decides an A/B test.
- [`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.md)
  reads a result: what each verdict means, surprising wins, many
  metrics, interference.
- [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
  covers skewed data, zeros and bounds.
- [`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)
  says what the default prior believes and when to change it.
- [`vignette("automation")`](https://jospablo777.github.io/best2/articles/automation.md)
  runs tests from a scheduled job.
- [`vignette("migrating-from-best")`](https://jospablo777.github.io/best2/articles/migrating-from-best.md)
  maps `BEST` code to best2.
- [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
  writes out the model and its validation.
- [`?best_fit`](https://jospablo777.github.io/best2/reference/best_fit.md),
  [`?best_decide`](https://jospablo777.github.io/best2/reference/best_decide.md)
  and
  [`?autoplot.best2_fit`](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md)
  document every option.

## Credit

The model and the region of practical equivalence come from:

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
<https://doi.org/10.1037/a0029146>

The `BEST` package by John K. Kruschke and Mike Meredith implemented it
first. best2 shares no code with it.
