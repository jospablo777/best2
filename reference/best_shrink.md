# Shrink the estimates of many experiments

The experiment that looks best among many is partly lucky, so its
estimate is too large: the winner's curse. Fitting the distribution of
true effects across experiments and pulling each estimate toward it
corrects this (Azevedo et al., 2019). Effects of experiments at Bing,
Facebook and eBay were fat-tailed (p. 44), so the default distribution
is a t: small estimates are pulled hard toward the typical effect, large
ones barely, because a large true effect is rare but not impossible. A
normal distribution pulls every estimate by the same share and can bias
the large ones (Azevedo et al., 2019, p. 44).

## Usage

``` r
best_shrink(
  data,
  estimate,
  std_error,
  label = NULL,
  cost = 0,
  effects = c("t", "normal", "nonparametric"),
  fdr = NULL,
  robust_intervals = FALSE,
  df = NULL,
  pool_se = FALSE,
  sampler = best_sampler(adapt_delta = 0.99),
  seed = 1
)
```

## Arguments

- data:

  A data frame with one row per experiment.

- estimate, std_error:

  Columns of the estimates and their standard errors.

- label:

  Optional column naming each experiment.

- cost:

  Cost of a launch in the units of the estimates.

- effects:

  Distribution of true effects: `"t"` (default), `"normal"` or
  `"nonparametric"`.

- fdr:

  `NULL` (default) launches when the shrunken estimate beats `cost`. A
  number between 0 and 1 launches the longest list whose estimated share
  of false launches is at most `fdr`. The estimate leans on the
  distribution of the effects, which fewer than 50 experiments say
  little about. From 50 on, the probability of beating the cost is the
  smaller of the one from `effects` and the nonparametric one. Even so,
  in simulations where 80% of the changes did nothing, lists asked for
  10% held about 15% of useless changes
  ([`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.md)).

- robust_intervals:

  `FALSE` (default) or `TRUE` to add robust empirical Bayes confidence
  intervals (Armstrong et al., 2022): columns `robust_center`,
  `robust_lower` and `robust_upper`. They cover the true effects 95% of
  the time on average over the experiments, for any distribution of
  effects with the estimated spread, and are centred on linear (normal)
  shrinkage toward the mean of the estimates. They are frequentist
  confidence intervals, unlike the credible intervals in `lower` and
  `upper` (Koenker & Gu, 2026, sec. 11.2).

- df:

  Optional column with the degrees of freedom of each standard error,
  about the total rows minus 2 for a difference of two means. A small
  test can look precise by luck; with `df` its estimate gets the t
  likelihood that allows for it. Worth giving when some tests have fewer
  than about 50 rows; with hundreds of rows it changes nothing.

- pool_se:

  `TRUE` lets the tests share information on the spread of the outcome,
  so a standard error that is small by luck is raised toward what the
  other tests suggest (Smyth, 2004). Use it when every test measures the
  same outcome on similar units, such as the segments of one experiment.
  Needs `df`.

- sampler:

  As in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
  The default takes `adapt_delta = 0.99`, since hierarchical models need
  small steps where the scale is small.

- seed:

  Seed of the fit. Not used by `"nonparametric"`, which has no random
  step.

## Value

An object of class `best2_shrink`: a tibble `experiments` with `label`,
`estimate`, `std.error`, the shrunken `mean`, its 95% interval `lower`
and `upper`, `p_above_cost` and `launch` (with `df` and `pooled_se` when
those arguments are used); a tibble `distribution` with the location and
scale of the fitted distribution of effects (and `nu` for the t);
`false_launch_rate`, the estimated share of launches that do not beat
the cost; `expected_gain`, the sum over the launches of the shrunken
estimate minus the cost, next to the same sum from the raw estimates,
which the winner's curse makes larger (Koenker & Gu, 2026, sec. 4.4);
and the draws of the distribution's parameters, or for `"nonparametric"`
its points and their masses in `population`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the `"forest"` and `"shrinkage"` charts.

## Details

With `cost`, each experiment gets a launch rule: launch when the
shrunken estimate exceeds the cost of the change. That rule minimizes
the expected loss when gains and losses count by their size (Johns,
1957; Koenker & Gu, 2026, sec. 7.1). With `fdr`, the launch list is
instead the longest list, taken in order of the posterior probability
that the effect beats the cost, whose estimated share of false launches
stays at or below `fdr` (Koenker & Gu, 2026, prop. 7.4). Either way the
print reports the estimated share of launches whose true effect does not
beat the cost: the mean of 1 - P(effect \> cost) over the launched
experiments (Koenker & Gu, 2026, p. 121).

`effects = "nonparametric"` makes no assumption about the shape of the
distribution of true effects. It is fitted by nonparametric maximum
likelihood (Kiefer & Wolfowitz, 1956), which finds a discrete
distribution with a few points; each estimate is pulled toward the
points near it. It adapts to effects that cluster or are skewed, where
the t and normal shapes pull estimates toward the wrong value (Koenker &
Gu, 2026, ch. 4). The points are a device for the estimates, not groups
of experiments: read the shrunken estimates, not the points (Koenker &
Gu, 2026, sec. 5.3). Shrunken estimates come from the points; intervals
come from a smooth version of the distribution (Efron, 2016), since
intervals from a few points can miss the estimate they surround (Koenker
& Gu, 2026, secs. 11.3 and 11.5). The probability of beating the cost is
the smaller of the two, because the points alone are too sure of it. The
fit is a plug-in estimate, so its intervals leave out the uncertainty
about the distribution itself. It needs many experiments; use it with 50
or more.

The estimates must not be shrunk already: take them from tests analysed
one at a time with flat or weak priors, on a common scale such as
percent lift. Shrinkage improves the estimates as a group; it does not
control the rate of false positives of any one test (Kruschke &
Vanpaemel, 2015).

## Formulas

Experiment \\j = 1, \dots, J\\ reports an estimate \\x_j\\ with standard
error \\s_j\\ of its true effect \\\theta_j\\: \$\$x_j \mid \theta_j
\sim N(\theta_j, s_j^2).\$\$

*t and normal distributions of effects* (Azevedo et al., 2019). With
\\u\\ the SD of the estimates, used as the unit of the priors,
\$\$\theta_j = \mu + \tau\\ z_j / \sqrt{w_j}, \quad z_j \sim N(0, 1),
\quad w_j \sim \mathrm{Gamma}(\nu/2, \nu/2),\$\$ so \\\theta_j\\ follows
a t distribution with location \\\mu\\, scale \\\tau\\ and \\\nu\\
degrees of freedom; the normal distribution fixes \\w_j = 1\\. Priors:
\\\mu/u \sim N(0, 1)\\, \\\tau/u\\ half-normal with scale 1, and \\\nu
\sim \mathrm{Gamma}(2, 0.1)\\ restricted to \\\nu \> 1\\. The shrunken
estimate is the posterior mean \\E(\theta_j \mid x)\\, which also
averages over \\\mu, \tau, \nu\\.

*Nonparametric distribution* (Kiefer & Wolfowitz, 1956; Koenker & Gu,
2026, ch. 4 and sec. 12.2). The distribution \\G\\ of the \\\theta_j\\
is fitted on a grid \\t_1 \< \dots \< t_m\\ (\\m = 300\\) spanning the
estimates, with masses \\w_k \ge 0\\, by maximizing \$\$\ell(w) = \sum_j
\log \sum_k w_k\\ \phi\_{jk}, \quad \phi\_{jk} =
\frac{1}{s_j}\\\phi\left(\frac{x_j - t_k}{s_j}\right), \quad \sum_k w_k
= 1.\$\$ At the maximum the Gateaux derivative \\D(t_k) =
\frac{1}{J}\sum_j \phi\_{jk} / f_j - 1 \le 0\\, with \\f_j = \sum_k w_k
\phi\_{jk}\\, for every \\k\\, with equality where \\w_k \> 0\\ (Koenker
& Gu, 2026, p. 230); `autoplot(type = "certificate")` draws it. The
posterior of experiment \\j\\ puts mass \\w_k \phi\_{jk} / f_j\\ on
\\t_k\\, and its mean is the shrunken estimate. Intervals use smooth
masses on the same grid, \$\$w_k \propto \exp(q(t_k)^\top \alpha),\$\$
with \\q\\ a natural cubic spline basis with five degrees of freedom and
\\\alpha\\ maximizing \\\ell(w) - \lVert \alpha \rVert\\ (Efron, 2016;
Koenker & Gu, 2026, sec. 3.3).

*Estimated standard errors.* With `df`, the normal likelihood above is
replaced by the t of the standard error's degrees of freedom \\d_j\\,
\$\$(x_j - \theta_j) / s_j \sim t\_{d_j},\$\$ the likelihood left after
integrating the unknown variance out of the normal model (Koenker & Gu,
2026, sec. 6.3, p. 105). With `pool_se`, each variance is first combined
with the variance \\s_0^2\\ of all the tests, which counts as \\d_0\\
degrees of freedom (Smyth, 2004, sec. 3): \$\$\tilde s_j^2 = \frac{d_0
s_0^2 + d_j s_j^2}{d_0 + d_j},\$\$ and the likelihood has \\d_0 + d_j\\
degrees of freedom. \\d_0\\ and \\s_0\\ come from the mean and variance
of the log variances (Smyth, 2004, sec. 6.2). The squared standard
errors are turned into variances of the outcome with the factor of two
equal arms, \\4 / (d_j + 2)\\.

*Launch rules.* With cost \\c\\ and \\P_j = P(\theta_j \> c \mid x)\\,
the default launches when \\E(\theta_j \mid x) \> c\\, the Bayes rule
for a loss linear in the effect (Koenker & Gu, 2026, sec. 7.1). With
`fdr`, experiments are taken in decreasing order of \\P_j\\ for as long
as the estimated share of false launches \$\$\widehat{\mathrm{FDR}} =
\frac{1}{\|S\|} \sum\_{j \in S} (1 - P_j)\$\$ stays at or below `fdr`
(Koenker & Gu, 2026, prop. 7.4, p. 132).

*Robust intervals* (Armstrong et al., 2022; Koenker & Gu, 2026, sec.
11.2). With \\\bar x\\ the mean of the estimates, \\\mu_2 =
\max(\overline{(x_j - \bar x)^2 - s_j^2}, \epsilon)\\ and \\w_j = \mu_2
/ (\mu_2 + s_j^2)\\, the interval is \$\$\bar x + w_j (x_j - \bar x) \pm
\chi_j\\ w_j s_j,\$\$ where \\\chi_j\\ is the smallest value whose
worst-case non-coverage \\\rho(s_j^2/\mu_2, \chi_j)\\ is 0.05. Here
\\r(t, \chi) = \Phi(-\chi - \sqrt t) + \Phi(-\chi + \sqrt t)\\ is the
non-coverage for a squared normalized bias \\t\\, and \\\rho(m, \chi)\\
is its least concave majorant in \\t\\, evaluated at \\m\\: the largest
average non-coverage over all distributions of effects with that second
moment.

## References

Efron, B. (2016). Empirical Bayes deconvolution estimates. *Biometrika,
103*(1), 1-20.
[doi:10.1093/biomet/asv068](https://doi.org/10.1093/biomet/asv068)

Johns, M. V., Jr. (1957). Non-parametric empirical Bayes procedures.
*The Annals of Mathematical Statistics, 28*(3), 649-669.
[doi:10.1214/aoms/1177706877](https://doi.org/10.1214/aoms/1177706877)

Kiefer, J., & Wolfowitz, J. (1956). Consistency of the maximum
likelihood estimator in the presence of infinitely many incidental
parameters. *The Annals of Mathematical Statistics, 27*(4), 887-906.
[doi:10.1214/aoms/1177728066](https://doi.org/10.1214/aoms/1177728066)

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Koenker, R., & Mizera, I. (2014). Convex optimization, shape
constraints, compound decisions, and empirical Bayes rules. *Journal of
the American Statistical Association, 109*(506), 674-685.
[doi:10.1080/01621459.2013.869224](https://doi.org/10.1080/01621459.2013.869224)

Armstrong, T. B., Kolesar, M., & Plagborg-Moller, M. (2022). Robust
empirical Bayes confidence intervals. *Econometrica, 90*(6), 2567-2602.
[doi:10.3982/ECTA18597](https://doi.org/10.3982/ECTA18597)

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
[doi:10.1257/pandp.20191003](https://doi.org/10.1257/pandp.20191003)

Kruschke, J. K., & Vanpaemel, W. (2015). Bayesian estimation in
hierarchical models. In J. R. Busemeyer, Z. Wang, J. T. Townsend, & A.
Eidels (Eds.), *The Oxford handbook of computational and mathematical
psychology* (pp. 279-299). Oxford University Press.
[doi:10.1093/oxfordhb/9780199957996.013.13](https://doi.org/10.1093/oxfordhb/9780199957996.013.13)

Smyth, G. K. (2004). Linear models and empirical Bayes methods for
assessing differential expression in microarray experiments.
*Statistical Applications in Genetics and Molecular Biology, 3*(1),
1-25.
[doi:10.2202/1544-6115.1027](https://doi.org/10.2202/1544-6115.1027)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md),
[`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
# \donttest{
set.seed(1)
true <- 0.2 * rt(40, 2)
past <- data.frame(id = 1:40, lift = true + rnorm(40, 0, 0.3), se = 0.3)
shrunk <- best_shrink(past, lift, se, label = id, cost = 0.1)
shrunk
#> 40 experiments, t distribution of true effects
#>   typical effect 0.0477, scale 0.151, nu 1.48
#>   estimates moved a median 66% of the way to the typical effect
#>   launch rule (shrunken estimate above 0.1): 9 of 40 (1, 12, 14, 16, 19, 25, 27, 28, 39)
#>   expected total gain of these launches: 2.09 (the raw estimates say 4.66)
#>   about 27% of these launches would not beat 0.1
#> 
#> # A tibble: 40 × 8
#>    label estimate std.error     mean  lower upper p_above_cost launch
#>    <chr>    <dbl>     <dbl>    <dbl>  <dbl> <dbl>        <dbl> <lgl> 
#>  1 1      0.319         0.3  0.138   -0.187 0.585        0.538 TRUE  
#>  2 2      0.0565        0.3  0.0502  -0.284 0.388        0.372 FALSE 
#>  3 3     -0.161         0.3 -0.0172  -0.440 0.318        0.248 FALSE 
#>  4 4     -0.256         0.3 -0.0493  -0.488 0.273        0.189 FALSE 
#>  5 5     -0.409         0.3 -0.118   -0.673 0.229        0.134 FALSE 
#>  6 6      0.0546        0.3  0.0501  -0.324 0.407        0.368 FALSE 
#>  7 7     -0.305         0.3 -0.0790  -0.577 0.252        0.175 FALSE 
#>  8 8      0.00989       0.3  0.0307  -0.342 0.380        0.334 FALSE 
#>  9 9     -0.110         0.3 -0.00498 -0.383 0.318        0.254 FALSE 
#> 10 10     0.215         0.3  0.0998  -0.228 0.490        0.463 FALSE 
#> # ℹ 30 more rows
autoplot(shrunk)

# }
```
