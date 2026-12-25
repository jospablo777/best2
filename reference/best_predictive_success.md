# Chance that the test ends with each decision

Halfway through a test, the useful question is often how it will end.
`best_predictive_success()` gives the probability that the analysis at
the planned size will decide better, worse, equivalent, or nothing,
given the data so far: the predictive probability of success that Meta
uses to monitor experiments (Zaidi et al., 2025). A low chance of any
decision is a reason to stop for futility, which never adds false
positives; a high chance of "better" is not a reason to stop for
success, since stopping on it is a look the plan did not count.

## Usage

``` r
best_predictive_success(fit, n, threshold = 0.95, rope = fit$rope)
```

## Arguments

- fit:

  An interim fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- n:

  Planned rows per arm at the end.

- threshold:

  Posterior probability the final decision needs, as in
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md).
  Default 0.95.

- rope:

  ROPE of the final decision. Defaults to the fit's.

## Value

A tibble with one row per contrast: `contrast`, `n_now` (rows in the
smaller arm), `n`, `fraction` (share of the final information), and the
probabilities that the final analysis decides `better`, `worse`,
`equivalent` or nothing (`undecided`).

## Details

The calculation uses the normal approximation of Zaidi et al. (2025,
sec. 2.4), with the posterior of the difference from the fit and the
final rule of
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
with `rule = "rope"` on a fit with the same priors. The prediction is
calibrated, across many tests, when the true effects of those tests vary
widely next to the interim uncertainty. When they cluster near zero, as
in programs where most ideas do little, a weak prior makes interim leads
look more durable than they are: in a check with true effects as spread
as the interim noise, tests predicted to end better 31% of the time did
so 28% of the time. A prior from past tests, through
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
and
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md),
corrects for this.

## Formulas

With posterior mean \\m\\ and variance \\s^2\\ of the difference now,
and \\f\\ the share of the final information collected, the information
of a difference of means being proportional to \\1/(1/n_r + 1/n_t)\\,
the final estimate \\\hat\Delta_T\\ has variance \\v_T = f s^2\\ and,
given the data so far, the predictive distribution \$\$\hat\Delta_T \sim
N\left(m,\\ (1 - f) s^2\right).\$\$ With the ROPE \\\[L, U\]\\ and \\z\\
the `threshold` quantile of the standard normal, the final analysis
decides "higher" when \\\hat\Delta_T \> U + z\sqrt{v_T}\\, "lower" when
\\\hat\Delta_T \< L - z\sqrt{v_T}\\ and "inside" when \\L + z\sqrt{v_T}
\< \hat\Delta_T \< U - z\sqrt{v_T}\\, so for example
\$\$P(\text{higher}) = \Phi\left(\frac{m - U - z\sqrt{v_T}}{s\sqrt{1 -
f}}\right).\$\$ This is the integral of Zaidi et al. (2025, sec. 2.2)
evaluated exactly under their normal model, which they estimate by
simulation.

A prior that you chose does not grow with the rows. With \\v\\ the
variance of the estimate of the rows alone, its information is \\1/s^2 -
1/v\\, and \$\$v_T = \left(\frac{1}{s^2} - \frac{1}{v} + \frac{1}{f
v}\right)^{-1}, \qquad \hat\Delta_T \sim N(m,\\ s^2 - v_T),\$\$ with
\\\hat\Delta_T\\ the posterior mean at the end. Without a prior \\v =
s^2\\, and these are the formulas above.

## References

Zaidi, A., Friedberg, R., Khan, S., Leow, Y.-Y., Soneji, M., Nassif, H.,
& Mudd, R. (2025). Bayesian predictive probabilities for online
experimentation. *arXiv*.
[doi:10.48550/arXiv.2511.06320](https://doi.org/10.48550/arXiv.2511.06320)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
# \donttest{
halfway <- checkout[c(1:400, 801:1200), ]
fit <- best_fit(halfway, minutes, arm,
  reference = "old", rope = 0.25, better = "lower", seed = 1
)
best_predictive_success(fit, n = 800)
#> # A tibble: 1 × 8
#>   contrast  n_now     n fraction better    worse equivalent undecided
#>   <chr>     <int> <dbl>    <dbl>  <dbl>    <dbl>      <dbl>     <dbl>
#> 1 new - old   400   800      0.5  0.742 2.03e-16  0.0000405     0.258
# }
```
