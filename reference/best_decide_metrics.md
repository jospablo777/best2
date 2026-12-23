# Decide from several metrics at once

Most tests look at more than one metric: some should improve (success
metrics), others must not get worse (guardrails).
`best_decide_metrics()` applies the decision rule of Schultzberg,
Ankargren and Frånberg (2024), used at Spotify: ship when at least one
success metric is better by more than its ROPE and every guardrail is no
worse than its margin.

## Usage

``` r
best_decide_metrics(fits, role, margin = NULL, alpha = 0.05, beta = 0.2)
```

## Arguments

- fits:

  A named list of fits from
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
  one per metric, on the same experiment.

- role:

  A named character vector giving each metric's role: `"success"` or
  `"guardrail"`. At least one success metric is needed.

- margin:

  Named numeric: for each guardrail, how much worse it may get, a
  positive number in its outcome units. Defaults to the width of the
  side of its ROPE that is worse.

- alpha:

  False ship rate of the decision. Default 0.05.

- beta:

  False negative rate the plan aims for, used to report the power each
  metric needs. Default 0.2.

## Value

A tibble of class `best2_metric_decision` with one row per metric:
`metric`, `role`, `condition`, the posterior `median` and interval
(`lower`, `upper`) of the difference oriented so that positive is
better, the `limit` it is tested against, `probability`, `threshold` and
`passes`.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws one row per metric. The attribute `decision` is `"ship"`,
`"don't ship"` or `"invalid"`, and `power_per_metric` is the power to
plan each metric for.

## Details

The rule fixes which errors need correcting. A false ship needs a false
win on some success metric, so the success metrics share the error rate
`alpha` (Bonferroni over the S success metrics). A guardrail can only
block a ship, never cause one, so guardrails need no correction for
false positives. Their risk runs the other way: five independent
guardrails each powered at 80% all pass together in \\0.8^5\\ = 33% of
tests (Schultzberg et al., 2024, sec. 3.4). Planned for power
`1 - beta / (G + 1)` on every success and guardrail metric, the rule
keeps its power at `1 - beta` (prop. 3.1); the print gives that number
for the plan.

Each condition is a posterior probability from the metric's own fit.
With weak priors these match the one-sided tests of the paper (Campbell
& Gustafson, 2024), so the error rates carry over. A fit that failed its
sample ratio check makes the decision `"invalid"`.

## Formulas

With \\S\\ success metrics, ROPE limits \\U_s\\ on their better side,
\\G\\ guardrails with margins \\M_g\\ on their worse side, and
\\\Delta\\ oriented so that positive is better, success metric \\s\\
wins when \\P(\Delta_s \> U_s \mid y) \ge 1 - \alpha/S\\, and guardrail
\\g\\ passes when \\P(\Delta_g \> -M_g \mid y) \ge 1 - \alpha\\. The
decision ships when some success metric wins and every guardrail passes.
Each metric planned for power \$\$1 - \frac{\beta}{G + 1}\$\$ gives the
decision power of at least \\1 - \beta\\ by the union bound (Schultzberg
et al., 2024, prop. 3.1).

## References

Campbell, H., & Gustafson, P. (2024). The Bayes factor, HDI-ROPE, and
frequentist equivalence tests can all be reverse engineered, almost
exactly, from one another. *Psychological Methods, 29*(3), 613-623.
[doi:10.1037/met0000507](https://doi.org/10.1037/met0000507)

Schultzberg, M., Ankargren, S., & Frånberg, M. (2024). Risk-aware
product decisions in A/B tests with multiple metrics. *arXiv*.
[doi:10.48550/arXiv.2402.11609](https://doi.org/10.48550/arXiv.2402.11609)

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md),
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md),
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md),
[`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md),
[`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md),
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md),
[`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md),
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
# \donttest{
set.seed(1)
visits <- data.frame(
  arm = rep(c("old", "new"), each = 400),
  minutes = c(rnorm(400, 10, 2), rnorm(400, 9.4, 2)),
  errors = c(rnorm(400, 1, 0.5), rnorm(400, 1, 0.5))
)
fits <- list(
  minutes = best_fit(visits, minutes, arm,
    reference = "old",
    rope = 0.2, better = "lower", seed = 1
  ),
  errors = best_fit(visits, errors, arm,
    reference = "old",
    rope = 0.1, better = "lower", seed = 1
  )
)
role <- c(minutes = "success", errors = "guardrail")
best_decide_metrics(fits, role)
#> ✔ Ship: a success metric won and no guardrail failed.
#> 
#>   ✔ minutes (success): better by more than 0.2 with probability >99%, needs 95%
#>   ✔ errors (guardrail): no worse than 0.1 with probability 97%, needs 95%
#> 
#> Plan each metric for 90% power so the decision keeps its power (Schultzberg et al., 2024).
# }
```
