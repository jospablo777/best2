# Test for interference between units

An A/B test assumes that each unit's outcome depends only on its own
arm. On a social network or in a marketplace that fails: a user in the
treatment changes what users in the reference see, or competes with them
for the same items, and the estimate is biased (Imbens & Rubin, 2015,
sec. 1.6.1). Saveski et al. (2017) test for it by running the same
change twice at once on two random halves of the population: once
randomized by unit, and once randomized by cluster, groups of connected
units that share an arm, so that spillover stays inside each arm.
Without interference both designs estimate the same effect; a gap
between them is evidence of interference.

## Usage

``` r
best_check_interference(unit_fit, cluster_fit, alpha = 0.05)
```

## Arguments

- unit_fit:

  Fit from the half randomized by unit.

- cluster_fit:

  Fit from the half randomized by cluster.

- alpha:

  Level of the test. Default 0.05.

## Value

A tibble of class `best2_interference` with `unit_estimate`,
`cluster_estimate`, `gap`, `z`, `p_value` and `interference` (`TRUE`
when `p_value` is below `alpha`).

## Details

`best_check_interference()` takes the two fits, one from each design,
and tests the gap between their estimates. Fit the cluster design with
one row per cluster (see
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md))
and an outcome on the same scale as the unit design, such as the
cluster's mean per user.

## Formulas

With posterior means \\\hat\delta_u\\ and \\\hat\delta_c\\ and posterior
variances \\v_u\\ and \\v_c\\ of the two differences, from independent
halves of the population, \$\$z = \frac{\hat\delta_c -
\hat\delta_u}{\sqrt{v_u + v_c}},\$\$ compared with the standard normal
(Saveski et al., 2017).

## References

Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
social, and biomedical sciences: An introduction*. Cambridge University
Press.
[doi:10.1017/CBO9781139025751](https://doi.org/10.1017/CBO9781139025751)

Saveski, M., Pouget-Abadie, J., Saint-Jacques, G., Duan, W., Ghosh, S.,
Xu, Y., & Airoldi, E. M. (2017). Detecting network effects: Randomizing
over randomized experiments. In *Proceedings of the 23rd ACM SIGKDD
International Conference on Knowledge Discovery and Data Mining* (pp.
1027-1035).
[doi:10.1145/3097983.3098192](https://doi.org/10.1145/3097983.3098192)

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md),
[`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md),
[`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md),
[`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md),
[`best_diagnose()`](https://jospablo777.github.io/best2/reference/best_diagnose.md),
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
set.seed(1)
users <- data.frame(
  arm = rep(c("old", "new"), each = 500),
  minutes = c(rnorm(500, 10), rnorm(500, 9.6))
)
# Clusters: spillover inside the treated clusters adds to the effect
clusters <- data.frame(
  arm = rep(c("old", "new"), each = 100),
  minutes = c(rnorm(100, 10, 0.5), rnorm(100, 9.2, 0.5))
)
unit_fit <- best_fit(users, minutes, arm, reference = "old", seed = 1)
cluster_fit <- best_fit(clusters, minutes, arm, reference = "old", seed = 1)
best_check_interference(unit_fit, cluster_fit)
#> Randomized by unit: -0.467; by cluster: -0.867 (gap -0.4, p < 0.001).
#> ! The designs disagree: units affect each other, so the estimate randomized by unit is biased. Trust the cluster design.
# }
```
