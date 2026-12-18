# Predict a long-term outcome from short-term ones

Some effects only show after months, such as retention or revenue over a
year, and a test can't wait that long. A surrogate index combines
short-term outcomes that predict the long-term one (Athey et al., 2019):
`best_surrogate_index()` learns how the short-term outcomes predict the
long-term one in historical data, where both were observed, and gives
the prediction for each unit of a new test. Fit it like any outcome with
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md):
the difference between the arms is the estimated effect on the long-term
outcome.

## Usage

``` r
best_surrogate_index(
  history,
  data,
  long_term,
  surrogates,
  name = "surrogate_index"
)
```

## Arguments

- history:

  A data frame where the long-term and the short-term outcomes were both
  observed, such as users from before the test.

- data:

  The data of the test, with the short-term outcomes.

- long_term:

  Name of the long-term outcome in `history`.

- surrogates:

  Names of the short-term outcomes, present in both data frames.

- name:

  Name of the new column. Default `"surrogate_index"`.

## Value

`data` with the index as a new column. The attribute `r2` is the share
of the long-term outcome's variance the surrogates explain in `history`.

## Details

Two assumptions carry the estimate. The change must act on the long-term
outcome only through the short-term ones (surrogacy), and the link
between them must be the same in the historical data and in the test
(comparability). Neither can be checked from the test alone; a test that
runs long enough on part of the traffic can check them later. The index
explains only part of the long-term outcome, given by the \\R^2\\ of the
historical fit, and a weak index warns.

## Formulas

With long-term outcome \\Y\\ and short-term outcomes \\S\\ in the
historical data, least squares gives \\\hat E\[Y \mid S\] =
\hat\beta_0 + S^\top \hat\beta\\. For each unit \\i\\ of the test, the
index is \\\hat E\[Y \mid S_i\]\\, and its difference between the arms
estimates the effect on \\Y\\ under the two assumptions above (Athey et
al., 2019).

## References

Athey, S., Chetty, R., Imbens, G. W., & Kang, H. (2019). *The surrogate
index: Combining short-term proxies to estimate long-term treatment
effects more rapidly and precisely* (Working Paper 26463). National
Bureau of Economic Research.
[doi:10.3386/w26463](https://doi.org/10.3386/w26463)

## See also

Other fitting:
[`best2_fit-methods`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md),
[`best2_fit-predictions`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md),
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
[`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md),
[`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md)

## Examples

``` r
set.seed(1)
history <- data.frame(week1 = rnorm(2000), week2 = rnorm(2000))
history$year <- 3 + 2 * history$week1 + history$week2 + rnorm(2000)
test <- data.frame(
  arm = rep(c("old", "new"), each = 500),
  week1 = rnorm(1000, rep(c(0, 0.1), each = 500)),
  week2 = rnorm(1000)
)
test <- best_surrogate_index(history, test, "year", c("week1", "week2"))
attr(test, "r2")
#> [1] 0.8470417
head(test)
#>   arm       week1      week2 surrogate_index
#> 1 old -0.61882708 -1.3254177       0.5279492
#> 2 old -1.10942196  0.9519797       1.6482808
#> 3 old -2.17033523  0.8600044      -0.5544177
#> 4 old -0.03130307  1.0607903       3.9008484
#> 5 old -0.26039848 -0.3505840       2.1422528
#> 6 old  0.53443047 -0.1307656       3.9316357
```
