# Estimate the difference between groups

Fits the Student-t model of Kruschke (2013): each arm has its own center
and scale, and the arms share the degrees of freedom `nu`. With small
`nu` the t distribution gives outliers little weight. The effect is
always treatment minus reference, in the units of the outcome.

## Usage

``` r
best_fit(
  data,
  outcome,
  group,
  ...,
  reference = NULL,
  covariates = NULL,
  rope = NULL,
  better = c("higher", "lower"),
  family = c("student", "binomial", "lognormal", "hurdle", "count", "survival"),
  trials = NULL,
  exposure = NULL,
  event = NULL,
  horizon = NULL,
  allocation = NULL,
  missing_covariate = c("error", "indicator"),
  priors = best_priors(),
  sampler = best_sampler(),
  prior_only = FALSE,
  seed = NULL,
  scaling = NULL,
  weights = NULL
)
```

## Arguments

- data:

  A data frame with one row per observation.

- outcome:

  Numeric column with the outcome.

- group:

  Column with the arm of each row. Leave it out to compare the center of
  one group with the value given in `reference`, for example paired
  differences against 0.

- ...:

  These dots are for future extensions and must be empty.

- reference:

  Value of `group` used as reference. For a factor the first level is
  used, and for a logical column `FALSE`. Required for other types.
  Without `group`, the number the center is compared with (default 0).

- covariates:

  Numeric columns used for adjustment, as a tidy selection.

- rope:

  Region of practical equivalence, in outcome units: one positive number
  `w` for the region from `-w` to `w`, or two limits. Differences inside
  it are too small to matter. Set it before looking at the results.

- better:

  `"higher"` if larger outcomes are better, `"lower"` otherwise. It sets
  the colours of the charts and the wording of decisions.

- family:

  `"student"` (default) for measured outcomes, with the Student-t model
  of Kruschke (2013). `"binomial"` for conversion rates: the outcome is
  0/1 or logical per row, or a count of successes with `trials`, and the
  model is the logistic model of Gronau et al. (2021). The difference is
  then in proportions (0.01 is one percentage point), and the ROPE is in
  the same units. With `covariates`, conversions are fitted as a normal
  model of the 0/1 outcome with a slope per arm, the linear adjustment
  CUPED applies to conversion metrics; it estimates the difference in
  proportions and suits large tests (Lin, 2013).

  `"lognormal"` for positive, right-skewed outcomes such as spend per
  buyer or time on task: log(y) is normal in each arm, and the
  difference is the difference in means, exp(mu + sigma^2 / 2), in
  outcome units. The ratio of medians is in the draws as
  `ratio_medians`. With `covariates`, the slopes are on the log scale,
  and each arm's mean is averaged over the covariates of all units, so
  the difference stays a difference in means over the population of the
  test.

  `"hurdle"` for outcomes with zeros and positive values, such as
  revenue per visitor: the share of positive values (binomial) times the
  mean of the positive values (lognormal). The difference is in means
  per unit. With `covariates`, the outcome is fitted as a normal model
  with a slope per arm, the linear adjustment CUPED applies to revenue
  metrics, which estimates the difference in means per row for any
  distribution (Lin, 2013).

  `"count"` for counts of events per unit, such as orders or errors per
  user: a negative binomial model with its own rate and dispersion in
  each arm. The difference is in mean counts per unit (or per unit of
  `exposure`), and the rate ratio is in the draws as `rate_ratio`. With
  `covariates`, counts are fitted as a normal model of the count with a
  slope per arm, the linear adjustment CUPED applies to count metrics;
  it estimates the difference in mean counts whatever their distribution
  (Lin, 2013).

  `"survival"` for the time until an event, such as churn or a first
  purchase, with units still waiting when the data were taken (right
  censoring): a piecewise exponential model in each arm. The difference
  is in restricted mean survival time, the mean time without the event
  up to `horizon` (Royston & Parmar, 2013), and survival at the horizon
  is in the draws as `survival_*`. Hazard ratios are not reported, since
  they drift over time even for a constant effect (Koenker & Gu,
  2026, p. 144).

- trials:

  For `family = "binomial"`, a column with the number of tries in each
  row, when `outcome` counts successes. One row per arm is enough.

- exposure:

  For `family = "count"`, a column with the time or number of chances
  each unit had to produce events, such as sessions or days. Means are
  then per unit of exposure. `NULL` gives every unit an exposure of 1.

- event:

  For `family = "survival"`, a column that is 1 (or `TRUE`) when the
  unit's event happened at the time in `outcome`, and 0 (or `FALSE`)
  when the unit was still waiting then. `NULL` treats every time as an
  event.

- horizon:

  For `family = "survival"`, the end of the window the arms are compared
  over, in the units of `outcome`, such as day 30 of a retention test.
  Fix it before looking at the data.

- allocation:

  Planned share of each arm, used to check that the arm sizes match the
  assignment (a sample ratio mismatch check). With two arms, one number
  is the share of the treatment.

- missing_covariate:

  `"error"` stops when a covariate has missing values. `"indicator"`
  replaces them with the mean and adds an indicator column (Deng et al.,
  2013).

- priors:

  Priors made with
  [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md).

- sampler:

  Sampler settings made with
  [`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md).

- prior_only:

  If `TRUE`, sample from the prior. The outcome still sets the scale of
  the default priors.

- seed:

  Integer seed. `NULL` draws one from the session and stores it in the
  result, so the fit can be repeated.

- scaling:

  Centre and scale used to standardize the outcome, as
  `list(center = , scale = )` in outcome units. The default priors are
  set on that scale. `NULL` takes the mean and SD of the data. Fix it
  when the same experiment is fitted again as data arrive, so the prior
  does not move between looks;
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  passes the values of its plan.

- weights:

  Optional column of whole-number counts: how many units each row stands
  for, as in a table aggregated by value (`GROUP BY arm, value` with
  `COUNT(*)`). Each row is counted that many times. The fit holds the
  expanded data in memory while it prepares them, as it would the raw
  rows.

## Value

An object of class `best2_fit`. Use
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[tidy()](https://jospablo777.github.io/best2/reference/best2_fit-methods.md),
[`as_draws_df()`](https://mc-stan.org/posterior/reference/draws_df.html)
and
[autoplot()](https://jospablo777.github.io/best2/reference/autoplot.best2_fit.md)
to read it.

## Large data

Sampling time grows with the number of rows. An arm with more than 1,000
rows is reduced to its distinct values when it has at most `max_points`
of them (see
[`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md)),
which is exact, or otherwise to 200 bins that keep each bin's mean,
count and sum of squares. The bins enter the likelihood through a
second-order expansion, exact for the normal likelihood and for tied
values. `best_sampler(max_points = Inf)` uses every row.

## Covariates

Covariates must be measured before the arms were assigned. Each arm gets
its own slopes, with covariates centred at their mean over all arms, so
the centers compare arms at the same covariate values and adjustment
cannot lose precision against no adjustment (Lin, 2013). When an arm has
more than 1,000 rows, the slopes are estimated first by least squares
and the adjusted outcome is fitted, as in CUPED (Deng et al., 2013).

## Formulas

`family = "student"`. For row \\i\\ in arm \\k\\, with covariates
\\x_i\\ centred at their mean over all arms, \$\$y_i \sim t\_\nu(\mu_k +
x_i^\top \beta_k, \sigma_k),\$\$ and the difference is \\\delta_k =
\mu_k - \mu_1\\, with arm 1 the reference (Kruschke, 2013, pp. 574-575).
With \\m\\ and \\s\\ the mean and SD of the outcome over all arms, the
default priors are \$\$\mu_1 \sim N(m, s), \quad \delta_k \sim N(0, s),
\quad \sigma_k \sim N^+(0, s), \quad \nu - 1 \sim
\mathrm{Exponential}(1/29),\$\$ and \\\beta_k \sim N(0, 1)\\ in SDs of
the outcome per SD of the covariate. The prior on \\\nu\\ is that of
Kruschke (2013, appendix A, p. 597); see
[`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
for the others.

`family = "binomial"`. With \\x_k\\ successes in \\n_k\\ trials, \\x_k
\sim \mathrm{Binomial}(n_k, p_k)\\ and, for two arms,
\$\$\mathrm{logit}\\ p_1 = \beta - \psi/2, \quad \mathrm{logit}\\ p_2 =
\beta + \psi/2, \quad \beta \sim N(0, 1), \quad \psi \sim N(0, 1),\$\$
so \\\psi\\ is the log odds ratio (Gronau et al., 2021). The difference
is \\p_2 - p_1\\. `best_priors("independent")` gives each \\p_k\\ a
Beta(1, 1) prior.

`family = "lognormal"`. \\\log y_i \sim N(\mu_k, \sigma_k)\\, the
student model with \\\nu = \infty\\ on the log scale. The difference
compares the means \$\$E\[y \mid k\] = \exp(\mu_k + \sigma_k^2/2),\$\$
and `ratio_medians` is \\\exp(\mu_2 - \mu_1)\\.

`family = "hurdle"`. With \\\pi_k\\ the share of positive values (the
binomial model) and the positive values lognormal, the mean per unit is
\$\$E\[y \mid k\] = \pi_k \exp(\mu_k + \sigma_k^2/2).\$\$ The two parts
share no parameter, so they are fitted separately and their draws
combined.

`family = "count"`. For row \\i\\ in arm \\k\\ with exposure \\e_i\\,
\$\$y_i \sim \mathrm{NegBinomial}(m_i, \phi_k), \quad m_i = e_i
\exp(\eta_k + x_i^\top \beta_k), \quad \mathrm{Var}(y_i) = m_i (1 + m_i
/ \phi_k),\$\$ with \\\eta_k = \alpha + \psi_k - \bar\psi\\ and \\\psi_1
= 0\\, so \\\psi_k\\ is the log rate ratio, as the log odds ratio is for
conversions. The priors are \\\alpha \sim N(\log \bar y, 2)\\, with
\\\bar y\\ the pooled count per unit of exposure, \\\psi_k \sim N(0,
1)\\, \\\beta_k \sim N(0, 1)\\ per SD of the covariate, and \\\phi_k
\sim \mathrm{InvGamma}(0.4, 0.3)\\, close to the penalized complexity
prior of Simpson et al. (2017) for the dispersion. The mean of arm \\k\\
averages over all units, \$\$\mu_k = e^{\eta_k} \sum_i e_i e^{x_i^\top
\beta_k} / \sum_i e_i,\$\$ and the difference is \\\mu_k - \mu_1\\. When
an arm's counts vary more than the model allows, the spread of its log
rate is widened to the observed variance, the sandwich variance of the
mean (Müller, 2013); it is never narrowed.

`family = "survival"`. The window from 0 to the horizon is cut into
pieces \\\[c\_{j-1}, c_j)\\ at quantiles of the event times, and arm
\\k\\ has hazard \\\lambda\_{kj}\\ in piece \\j\\. With \\d\_{kj}\\
events and \\E\_{kj}\\ time at risk, a \\\mathrm{Gamma}(a, b)\\ prior
gives the posterior \\\mathrm{Gamma}(a + d\_{kj}, b + E\_{kj})\\, drawn
exactly. The shape \\a = 1/2\\ is the Jeffreys prior of a Poisson rate
(Jeffreys, 1946), and \\b\\ puts the prior mean at the pooled hazard, so
the prior is worth half an event in each piece. The restricted mean
survival time is \$\$\mu_k = \int_0^h S_k(t)\\ dt, \quad S_k(t) =
\exp\left(-\int_0^t \lambda_k(u)\\ du\right),\$\$ the area under the
survival curve up to the horizon \\h\\ (Royston & Parmar, 2013), and the
difference is \\\mu_k - \mu_1\\.
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
gives the sampling parameterization and the approximations for large
data.

## References

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
Bayesian inference for the A/B test. *Journal of Statistical Software,
100*(17), 1-39.
[doi:10.18637/jss.v100.i17](https://doi.org/10.18637/jss.v100.i17)

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman's critique. *The Annals of Applied
Statistics, 7*(1), 295-318.
[doi:10.1214/12-AOAS583](https://doi.org/10.1214/12-AOAS583)

Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
sensitivity of online controlled experiments by utilizing pre-experiment
data. *WSDM '13*, 123-132.
[doi:10.1145/2433396.2433413](https://doi.org/10.1145/2433396.2433413)

Müller, U. K. (2013). Risk of Bayesian inference in misspecified models,
and the sandwich covariance matrix. *Econometrica, 81*(5), 1805-1849.
[doi:10.3982/ECTA9097](https://doi.org/10.3982/ECTA9097)

Jeffreys, H. (1946). An invariant form for the prior probability in
estimation problems. *Proceedings of the Royal Society of London. Series
A, 186*(1007), 453-461.
[doi:10.1098/rspa.1946.0056](https://doi.org/10.1098/rspa.1946.0056)

Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time:
An alternative to the hazard ratio for the design and analysis of
randomized trials with a time-to-event outcome. *BMC Medical Research
Methodology, 13*, 152.
[doi:10.1186/1471-2288-13-152](https://doi.org/10.1186/1471-2288-13-152)

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Simpson, D., Rue, H., Riebler, A., Martins, T. G., & Sørbye, S. H.
(2017). Penalising model component complexity: A principled, practical
approach to constructing priors. *Statistical Science, 32*(1), 1-28.
[doi:10.1214/16-STS576](https://doi.org/10.1214/16-STS576)

## See also

Other fitting:
[`best2_fit-methods`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md),
[`best2_fit-predictions`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md),
[`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md),
[`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md),
[`best_surrogate_index()`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
fit
#> iq: drug minus placebo
#> 
#>   1.01  95% HDI [0.19, 1.89]
#> 
#>   drug higher with probability 99%
#>   Inside +/-2 (too small to matter): 99%
#>   Higher by more than 2: 1%
#>   Lower by more than 2: <1%
#> 
#> placebo: 42 rows, drug: 47 rows. Student-t model, default priors.
best_effects(fit)
#> d_sd is `NA`.
#> ℹ 71% of the draws have nu of 2 or less, where the standard deviation is
#>   infinite.
#> # A tibble: 7 × 5
#>   contrast       metric      median   lower  upper
#>   <chr>          <chr>        <dbl>   <dbl>  <dbl>
#> 1 drug - placebo difference   1.01   0.191   1.89 
#> 2 drug - placebo lift_pct     1.00   0.189   1.89 
#> 3 drug - placebo d_scale      0.622  0.0946  1.25 
#> 4 drug - placebo d_sd        NA     NA      NA    
#> 5 drug - placebo scale_ratio  1.96   1.06    2.99 
#> 6 drug - placebo superiority  0.624  0.521   0.722
#> 7 drug - placebo overlap      0.659  0.514   0.832
# }
```
