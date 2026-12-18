# Check a fit

Runs the checks that tell whether the fit can be trusted and whether the
model describes the data. Each check reports a status (`"ok"`,
`"warning"` or `"skipped"`) and one sentence.

## Usage

``` r
best_check(fit, data = NULL)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- data:

  The data used to fit, for the checks that need every row.

## Value

A tibble of class `best2_check` with columns `check`, `arm`, `status`,
`value` and `detail`.

## Details

- **Convergence.** R-hat below 1.01 and bulk and tail effective sample
  sizes of at least 400 for every parameter (Vehtari et al., 2021), and
  no divergent transitions.

- **Centers and means.** The model estimates the center of each arm. In
  skewed data the difference in centers is not the difference in means.
  The check flags a gap between the two beyond the uncertainty of both
  (99%).

- **Sample ratio.** With `allocation` in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
  a chi-square test of the arm sizes against the planned shares (Larsen
  et al., 2024).

- **Predictive statistics.** Skewness and the 5% and 95% quantiles of
  each arm, and for data with a point mass the share of the most common
  value, compared with their distribution in data simulated from the
  posterior. The t model does not fit these features directly, so they
  can reveal what it misses (Gabry et al., 2019).

- **Prior sensitivity.** Power-scaling of the prior and likelihood, with
  `priorsense` (Kallioinen et al., 2024).

- With `data`: **influence** of single rows by Pareto-smoothed
  leave-one-out (`loo`, up to 5,000 rows per arm), the **empirical
  superiority** with ties counted half (Vargha & Delaney, 2000), and the
  **balance** of covariates between arms.

Without `data`, the predictive statistics use the up to 500 values per
arm stored in the fit.

## References

Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A.
(2019). Visualization in Bayesian workflow. *Journal of the Royal
Statistical Society: Series A, 182*(2), 389-402.
[doi:10.1111/rssa.12378](https://doi.org/10.1111/rssa.12378)

Kallioinen, N., Paananen, T., Bürkner, P.-C., & Vehtari, A. (2024).
Detecting and diagnosing prior and likelihood sensitivity with
power-scaling. *Statistics and Computing, 34*, 57.
[doi:10.1007/s11222-023-10366-5](https://doi.org/10.1007/s11222-023-10366-5)

Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., &
Stevens, N. T. (2024). Statistical challenges in online controlled
experiments: A review of A/B testing methodology. *The American
Statistician, 78*(2), 135-149.
[doi:10.1080/00031305.2023.2257237](https://doi.org/10.1080/00031305.2023.2257237)

Vargha, A., & Delaney, H. D. (2000). A critique and improvement of the
CL common language effect size statistics of McGraw and Wong. *Journal
of Educational and Behavioral Statistics, 25*(2), 101-132.
[doi:10.3102/10769986025002101](https://doi.org/10.3102/10769986025002101)

## See also

Other checks:
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# \donttest{
fit <- best_fit(checkout, minutes, arm, rope = 0.25, seed = 1)
best_check(fit)
#> ✔ ok      Sampler converged: R-hat at most 1.002, smallest effective sample size 2483.
#> ✔ ok      Centers and means (new - old): difference in centers -0.43, difference in raw means -0.21.
#> - skipped Sample ratio: not checked; give allocation to best_fit() to check the assignment.
#> ✔ ok      Predictive skewness of old: observed 1.72, 8% of simulated data sets are larger.
#> ! warn    Predictive 5% quantile of old: observed 3.04, <1% of simulated data sets are larger. The model does not reproduce it.
#> ✔ ok      Predictive 95% quantile of old: observed 11, 10% of simulated data sets are larger.
#> ! warn    Predictive skewness of new: observed 10.7, <1% of simulated data sets are larger. The model does not reproduce it.
#> ! warn    Predictive 5% quantile of new: observed 2.67, <1% of simulated data sets are larger. The model does not reproduce it.
#> ✔ ok      Predictive 95% quantile of new: observed 11.1, 1% of simulated data sets are larger.
#> ✔ ok      Prior sensitivity: the data dominate the prior for every parameter.
#> 
#> ! 3 checks need attention.
best_check(fit, data = checkout)
#> ✔ ok      Sampler converged: R-hat at most 1.002, smallest effective sample size 2483.
#> ✔ ok      Centers and means (new - old): difference in centers -0.43, difference in raw means -0.21.
#> - skipped Sample ratio: not checked; give allocation to best_fit() to check the assignment.
#> ✔ ok      Predictive skewness of old: observed 3.13, 3% of simulated data sets are larger.
#> ! warn    Predictive 5% quantile of old: observed 3.04, <1% of simulated data sets are larger. The model does not reproduce it.
#> ✔ ok      Predictive 95% quantile of old: observed 11.4, 1% of simulated data sets are larger.
#> ✔ ok      Predictive skewness of new: observed 8.89, 2% of simulated data sets are larger.
#> ! warn    Predictive 5% quantile of new: observed 2.6, <1% of simulated data sets are larger. The model does not reproduce it.
#> ! warn    Predictive 95% quantile of new: observed 11.1, <1% of simulated data sets are larger. The model does not reproduce it.
#> ✔ ok      Prior sensitivity: the data dominate the prior for every parameter.
#> ✔ ok      Influence: no single row dominates the fit (all Pareto k below 0.7).
#> ✔ ok      Superiority: observed 0.451 (ties counted half), model 0.448.
#> - skipped Balance: no covariates to compare.
#> 
#> ! 3 checks need attention.
# }
```
