# Frequentist results next to the Bayesian ones

Computes classical tests and confidence intervals for the same
comparison as a fit, to show beside the posterior: as a diagnostic,
since with weak priors and enough data both approaches give close
answers and a large gap points to a problem (a prior that dominates,
outliers that move the means, a sampler that did not converge), and as a
fallback when the Bayesian fit can't be trusted.

## Usage

``` r
best_frequentist(fit, data = NULL, rope = fit$rope, trim = 0.2, mass = 0.95)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- data:

  The data the fit was made from. Not needed for conversions, whose
  counts the fit keeps.

- rope:

  Region of practical equivalence for the TOST p-value. Defaults to the
  fit's.

- trim:

  Share trimmed from each tail for Yuen's test. Default 0.2.

- mass:

  Confidence level of the intervals. Default 0.95.

## Value

A tibble of class `best2_frequentist` with one row per contrast and
method: `contrast`, `method`, `estimate`, `lower`, `upper`, `p_value`
(against no difference), `p_equivalence` (TOST against the ROPE, `NA`
without one) and `decision` (`NA` without a ROPE). The posterior median,
HDI and decision of the fit are in the attribute `bayesian`.

## Details

Read them as a second view of the same data, not as independent
confirmation, and decide with the rule fixed before the test. Choosing
whichever answer looks better after seeing both raises the rate of false
positives.

For each contrast the result has:

- Welch's t test of the difference in means (Welch, 1947).

- Yuen's test of the difference in 20% trimmed means (Yuen, 1974), the
  closest classical match to the centers of best2's t model, which
  down-weight the tails.

- With one group, or the differences of pairs, Student's t test and the
  trimmed t test of one sample (Tukey & McLaughlin, 1963).

- With a ROPE, the p-value of two one-sided tests (TOST) that the
  difference lies inside it (Schuirmann, 1987; Lakens, 2017). TOST at
  level alpha concludes equivalence exactly when the 1 - 2 alpha
  confidence interval lies inside the ROPE: with alpha = 0.05, the 90%
  interval (Schuirmann, 1987, p. 661).

- With a ROPE, a classical decision on the same terms as
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md):
  `"better"` or `"worse"` when a one-sided test rejects that the
  difference is inside the ROPE or beyond it in the other direction, at
  level alpha = 1 - `mass` (a test against a bound, Lakens, 2017, p. 2),
  `"equivalent"` when TOST rejects at that level, and `"undecided"`
  otherwise. The Bayesian decision of
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  is shown next to it. With alpha = 0.05 the two rules ask for about the
  same evidence (Campbell & Gustafson, 2024).

## Formulas

For arms \\r\\ (reference) and \\t\\ (treatment) with \\n_j\\ rows,
means \\\bar y_j\\ and variances \\s_j^2\\, Welch's test uses
\$\$\hat\Delta = \bar y_t - \bar y_r, \quad SE = \sqrt{s_t^2/n_t +
s_r^2/n_r},\$\$ \$\$df = \frac{(s_t^2/n_t +
s_r^2/n_r)^2}{(s_t^2/n_t)^2/(n_t - 1) + (s_r^2/n_r)^2/(n_r - 1)}\$\$
(Welch, 1947; Lakens, 2017, eqs. 3-4). Yuen's test trims \\g_j = \lfloor
\gamma n_j \rfloor\\ values from each end, keeping \\h_j = n_j - 2
g_j\\; with \\s\_{wj}^2\\ the winsorized variance, \$\$d_j =
\frac{(n_j - 1)\\ s\_{wj}^2}{h_j (h_j - 1)}, \quad SE = \sqrt{d_t +
d_r}, \quad df = \frac{(d_t + d_r)^2}{d_t^2/(h_t - 1) + d_r^2/(h_r -
1)}\$\$ and \\\Delta\\ the difference of trimmed means (Yuen, 1974, sec.
3). For a ROPE \\\[L, U\]\\, TOST computes \\t_L = (\hat\Delta - L)/SE\\
and \\t_U = (\hat\Delta - U)/SE\\ and reports \\\max(P(T\_{df} \> t_L),
P(T\_{df} \< t_U))\\, with \\T\\ a t variable with \\df\\ degrees of
freedom (Schuirmann, 1987, p. 660). Conversions use \\\hat p_j =
x_j/n_j\\ and \\SE = \sqrt{\sum_j \hat p_j (1 - \hat p_j)/n_j}\\ for the
interval and the pooled proportion for the test of no difference. The
CUPED outcome is \\y_i - \hat\beta_j^\top (x_i - \bar x)\\, with \\\bar
x\\ the mean over all arms of the fit and \\\hat\beta_j\\ the
least-squares slopes within arm \\j\\ of row \\i\\. The difference of
its arm means is the interacted estimate of Lin (2013, sec. 4.2), which
is asymptotically at least as precise as the unadjusted difference. One
pooled slope (Deng et al., 2013) can be less precise than no adjustment,
which requires more than three quarters of the rows in one arm or a
covariate tied to the treatment effect (Lin, 2013, sec. 4.2, remark v).
With more than two arms the centre is the mean over all arms; the mean
of the two compared arms loses precision and its usual variance is too
small (Zhang et al., 2026, sec. 6).

The regression has design matrix \\X\\, leverages \\h_i\\ and \\a_i\\
the weight of row \\i\\ in the coefficient of the treatment. With
residuals \\e_i\\ and \\w_i = a_i^2 / (1 - h_i)\\, \$\$SE = \sqrt{\sum_i
w_i e_i^2}, \quad df = \frac{(\sum_i a_i^2)^2}{\sum_i \sum_j w_i w_j
M\_{ij}^2}, \quad M = I - X (X^\top X)^{-1} X^\top\$\$ (MacKinnon &
White, 1985; Bell & McCaffrey, 2002; Pustejovsky & Tipton, 2018, eq.
11). With no covariates that is Welch's test, with the degrees of
freedom of equal variances.

Yuen's t approximation is not adequate for very small samples, such as 5
rows (Yuen, 1974, p. 167, citing Yuen & Dixon, 1973); with fewer than 10
rows in an arm a message says so.

For conversions (`family = "binomial"`) it is the difference of two
proportions with a Wald interval and the chi-squared test, and for rates
measured on the same units (`pair`) the paired t test of the units'
differences. For the lognormal and hurdle families, and for counts, it
is Welch's test of the means. Counts with `exposure` are the difference
between two ratios of sums, the events of each arm over its exposure,
with the variance of the delta method (Deng et al., 2018, eq. 6; its
formula is in
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md))
and Welch's degrees of freedom. Survival is the difference between two
Kaplan-Meier restricted means (Royston & Parmar, 2013), with jackknife
standard errors.

With covariates there are two. The regression of Lin (2013), with a
slope for each arm, HC2 robust standard errors and the degrees of
freedom of Bell and McCaffrey (2002), which are few when one arm is
small, gives the difference in means. Yuen's test on the outcome
adjusted as in CUPED (Deng et al., 2013) gives the difference in centers
that the t model estimates; its standard error adds the error of the
estimated slopes, which CUPED leaves out and which matters in small
arms. When the fit's arms share the slopes (fewer than 10 rows per
covariate in an arm), both use one slope fitted within the arms, and the
regression is named "Regression, shared slopes (HC2)".

Compare like with like: the t model estimates centers, as Yuen's test
does, while Welch's test and Lin's regression estimate means. In skewed
data the two kinds of estimate differ for a reason that has nothing to
do with Bayesian or classical methods; see
[`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md).

## References

Bell, R. M., & McCaffrey, D. F. (2002). Bias reduction in standard
errors for linear regression with multi-stage samples. *Survey
Methodology, 28*(2), 169-181.

Campbell, H., & Gustafson, P. (2024). The Bayes factor, HDI-ROPE, and
frequentist equivalence tests can all be reverse engineered, almost
exactly, from one another. *Psychological Methods, 29*(3), 613-623.
[doi:10.1037/met0000507](https://doi.org/10.1037/met0000507)

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
metric analytics: A practical guide with novel ideas. In *Proceedings of
the 24th ACM SIGKDD International Conference on Knowledge Discovery &
Data Mining* (pp. 233-242).
[doi:10.1145/3219819.3219919](https://doi.org/10.1145/3219819.3219919)

Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
sensitivity of online controlled experiments by utilizing pre-experiment
data. In *Proceedings of the Sixth ACM International Conference on Web
Search and Data Mining* (pp. 123-132).
[doi:10.1145/2433396.2433413](https://doi.org/10.1145/2433396.2433413)

Lakens, D. (2017). Equivalence tests: A practical primer for t tests,
correlations, and meta-analyses. *Social Psychological and Personality
Science, 8*(4), 355-362.
[doi:10.1177/1948550617697177](https://doi.org/10.1177/1948550617697177)

MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
covariance matrix estimators with improved finite sample properties.
*Journal of Econometrics, 29*(3), 305-325.
[doi:10.1016/0304-4076(85)90158-7](https://doi.org/10.1016/0304-4076%2885%2990158-7)

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman's critique. *The Annals of Applied
Statistics, 7*(1), 295-318.
[doi:10.1214/12-AOAS583](https://doi.org/10.1214/12-AOAS583)

Pustejovsky, J. E., & Tipton, E. (2018). Small-sample methods for
cluster-robust variance estimation and hypothesis testing in fixed
effects models. *Journal of Business & Economic Statistics, 36*(4),
672-683.
[doi:10.1080/07350015.2016.1247004](https://doi.org/10.1080/07350015.2016.1247004)

Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time:
An alternative to the hazard ratio for the design and analysis of
randomized trials with a time-to-event outcome. *BMC Medical Research
Methodology, 13*, 152.
[doi:10.1186/1471-2288-13-152](https://doi.org/10.1186/1471-2288-13-152)

Schuirmann, D. J. (1987). A comparison of the two one-sided tests
procedure and the power approach for assessing the equivalence of
average bioavailability. *Journal of Pharmacokinetics and
Biopharmaceutics, 15*(6), 657-680.
[doi:10.1007/BF01068419](https://doi.org/10.1007/BF01068419)

Tukey, J. W., & McLaughlin, D. H. (1963). Less vulnerable confidence and
significance procedures for location based on a single sample:
Trimming/Winsorization 1. *Sankhyā, Series A, 25*, 331-352.

Welch, B. L. (1947). The generalization of "Student's" problem when
several different population variances are involved. *Biometrika,
34*(1-2), 28-35.
[doi:10.1093/biomet/34.1-2.28](https://doi.org/10.1093/biomet/34.1-2.28)

Yuen, K. K. (1974). The two-sample trimmed t for unequal population
variances. *Biometrika, 61*(1), 165-170.
[doi:10.1093/biomet/61.1.165](https://doi.org/10.1093/biomet/61.1.165)

Zhang, Y., Wan, B., Qin, Y., Ma, J., & Guo, Y. (2026). Ensuring
trustworthy online A/B testing: Addressing five key questions on CUPED.
*arXiv*.
[doi:10.48550/arXiv.2606.18750](https://doi.org/10.48550/arXiv.2606.18750)

Yuen, K. K., & Dixon, W. J. (1973). The approximate behaviour and
performance of the two-sample trimmed t. *Biometrika, 60*(2), 369-374.
[doi:10.2307/2334550](https://doi.org/10.2307/2334550)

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
[`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md),
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md),
[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
best_frequentist(fit, smart_drug)
#> Frequentist results next to the Bayesian ones
#> A second view of the same data, not independent confirmation.
#> The Bayesian row estimates the difference in centers, the location of a
#> Student-t distribution, which are the means only if the values are symmetric.
#> 
#> drug - placebo
#>   Bayesian, 95% HDI                   1.03  [0.12, 1.90]  decision: equivalent
#>   Welch t, 95% CI                     1.56  [-0.36, 3.48]  p = 0.11, TOST p = 0.32  decision: undecided
#>   Yuen trimmed, 95% CI                1.05  [0.21, 1.89]  p = 0.015, TOST p = 0.013  decision: equivalent
#> 
#> TOST p below 0.05 means the 90% CI lies inside the ROPE (Schuirmann, 1987).
#> 
# }
```
