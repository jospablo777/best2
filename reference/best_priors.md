# Priors for `best_fit()`

Priors for
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)

## Usage

``` r
best_priors(
  preset = c("default", "classic", "independent"),
  effect = NULL,
  nu = prior_exponential(mean = 29, lower = 1),
  center = NULL
)
```

## Arguments

- preset:

  `"default"` uses weakly informative priors on the standardized
  outcome. `"classic"` uses the priors of Kruschke (2013), the ones the
  `BEST` package applied with `priors = NULL`. `"independent"`, for
  conversion rates (`family = "binomial"`), gives each arm's rate a
  Beta(1, 1) prior on its own, with exact draws from the posterior.

  For conversion rates the default is the model of Gronau et al. (2021):
  the mean log odds of the arms has prior `center` and the log odds
  ratio of each arm against the reference has prior `effect`, Normal(0,
  1), so the rates are dependent a priori.

- effect:

  Prior on the difference between treatment and reference, in outcome
  units, made with
  [`prior_normal()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  or
  [`prior_student_t()`](https://jospablo777.github.io/best2/reference/prior_distributions.md),
  or taken from past experiments with
  [`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md).
  `NULL` uses a normal prior with mean 0 and 2.5 times the standard
  deviation of the outcome over all the arms, wide enough to leave the
  estimate to the data from 5 rows per arm on. With one group the
  distance to the reference is added to that SD. It cannot be combined
  with the classic preset.

- nu:

  Prior on the degrees of freedom of the t distribution, made with
  [`prior_exponential()`](https://jospablo777.github.io/best2/reference/prior_distributions.md),
  [`prior_gamma()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  or
  [`prior_fixed()`](https://jospablo777.github.io/best2/reference/prior_distributions.md).
  Limits below 1 are rejected because the mean of the t distribution
  does not exist there.

- center:

  For conversion rates, the prior on the mean log odds of the arms, made
  with
  [`prior_normal()`](https://jospablo777.github.io/best2/reference/prior_distributions.md).
  `NULL` centres it at the pooled rate with an SD of 2, as for counts.
  Gronau et al. (2021, p. 7) use `prior_normal(0, 1)`, centred on a rate
  of 50%, which pulls rare rates up.

## Value

An object of class `best2_priors`.

## References

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
Bayesian inference for the A/B test. *Journal of Statistical Software,
100*(17), 1-39.
[doi:10.18637/jss.v100.i17](https://doi.org/10.18637/jss.v100.i17)

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

Juárez, M. A., & Steel, M. F. J. (2010). Model-based clustering of
non-Gaussian panel data based on skew-*t* distributions. *Journal of
Business & Economic Statistics, 28*(1), 52-66.
[doi:10.1198/jbes.2009.07145](https://doi.org/10.1198/jbes.2009.07145)

## Examples

``` r
best_priors()
#> Priors: default
#>   difference: 95% of the prior lies between -4.9 SD and 4.9 SD, centred on no
#>               difference. It counts as less than 1 row per arm of data.
#>   scales:     each arm's spread is half-normal; 95% of it lies below 4.9 SD.
#>   normality:  nu, from heavy tails to normal, follows 1 + Exponential(mean
#>               29): 27% of the prior on clear outliers (nu below 10), 37% on
#>               nearly normal data (above 30).
#>   See best_prior_guide() for other choices and autoplot() of the priors for a
#>   picture.
best_priors("classic")
#> Priors: classic
#>   difference: implied by flat priors on each arm's center; any difference, up
#>               to thousands of SDs, is about equally likely.
#>   scales:     each arm's spread is uniform from 1/1000 to 1000 SDs of the
#>               outcome.
#>   normality:  nu, from heavy tails to normal, follows 1 + Exponential(mean
#>               29): 27% of the prior on clear outliers (nu below 10), 37% on
#>               nearly normal data (above 30).
#>   See best_prior_guide() for other choices and autoplot() of the priors for a
#>   picture.

# Effects beyond 4 units are unlikely
best_priors(effect = prior_normal(0, 2))
#> Priors: default, with your own for the difference
#>   difference: 95% of the prior lies between -3.9 and 3.9, centred on no
#>               difference. Give the outcome's SD to see how many rows of data
#>               it counts as.
#>   scales:     each arm's spread is half-normal; 95% of it lies below 4.9 SD.
#>   normality:  nu, from heavy tails to normal, follows 1 + Exponential(mean
#>               29): 27% of the prior on clear outliers (nu below 10), 37% on
#>               nearly normal data (above 30).
#>   See best_prior_guide() for other choices and autoplot() of the priors for a
#>   picture.

# Standard deviation always finite
best_priors(nu = prior_exponential(mean = 27.5, lower = 2.5))
#> Priors: default, with your own for nu
#>   difference: 95% of the prior lies between -4.9 SD and 4.9 SD, centred on no
#>               difference. It counts as less than 1 row per arm of data.
#>   scales:     each arm's spread is half-normal; 95% of it lies below 4.9 SD.
#>   normality:  nu, from heavy tails to normal, follows 2.5 + Exponential(mean
#>               27.5): 24% of the prior on clear outliers (nu below 10), 37% on
#>               nearly normal data (above 30).
#>   See best_prior_guide() for other choices and autoplot() of the priors for a
#>   picture.
```
