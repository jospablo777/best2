# Look at a running experiment

Applies a plan from
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
to the data collected so far and returns what to do: continue, ship,
stop as equivalent, stop for harm, stop because the arm sizes don't
match the planned allocation, or retry because the fit can't be trusted.
Run it on a schedule with all rows so far; the same plan, data and
previous status always give the same answer.

## Usage

``` r
best_monitor(plan, data, previous = NULL, at = Sys.time(), sampler = NULL)
```

## Arguments

- plan:

  A plan from
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md).

- data:

  All rows collected so far, with the plan's outcome, group and
  guardrail columns.

- previous:

  The status of the previous look, or `NULL` at the first.

- at:

  Time of the look, recorded in the status.

- sampler:

  Sampler settings for this look. `NULL` uses the plan's, and repeats
  the look by itself with `best_sampler("precise")` when the first fit
  did not converge, or when a probability or a Bayes factor is so close
  to the rule that another run of the sampler could give another action.
  If that is still so with 40,000 draws, the action is `"retry"` before
  the last look. At the last look the rule decides, and `close_call` is
  `TRUE`. The sampler changes only the precision of the fit and leaves
  the plan as it is.

## Value

An object of class `best2_status`, a list with `action`, `look`,
`fraction`, `threshold`, the probabilities, the estimate, the
guardrails, `close_call`, the `history` of all looks, the fit and an
`explanation` in words.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the timeline of the looks.

## Details

The rule at each look comes from the plan's spending function and the
fraction of the planned rows that has arrived, so looks may be early,
late or skipped without raising the error rate (Lan & DeMets, 1983). A
plan with one look refuses earlier looks, and Pocock's constant boundary
refuses looks it did not plan. The scale of the priors stays the one
fixed by the plan, or by the first look, so the prior does not move with
the data.

The sample ratio is checked before any effect is read: a broken
assignment biases every estimate (Larsen et al., 2024). The status
records the plan it followed by its hash.

With a plan for several `treatments`, each one is judged against the
reference with its share of the error rate. The test ships the best of
those that pass, and stops without one only when every treatment is
worse or equivalent, or at the last look. `status$arms` holds the
numbers of every treatment; the estimate, the probabilities and the
timeline are those of the leading one.

A plan with Bayes factor looks (`best_looks(type = "bayes_factor")`)
also gives `status$always_valid`, an interval that holds the true
difference at every look at once with probability `1 - alpha`, whatever
the schedule and the reason to stop. It collects the differences that
the mixture sequential probability ratio test of Johari et al. (2017,
eqs. 10 and 11) does not reject. The posterior interval has no such
guarantee: it is narrower, and it answers for one analysis. With \\d\\
and \\v\\ the estimate and its variance, \\\tau\\ the SD of the prior of
the plan and \\\alpha\\ its error rate, the limits are \$\$d \pm
\sqrt{\frac{v (v + \tau^2)}{\tau^2} \left(2 \log\frac{1}{\alpha} +
\log\frac{v + \tau^2}{v}\right)}.\$\$

## References

Johari, R., Koomen, P., Pekelis, L., & Walsh, D. (2017). Peeking at A/B
tests: Why it matters, and what to do about it. In *Proceedings of the
23rd ACM SIGKDD International Conference on Knowledge Discovery and Data
Mining* (pp. 1517-1525).
[doi:10.1145/3097983.3097992](https://doi.org/10.1145/3097983.3097992)

Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries
for clinical trials. *Biometrika, 70*(3), 659-663.
[doi:10.1093/biomet/70.3.659](https://doi.org/10.1093/biomet/70.3.659)

Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., &
Stevens, N. T. (2024). Statistical challenges in online controlled
experiments: A review of A/B testing methodology. *The American
Statistician, 78*(2), 135-149.
[doi:10.1080/00031305.2023.2257237](https://doi.org/10.1080/00031305.2023.2257237)

## See also

Other planning:
[`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md),
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md),
[`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md),
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md),
[`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md),
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md),
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
[`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md),
[`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md),
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md),
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)

## Examples

``` r
# \donttest{
plan <- best_plan(
  minutes, arm,
  reference = "old", rope = 0.25, n = 800, better = "lower",
  looks = best_looks(4), baseline = checkout$minutes_before
)
first <- checkout[c(1:200, 801:1000), ]
status <- best_monitor(plan, first)
status
#> Action: → continue
#> 
#> Look 1 at 25% of the planned rows (200 in the smallest arm). A decision at this
#> look needs a probability above 99.99%. Continue: the probability that new is
#> better by more than the ROPE is 99.35%. Next planned look at 50% (400 rows per
#> arm). If it runs to the planned size, the test is likely to end better with
#> probability 94.17%, worse <0.01%, equivalent <0.01% and undecided 5.83% (Zaidi
#> et al., 2025).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
status <- best_monitor(plan, checkout[c(1:400, 801:1200), ], status)
autoplot(status)

# }
```
