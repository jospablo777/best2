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
  family = c("student", "binomial", "lognormal", "hurdle"),
  trials = NULL,
  allocation = NULL,
  missing_covariate = c("error", "indicator"),
  priors = best_priors(),
  sampler = best_sampler(),
  prior_only = FALSE,
  seed = NULL,
  scaling = NULL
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
  the same units.

  `"lognormal"` for positive, right-skewed outcomes such as spend per
  buyer or time on task: log(y) is normal in each arm, and the
  difference is the difference in means, exp(mu + sigma^2 / 2), in
  outcome units. The ratio of medians is in the draws as
  `ratio_medians`.

  `"hurdle"` for outcomes with zeros and positive values, such as
  revenue per visitor: the share of positive values (binomial) times the
  mean of the positive values (lognormal). The difference is in means
  per unit.

- trials:

  For `family = "binomial"`, a column with the number of tries in each
  row, when `outcome` counts successes. One row per arm is enough.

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

## References

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman's critique. *The Annals of Applied
Statistics, 7*(1), 295-318.
[doi:10.1214/12-AOAS583](https://doi.org/10.1214/12-AOAS583)

Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
sensitivity of online controlled experiments by utilizing pre-experiment
data. *WSDM '13*, 123-132.
[doi:10.1145/2433396.2433413](https://doi.org/10.1145/2433396.2433413)

## See also

Other fitting:
[`best2_fit-methods`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md),
[`best2_fit-predictions`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md),
[`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
fit
#> iq: drug minus placebo
#> 
#>   1.01  95% interval [0.15, 1.87]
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
#> 1 drug - placebo difference   1.01   0.155   1.87 
#> 2 drug - placebo lift_pct     1.00   0.154   1.86 
#> 3 drug - placebo d_scale      0.622  0.0879  1.24 
#> 4 drug - placebo d_sd        NA     NA      NA    
#> 5 drug - placebo scale_ratio  1.96   1.16    3.15 
#> 6 drug - placebo superiority  0.624  0.520   0.721
#> 7 drug - placebo overlap      0.659  0.514   0.832
# }
```
