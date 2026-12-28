# Check whether a concurrent test changes this test's effect

When users take part in several tests at once, one test can change the
effect of another: a red ad text is fine on a grey background and
unreadable on a red one. `best_check_interaction()` estimates this
test's effect within each arm of the other test and checks whether the
estimates agree, by Cochran's Q, the chi-square test the Microsoft
Experimentation Platform uses for these interactions (Jeng, 2023). With
several outcomes the p-values are adjusted by the procedure of Benjamini
and Hochberg (1995).

## Usage

``` r
best_check_interaction(data, outcome, group, other, alpha = 0.05)
```

## Arguments

- data:

  A data frame with one row per unit.

- outcome:

  One or more numeric outcome columns, as a tidy selection.

- group:

  Column with the arm of this test; the first level, or the first value
  in sorted order, is the reference.

- other:

  Column with the arm of the concurrent test.

- alpha:

  Level for the adjusted p-values and for each arm's effect in the check
  for opposite directions.

## Value

A tibble of class `best2_interaction` with one row per outcome:
`outcome`, `q`, `df`, `p_value`, `p_adjusted`, `opposite` (significant
effects in opposite directions) and `status`. The attribute `effects`
holds the effect in each arm of the other test, and `independence` the
p-value of the chi-square test that the two assignments are independent.

## Details

Interactions are rare. Across four Microsoft products with hundreds of
concurrent tests, three showed none, and one showed abnormally small
p-values for 1 in 50,000 pairs of tests and metrics, none with
significant effects in opposite directions (Jeng, 2023). The case that
matters for a decision is the last one, so it is reported on its own.
The check also tests that the two tests assigned users independently,
which overlapping tests assume.

## Formulas

With the estimates \\d_j\\ and standard errors \\s_j\\ of the effect in
the \\J\\ arms of the other test (Welch), weights \\w_j = 1/s_j^2\\ and
their weighted mean \\\bar d\\, \$\$Q = \sum_j w_j (d_j - \bar d)^2 \sim
\chi^2\_{J - 1}\$\$ when the effect is the same in every arm (Cochran,
1954).

## References

Jeng, M. (2023, August 2). *A/B interactions: A call to relax*.
Microsoft Research, Experimentation Platform.
<https://www.microsoft.com/en-us/research/articles/a-b-interactions-a-call-to-relax/>

Cochran, W. G. (1954). The combination of estimates from different
experiments. *Biometrics, 10*(1), 101-129.
[doi:10.2307/3001666](https://doi.org/10.2307/3001666)

Benjamini, Y., & Hochberg, Y. (1995). Controlling the false discovery
rate: A practical and powerful approach to multiple testing. *Journal of
the Royal Statistical Society: Series B, 57*(1), 289-300.
[doi:10.1111/j.2517-6161.1995.tb02031.x](https://doi.org/10.1111/j.2517-6161.1995.tb02031.x)

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md),
[`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md),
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
set.seed(1)
n <- 4000
users <- data.frame(
  text = sample(c("black", "red"), n, replace = TRUE),
  background = sample(c("grey", "red"), n, replace = TRUE)
)
# Red text helps on grey and hurts on red.
effect <- ifelse(users$background == "red", -0.3, 0.2)
users$clicks <- 1 + (users$text == "red") * effect + rnorm(n)
best_check_interaction(users, clicks, text, background)
#> Effect of text (red - black) in each arm of background
#> 
#> ✖ harm    clicks: Q = 65.6 on 1 df, adjusted p < 0.001; significant effects in opposite directions
#>     background = grey: 0.214 [0.126, 0.302]
#>     background = red: -0.3 [-0.387, -0.212]
#> 
#> Interactions are rare: 1 in 50,000 pairs of tests and metrics in one Microsoft product, none in opposite directions (Jeng, 2023).
```
