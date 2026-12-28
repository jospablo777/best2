# Check a fit

Runs the checks that tell whether the fit can be trusted and whether the
model describes the data. Each check reports a status (`"ok"`,
`"warning"`, `"confirm"` for what only you can judge, or `"skipped"`)
and one sentence.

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
  (99%). A prior of your own on the effect moves the centers too, so it
  is taken out.

- **Sample ratio.** With `allocation` in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
  a chi-square test of the arm sizes against the planned shares (Larsen
  et al., 2024).

- **Predictive statistics.** Skewness and the 5% and 95% quantiles of
  each arm, and for data with a point mass the share of the most common
  value, compared with their distribution in data simulated from the
  posterior. The t model does not fit these features directly, so they
  can reveal what it misses (Gabry et al., 2019).

- **Means and rates of the model.** Lognormal and hurdle fits compute
  each mean from the shape of the model, and count fits with `exposure`
  take one rate for all the units of an arm. The check compares that
  mean with the sample mean, and that rate with the total count over the
  total exposure (Hausman, 1978). It warns when they differ by more than
  2% at p below 0.01.

- **Prior sensitivity.** Power-scaling of the prior and likelihood, with
  `priorsense` (Kallioinen et al., 2024). With the default prior, a
  result that depends on it is a warning. With a prior of your own it is
  something to confirm, since it was given to have a say. Lognormal and
  hurdle fits have their prior on the difference of the logs, which is
  measured too.

- **Prior and data.** With a prior of your own on the effect, how often
  an estimate would fall as far from the middle of that prior as yours
  did, if the prior were right (Box, 1980). Below 1% the two contradict
  each other and their compromise describes neither. For
  [`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md)
  the check gives the weight that the informative part keeps after the
  data, and warns when it lost more than half of it (Schmidli et al.,
  2014).

- **Frequentist agreement.** The posterior median and HDI of each
  difference against the classical answers to the same question from
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md).
  The t model has two: trimmed means, and the t test (with covariates,
  the trimmed means of the CUPED-adjusted outcome and the regression).
  Means have the t test, or with covariates the regression with two
  standard errors, HC2 and one with a spread for each arm. Conversions
  have the test of two proportions, counts the t test or, with exposure,
  the ratio of sums, and survival the Kaplan-Meier means. The check
  warns when our median lies more than 1 standard error outside the
  range of the classical estimates, or when our interval is over 1.5
  times as wide, or as narrow, as every classical one. In the package's
  simulations (validation/frequentist-agreement.R and
  validation/frequentist-agreement-families.R) less than 1% of the fits
  do so when the model is right, and a warning points to a prior that
  dominates, a model that misses the data, or a sampler problem. Needs
  `data`, except for conversions.

  A prior of your own on the effect is there to move the answer, and the
  classical results don't have it. With one, the check shows and judges
  the answer without that prior too, and says when the prior is what
  sets yours apart from the classical ones.

  Most classical intervals are approximations for many rows. The check
  shows both answers without a verdict in three cases: when one of two
  or more arms has fewer than 8 rows, or fewer than 5 conversions, units
  without one, or events; when lognormal, hurdle or count data are so
  skewed that the classical standard error has a relative error above
  20%; and when the units of the counts have very different exposures,
  which the model and the ratio of sums weigh in different ways.

- With `data`: **influence** of single rows by Pareto-smoothed
  leave-one-out (`loo`, up to 5,000 rows per arm; Vehtari et al., 2017,
  2024), the **empirical superiority** with ties counted half (Vargha &
  Delaney, 2000), and the **balance** of covariates between arms.

- With `data` that have a column of dates: **time**. When one arm starts
  after the other has ended, all that changed between the two periods is
  part of the difference. Give the column to
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  as `time` to measure the trend and the dependence.

- **Adjustment.** With covariates, whether the adjusted estimate lies
  inside the interval without them. Adjustment should make the interval
  narrower and not tell another story (Eppo, 2026, gives the same
  advice). Draw `autoplot(fit, type = "adjustment")` to see which
  covariate moved it.

Without `data`, the predictive statistics use the up to 500 values per
arm stored in the fit. A fit with `prior_only = TRUE` gets the check of
the sampler and no other.

## Formulas

Write \\\Delta\\ for the difference and \\\bar y_k\\, \\s_k^2\\ and
\\n_k\\ for the mean, variance and size of arm \\k\\.

Centers and means: with \\\tilde\Delta\\ the posterior median of the
difference in centers and \\\bar y_2 - \bar y_1\\ the difference in raw
means, the check warns when \$\$\|(\bar y_2 - \bar y_1) - \tilde\Delta\|
\> z\_{0.995} \sqrt{\mathrm{Var}(\Delta \mid y) + s_1^2/n_1 +
s_2^2/n_2}.\$\$

Sample ratio: with planned shares \\\pi_k\\ and \\N = \sum_k n_k\\,
Pearson's statistic \\\sum_k (n_k - N\pi_k)^2 / (N\pi_k)\\ on \\K - 1\\
degrees of freedom, with a warning below p = 0.001.

Predictive statistics: for a statistic \\T\\ and 200 data sets
\\y^{\mathrm{rep}}\\ simulated from posterior draws, \\p =
P(T(y^{\mathrm{rep}}) \ge T(y))\\; a warning when it, or the probability
of a value as small or smaller, is below 0.01 (Gabry et al., 2019).

Frequentist agreement: with \\\hat\Delta_F\\, \\SE_F\\ and width \\W_F\\
a classical estimate, its standard error and the width of its interval,
and \\W_B\\ the HDI width (with a prior of your own, \\\tilde\Delta\\
and \\W_B\\ are those of the normal approximation of what the data say
without it), \$\$\mathrm{gap} = \frac{\tilde\Delta -
\hat\Delta_F}{SE_F}, \qquad \mathrm{ratio} = \frac{W_B}{W_F},\$\$ with a
warning when the gap is above 1 for every classical answer, or below -1
for every one, or the ratio is above 1.5 for every one, or below
\\1/1.5\\. For lognormal and hurdle fits, with \\\sigma_k^2\\ and
\\\kappa_k\\ the variance and the kurtosis of the family in arm \\k\\,
at the spread of the data, the relative error of Welch's standard error
is \$\$\frac{1}{2} \\ \frac{\sqrt{\sum_k (\sigma_k^2/n_k)^2 \\
(\kappa_k - (n_k - 3)/(n_k - 1)) / n_k}}{\sum_k \sigma_k^2/n_k}.\$\$
Counts have the same error, with the variance \\v_i = m_i +
m_i^2/\phi_k\\ and the kurtosis \\3 + 6/\phi_k + 1/v_i\\ of a unit with
exposure \\e_i\\ and mean \\m_i = r_k e_i\\ at the rate of its arm. The
ratio of sums has variance \\V_k = \sum_i v_i / (\sum_i e_i)^2\\ and the
rate of the model \\U_k = 1 / \sum_i (e_i^2 / v_i)\\. When the model is
right the gap between the two has an SD of \\\sqrt{1 - \sum_k U_k /
\sum_k V_k}\\ standard errors (Hausman, 1978), and there is no verdict
above a third.

Empirical superiority: \\A = P(Y_2 \> Y_1) + \frac{1}{2} P(Y_2 = Y_1)\\
over all pairs of rows from the two arms (Vargha & Delaney, 2000),
against the same number in 200 simulated data sets of up to 2,000 rows
per arm, with the limits of the predictive statistics.

## References

Box, G. E. P. (1980). Sampling and Bayes' inference in scientific
modelling and robustness. *Journal of the Royal Statistical Society:
Series A, 143*(4), 383-430.
[doi:10.2307/2982063](https://doi.org/10.2307/2982063)

Eppo. (2026). *CUPED++*. Eppo documentation. Retrieved December 19,
2026, from <https://docs.geteppo.com/statistics/cuped/>

Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A.
(2019). Visualization in Bayesian workflow. *Journal of the Royal
Statistical Society: Series A, 182*(2), 389-402.
[doi:10.1111/rssa.12378](https://doi.org/10.1111/rssa.12378)

Hausman, J. A. (1978). Specification tests in econometrics.
*Econometrica, 46*(6), 1251-1271.
[doi:10.2307/1913827](https://doi.org/10.2307/1913827)

Kallioinen, N., Paananen, T., Bürkner, P.-C., & Vehtari, A. (2024).
Detecting and diagnosing prior and likelihood sensitivity with
power-scaling. *Statistics and Computing, 34*, 57.
[doi:10.1007/s11222-023-10366-5](https://doi.org/10.1007/s11222-023-10366-5)

Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., &
Stevens, N. T. (2024). Statistical challenges in online controlled
experiments: A review of A/B testing methodology. *The American
Statistician, 78*(2), 135-149.
[doi:10.1080/00031305.2023.2257237](https://doi.org/10.1080/00031305.2023.2257237)

Schmidli, H., Gsteiger, S., Roychoudhury, S., O'Hagan, A.,
Spiegelhalter, D., & Neuenschwander, B. (2014). Robust
meta-analytic-predictive priors in clinical trials with historical
control information. *Biometrics, 70*(4), 1023-1032.
[doi:10.1111/biom.12242](https://doi.org/10.1111/biom.12242)

Vargha, A., & Delaney, H. D. (2000). A critique and improvement of the
CL common language effect size statistics of McGraw and Wong. *Journal
of Educational and Behavioral Statistics, 25*(2), 101-132.
[doi:10.3102/10769986025002101](https://doi.org/10.3102/10769986025002101)

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C.
(2021). Rank-normalization, folding, and localization: An improved R-hat
for assessing convergence of MCMC (with discussion). *Bayesian Analysis,
16*(2), 667-718.
[doi:10.1214/20-BA1221](https://doi.org/10.1214/20-BA1221)

Vehtari, A., Gelman, A., & Gabry, J. (2017). Practical Bayesian model
evaluation using leave-one-out cross-validation and WAIC. *Statistics
and Computing, 27*(5), 1413-1432.
[doi:10.1007/s11222-016-9696-4](https://doi.org/10.1007/s11222-016-9696-4)

Vehtari, A., Simpson, D., Gelman, A., Yao, Y., & Gabry, J. (2024).
Pareto smoothed importance sampling. *Journal of Machine Learning
Research, 25*(72), 1-58.

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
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
[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# \donttest{
fit <- best_fit(checkout, minutes, arm, rope = 0.25, seed = 1)
best_check(fit)
#> ✔ ok      Sampler converged: R-hat at most 1.002, smallest effective sample
#>           size 2959.
#> ✔ ok      Centers and means (new - old): difference in centers -0.43,
#>           difference in raw means -0.21.
#> - skipped Sample ratio: not checked; give allocation to best_fit() to check the
#>           assignment.
#> ✔ ok      Predictive skewness of old: observed 1.72, 6% of simulated data sets
#>           are as large or larger.
#> ! warn    Predictive 5% quantile of old: observed 3.04, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ✔ ok      Predictive 95% quantile of old: observed 11, 10% of simulated data
#>           sets are as large or larger.
#> ! warn    Predictive skewness of new: observed 10.7, 0% of simulated data sets
#>           are as large or larger. The model does not reproduce it.
#> ! warn    Predictive 5% quantile of new: observed 2.67, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ! warn    Predictive 95% quantile of new: observed 11.1, <1% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ✔ ok      Prior sensitivity: the data dominate the prior for every parameter.
#> - skipped Frequentist agreement: not checked; give data to best_check() to
#>           compare with classical estimates.
#> 
#> ! 4 checks need attention.
best_check(fit, data = checkout)
#> ✔ ok      Sampler converged: R-hat at most 1.002, smallest effective sample
#>           size 2959.
#> ✔ ok      Centers and means (new - old): difference in centers -0.43,
#>           difference in raw means -0.21.
#> - skipped Sample ratio: not checked; give allocation to best_fit() to check the
#>           assignment.
#> ✔ ok      Predictive skewness of old: observed 3.13, 4% of simulated data sets
#>           are as large or larger.
#> ! warn    Predictive 5% quantile of old: observed 3.04, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ✔ ok      Predictive 95% quantile of old: observed 11.4, 2% of simulated data
#>           sets are as large or larger.
#> ✔ ok      Predictive skewness of new: observed 8.89, 2% of simulated data sets
#>           are as large or larger.
#> ! warn    Predictive 5% quantile of new: observed 2.6, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ! warn    Predictive 95% quantile of new: observed 11.1, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ✔ ok      Prior sensitivity: the data dominate the prior for every parameter.
#> ✔ ok      Frequentist agreement (new - old): Bayesian -0.429 [-0.661, -0.21],
#>           Yuen trimmed -0.415 [-0.654, -0.177] (gap -0.12 SE, interval width
#>           ratio 0.94), Welch t -0.213 [-0.582, 0.155] (gap -1.15 SE, interval
#>           width ratio 0.61).
#> ✔ ok      Influence: no single row dominates the fit (all Pareto k below 0.7).
#> ✔ ok      Superiority: observed 0.451 (ties counted half), model 0.448.
#> - skipped Balance: no covariates to compare.
#> 
#> ! 3 checks need attention.
# }
```
