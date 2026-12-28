# Plan and read a switchback experiment

Some changes can't be given to half of the users. A new price, a new way
to send drivers or a ranking shared by everyone touches the whole
market, and the users of one arm affect those of the other. A switchback
experiment splits time instead: the whole market has the change for an
hour or a day, then goes back, many times (Bojinov et al., 2023).
`best_switchback()` writes the schedule, and `best_blocks()` turns the
events into data that
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
can read.

## Usage

``` r
best_switchback(
  start,
  days,
  hours = 1,
  regions = NULL,
  arms = c("off", "on"),
  washout = 0,
  seed = NULL
)

best_blocks(
  data,
  outcome,
  time,
  schedule,
  region = NULL,
  summary = c("mean", "sum")
)
```

## Arguments

- start:

  First moment of the experiment, a date or a date-time. Give date-times
  in a time zone without clock changes, such as UTC, so that every day
  has 24 hours.

- days:

  Length in days, an even number. With 14 or a multiple, each block has
  its mirror on the same weekday.

- hours:

  Length of each block in hours; a divisor of 24.

- regions:

  Names of the regions that switch on their own, or `NULL` for one
  market.

- arms:

  Names of the two arms, the reference first.

- washout:

  Hours at the start of each block that are not read.

- seed:

  Seed of the assignment, recorded in the result.

- data:

  A data frame with one row per event, such as a trip or a visit.

- outcome:

  Numeric column with the outcome of each event.

- time:

  Date-time column of each event.

- schedule:

  The result of `best_switchback()`.

- region:

  Column with the region of each event, when the schedule has regions.

- summary:

  `"mean"` (default) compares the mean outcome per event of the blocks;
  `"sum"` their totals, for questions such as revenue per hour.

## Value

`best_switchback()` returns a tibble of class `best2_switchback` with
one row per block: `region` (when there are several), `pair`, `starts`,
`reads_from`, `ends` and `arm`.

`best_blocks()` returns a tibble with one row per pair of mirrored
blocks: `pair`, `region`, the outcome of each arm, their `difference`
and the events behind it. Give it to
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
as one group with `reference = 0`. Pairs with an empty block are dropped
with a message when `summary = "mean"`.

## Details

Two things ruin these experiments, and the schedule takes care of both.

- *The clock.* Fridays at eight are not Tuesdays at four. The schedule
  is drawn at random for the first half of the days and repeated with
  the arms swapped in the second half, as Bolt does with paired days
  (O'Connell & Bentes, 2022), so every block has a mirror at the same
  hour and weekday in the same region. `best_blocks()` subtracts one
  from the other, and the daily and weekly pattern goes away.

- *The past.* A market needs time to forget the previous block. With
  `washout`, the first part of each block runs and is not read. Statsig
  gives the example of 5 minutes in blocks of one hour (Stewart, 2023).
  It must be as long as the change takes to fade; if you don't know it,
  look at the first minutes of the blocks after a switch in a trial run.

The unit of the experiment is the block and not the user, so the sample
is small: two weeks of one-hour blocks in one city are 168 pairs,
whatever the number of trips. Counting the trips as rows gives intervals
that are far too narrow: in our simulations they declared a difference
in more than half of the experiments that had none
([`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)).
Plan with the SD of the differences between mirrored blocks in past
weeks, when nothing changed:
`best_power(n = pairs, sd = that_sd / sqrt(2), ...)`.

## References

Bojinov, I., Simchi-Levi, D., & Zhao, J. (2023). Design and analysis of
switchback experiments. *Management Science, 69*(7), 3759-3777.
[doi:10.1287/mnsc.2022.4583](https://doi.org/10.1287/mnsc.2022.4583)

O'Connell, G., & Bentes, C. (2022, November 24). Tips and considerations
for switchback test designs. *Bolt Labs*.
<https://medium.com/bolt-labs/tips-and-considerations-for-switchback-test-designs-d1bd7c493024>

Stewart, M. (2023, November 14). Switchback experiments: Overview and
considerations. *Statsig blog*.
<https://www.statsig.com/blog/switchback-experiments>

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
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
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
schedule <- best_switchback("2026-03-02",
  days = 14, hours = 2, washout = 0.25, arms = c("old", "new"), seed = 1
)
schedule
#> Switchback between old and new: 168 blocks of 2 hours
#>   84 pairs, each block with its mirror 7 days later
#>   the first 15 minutes of each block are not read
#>   Seed 1. The pair is the unit: plan with 84 rows, not with the number of events.
#> 
#> # A tibble: 168 × 5
#>     pair starts              reads_from          ends                arm  
#>    <dbl> <dttm>              <dttm>              <dttm>              <fct>
#>  1     1 2026-03-02 00:00:00 2026-03-02 00:15:00 2026-03-02 02:00:00 old  
#>  2     2 2026-03-02 02:00:00 2026-03-02 02:15:00 2026-03-02 04:00:00 old  
#>  3     3 2026-03-02 04:00:00 2026-03-02 04:15:00 2026-03-02 06:00:00 new  
#>  4     4 2026-03-02 06:00:00 2026-03-02 06:15:00 2026-03-02 08:00:00 old  
#>  5     5 2026-03-02 08:00:00 2026-03-02 08:15:00 2026-03-02 10:00:00 new  
#>  6     6 2026-03-02 10:00:00 2026-03-02 10:15:00 2026-03-02 12:00:00 old  
#>  7     7 2026-03-02 12:00:00 2026-03-02 12:15:00 2026-03-02 14:00:00 old  
#>  8     8 2026-03-02 14:00:00 2026-03-02 14:15:00 2026-03-02 16:00:00 old  
#>  9     9 2026-03-02 16:00:00 2026-03-02 16:15:00 2026-03-02 18:00:00 new  
#> 10    10 2026-03-02 18:00:00 2026-03-02 18:15:00 2026-03-02 20:00:00 new  
#> # ℹ 158 more rows

# Trips with a daily pattern, where the new dispatch saves one minute.
set.seed(1)
when <- as.POSIXct("2026-03-02", tz = "UTC") + runif(20000, 0, 14 * 86400)
hour <- as.numeric(format(when, "%H"))
block <- findInterval(when, schedule$starts)
trips <- data.frame(
  when = when,
  wait = 6 + 2 * sin(hour / 24 * 2 * pi) + rnorm(168, 0, 0.5)[block] -
    (schedule$arm[block] == "new") + rnorm(20000, 0, 2)
)
pairs <- best_blocks(trips, wait, when, schedule)
pairs
#> # A tibble: 84 × 5
#>     pair   old   new difference events
#>    <dbl> <dbl> <dbl>      <dbl>  <int>
#>  1     1  6.02  4.30     -1.72     209
#>  2     2  6.84  6.68     -0.156    214
#>  3     3  8.52  6.38     -2.14     210
#>  4     4  7.31  6.65     -0.666    196
#>  5     5  7.32  6.48     -0.838    201
#>  6     6  6.36  5.26     -1.10     215
#>  7     7  5.32  5.12     -0.194    202
#>  8     8  5.04  3.77     -1.27     214
#>  9     9  4.31  2.85     -1.46     201
#> 10    10  3.45  3.74      0.290    209
#> # ℹ 74 more rows
best_fit(pairs, difference, reference = 0, better = "lower", seed = 1)
#> difference: center minus 0
#> Estimates the center minus 0.
#> 
#>   -1.06  95% HDI [-1.21, -0.93]
#> 
#>   Center below 0 with probability >99%
#> 
#> 84 rows. Student-t model, default priors. Another seed would move the limits by
#> about 0.01.
```
