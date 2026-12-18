# best2

best2 estimates how much two groups differ, with the Bayesian model of
Kruschke (2013) fitted by Stan. It is made for A/B tests and
experiments: it takes a data frame, tells you the size of the difference
in the units of your outcome with its uncertainty, says whether the
difference is large enough to matter, and draws charts that a reader
understands without a statistics course.

The model uses a t distribution for each group, so a few extreme values
do not distort the result, and it gives each group its own spread.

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
#>   -0.38  95% interval [-0.49, -0.26]
#> 
#>   Without covariates: -0.43 [-0.64, -0.20]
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
#> 
#> # A tibble: 1 × 10
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 new - old rope       -0.25       0.25   0.986   0.0142        0 better  
#> # ℹ 2 more variables: loss_treatment <dbl>, loss_reference <dbl>
```

``` r

autoplot(fit, type = "overview")
```

![Overview of the effect of the new checkout
page](reference/figures/README-overview-1.png)

[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
gives the percent lift, standardized effect sizes and the probability
that a random user of one page is faster than a random user of the
other.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws eleven charts; `type = "dots"` shows the result as 20 equally
likely outcomes, which most readers estimate more precisely than a
density.

## Compared with BEST

best2 succeeds the `BEST` package by John Kruschke and Mike Meredith,
archived on CRAN in 2023. It reproduces the posterior of `BEST` when its
priors are requested (`best_priors("classic")`), and adds:

|  | BEST | best2 |
|----|----|----|
| Sampler | JAGS, a separate installation | Stan, compiled with the package |
| Time for 89 rows | 24.7 s | 0.3 s |
| One million rows per group | not practical | about 2 s |
| Groups | two | two or more, or one against a value |
| Covariates | none | one slope per group (CUPED for large data) |
| Decision | HDI and ROPE | ROPE rule with stated costs; HDI rule on request |
| Checks | posterior predictive plot | [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md): convergence, predictive statistics, influence, prior sensitivity, sample ratio mismatch; shift and PIT charts |
| Reporting | none | [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md) writes the items of the Bayesian analysis reporting guidelines |
| Planning | power by simulation | ROPE candidates, plans with interim looks, monitoring with actions, power with looks, shrinkage across tests |
| Output | lists and base graphics | tibbles, `broom` methods, `ggplot2` charts |

## Learn more

- [`vignette("best2")`](https://jospablo777.github.io/best2/articles/best2.md)
  walks through one analysis from question to chart.
- [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
  plans, monitors and decides an A/B test.
- [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
  covers skewed data, zeros and bounds.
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
