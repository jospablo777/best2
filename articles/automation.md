# Running tests from a scheduled job

Once a team runs more than a few tests, nobody wants to open R every
morning to look at each one. We set best2 up so that a scheduled job
does the reading and a person only steps in when the job says so. This
vignette is the skeleton we use: one plan saved before the test, one
look per run of the job, one row of results for the dashboard, and one
line in the registry when the test ends.

``` r

library(best2)
```

## 1. Before the test: fix the plan and save it

Everything that decides the result goes into the plan, before any data
arrive, and the plan goes into a file. Its hash travels with every
status, so a look can’t quietly follow a different plan.

``` r

plan <- best_plan(
  minutes, arm,
  reference = "old", rope = 0.25, n = 800, better = "lower",
  looks = best_looks(4), baseline = checkout$minutes_before,
  allocation = c(0.5, 0.5)
)
```

``` r

saveRDS(plan, "plans/new-checkout.rds")
```

## 2. Each run: one look

The job loads the plan and the previous status, reads all rows so far,
and calls
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md).
The status says what to do in `status$action`, one of `"continue"`,
`"ship"`, `"stop_equivalent"`, `"stop_harm"`, `"stop_srm"`,
`"stop_undecided"` or `"retry"`, and why in `status$explanation`.

``` r

first <- checkout[c(1:200, 801:1000), ]
status <- best_monitor(plan, first)
status$action
#> [1] "continue"
status$explanation
#> [1] "Look 1 at 25% of the planned rows (200 in the smallest arm). A decision at this look needs a probability above 99.99%. Continue: the probability that new is better by more than the ROPE is 99.35%. Next planned look at 50% (400 rows per arm). If it runs to the planned size, the test is likely to end better with probability 94.17%, worse <0.01%, equivalent <0.01% and undecided 5.83% (Zaidi et al., 2025)."
```

In the job itself the previous status comes from a file, so each run
continues the last one:

``` r

plan <- readRDS("plans/new-checkout.rds")
previous <- if (file.exists("status/new-checkout.rds")) {
  readRDS("status/new-checkout.rds")
}
rows <- read_rows_so_far() # your query
status <- best_monitor(plan, rows, previous = previous)
saveRDS(status, "status/new-checkout.rds")
if (!status$action %in% c("continue", "retry")) {
  notify_team(status$explanation) # your alert
}
```

When a fit doesn’t converge or a probability sits right at the rule,
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
repeats the look with ten times the draws. `"retry"` means that this was
not enough; the next run looks again with more rows. At the last look
there are no more rows to wait for, so the rule decides and
`status$close_call` is `TRUE`.

## 3. Each run: a row for the dashboard

[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md)
turns a fit into one row per contrast, with the numbers a dashboard
shows, or the same as JSON for a pipeline that doesn’t speak R:

``` r

best_summarise(status$fit)
#> # A tibble: 1 × 22
#>   outcome contrast  family  paired n_reference n_treatment median lower  upper
#>   <chr>   <chr>     <chr>   <lgl>        <int>       <int>  <dbl> <dbl>  <dbl>
#> 1 minutes new - old student FALSE          200         200 -0.799 -1.26 -0.337
#> # ℹ 13 more variables: interval <chr>, mass <dbl>, lift_pct <dbl>,
#> #   rope_lower <dbl>, rope_upper <dbl>, p_lower <dbl>, p_inside <dbl>,
#> #   p_higher <dbl>, decision <chr>, srm_p <dbl>, converged <lgl>, seed <int>,
#> #   best2 <chr>
```

``` r

writeLines(best_summarise(status$fit, format = "json"), "out/new-checkout.json")
```

## 4. When the test ends: the registry

Every finished test goes into the registry, whatever its result. A
record of winners only would teach the program to expect effects that
are too large.

``` r

best_registry_add("registry.csv", status$fit,
  experiment = "new checkout", metric = "minutes", program = "web"
)
```

Once a metric has a few dozen tests, the registry feeds
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
and `best_decide(history = )` says when a new result is surprising next
to the past ones.
[`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
shows those steps.

## What we don’t automate

Two things stay with a person: choosing the ROPE, which comes from what
a difference is worth to the business, and acting on a surprising
result. When a test reports a win far beyond anything the past tests
predict, we want someone to check the implementation, the logging and
the sample ratio before the change ships.
