# SQL that brings only counts out of the database

A test with millions of users doesn't need millions of rows in R.
`best_sql()` writes the query that aggregates a table in the database so
that only counts come out: for a measured outcome, each distinct value
per arm with its count, for
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
with `weights = n` (also with `family = "count"`, where the values are
counts); for conversions, the successes and the trials per arm, for
`best_fit(family = "binomial", trials = trials)`. Rounding the outcome
first (`digits`) keeps the number of distinct values small; best2 fits
distinct values with their counts exactly, as
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
explains.

## Usage

``` r
best_sql(
  table,
  outcome,
  group,
  family = c("student", "mean", "count", "binomial"),
  digits = NULL,
  where = NULL
)
```

## Arguments

- table:

  Name of the table or view, quoted as given. For a table in a schema
  give both names, `c("sales", "orders")`.

- outcome, group:

  Names of the outcome and arm columns.

- family:

  `"student"` (default) or `"mean"` for a measured outcome, `"count"`
  for counts of events per unit, or `"binomial"` for a 0/1 conversion
  column.

- digits:

  For a measured outcome, the decimal places to round to before
  counting, or `NULL` to count the values as they are.

- where:

  Optional SQL condition to filter rows, such as
  `"experiment = 'checkout-2026-12'"`.

## Value

A character string with the query.

## Details

The query uses `SELECT`, `GROUP BY`, `COUNT`, `SUM` and `ROUND`, which
common databases share. Names are quoted with double quotes, the SQL
standard; check the dialect of your database.

## See also

Other fitting:
[`best2_fit-methods`](https://jospablo777.github.io/best2/reference/best2_fit-methods.md),
[`best2_fit-predictions`](https://jospablo777.github.io/best2/reference/best2_fit-predictions.md),
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
[`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md),
[`best_surrogate_index()`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md)

## Examples

``` r
cat(best_sql("events", "minutes", "arm", digits = 1))
#> SELECT "arm",
#>        ROUND("minutes", 1) AS "minutes",
#>        COUNT(*) AS n
#> FROM "events"
#> GROUP BY "arm", ROUND("minutes", 1)
cat(best_sql("events", "converted", "arm", family = "binomial"))
#> SELECT "arm",
#>        SUM("converted") AS successes,
#>        COUNT(*) AS trials
#> FROM "events"
#> GROUP BY "arm"
```
