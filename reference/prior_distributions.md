# Prior distributions

Constructors used inside
[`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md).
For the effect, `prior_normal()` says how large the difference is likely
to be: about 95% of its weight lies within `mean` plus or minus 2 `sd`.
`prior_student_t()` has heavier tails: it pulls small estimates toward
`mean` but lets a large difference through when the data show one, as
the effects of many A/B tests behave (Azevedo et al., 2019).
[`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md)
suggests values.

## Usage

``` r
prior_normal(mean = 0, sd = 1)

prior_student_t(location = 0, scale = 1, df = 3)

prior_exponential(mean = 29, lower = 1)

prior_gamma(shape = 2, rate = 0.1, lower = 1)

prior_fixed(value)
```

## Arguments

- mean, sd:

  Mean and standard deviation.

- location, scale, df:

  Centre, scale and degrees of freedom of a Student-t distribution.
  Smaller `df` gives heavier tails; `df = 1` is the Cauchy.

- lower:

  Lower limit of the parameter. For `prior_exponential()`, the
  distribution starts at this value, so its mean is `lower + mean`. For
  `prior_gamma()`, the distribution is truncated at this value.

- shape, rate:

  Parameters of the gamma distribution.

- value:

  Constant value. `Inf` requests a normal likelihood when used for `nu`.

## Value

An object of class `best2_prior`.

## References

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
[doi:10.1257/pandp.20191003](https://doi.org/10.1257/pandp.20191003)

## Examples

``` r
prior_normal(0, 2)
#> <prior> Normal(0, 2)
prior_student_t(0, 0.5, df = 3)
#> <prior> Student-t(df 3, 0, 0.5)
prior_exponential(mean = 29, lower = 1)
#> <prior> 1 + Exponential(mean 29)
```
