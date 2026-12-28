# Estimate the bias that more rows don't remove

Two arms that get the same treatment should differ only by chance. In
practice their difference also has a part that comes from the
assignment, the logging or the analysis, and that part has the same size
with a thousand rows as with a million. `best_bias()` measures it from
tests whose true effect is known to be zero, and `best_decide(bias = )`
adds it to the uncertainty, so the interval of a large test can't shrink
below it.

## Usage

``` r
best_bias(data, estimate, std_error, repeated = FALSE)
```

## Arguments

- data:

  A data frame with one row per test.

- estimate, std_error:

  Columns with the difference between the arms and its standard error.

- repeated:

  `FALSE` (default) for A/A tests. `TRUE` when each row compares two
  runs of the same test.

## Value

An object of class `best2_bias`: the posterior draws of the SD of the
bias (`sd`), its median and 95% interval, the number of tests, and
`floor`, half the width of the narrowest 95% interval that a test can
reach with any number of rows.

## Details

Use the results of A/A tests that ran through the same system as the A/B
tests, in the units of the difference to decide.
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
can't replace them: it splits one data set at random, and a random split
has no such bias.

Tests that ran twice work too (`repeated = TRUE`). Give the difference
between the estimates of the two runs and the standard error of that
difference. The true effect cancels, and the bias of each run stays.

Epidemiology uses the same idea to calibrate observational studies with
negative controls, exposures that are known to have no effect (Schuemie
et al., 2014, 2018).

## Formulas

Each test \\i\\ has an estimate \\x_i\\ with standard error \\s_i\\:
\$\$x_i \sim N(0,\\ s_i^2 + \tau^2),\$\$ where \\\tau\\ is the SD of the
bias. Its prior is uniform, which Gelman (2006, sec. 7) recommends with
5 or more groups; with few tests it leans towards more bias. With
`repeated = TRUE` the variance is \\s_i^2 + 2 \tau^2\\. The bias is
centred at 0, so an offset that every test shares counts as bias too.

## References

Gelman, A. (2006). Prior distributions for variance parameters in
hierarchical models (comment on article by Browne and Draper). *Bayesian
Analysis, 1*(3), 515-534.
[doi:10.1214/06-BA117A](https://doi.org/10.1214/06-BA117A)

Schuemie, M. J., Ryan, P. B., DuMouchel, W., Suchard, M. A., & Madigan,
D. (2014). Interpreting observational studies: Why empirical calibration
is needed to correct p-values. *Statistics in Medicine, 33*(2), 209-218.
[doi:10.1002/sim.5925](https://doi.org/10.1002/sim.5925)

Schuemie, M. J., Hripcsak, G., Ryan, P. B., Madigan, D., & Suchard, M.
A. (2018). Empirical confidence interval calibration for
population-level effect estimation studies in observational healthcare
data. *Proceedings of the National Academy of Sciences, 115*(11),
2571-2577.
[doi:10.1073/pnas.1708282114](https://doi.org/10.1073/pnas.1708282114)

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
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
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
past <- data.frame(
  difference = c(0.4, -0.9, 0.1, 1.2, -0.3, 0.8, -1.1, 0.2),
  se = c(0.3, 0.4, 0.3, 0.5, 0.3, 0.4, 0.4, 0.3)
)
bias <- best_bias(past, difference, se)
bias
#> Bias that more rows don't remove: SD 0.637, 95% equal-tailed interval [0.216,
#> 1.43]
#> From 8 tests with no true effect.
#> The narrowest 95% interval of a test is ±1.54, with any number of rows. Give
#> this result to best_decide(bias = ).
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 0.5, seed = 1)
best_decide(fit, bias = bias)
#> For drug - placebo, no number of rows can show practical equivalence.
#> ℹ The bias alone gives an interval of ±1.54, wider than the ROPE. Reduce the
#>   bias, or widen the ROPE if smaller differences don't matter.
#> ! Undecided: no zone holds more than 95% (below 4%, inside 21%, above 75%).
#> Includes a bias that more rows don't remove, ±1.54 at 95%.
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast       rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>          <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 drug - placebo rope        -0.5        0.5  0.0365    0.210    0.753 undecided
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
# }
```
