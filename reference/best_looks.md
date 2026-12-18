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
  type = c("obrien-fleming", "pocock", "linear", "constant"),
  alpha = 0.05,
  sided = c("two", "one")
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

## Value

A tibble of class `best2_looks` with one row per look: `look`,
`fraction`, `z`, `threshold`, `alpha_spent` (cumulative, per side) and
`alpha_look` (spent at that look, per side).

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

The rule at each look is returned as a z boundary and as the posterior
probability a decision must exceed, `threshold` = Phi(z). With a flat
prior the posterior probability that the effect is above a value is Phi
of the z statistic, so the two rules coincide.

## References

Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries
for clinical trials. *Biometrika, 70*(3), 659-663.
[doi:10.1093/biomet/70.3.659](https://doi.org/10.1093/biomet/70.3.659)

Pocock, S. J. (1977). Group sequential methods in the design and
analysis of clinical trials. *Biometrika, 64*(2), 191-199.
[doi:10.1093/biomet/64.2.191](https://doi.org/10.1093/biomet/64.2.191)

## See also

Other planning:
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)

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
```
