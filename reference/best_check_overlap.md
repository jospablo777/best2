# Check whether two concurrent tests interact

Users usually take part in several tests at once. When the effect of one
test depends on the arm a user has in another (a new checkout button and
a new price shown together, for example), each test's result holds only
for the mix of the other test's arms it ran with. `best_check_overlap()`
takes the users in both tests, with their arm in each, and estimates the
interaction: how much the effect of the first test changes between the
arms of the second.

## Usage

``` r
best_check_overlap(data, outcome, first, second, alpha = 0.01)
```

## Arguments

- data:

  A data frame with one row per user in both tests.

- outcome:

  Numeric column with the outcome.

- first, second:

  Columns with each user's arm in the two tests, each with two arms; the
  first level, or the first value in sorted order, is the reference.

- alpha:

  Level of the test. Default 0.01, since a program with many pairs of
  tests checks many interactions.

## Value

A tibble of class `best2_overlap` with the effect of the first test in
each arm of the second, the `interaction` with its standard error,
interval and p-value, and `interacts`.

## Details

The estimate comes from least squares of the outcome on both assignments
and their product, with HC2 standard errors (MacKinnon & White, 1985),
which allow each of the four groups its own variance. Two independent
randomizations make the four groups comparable, so the interaction is
the difference of two differences in means.

## Formulas

With \\\bar y\_{ab}\\ the mean outcome of the users in arm \\a\\ of the
first test and arm \\b\\ of the second (0 for the reference),
\$\$\hat\gamma = (\bar y\_{11} - \bar y\_{01}) - (\bar y\_{10} - \bar
y\_{00}),\$\$ the coefficient of the product in the regression, with its
HC2 standard error and a normal test against zero.

## References

MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
covariance matrix estimators with improved finite sample properties.
*Journal of Econometrics, 29*(3), 305-325.
[doi:10.1016/0304-4076(85)90158-7](https://doi.org/10.1016/0304-4076%2885%2990158-7)

## See also

Other checks:
[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md),
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md),
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md),
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md),
[`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md),
[`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md),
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
users <- data.frame(
  button = sample(c("old", "new"), 4000, replace = TRUE),
  price = sample(c("old", "new"), 4000, replace = TRUE)
)
# The new button helps more with the new price
users$spend <- 10 + 0.5 * (users$button == "new") +
  0.8 * (users$button == "new" & users$price == "new") + rnorm(4000, 0, 3)
best_check_overlap(users, spend, button, price)
#> Effect of button (old minus new): -1.3 with price = new, -0.542 with price = old.
#> Interaction 0.759 [0.386, 1.13] (p < 0.001).
#> ! The tests interact: each result holds only for the mix of the other test's arms it ran with. Report the effect in each arm.
```
