# Sensitivity of the result to the priors

Two ways to see how much the result depends on the prior:

## Usage

``` r
best_sensitivity(
  fit,
  method = c("powerscale", "refit"),
  data = NULL,
  priors = NULL,
  contrast = 1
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
  objects.

- contrast:

  For `"refit"` with more than two arms, which treatment to compare with
  the reference. `NULL` uses the default priors, the classic priors, a
  normal likelihood, a prior on `nu` that keeps the standard deviation
  finite, and effect priors half and twice as wide as the default.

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
  guidelines of Kruschke (2021) ask. It needs the data. Long fits are
  shared out among the cores.

## Formulas

Power-scaling the prior by \\\alpha\\ gives the posterior
\\p\_\alpha(\theta \mid y) \propto p(\theta)^\alpha\\ p(y \mid
\theta)\\, and likewise for the likelihood (Kallioinen et al., 2024,
sec. 2.1). Pareto-smoothed importance weights \\p(\theta)^{\alpha - 1}\\
on the existing draws (sec. 2.3) give the weighted ECDF \\\hat
P\_\alpha\\ of each quantity, and the sensitivity is
\$\$D\_{\mathrm{CJS}} = \frac{\mathrm{CJS\_{dist}}(\hat P_1, \hat
P\_{1/(1+\delta)}) + \mathrm{CJS\_{dist}}(\hat P_1, \hat
P\_{1+\delta})}{2 \log_2(1 + \delta)},\$\$ the derivative of the
cumulative Jensen-Shannon distance with respect to \\\log_2 \alpha\\ at
\\\alpha = 1\\, with \\\delta = 0.01\\ (Kallioinen et al., 2024, sec.
2.4, p. 7). They suggest 0.05 as the threshold (sec. 2.4.4, p. 7).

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
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md),
[`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md),
[`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md),
[`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md),
[`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md),
[`best_diagnose()`](https://jospablo777.github.io/best2/reference/best_diagnose.md),
[`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md),
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md),
[`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md),
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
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
#>   variable           prior likelihood diagnosis    
#>   <chr>              <dbl>      <dbl> <chr>        
#> 1 mu_reference    0.000998      0.105 data dominate
#> 2 mu_treatment    0.00144       0.101 data dominate
#> 3 sigma_reference 0.00499       0.193 data dominate
#> 4 sigma_treatment 0.0105        0.185 data dominate
#> 5 difference      0.00145       0.111 data dominate
#> 6 nu              0.0104        0.244 data dominate
refits <- best_sensitivity(fit, method = "refit", data = smart_drug)
refits
#> The difference under other priors.
#> ! The estimate moves by 0.56 across priors, more than a quarter of its interval. Report the prior you chose and why.
#> 
#> # A tibble: 6 × 8
#>   prior                 median   lower upper p_lower p_inside p_higher converged
#>   <chr>                  <dbl>   <dbl> <dbl>   <dbl>    <dbl>    <dbl> <lgl>    
#> 1 default                1.01   0.148   1.81       0    0.99    0.01   TRUE     
#> 2 classic (Kruschke, 2…  1.02   0.168   1.87       0    0.989   0.0107 TRUE     
#> 3 normal likelihood      1.54  -0.350   3.36       0    0.684   0.316  TRUE     
#> 4 nu above 2.5 (finite…  0.982  0.0834  1.89       0    0.987   0.0127 TRUE     
#> 5 effect prior half as…  1.03   0.252   1.88       0    0.990   0.0102 TRUE     
#> 6 effect prior twice a…  1.03   0.219   1.89       0    0.988   0.0122 TRUE     
autoplot(refits)

# }
```
