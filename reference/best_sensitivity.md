# Sensitivity of the result to the priors

Two ways to see how much the result depends on the prior:

## Usage

``` r
best_sensitivity(
  fit,
  method = c("powerscale", "refit"),
  data = NULL,
  priors = NULL
)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- method:

  `"powerscale"` or `"refit"`.

- data:

  The data used to fit. Required for `"refit"`.

- priors:

  For `"refit"`, a named list of
  [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
  objects. `NULL` uses the default priors, the classic priors, a normal
  likelihood, a prior on `nu` that keeps the standard deviation finite,
  and effect priors half and twice as wide as the default.

## Value

A tibble of class `best2_sensitivity`. For `"powerscale"`: one row per
parameter with the prior and likelihood sensitivity and the diagnosis.
For `"refit"`: one row per prior with the median, the 95% interval and
the ROPE probabilities of the difference.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the `"refit"` result.

## Details

- `"powerscale"` (default) weakens and strengthens the prior and the
  likelihood by power-scaling and measures how much each posterior
  changes, with importance sampling on the existing draws, so nothing is
  refitted (Kallioinen et al., 2024). A prior sensitivity of 0.05 or
  more means the prior matters. The pattern names the cause: the data
  dominate (only the likelihood matters), prior-data conflict (both
  matter), or weak data (only the prior matters). It cannot assess
  uniform priors, such as the scale priors of `best_priors("classic")`.

- `"refit"` fits the model again under other priors and reports the
  estimate and the ROPE probabilities under each, as the reporting
  guidelines of Kruschke (2021) ask. It needs the data. With
  `future.apply` installed, the fits run in parallel under the user's
  [`future::plan()`](https://future.futureverse.org/reference/plan.html).

## References

Kallioinen, N., Paananen, T., Bürkner, P.-C., & Vehtari, A. (2024).
Detecting and diagnosing prior and likelihood sensitivity with
power-scaling. *Statistics and Computing, 34*, 57.
[doi:10.1007/s11222-023-10366-5](https://doi.org/10.1007/s11222-023-10366-5)

Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
Human Behaviour, 5*, 1282-1291.
[doi:10.1038/s41562-021-01177-7](https://doi.org/10.1038/s41562-021-01177-7)

## See also

Other checks:
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
if (requireNamespace("priorsense", quietly = TRUE)) best_sensitivity(fit)
#> Power-scaling sensitivity (Kallioinen et al., 2024). Values of 0.05 or more matter.
#> ✔ The data dominate the prior.
#> 
#> # A tibble: 6 × 4
#>   variable          prior likelihood diagnosis    
#>   <chr>             <dbl>      <dbl> <chr>        
#> 1 mu_reference    0.00217     0.0891 data dominate
#> 2 mu_treatment    0.00306     0.0947 data dominate
#> 3 sigma_reference 0.00434     0.179  data dominate
#> 4 sigma_treatment 0.00982     0.164  data dominate
#> 5 difference      0.00351     0.0907 data dominate
#> 6 nu              0.00949     0.222  data dominate
refits <- best_sensitivity(fit, method = "refit", data = smart_drug)
refits
#> The difference under other priors.
#> ! The estimate moves by 0.53 across priors, more than a quarter of its interval. Report the prior you chose and why.
#> 
#> # A tibble: 6 × 8
#>   prior                 median   lower upper p_lower p_inside p_higher converged
#>   <chr>                  <dbl>   <dbl> <dbl>   <dbl>    <dbl>    <dbl> <lgl>    
#> 1 default                1.01   0.155   1.87 0          0.986   0.0135 TRUE     
#> 2 classic (Kruschke, 2…  1.02   0.139   1.90 0          0.984   0.0165 TRUE     
#> 3 normal likelihood      1.50  -0.427   3.36 0.00025    0.696   0.304  TRUE     
#> 4 nu above 2.5 (finite…  0.970  0.0284  1.90 0          0.984   0.0162 TRUE     
#> 5 effect prior half as…  0.997  0.126   1.82 0          0.990   0.0102 TRUE     
#> 6 effect prior twice a…  1.03   0.144   1.90 0          0.986   0.0145 TRUE     
autoplot(refits)

# }
```
