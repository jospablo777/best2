# How a test of this size can mislead

A design analysis in the sense of Gelman and Carlin (2014): for a
plausible true difference and the standard error a test will have, the
chance that the estimate comes out significant (power), the chance that
a significant estimate has the wrong sign (Type S error) and how much a
significant estimate overstates the true difference on average (the
exaggeration ratio, or Type M error). Small tests of small effects are
the ones that mislead: below 50% power significant estimates are much
too large, and below 10% they are often the wrong sign (Gelman & Carlin,
2014, Fig. 2).

## Usage

``` r
best_design(difference, se, alpha = 0.05)
```

## Arguments

- difference:

  Plausible true difference, a nonzero number.

- se:

  Standard error of the estimate, for example `sd * sqrt(2 / n)` for `n`
  rows per arm.

- alpha:

  Two-sided significance level. Default 0.05.

## Value

A tibble with `power`, `type_s` and `exaggeration`.

## Details

The true difference should come from outside the test: past experiments
([`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)),
or the smallest difference worth acting on. An estimate from a pilot or
from the test itself tends to be too large, and then the analysis looks
better than it is (Gelman & Carlin, 2014, p. 642).

The calculation assumes a normal estimate with known standard error, as
Gelman and Carlin's `retrodesign()` with `df = Inf`. Winners chosen by
the Bayesian rules of
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
carry the same risk when the prior is weak;
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
corrects it across many tests.

## Formulas

Write \\D\\ for the true difference (taken positive; the results do not
depend on its sign), \\s\\ for the standard error and \\z\\ for the
\\1 - \alpha/2\\ quantile of the standard normal, with \\\Phi\\ and
\\\phi\\ its distribution and density functions. The estimate \\d\\ is
\\N(D, s^2)\\ and is significant when \\\|d\| \> z s\\ (Gelman & Carlin,
2014, p. 643). Then \$\$\mathrm{power} = \Phi\left(\frac{D -
zs}{s}\right) + \Phi\left(\frac{-zs - D}{s}\right),\$\$
\$\$\mathrm{Type\\ S} = \Phi\left(\frac{-zs - D}{s}\right) /
\mathrm{power},\$\$ and the exaggeration ratio is \\E(\|d\| \mid \|d\|
\> zs) / D\\, computed from the moments of the truncated normal:
\$\$E(\|d\|;\\ \|d\| \> zs) = D\\\Phi\left(\frac{D - zs}{s}\right) +
s\\\phi\left(\frac{zs - D}{s}\right) - D\\\Phi\left(\frac{-zs -
D}{s}\right) + s\\\phi\left(\frac{-zs - D}{s}\right).\$\$

## References

Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing
type S (sign) and type M (magnitude) errors. *Perspectives on
Psychological Science, 9*(6), 641-651.
[doi:10.1177/1745691614551642](https://doi.org/10.1177/1745691614551642)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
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
# A test whose standard error is as large as the true difference.
best_design(difference = 0.1, se = 0.1)
#> # A tibble: 1 × 3
#>   power  type_s exaggeration
#>   <dbl>   <dbl>        <dbl>
#> 1 0.170 0.00905         2.49
# The same difference with four times the rows per arm.
best_design(difference = 0.1, se = 0.05)
#> # A tibble: 1 × 3
#>   power    type_s exaggeration
#>   <dbl>     <dbl>        <dbl>
#> 1 0.516 0.0000726         1.39
```
