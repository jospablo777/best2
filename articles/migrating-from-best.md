# Migrating from BEST

`best2` fits the model of Kruschke (2013) that the `BEST` package made
popular, and with `best_priors("classic")` it reproduces `BEST`’s
posterior. This vignette maps `BEST` code to `best2` code and explains
the places where the two differ on purpose.

``` r

library(best2)
```

## Installation

`BEST` needs JAGS, a separate program installed outside R. `best2` ships
its model compiled, through `rstan`, and installs like any other
package.

## From two vectors to a data frame

`BESTmcmc(y1, y2)` takes two vectors. `best2` takes a data frame with
one column for the outcome and one for the group, as other modelling
functions in R do:

``` r

drug <- smart_drug$iq[smart_drug$group == "drug"]
placebo <- smart_drug$iq[smart_drug$group == "placebo"]

data <- data.frame(
  iq = c(drug, placebo),
  group = rep(c("drug", "placebo"), c(length(drug), length(placebo)))
)
```

`smart_drug` already has this form, so in practice you pass it directly.

## The sign of the effect

`BESTmcmc(y1, y2)` reports `mu1 - mu2`, so the sign depends on the order
of the arguments. `best2` reports treatment minus reference, and you
name the reference. A character column needs `reference`; with a factor,
the first level is the reference.

``` r

fit <- best_fit(data, iq, group, reference = "placebo", rope = 2, seed = 1)
fit
#> iq: drug minus placebo
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   1.03  95% HDI [0.12, 1.90]
#> 
#>   drug higher with probability 99%
#>   Inside +/-2 (too small to matter): 98%
#>   Higher by more than 2: 2%
#>   Lower by more than 2: <1%
#> 
#> placebo: 42 rows, drug: 47 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.035.
```

`BESTmcmc(drug, placebo)` and this fit estimate the same difference,
drug minus placebo.

## Translation table

| `BEST` | `best2` |
|----|----|
| `BESTmcmc(y1, y2)` | `best_fit(data, y, group, reference = ...)` |
| `BESTmcmc(y1, y2, priors = NULL)` (the published priors) | `best_fit(..., priors = best_priors("classic"))` |
| `BESTmcmc(y1)`, one group against 0 | `best_fit(data, y, reference = 0)` |
| `BESTmcmc(..., doPriorsOnly = TRUE)` | `best_fit(..., prior_only = TRUE)` |
| `BESTmcmc(..., numSavedSteps = 1e5)` | `best_fit(..., sampler = best_sampler("precise"))` |
| `summary(fit)` | `best_effects(fit)` and `best_decide(fit)` |
| `plot(fit, ROPE = c(-1, 1))` | `best_fit(..., rope = 1)` then `autoplot(fit, style = "kruschke")` |
| `plotAll(fit)` | `autoplot(fit, type = "overview", style = "kruschke")` |
| `plotPostPred(fit)` | `autoplot(fit, type = "predictive", style = "kruschke")` |
| `pairs(fit)` | `bayesplot::mcmc_pairs(as_draws_df(fit))` |
| `fit$mu1`, `fit$sigma2`, … | `as_draws_df(fit)$mu_reference`, `$sigma_treatment`, … |

In `best2` the ROPE belongs to the fit, because it is part of the
question. It is set once, before looking at the results, and every
chart, table and decision uses it.

## Charts in the style of the paper

``` r

autoplot(fit, type = "overview", style = "kruschke")
```

![Overview in the style of Kruschke (2013): posterior histograms of the
centers, scales, normality, differences and effect size, with the data
of each group. drug minus placebo: 1.03, 95% HDI 0.12 to
1.90](migrating-from-best_files/figure-html/unnamed-chunk-4-1.png)

The Kruschke style follows the figures of the 2013 paper, with two
changes: the scale parameters are labelled as scales (the SD of a t
distribution is larger than its scale), and labels sit outside the bars
so they don’t cover the interval. The default style, `"modern"`, draws
the charts chosen from studies of how readers judge uncertainty;
[`vignette("best2")`](https://jospablo777.github.io/best2/articles/best2.md)
shows them.

## Priors

`best_priors("classic")` gives the priors of the paper. They are broad
enough that the data decide the posterior, and `best2` with these priors
reproduces `BEST`. The table compares the two on four data sets, with 16
runs of `BEST` 0.5.4 and 16 of `best2` on each. `gap_mean`, `gap_q025`
and `gap_q975` are the gaps of the mean and of the 2.5% and 97.5%
quantiles, in posterior standard deviations, and `max_abs_z` is the
largest of the three in Monte Carlo standard errors.

``` r

agreement <- utils::read.csv(system.file(
  "validation", "compare-best-agreement.csv",
  package = "best2"
))
columns <- c("gap_mean", "gap_q025", "gap_q975", "max_abs_z")
agreement[columns] <- round(agreement[columns], 3)
agreement[, c("data", "variable", columns)]
#>             data        variable gap_mean gap_q025 gap_q975 max_abs_z
#> 1     smart_drug      difference    0.001    0.007    0.008     1.555
#> 2     smart_drug sigma_reference    0.001    0.001    0.006     0.596
#> 3     smart_drug sigma_treatment   -0.002    0.000   -0.001     0.852
#> 4     smart_drug              nu    0.000    0.006   -0.002     2.563
#> 5   outliers_100      difference    0.000    0.002   -0.001     0.476
#> 6   outliers_100 sigma_reference   -0.002    0.003    0.001     1.107
#> 7   outliers_100 sigma_treatment   -0.001   -0.005    0.003     0.921
#> 8   outliers_100              nu   -0.002   -0.001   -0.005     0.700
#> 9       normal_8      difference    0.002   -0.003    0.001     1.143
#> 10      normal_8 sigma_reference    0.000    0.003    0.006     1.414
#> 11      normal_8 sigma_treatment    0.002   -0.001    0.016     0.945
#> 12      normal_8              nu    0.000    0.000   -0.003     0.273
#> 13 unequal_20_60      difference    0.001    0.000    0.003     0.570
#> 14 unequal_20_60 sigma_reference   -0.002    0.003   -0.004     0.970
#> 15 unequal_20_60 sigma_treatment   -0.002    0.000   -0.004     1.506
#> 16 unequal_20_60              nu   -0.005    0.000    0.002     2.105
```

The largest of the 48 gaps is about 2% of a posterior standard
deviation, and none reaches 2 standard errors. That is what two correct
samplers show when they draw from the same posterior.

The default priors of `best2` are weakly informative and scaled to the
data. The classic priors imply data sets hundreds of standard deviations
away from anything observed, which
`autoplot(fit, type = "prior_predictive")` shows. With moderate data the
two give the same answer, and
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
checks whether that holds for yours.
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
writes out both sets.

## Other differences

- **Effect size.** `BEST` divides the difference by a pooled scale of
  the t distributions and calls it the effect size. `best2` gives two
  metrics with different names: `d_scale` divides by the pooled scale,
  as `BEST` does, and `d_sd` divides by the pooled standard deviation
  implied by the t distributions, which exists only for nu above 2.
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  reports both.
- **Intervals.** `BEST` reports highest density intervals. So does
  `best2`, and it says so next to each interval.
  `best_effects(fit, interval = "eti")` gives equal-tailed intervals,
  which need fewer draws to be stable.
- **Draws.** `BEST` saves 100,000 draws from 3 chains. `best2` keeps
  4,000 from 4 chains and checks that they suffice: R-hat below 1.01 and
  bulk and tail effective sample sizes of at least 400 (Vehtari et al.,
  2021). Printed numbers never carry more digits than the Monte Carlo
  error supports.
- **Decisions.** `BEST` shows the posterior mass in the ROPE.
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  turns it into a decision with a stated rule, and
  [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  writes up the analysis for a paper.
- **More.** Covariates (`covariates =`), more than two arms, checks of
  the model
  ([`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)),
  and large data, which `best2` summarizes into a few hundred weighted
  points per arm.

## Speed

The table gives the time and memory of
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
with its defaults, and the time of `BEST` where it was measured.

``` r

speed <- utils::read.csv(system.file(
  "validation", "compare-best-speed.csv",
  package = "best2"
))
speed
#>                     data    rows best2_seconds best2_mem_mb fit_size_mb points
#> 1 smart drug (42 and 47)      89     0.2302210     82.21706   0.3241196     89
#> 2            100 per arm     200     0.2767179     82.26393   0.3292007    200
#> 3          1,000 per arm    2000     0.5769899     83.58192   0.3963394   2000
#> 4          5,000 per arm   10000     0.5134821     84.99252   0.3407974    180
#> 5        100,000 per arm  200000     0.8230209    132.78503   0.3410416    188
#> 6      1,000,000 per arm 2000000     1.0667510    579.64278   0.3411636    192
#>   best_seconds
#> 1         24.7
#> 2         62.3
#> 3           NA
#> 4           NA
#> 5           NA
#> 6           NA
```

## References

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
https://doi.org/10.1037/a0029146

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C.
(2021). Rank-normalization, folding, and localization: An improved R-hat
for assessing convergence of MCMC. *Bayesian Analysis, 16*(2), 667-718.
https://doi.org/10.1214/20-BA1221
