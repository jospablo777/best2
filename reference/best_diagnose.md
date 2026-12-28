# Did the sampler do its job?

The posterior of a fit is a set of draws made by a Markov chain. If the
chains did not mix, the draws describe the chains and not the posterior,
and every number that comes after is wrong in silence.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
checks this each time and warns. `best_diagnose()` shows the whole
picture: each parameter, the sampler itself, and how much the printed
numbers would move with another seed.

## Usage

``` r
best_diagnose(fit, ...)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- ...:

  Not used.

## Value

An object of class `best2_diagnosis`: a tibble `parameters` with
`variable`, `rhat`, `ess_bulk`, `ess_tail`, `mcse`, `mcse_share` and
`status`; a tibble `sampler` with `check`, `value`, `status` and
`detail`; and `healthy`, `TRUE` when nothing needs attention.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the chains.

## Details

*Each parameter.*

- **R-hat** compares the chains with each other. At 1 they agree. The
  limit is 1.01 (Vehtari et al., 2021, p. 671).

- **Effective sample size** (ESS) is the number of independent draws
  that would be as informative. *Bulk* ESS is about the center of the
  posterior and *tail* ESS about its 5% and 95% quantiles, where
  intervals end. At least 400 each.

- **Monte Carlo error** (MCSE) is how far the posterior mean would move
  with another seed, and `mcse_share` the same as a share of the
  posterior SD.

*The sampler.*

- **Divergences.** The sampler left its path, usually in a narrow corner
  of the posterior, and that corner is missing from the draws
  (Betancourt, 2018). One is enough to look.

- **Treedepth.** Steps that were cut short. They cost time and do not
  bias.

- **E-BFMI**, the energy of the chains. Below 0.3 they move too slowly
  through the tails (Betancourt, 2016).

Survival fits and `best_priors("independent")` draw from the exact
posterior without a chain, so only the Monte Carlo error applies to
them.

## References

Betancourt, M. (2016). Diagnosing suboptimal cotangent disintegrations
in Hamiltonian Monte Carlo. *arXiv*.
[doi:10.48550/arXiv.1604.00695](https://doi.org/10.48550/arXiv.1604.00695)

Betancourt, M. (2018). A conceptual introduction to Hamiltonian Monte
Carlo. *arXiv*.
[doi:10.48550/arXiv.1701.02434](https://doi.org/10.48550/arXiv.1701.02434)

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C.
(2021). Rank-normalization, folding, and localization: An improved R-hat
for assessing convergence of MCMC (with discussion). *Bayesian Analysis,
16*(2), 667-718.
[doi:10.1214/20-BA1221](https://doi.org/10.1214/20-BA1221)

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md),
[`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md),
[`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md),
[`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md),
[`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md),
[`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md),
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md),
[`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md),
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md),
[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md),
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md),
[`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md),
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, seed = 1)
diagnosis <- best_diagnose(fit)
diagnosis
#> The sampler did its job: these draws can be used.
#>   4 chains, 4,000 draws, 0.24 s
#> 
#> ✔ ok      chains agree
#>           Largest R-hat 1.002 (nu), limit 1.01.
#> ✔ ok      enough draws
#>           Smallest effective sample size 1,929 of 4,000 draws (nu), limit
#>           400.
#> ✔ ok      no divergences
#>           The sampler followed every path to its end.
#> ✔ ok      treedepth
#>           The steps were long enough.
#> ✔ ok      energy
#>           Smallest E-BFMI 0.91, limit 0.3.
#> ✔ ok      precision
#>           With another seed the limits of the 95% HDI would move by about
#>           0.035, 2% of its width.
#> 
#>         variable R-hat bulk ESS tail ESS   MC error
#>     mu_reference 1.001    4,527    2,875 1.5% of SD
#>     mu_treatment 1.000    4,616    3,016 1.5% of SD
#>  sigma_reference 1.001    3,791    2,786 1.6% of SD
#>  sigma_treatment 1.000    3,473    2,766 1.7% of SD
#>       difference 1.000    4,546    2,831 1.5% of SD
#>               nu 1.002    2,689    1,929 1.8% of SD
autoplot(diagnosis)

autoplot(diagnosis, type = "trace")

# }
```
