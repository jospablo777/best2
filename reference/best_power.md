# Chance of each decision at a planned size

Simulates the experiment many times, fits each simulated data set, and
counts how often each decision comes out: better, worse, practically
equivalent or undecided (Kruschke & Liddell, 2018). Power is the share
of the decision you hope for; the other shares say how often a repeat of
the experiment would disagree with it. Each share comes with a 95%
highest density interval, because it is itself estimated from `n_sims`
simulations.

## Usage

``` r
best_power(
  n = NULL,
  difference = NULL,
  sd = 1,
  nu = Inf,
  rope = NULL,
  better = c("higher", "lower"),
  family = c("student", "binomial"),
  rate = NULL,
  fit = NULL,
  plan = NULL,
  n_sims = 200,
  threshold = defaults$decision_threshold,
  priors = best_priors(),
  sampler = best_sampler(),
  seed = 1
)
```

## Arguments

- n:

  Rows per arm. Ignored with `plan`, which sets it.

- difference:

  True difference, treatment minus reference.

- sd:

  Scale of the outcome in each arm.

- nu:

  Normality of the outcome; `Inf` simulates normal data.

- rope:

  Region of practical equivalence. With `plan`, the plan's.

- better:

  `"higher"` or `"lower"`.

- family:

  `"student"` or `"binomial"` for conversion rates. With a plan, the
  plan's family.

- rate:

  For conversion rates, the rate of the reference arm; the treatment
  converts at `rate + difference`.

- fit:

  A
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  of a pilot study to simulate from, in place of `difference`, `sd` and
  `nu`.

- plan:

  A
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  to run each simulated experiment with.

- n_sims:

  Number of simulated experiments.

- threshold:

  Posterior probability a decision needs, without `plan`.

- priors, sampler:

  As in
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- seed:

  Seed of the simulations.

## Value

A tibble of class `best2_power` with one row per decision: `decision`,
`probability` and its interval `lower` and `upper`. With a plan, the
attribute `rows` holds the expected and largest rows per arm.

## Details

Data are simulated from a difference, an SD and a normality `nu`, or,
with `fit`, from the posterior of a pilot study: each simulation draws
the centers, scales and `nu` from it, so the uncertainty of the pilot is
carried into the power. With `plan`, each simulated experiment is run
look by look with
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
and the result includes the expected and the largest number of rows per
arm.

Fits run in parallel with `future.apply` when it is installed, following
the user's
[`future::plan()`](https://future.futureverse.org/reference/plan.html).

## References

Kruschke, J. K., & Liddell, T. M. (2018). The Bayesian New Statistics:
Hypothesis testing, estimation, meta-analysis, and power analysis from a
Bayesian perspective. *Psychonomic Bulletin & Review, 25*(1), 178-206.
[doi:10.3758/s13423-016-1221-4](https://doi.org/10.3758/s13423-016-1221-4)

## See also

Other planning:
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)

## Examples

``` r
# \donttest{
best_power(n = 200, difference = 0.5, sd = 1, rope = 0.2, n_sims = 20)
#> Running up to 20 fits; about 8 seconds on one core.
#> ℹ Set `future::plan(future::multisession)` to run the fits in parallel.
#> Chance of each decision, from 20 simulated experiments
#> 
#>   better        85%  (95% interval 66% to 96%)
#>   equivalent    <1%  (95% interval <1% to 13%)
#>   undecided     15%  (95% interval 4% to 34%)
#>   worse         <1%  (95% interval <1% to 13%)
# }
```
