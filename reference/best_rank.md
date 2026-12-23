# Rank the arms of a test with several arms

With three or more arms the question is often which one to ship, not how
each differs from the reference. `best_rank()` reads the posterior of
every arm's center together and gives, for each arm, the probability
that it is the best, its expected rank, and the probability that it is
within the ROPE of the best arm: when several arms are close, any of
them may be shipped, and the last column says which. The pairwise
probabilities, that each arm beats each other, are in the attribute
`pairwise`, and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws them.

## Usage

``` r
best_rank(fit, rope = fit$rope, fdr = NULL, capacity = NULL)
```

## Arguments

- fit:

  A fit from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  with two or more arms.

- rope:

  ROPE in outcome units; its limit on the better side sets how close to
  the best an arm must be. Defaults to the fit's.

- fdr:

  Optional target for the share of selected arms that don't beat the
  reference by more than the ROPE. Arms are taken in decreasing order of
  that probability while the estimated false share of the selection
  stays at or below `fdr` (Koenker & Gu, 2026, prop. 7.4).

- capacity:

  Optional largest number of arms that can be selected, such as the
  number of variants a team can maintain.

## Value

A tibble of class `best2_rank` with one row per arm: `arm`, `median`
(center), `p_best`, `expected_rank`, `p_near_best` and
`p_beats_reference` (`NA` without a ROPE), and with `fdr` or `capacity`,
`selected`; sorted by expected rank. The attribute `pairwise` is the
matrix of probabilities that the arm of the row beats the arm of the
column.

## Details

Ranks summarise the joint posterior, so they account for the uncertainty
of every arm at once, which separate comparisons with the reference do
not. The expected rank is the posterior mean of each arm's rank (Laird &
Louis, 1989).

## Formulas

With \\\mu_k^{(s)}\\ the center of arm \\k\\ in draw \\s\\, oriented so
that larger is better, and \\r_k^{(s)}\\ its rank in that draw (1 for
the best), \$\$P(\text{best}\_k) = \frac{1}{S}\sum_s 1\[r_k^{(s)} = 1\],
\qquad E\[r_k\] = \frac{1}{S}\sum_s r_k^{(s)},\$\$ and with the ROPE
width \\w\\ on the better side, \\P(\max_j \mu_j - \mu_k \le w)\\ is the
probability that arm \\k\\ is within the ROPE of the best.

## References

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Laird, N. M., & Louis, T. A. (1989). Empirical Bayes ranking methods.
*Journal of Educational Statistics, 14*(1), 29-46.
[doi:10.3102/10769986014001029](https://doi.org/10.3102/10769986014001029)

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md),
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md),
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md),
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md),
[`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md),
[`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md),
[`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md),
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
# \donttest{
set.seed(1)
layouts <- data.frame(
  layout = rep(c("A", "B", "C", "D"), each = 300),
  minutes = rnorm(1200, rep(c(10, 9.6, 9.5, 10.2), each = 300), 2)
)
fit <- best_fit(layouts, minutes, layout,
  reference = "A", rope = 0.2, better = "lower", seed = 1
)
ranks <- best_rank(fit)
ranks
#> Arms ranked by minutes (lower is better)
#> 
#>   C  █████████████████▋·· best  88%, expected rank 1.1, within the ROPE of the best >99%
#>   B  ██▍················· best  12%, expected rank 1.9, within the ROPE of the best 49%
#>   A  ···················· best  <1%, expected rank 3.4, within the ROPE of the best <1%
#>   D  ···················· best  <1%, expected rank 3.6, within the ROPE of the best <1%
#> 
#> No arm is clearly the best: C leads with 88%.
#> Part of a lead is luck, more so with many arms: best_pairs(fit, pool = TRUE)
#>   takes some of it away.
autoplot(ranks)

# }
```
