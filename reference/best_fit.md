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
  family = c("student", "mean", "binomial", "lognormal", "hurdle", "count", "survival"),
  trials = NULL,
  exposure = NULL,
  event = NULL,
  horizon = NULL,
  pair = NULL,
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
  one group with the value given in `reference`.

- ...:

  These dots are for future extensions and must be empty.

- reference:

  Value of `group` used as reference. For a factor the first level is
  used, and for a logical column `FALSE`. Required for other types.
  Without `group`, the number the center is compared with (default 0).

- covariates:

  Columns used for adjustment, as a tidy selection, all of them measured
  before the test. Numbers get one slope per arm, or one shared by the
  arms when an arm has fewer than 10 rows per covariate; the draws then
  keep a column per arm, with equal values. Categories (text or factors,
  up to 20 levels) get one for each level except the most common. The
  difference is the effect on the population that the units come from,
  as it is without covariates: the interval includes the uncertainty
  about the mean of the covariates in that population, which matters
  when the slopes of the arms differ (Lin, 2013, p. 307). A prior of
  your own on the effect acts on that same effect.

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

  `"mean"` for the difference in means of an outcome of any shape: a
  normal model of the values, whose estimates are the sample means with
  their standard errors. In large samples it is right whatever the
  distribution, so it is the safe choice for revenue or time that no
  family describes. It gives up the resistance of the t model to
  outliers, and with few rows and long tails its intervals run narrow.
  It describes the means and not the single values, so it has no
  predictions or charts of them.

  `"lognormal"` for positive, right-skewed outcomes such as spend per
  buyer or time on task: log(y) is normal in each arm, and the
  difference is the difference in means, exp(mu + sigma^2 / 2), in
  outcome units. The ratio of medians is in the draws as
  `ratio_medians`; it needs fewer rows, because it doesn't depend on the
  spread of the logs. With `covariates`, the slopes are on the log
  scale, and each arm's mean is averaged over the covariates of all
  units, so the difference stays a difference in means over the
  population of the test.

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
  censoring): a survival curve of any shape in each arm. The difference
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
  then per unit of exposure. The model takes one rate for all the units
  of an arm; `best_fit()` warns when the rate changes with the exposure,
  and
  [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
  compares the totals in that case. `NULL` gives every unit an exposure
  of 1.

- event:

  For `family = "survival"`, a column that is 1 (or `TRUE`) when the
  unit's event happened at the time in `outcome`, and 0 (or `FALSE`)
  when the unit was still waiting then. `NULL` treats every time as an
  event.

- horizon:

  For `family = "survival"`, the end of the window the arms are compared
  over, in the units of `outcome`, such as day 30 of a retention test.
  Fix it before looking at the data. Some units of every arm must be
  followed that long; `best_fit()` warns when none was, because the rest
  of the curve is then a guess.

- pair:

  A column that links two rows, one in each of two arms: the person
  measured before and after, the twins, the matched stores. The
  differences within the pairs are then compared with zero (Imbens &
  Rubin, 2015, ch. 10). Without it the two arms count as different
  units, and the spread between pairs hides the effect. Pairs with a row
  in only one arm are left out. With `family = "binomial"`, two or more
  arms (up to 10) measured on the same units, such as models that answer
  the same questions: each unit's 0/1 values form a pattern, and the
  rates come from the posterior of the patterns, so the comparison keeps
  the pairing (see
  [`vignette("comparing-models")`](https://jospablo777.github.io/best2/articles/comparing-models.md)).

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

  If `TRUE`, sample from the prior, to see what it expects before any
  data. The outcome still sets the scale of the default priors. The
  functions that need a result, such as
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
  refuse a fit of the prior alone.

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
which is exact, or otherwise to 100 bins that keep each bin's mean,
count and sum of squares. The bins enter the likelihood through a
second-order expansion, exact for the normal likelihood and for tied
values. `best_sampler(max_points = Inf)` uses every row.

## Covariates

Covariates must be measured before the arms were assigned. Each arm gets
its own slopes, with covariates centred at their mean over all arms, so
the centers compare arms at the same covariate values and adjustment
cannot lose precision against no adjustment (Lin, 2013). When an arm has
more than 1,000 rows, the slopes are estimated first by least squares
and the adjusted outcome is fitted, as in CUPED (Deng et al., 2013). The
error of those slopes enters the draws. It counts when the arms differ
in their covariates, as groups that nobody assigned at random do.

## What the difference estimates

Every print says it in one line. The difference is in

- `"student"`: centers, the location of a Student-t distribution. They
  are the means only if the values are symmetric.

- `"mean"`: means, whatever the shape of the values.

- `"binomial"`: rates, a risk difference. The log odds ratio is in the
  draws.

- `"count"`: mean counts per unit, or per unit of `exposure`. The rate
  ratio is in the draws.

- `"lognormal"`: means, if the values are lognormal. The ratio of
  medians is in the draws.

- `"hurdle"`: means per row, zeros included, if the values above zero
  are lognormal.

- `"survival"`: mean time without the event up to `horizon`. The
  difference in survival at the horizon is in the draws.

With `covariates` the difference compares groups with the same
covariates, and it is the one of the population that the rows come from.

## Formulas

`family = "student"`. For row \\i\\ in arm \\k\\, with covariates
\\x_i\\ centred at their mean over all arms, \$\$y_i \sim t\_\nu(\mu_k +
x_i^\top \beta_k, \sigma_k),\$\$ and the difference is \\\delta_k =
\mu_k - \mu_1\\, with arm 1 the reference (Kruschke, 2013, pp. 574-575).
With \\m\\ and \\s\\ the mean and SD of the outcome over all arms, the
default priors are \$\$\mu_1 \sim N(m, s), \quad \delta_k \sim N(0, 2.5
s), \quad \sigma_k \sim N^+(0, 2.5 s), \quad \nu - 1 \sim
\mathrm{Exponential}(1/29),\$\$ and \\\beta_k \sim N(0, 1)\\ in SDs of
the outcome per SD of the covariate. The prior on \\\nu\\ is that of
Kruschke (2013, appendix A, p. 597); see
[`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
for the others. When the values are skewed this model is too sure about
the centers. Their draws are then stretched to the covariance \\H^{-1} J
H^{-1}\\, with \\H^{-1}\\ the covariance of the draws and \\J\\ that of
the scores of the rows (Müller, 2013), and a message says how much wider
the interval is. The draws are never narrowed, and the classic priors,
made to repeat BEST, are left alone. With a prior on the effect that you
chose the model runs twice. The first run has the default prior. The
covariance that the stretch adds to its centers is a normal error of the
centers in the second one, so your prior meets the data at their real
precision. The fit keeps the answer of the first run as what the data
say without your prior.

`family = "mean"`. The same model and priors with \\\nu = \infty\\, a
normal distribution with its own SD in each arm, so \\\mu_k\\ is the
mean of the arm whatever the shape of the outcome.

`family = "binomial"`. With \\x_k\\ successes in \\n_k\\ trials, \\x_k
\sim \mathrm{Binomial}(n_k, p_k)\\ and, for two arms,
\$\$\mathrm{logit}\\ p_1 = \beta - \psi/2, \quad \mathrm{logit}\\ p_2 =
\beta + \psi/2, \quad \beta \sim N(b, 2), \quad \psi \sim N(0, 1),\$\$
so \\\psi\\ is the log odds ratio (Gronau et al., 2021), and \\b\\ the
log odds of the pooled rate. The difference is \\p_2 - p_1\\.
`best_priors("independent")` gives each \\p_k\\ a Beta(1, 1) prior.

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
e^{\eta_k}, \quad \mathrm{Var}(y_i) = m_i (1 + m_i / \phi_k),\$\$ with
\\\eta_k = \alpha + \psi_k - \bar\psi\\ and \\\psi_1 = 0\\, so
\\\psi_k\\ is the log rate ratio, as the log odds ratio is for
conversions. The priors are \\\alpha \sim N(\log \bar y, 2)\\, with
\\\bar y\\ the pooled count per unit of exposure, \\\psi_k \sim N(0,
1)\\, and \\\phi_k \sim \mathrm{InvGamma}(0.4, 0.3)\\, close to the
penalized complexity prior of Simpson et al. (2017) for the dispersion.
The difference is \\e^{\eta_k} - e^{\eta_1}\\. Row \\i\\ weighs \\1 /
(1 + m_i / \phi_k)\\ in the rate of its arm, which is the total count
over the total exposure when all the exposures are equal. When an arm's
counts vary more than the model allows, the spread of its log rate is
widened to the observed variance, the sandwich variance of the rate
(Müller, 2013); it is never narrowed. With a prior on the effect that
you chose, the log likelihood of the arm is divided by the ratio of the
two variances and the draws stay as they are (Ribatet et al., 2009).
With `covariates` the count is the outcome of the normal model of
`family = "mean"`.

`family = "survival"`. No shape is assumed for the survival curve. At
each event time \\t_j\\ the curve of arm \\k\\ falls by a share
\\h\_{kj}\\. With \\n\_{kj}\\ units at risk, \\d\_{kj}\\ events and
\\\bar h_j\\ the share of the pooled arms, a beta process prior (Hjort,
1990) worth half a unit gives \$\$h\_{kj} \sim
\mathrm{Beta}\left(\tfrac{1}{2} \bar h_j + d\_{kj}, \tfrac{1}{2} (1 -
\bar h_j) + n\_{kj} - d\_{kj}\right),\$\$ drawn exactly, so the
posterior is centred at the Kaplan-Meier curve. The restricted mean
survival time is \$\$\mu_k = \int_0^h S_k(t)\\ dt, \quad S_k(t) =
\prod\_{t_j \le t} (1 - h\_{kj}),\$\$ the area under the survival curve
up to the horizon \\h\\ (Royston & Parmar, 2013), and the difference is
\\\mu_k - \mu_1\\.
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
gives the sampling parameterization and the approximations for large
data.

## Warnings and notes

`best_fit()` looks for what makes an answer wrong, and tells you:

- **The design.** Users with several rows that are alike, groups whose
  sizes don't match the plan or an equal split, covariates that differ
  between the groups.

- **The data.** A value that holds a quarter of a group or more and
  pulls the center away from the other rows, ratings and yes/no values
  in a model for measurements, skewed values whose center and mean
  differ, a small group with a long tail, means that don't match the
  lognormal shape or have too few rows for it, a horizon that nobody
  reached.

- **The prior.** A prior of yours that the data contradict. With few
  rows the answer can sit on such a prior and ignore the data.

- **The sampler.** Chains that don't agree.

It refuses data that would give a wrong answer without any sign of it,
such as those with nearly half of a group on one value. The fit keeps
all the messages:
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md)
shows them again, with what to do.
[`vignette("good-practices")`](https://jospablo777.github.io/best2/articles/good-practices.md)
explains each problem with charts.

## References

Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
social, and biomedical sciences*. Cambridge University Press.
[doi:10.1017/CBO9781139025751](https://doi.org/10.1017/CBO9781139025751)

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

Ribatet, M., Cooley, D., & Davison, A. C. (2009). *Bayesian inference
from composite likelihoods, with an application to spatial extremes*.
arXiv.
[doi:10.48550/arXiv.0911.5357](https://doi.org/10.48550/arXiv.0911.5357)

Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta
processes in models for life history data. *The Annals of Statistics,
18*(3), 1259-1294.
[doi:10.1214/aos/1176347749](https://doi.org/10.1214/aos/1176347749)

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
best_effects(fit)
#> d_sd is `NA`.
#> ℹ 69% of the draws have nu of 2 or less, where the standard deviation is
#>   infinite.
#> ℹ superiority doesn't need the SD. d_scale has a value too, but it isn't
#>   comparable to Cohen's d.
#> drug - placebo  median and 95% HDI of iq
#>   Difference                       1.03  [0.123, 1.9]
#>   Lift (%)                         1.02  [0.122, 1.89]
#>   Effect size (by scale)          0.638  [0.0599, 1.26]
#>   Effect size (by SD)         undefined  
#>   Ratio of scales                  1.95  [1.1, 3.08]
#>   Probability of superiority       0.63  [0.515, 0.72]
#>   Overlap                         0.661  [0.511, 0.824]
#> 
#> The difference is the difference in centers, the location of a Student-t
#> distribution, which are the means only if the values are symmetric.
#> Another seed would move each limit by about 2% of the width of its interval.
#> The HDI of a ratio or a percentage depends on its scale, and the equal-tailed
#> interval doesn't (Etz et al., 2024): `interval = "eti"`.
#> The columns are contrast, metric, median, lower and upper; see ?best_effects for what each metric means.
# }
```
