# Turn results into a prior

`as_prior()` of a
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
result gives the distribution of true effects across past experiments as
a prior on the difference of a new one: a Student-t with the fitted
location, scale and degrees of freedom, or a normal when the effects
were fitted as normal. The estimates of the past experiments must be
differences in the same units as the new outcome. The fitted values are
posterior medians; their uncertainty is not carried over.

## Usage

``` r
as_prior(x, ...)

# S3 method for class 'best2_shrink'
as_prior(x, robust = 0.2, ...)
```

## Arguments

- x:

  A result of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

- ...:

  Not used.

- robust:

  Weight of the weakly informative default in the prior, from 0 to 1.
  With 0.2, a new test that contradicts the past is judged mostly by its
  own data (Schmidli et al., 2014).

## Value

A prior for `best_priors(effect = )`.

## References

Schmidli, H., Gsteiger, S., Roychoudhury, S., O'Hagan, A.,
Spiegelhalter, D., & Neuenschwander, B. (2014). Robust
meta-analytic-predictive priors in clinical trials with historical
control information. *Biometrics, 70*(4), 1023-1032.
[doi:10.1111/biom.12242](https://doi.org/10.1111/biom.12242)

## See also

Other priors:
[`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md),
[`prior-charts`](https://jospablo777.github.io/best2/reference/prior-charts.md),
[`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md),
[`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md)

## Examples

``` r
# \donttest{
set.seed(1)
past <- data.frame(
  estimate = 0.2 * rt(30, 2) + rnorm(30, 0, 0.2),
  std.error = 0.2
)
shrunk <- best_shrink(past, estimate, std.error)
#> Warning: The fit of the distribution of effects did not converge.
#> ℹ Refit with `sampler = best_sampler("precise", adapt_delta = 0.999)`?
best_priors(effect = as_prior(shrunk))
#> Priors: default, with your own for the difference
#>   difference: 95% of the prior lies between -3.1 and 3.1, centred on a
#>               difference of 0.085. Give the outcome's SD to see how many rows
#>               of data it counts as. 80% of it is informative; if the data
#>               disagree, the rest, the default, lets them decide.
#>   scales:     each arm's spread is half-normal; 95% of it lies below 4.9 SD.
#>   normality:  nu, from heavy tails to normal, follows 1 + Exponential(mean
#>               29): 27% of the prior on clear outliers (nu below 10), 37% on
#>               nearly normal data (above 30).
#>   See best_prior_guide() for other choices and autoplot() of the priors for a
#>   picture.
# }
```
