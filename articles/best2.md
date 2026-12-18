# From question to chart

This vignette follows one analysis: a team changed its checkout page and
wants to know whether people finish faster.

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

A difference of a few seconds does not justify the cost of the change.
The team decides, before seeing the results, that differences within a
quarter of a minute are too small to matter. That range is the *region
of practical equivalence*, or ROPE. Shorter times are better.

The ROPE is set in the units of the outcome. It must come from what the
difference means for the product, not from the spread of the data you
are about to analyse; a ROPE derived from the observed standard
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
estimate.

## 3. Read the result

``` r

fit
#> minutes: new minus old
#> 
#>   -0.43  95% interval [-0.65, -0.21]
#> 
#>   new lower with probability >99%
#>   Inside +/-0.25 (too small to matter): 6%
#>   Higher by more than 0.25: <1%
#>   Lower by more than 0.25: 94%
#> 
#> old: 800 rows, new: 800 rows. Student-t model, default priors.
```

The first number is the estimate of the difference in minutes, with its
95% interval: the range that holds the difference with 95% probability
given the data and the model. The lines below say how likely it is that
the difference is too small to matter, and how likely it is that it goes
either way by more than that.

## 4. Decide

``` r

best_decide(fit)
#> ! Undecided: no zone reaches 95% (below 94%, inside 6%, above <1%).
#> 
#> # A tibble: 1 × 10
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 new - old rope       -0.25       0.25   0.938   0.0615        0 undecided
#> # ℹ 2 more variables: loss_treatment <dbl>, loss_reference <dbl>
```

The default rule decides when more than 95% of the posterior lies in one
zone. With that threshold the rule decides only when the same decision
would follow for any ratio of the costs of the two possible errors
between 1/19 and 19 (Schwaferts & Augustin, 2020). When no zone reaches
95% the answer is “undecided”, and
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
says whether more data could change that.

## 5. Show it

``` r

autoplot(fit)
```

![Posterior of the difference in checkout
time](best2_files/figure-html/unnamed-chunk-6-1.png)

For readers who do not read densities, the same result as 20 equally
likely outcomes:

``` r

autoplot(fit, type = "dots")
```

![Twenty dots, one per equally likely
outcome](best2_files/figure-html/unnamed-chunk-7-1.png)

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
#> 
#>   -0.38  95% interval [-0.49, -0.27]
#> 
#>   Without covariates: -0.43 [-0.65, -0.21]
#> 
#>   new lower with probability >99%
#>   Inside +/-0.25 (too small to matter): 1%
#>   Higher by more than 0.25: <1%
#>   Lower by more than 0.25: 99%
#> 
#> old: 800 rows, new: 800 rows. Student-t model, default priors.
```

The print shows the unadjusted estimate next to the adjusted one, so the
effect of the adjustment is visible (Freedman, 2008).

## 7. Other measures of the effect

``` r

best_effects(adjusted)
#> # A tibble: 8 × 5
#>   contrast  metric                median  lower  upper
#>   <chr>     <chr>                  <dbl>  <dbl>  <dbl>
#> 1 new - old difference            -0.380 -0.490 -0.270
#> 2 new - old lift_pct              -5.96  -7.63  -4.26 
#> 3 new - old d_scale               -0.418 -0.540 -0.294
#> 4 new - old d_sd                  -0.245 -0.324 -0.171
#> 5 new - old scale_ratio            1.03   0.939  1.13 
#> 6 new - old superiority            0.404  0.377  0.433
#> 7 new - old overlap                0.845  0.802  0.891
#> 8 new - old difference_unadjusted -0.430 -0.651 -0.205
```

`lift_pct` is the difference as a percentage of the reference center.
`superiority` is the probability that a random user of the new page
takes longer than a random user of the old one; one minus it is the
chance they are faster.

## 8. Check the fit

``` r

glance(adjusted)
#> # A tibble: 1 × 9
#>    nobs n_arms n_points n_draws rhat_max ess_min divergences seconds converged
#>   <int>  <int>    <int>   <int>    <dbl>   <dbl>       <int>   <dbl> <lgl>    
#> 1  1600      2     1600    4000     1.00   2603.           0    19.2 TRUE
```

`converged` reports whether every parameter passed the convergence rules
(R-hat below 1.01, effective sample sizes of at least 400). When a check
fails,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns, names the parameter and suggests the fix.

``` r

autoplot(adjusted, type = "predictive")
```

![Data of each arm and the model's
predictions](best2_files/figure-html/unnamed-chunk-11-1.png)

## References

Campbell, H., & Gustafson, P. (2024). The Bayes factor, HDI-ROPE, and
frequentist equivalence tests can all be reverse engineered, almost
exactly, from one another. *Psychological Methods*.
<https://doi.org/10.1037/met0000507>

Freedman, D. A. (2008). On regression adjustments in experiments with
several treatments. *The Annals of Applied Statistics, 2*(1), 176-196.
<https://doi.org/10.1214/07-AOAS143>

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
<https://doi.org/10.1037/a0029146>

Schwaferts, P., & Augustin, T. (2020). *Bayesian decisions using regions
of practical equivalence (ROPE): Foundations*. Technical Report 235,
Department of Statistics, LMU Munich.
