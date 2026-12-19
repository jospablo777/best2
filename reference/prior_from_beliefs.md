# Priors from what you believe

Two ways to turn beliefs about the difference into a prior, in the units
of the outcome or as a percent of the baseline mean:

## Usage

``` r
prior_from_beliefs(
  guess = 0,
  surprise,
  probability = 0.95,
  tails = c("normal", "heavy"),
  unit = c("outcome", "percent"),
  baseline_mean = NULL
)

prior_from_quantiles(
  values,
  probabilities,
  tails = c("normal", "heavy"),
  unit = c("outcome", "percent"),
  baseline_mean = NULL
)
```

## Arguments

- guess:

  Best guess of the difference.

- surprise:

  Distance from the guess beyond which a difference would surprise you.

- probability:

  Probability within `guess` plus or minus `surprise`.

- tails:

  `"normal"` or `"heavy"` (Student-t with 3 degrees of freedom).

- unit:

  `"outcome"` for outcome units, or `"percent"` for percent of
  `baseline_mean`.

- baseline_mean:

  Mean of the outcome, needed for `unit = "percent"`.

- values, probabilities:

  Values of the difference and the probability that the difference is
  below each.

## Value

A prior for `best_priors(effect = )`.

## Details

- `prior_from_beliefs()` asks for a best guess and the size of a
  difference from it that would surprise you. With `probability = 0.95`,
  the prior puts 95% of its weight within that distance of the guess.

- `prior_from_quantiles()` takes values and the probability that the
  difference lies below each, and finds the prior that matches them best
  by least squares, as Gronau et al. (2021) do for the A/B test. Two or
  more statements are needed, for example "a difference below -1 has
  probability 10%, below 2 has probability 90%".

`tails = "heavy"` gives a Student-t with 3 degrees of freedom: you are
fairly sure of the range, but a larger difference would not be
impossible. Prefer it when unsure.

A prior centred away from no difference makes plans with error rates
ship more often than planned;
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
warns about it.

## Formulas

With guess \\g\\, surprise \\d\\ and probability \\q\\,
`prior_from_beliefs()` returns \$\$N\\\left(g,
\frac{d}{z\_{(1+q)/2}}\right) \quad \mathrm{or} \quad t_3\\\left(g,
\frac{d}{t\_{3,(1+q)/2}}\right),\$\$ with \\z_p\\ and \\t\_{3,p}\\ the
\\p\\ quantiles of the standard normal and of the t with 3 degrees of
freedom, so the prior has probability \\q\\ within \\g \pm d\\. For
values \\v_j\\ with probabilities \\q_j\\, `prior_from_quantiles()`
finds \$\$(\hat m, \hat s) = \arg\min\_{m, s} \sum_j
\left(F\\\left(\frac{v_j - m}{s}\right) - q_j\right)^2,\$\$ with \\F\\
the normal or \\t_3\\ distribution function (Gronau et al., 2021). With
`unit = "percent"`, values are first multiplied by
`abs(baseline_mean) / 100`.

## References

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
Bayesian inference for the A/B test. *Journal of Statistical Software,
100*(17), 1-39.
[doi:10.18637/jss.v100.i17](https://doi.org/10.18637/jss.v100.i17)

Mikkola, P., Martin, O. A., Chandramouli, S., Hartmann, M., Abril Pla,
O., Thomas, O., Pesonen, H., Corander, J., Vehtari, A., Kaski, S.,
Buerkner, P.-C., & Klami, A. (2024). Prior knowledge elicitation: The
past, present, and future. *Bayesian Analysis, 19*(4), 1129-1161.
[doi:10.1214/23-BA1381](https://doi.org/10.1214/23-BA1381)

## See also

Other priors:
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md),
[`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md),
[`prior-charts`](https://jospablo777.github.io/best2/reference/prior-charts.md),
[`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md)

## Examples

``` r
# "Probably no change; a change of more than 1 minute would surprise us."
prior_from_beliefs(guess = 0, surprise = 1)
#> <prior> Normal(0, 0.51)

# "Our guess is a lift of 2%; beyond 2% +/- 5% would surprise us."
prior_from_beliefs(2, 5, unit = "percent", baseline_mean = 40)
#> <prior> Normal(0.8, 1.02)

prior_from_quantiles(c(-1, 2), c(0.1, 0.9))
#> <prior> Normal(0.5, 1.17)
```
