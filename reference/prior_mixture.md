# Robust mixture priors

Mixes an informative prior, such as one from past experiments, with the
weakly informative default. When the new data agree with the informative
part, it does most of the work; when they contradict it, the default
part takes over and the data decide. This is the robust
meta-analytic-predictive prior used to borrow from historical studies
(Schmidli et al., 2014).
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md)
builds one from a
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
result.

## Usage

``` r
prior_mixture(informative, weight = 0.8, robust = NULL)
```

## Arguments

- informative:

  A prior from
  [`prior_normal()`](https://jospablo777.github.io/best2/reference/prior_distributions.md),
  [`prior_student_t()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  or
  [`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md).

- weight:

  Weight of the informative part, from 0 to 1.

- robust:

  The other part. `NULL` uses the default prior of the model: for
  measured outcomes, a normal centred at no difference with 2.5 times
  the SD of the outcome.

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
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md),
[`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md),
[`prior-charts`](https://jospablo777.github.io/best2/reference/prior-charts.md),
[`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)

## Examples

``` r
prior_mixture(prior_student_t(0.1, 0.2, df = 4), weight = 0.8)
#> <prior> 80% Student-t(df 4, 0.1, 0.2) + 20% the default
```
