# Decide whether the difference matters

Compares each treatment with the reference against the region of
practical equivalence (ROPE), the differences too small to matter.

## Usage

``` r
best_decide(
  fit,
  rope = fit$rope,
  rule = c("rope", "hdi_rope"),
  threshold = defaults$decision_threshold,
  mass = 0.95
)
```

## Arguments

- fit:

  An object returned by
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- rope:

  Region of practical equivalence in outcome units, one positive number
  or two limits. Defaults to the ROPE given to
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
  Set it before looking at the results.

- rule:

  `"rope"` or `"hdi_rope"`, described above.

- threshold:

  Probability a zone must exceed for a decision with `rule = "rope"`.

- mass:

  Probability of the highest density interval with `rule = "hdi_rope"`.

## Value

A tibble of class `best2_decision` with one row per contrast: the ROPE,
the probability below, inside and above it, the decision (`"better"`,
`"worse"`, `"equivalent"` or `"undecided"`, from the side of the
treatment, using `better` from
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)),
a sentence stating it, and the expected loss of choosing each arm in
outcome units.

## Details

Two rules are available:

- `"rope"` (default) decides when more than `threshold` of the posterior
  lies in one zone: below the ROPE, inside it, or above it. With a
  threshold of 0.95 it acts only when the same action has the smaller
  expected loss for every ratio of the costs of the two errors between
  1/19 and 19, and withholds the decision otherwise (Schwaferts &
  Augustin, 2020, section 3.3, where the zones are inside and outside
  the ROPE; best2 applies the rule to each of the three zones). The
  probabilities do not depend on the scale of the effect (Etz et al.,
  2024).

- `"hdi_rope"` is the rule of Kruschke (2018): decide when the highest
  density interval with probability `mass` lies entirely in one zone.
  Its answer can change with the scale on which the interval is
  computed.

Neither rule controls the false positive rate when the data are checked
repeatedly; use a plan from
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md)
for that. The probabilities are summaries of the posterior under a
stated rule, not evidence that an effect is exactly zero (Rouder et al.,
2018).

## References

Kruschke, J. K. (2018). Rejecting or accepting parameter values in
Bayesian estimation. *Advances in Methods and Practices in Psychological
Science, 1*(2), 270-280.
[doi:10.1177/2515245918771304](https://doi.org/10.1177/2515245918771304)

Schwaferts, P., & Augustin, T. (2020). *Bayesian decisions using regions
of practical equivalence (ROPE): Foundations* (Technical Report No.
235). Department of Statistics, LMU Munich.

Rouder, J. N., Haaf, J. M., & Vandekerckhove, J. (2018). Bayesian
inference for psychology, part IV: Parameter estimation and Bayes
factors. *Psychonomic Bulletin & Review, 25*(1), 102-113.
[doi:10.3758/s13423-017-1420-7](https://doi.org/10.3758/s13423-017-1420-7)

## See also

Other effects and decisions:
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)

## Examples

``` r
# \donttest{
fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
best_decide(fit)
#> = drug and placebo are practically equivalent: the difference is within -2 and 2 (probability 99%).
#> 
#> # A tibble: 1 × 10
#>   contrast       rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>          <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 drug - placebo rope          -2          2       0    0.986   0.0135 equivale…
#> # ℹ 2 more variables: loss_treatment <dbl>, loss_reference <dbl>
best_decide(fit, rope = 0.5)
#> For drug - placebo, practical equivalence can't be shown with this much data.
#> ℹ The 95% interval is wider than the ROPE. It would need about 139 rows per arm
#>   at this spread; there are 47.
#> ! Undecided: no zone reaches 95% (below <1%, inside 12%, above 88%).
#> 
#> # A tibble: 1 × 10
#>   contrast       rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>          <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 drug - placebo rope        -0.5        0.5   0.001    0.116    0.883 undecided
#> # ℹ 2 more variables: loss_treatment <dbl>, loss_reference <dbl>
# }
```
