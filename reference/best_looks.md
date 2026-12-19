# Boundaries for interim looks

Looking at a running experiment and stopping when the result looks good
raises the rate of false positives: a two-sided 95% rule checked at 5
equally spaced looks gives 14.2%, by the same integration that sets the
boundaries here. A group sequential plan spends the error rate across
the looks, so the rule at each look is stricter and the rate over the
whole experiment stays at `alpha` (Pocock, 1977).

## Usage

``` r
best_looks(
  n_looks = 5,
  timing = NULL,
  type = c("obrien-fleming", "pocock", "linear", "constant", "bayes_factor"),
  alpha = 0.05,
  sided = c("two", "one"),
  prior = NULL
)
```

## Arguments

- n_looks:

  Number of looks, the last one at the full sample.

- timing:

  Fractions of the full sample at each look, increasing and ending at 1.
  `NULL` spaces `n_looks` looks equally.

- type:

  Spending function: `"obrien-fleming"`, `"pocock"`, `"linear"` or
  `"constant"`.

- alpha:

  Rate of false positives over the whole experiment.

- sided:

  `"two"` stops for a difference in either direction, with `alpha / 2`
  on each side; `"one"` stops only in the direction of `better`, with
  all of `alpha` on that side.

- prior:

  For `type = "bayes_factor"`, the distribution of effects under the
  alternative, a normal prior from
  [`prior_normal()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  centred at 0, in outcome units. `NULL` lets
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  set it from the ROPE.

## Value

A tibble of class `best2_looks` with one row per look: `look`,
`fraction`, `z`, `threshold`, `alpha_spent` (cumulative, per side) and
`alpha_look` (spent at that look, per side). For `"bayes_factor"`, `z`
and the spent columns are `NA` and `bayes_factor` holds the Bayes factor
a stop needs.

## Details

The spending function (Lan & DeMets, 1983) fixes how much of `alpha` is
spent by each fraction of the planned sample. Because it depends on the
fraction alone, looks may be added, skipped or moved, as long as the
maximum sample size stays fixed:

- `"obrien-fleming"` spends almost nothing early, so an experiment
  rarely stops at the first looks and the last look is close to a fixed
  design.

- `"pocock"` spends evenly, so early stops are more likely and the final
  rule is stricter.

- `"linear"` spends in proportion to the sample.

- `"constant"` is Pocock's original design: the same rule at every look.
  The looks must be equally spaced and happen as planned.

- `"bayes_factor"` ships when the Bayes factor of an effect beyond the
  ROPE limit on the better side, against an effect exactly at that
  limit, passes `1 / alpha` (`2 / alpha` for two-sided plans,
  `alpha / 2` on each side), and stops for harm on the same rule on the
  worse side. With the effect on the limit, the Bayes factor is a
  nonnegative martingale, so by Ville's inequality a false ship has
  probability below the level however often and whenever the data are
  checked: looks need no schedule, and more can be added (Schultzberg &
  Frånberg, 2026, sec. 3.2.1). In their simulations against no effect,
  with a check after every pair of rows, Bayes factor stopping gave 3.9%
  false positives at `alpha` = 0.05 (table 2). `prior` is the
  half-normal distribution of the excess beyond the limit under the
  alternative, fixed before the data; by default its SD is twice the
  upper ROPE limit. Practical equivalence is judged at the last look
  only.

The rule at each look is returned as a z boundary and as the posterior
probability a decision must exceed, `threshold` = Phi(z). With a flat
prior the posterior probability that the effect is above a value is Phi
of the z statistic, so the two rules coincide.

## Formulas

With \\t \in (0, 1\]\\ the fraction of the planned sample and \\\alpha\\
the rate per side, the cumulative error spent is \$\$\alpha^\*(t) = 2 -
2\Phi\\\left(z\_{1-\alpha/2}/\sqrt{t}\right), \quad \alpha^\*(t) =
\alpha \log\\1 + (e - 1)t\\, \quad \alpha^\*(t) = \alpha t\$\$ for
`"obrien-fleming"`, `"pocock"` and `"linear"` (Lan & DeMets, 1983, sec.
3, p. 661). Under no effect the z statistics at the looks behave as
\\Z_k = B(t_k)/\sqrt{t_k}\\, with \\B\\ a standard Brownian motion. The
boundary \\z_k\\ solves \$\$P(Z_1 \< z_1, \ldots, Z\_{k-1} \< z\_{k-1},
Z_k \ge z_k) = \alpha^\*(t_k) - \alpha^\*(t\_{k-1}),\$\$ computed by
numerical integration over the earlier looks (Lan & DeMets, 1983, sec.
2). `"constant"` uses one \\z\\ at every look, chosen so the total is
\\\alpha\\ (Pocock, 1977). The posterior rule is `threshold` \\=
\Phi(z_k)\\: with a flat prior and a normal likelihood, \\P(\Delta \> 0
\mid y) = \Phi(\hat\Delta / SE)\\.

## References

Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries
for clinical trials. *Biometrika, 70*(3), 659-663.
[doi:10.1093/biomet/70.3.659](https://doi.org/10.1093/biomet/70.3.659)

Pocock, S. J. (1977). Group sequential methods in the design and
analysis of clinical trials. *Biometrika, 64*(2), 191-199.
[doi:10.1093/biomet/64.2.191](https://doi.org/10.1093/biomet/64.2.191)

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures
for A/B testing: An overview. *arXiv*.
[doi:10.48550/arXiv.2608.12949](https://doi.org/10.48550/arXiv.2608.12949)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md),
[`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
best_looks(5)
#> 5 looks, O'Brien-Fleming spending, two-sided, alpha 0.05
#> 
#>  look fraction        rule    z alpha spent
#>     1      0.2 P > 0.9999+ 4.88     5.4e-07
#>     2      0.4  P > 0.9996 3.36     3.9e-04
#>     3      0.6  P > 0.9963 2.68     3.8e-03
#>     4      0.8  P > 0.9890 2.29     1.2e-02
#>     5      1.0  P > 0.9789 2.03     2.5e-02
#> 
#> Stop at a look when the posterior probability of the decision passes the rule.
#> 
best_looks(timing = c(0.25, 0.5, 1), type = "pocock", sided = "one")
#> 3 looks, Pocock spending, one-sided, alpha 0.05
#> 
#>  look fraction       rule    z alpha spent
#>     1     0.25 P > 0.9821 2.10       0.018
#>     2     0.50 P > 0.9811 2.08       0.031
#>     3     1.00 P > 0.9721 1.91       0.050
#> 
#> Stop at a look when the posterior probability of the decision passes the rule.
#> 

# Check as often as you like: a Bayes factor rule
best_looks(10, type = "bayes_factor", prior = prior_normal(0, 0.5))
#> 10 looks, Bayes factor, two-sided, alpha 0.05
#> 
#>   Ship when the Bayes factor of an effect beyond the ROPE limit against one at the limit passes 40, at any of the 10 looks or more.
#>   Excess beyond the limit under the alternative: half of Normal(0, 0.5).
#> 
#> False positives stay below alpha however often the data are checked (Ville's inequality).
#> 
```
