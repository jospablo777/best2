# Predictions and pointwise log likelihood

Methods for the generics of `rstantools`, so a fit works with
`bayesplot` and `loo`. The fit does not keep the raw data, so
[`log_lik()`](https://mc-stan.org/rstantools/reference/log_lik.html)
needs it, and
[`posterior_predict()`](https://mc-stan.org/rstantools/reference/posterior_predict.html)
without `newdata` simulates as many rows per arm as the data had,
ordered by arm with the reference first.

## Usage

``` r
# S3 method for class 'best2_fit'
posterior_predict(object, newdata = NULL, ndraws = NULL, ...)

# S3 method for class 'best2_fit'
posterior_epred(object, newdata = NULL, ndraws = NULL, ...)

# S3 method for class 'best2_fit'
log_lik(object, newdata, ndraws = NULL, ...)

# S3 method for class 'best2_fit'
prior_summary(object, ...)
```

## Arguments

- object:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- newdata:

  A data frame with the group column, and the covariates or the exposure
  column when the fit has them. Required by
  [`log_lik()`](https://mc-stan.org/rstantools/reference/log_lik.html).
  For lognormal and hurdle fits, predictions are lognormal values, zero
  with the probability the hurdle model gives. For counts, they are
  negative binomial draws for each row, at its exposure. For times to an
  event, they are times cut at the horizon,
  [`posterior_epred()`](https://mc-stan.org/rstantools/reference/posterior_epred.html)
  gives the restricted mean of each row's arm, and
  [`log_lik()`](https://mc-stan.org/rstantools/reference/log_lik.html)
  reads `event` to tell events from censored times; all three use the up
  to 1,000 draws of the survival curves the fit keeps.

- ndraws:

  Number of posterior draws to use. `NULL` uses all of them.

- ...:

  Unused.

## Value

A matrix with one row per draw and one column per row of data.
[`prior_summary()`](https://mc-stan.org/rstantools/reference/prior_summary.html)
returns the priors of the fit, to print or to give to
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
again.

## See also

Other fitting:
[`best2_fit-methods`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md),
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
[`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md),
[`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md),
[`best_surrogate_index()`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, seed = 1)
yrep <- posterior_predict(fit, ndraws = 50)
dim(yrep)
#> [1] 50 89
# }
```
