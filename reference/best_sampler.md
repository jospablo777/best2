# Sampler settings

Settings for the Hamiltonian Monte Carlo sampler of Stan, kept apart
from the arguments of
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
that define the question.

## Usage

``` r
best_sampler(
  preset = c("default", "precise"),
  chains = 4,
  iter = NULL,
  warmup = NULL,
  cores = "auto",
  adapt_delta = 0.8,
  max_points = defaults$max_distinct_exact,
  keep_sample = TRUE,
  keep_stanfit = FALSE
)
```

## Arguments

- preset:

  `"default"` runs 4 chains of 1,000 draws after 1,000 warmup
  iterations. `"precise"` runs 4 chains of 10,000 draws, for stable
  limits of highest-density intervals and for decisions close to their
  threshold.

- chains:

  Number of chains. At least 4 are recommended, because several chains
  reveal convergence problems that one chain hides (Vehtari et al.,
  2021).

- iter:

  Iterations per chain, including warmup.

- warmup:

  Warmup iterations per chain.

- cores:

  Number of chains run in parallel. `"auto"` runs them in parallel when
  the data are large enough to gain from it: on macOS and Linux workers
  start in milliseconds, so chains run in parallel above about 100
  points; in other consoles background sessions open at the first long
  fit and stay for the next ones. A number sets the cores directly.

- adapt_delta:

  Target acceptance rate of the sampler. A fit with divergent
  transitions is sampled again with 0.99 by itself; raise it, for
  example to 0.999, when they are still there.

- max_points:

  Largest number of distinct points per arm kept exactly. Larger arms
  are reduced to weighted bins (see Details of
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)).
  `Inf` keeps every row.

- keep_sample:

  If `TRUE`, keep up to 500 values per arm for the charts that draw
  observations. These are raw data (adjusted for the covariates when
  there are any); set `FALSE` to drop them.

- keep_stanfit:

  If `TRUE`, keep the `stanfit` object. Its parameters are on the
  standardized scale.

## Value

An object of class `best2_sampler`.

## References

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C.
(2021). Rank-normalization, folding, and localization: An improved R-hat
for assessing convergence of MCMC. *Bayesian Analysis, 16*(2), 667-718.
[doi:10.1214/20-BA1221](https://doi.org/10.1214/20-BA1221)

## See also

Other fitting:
[`best2_fit-methods`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md),
[`best2_fit-predictions`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md),
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
[`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md),
[`best_surrogate_index()`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md)

## Examples

``` r
best_sampler()
#> <best2_sampler> default
#>   4 chains of 1000 draws after 1000 warmup (4,000 draws), cores: auto
#>   adapt_delta: 0.8
#>   exact points per arm: up to 500
best_sampler("precise")
#> <best2_sampler> precise
#>   4 chains of 10000 draws after 1000 warmup (40,000 draws), cores: auto
#>   adapt_delta: 0.8
#>   exact points per arm: up to 500
best_sampler(adapt_delta = 0.999)
#> <best2_sampler> default
#>   4 chains of 1000 draws after 1000 warmup (4,000 draws), cores: auto
#>   adapt_delta: 0.999
#>   exact points per arm: up to 500
```
