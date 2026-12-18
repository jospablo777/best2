# Planning and monitoring A/B tests

An A/B test is a decision made under a deadline. This vignette follows
one test from the choice of the ROPE to the decision, with looks at the
data while it runs, and ends with what many past tests say about a new
one.

``` r

library(best2)
```

The `checkout` data hold 800 users per page, with the minutes each took
to finish a purchase and the same measure from the month before the
test.

## 1. Choose the ROPE

The region of practical equivalence holds the differences too small to
act on. It comes from what the difference means for the business and is
fixed before any data arrive (Kruschke, 2018).
[`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md)
turns what is known into candidates, each with its meaning:

``` r

baseline <- checkout$minutes_before
best_rope(baseline, cost = 0.25, margin = 0.05, n = 800)
#> Candidate ROPEs
#> 
#> cost      +/-0.25  A gain below 0.25 doesn't pay for the change.
#>           ✔ Deciding equivalence needs at least 742 rows per arm; the plan has 800.
#> margin    +/-0.32  Changes within 5% of the baseline mean (6.35) are too small to matter.
#>           ✔ Deciding equivalence needs at least 453 rows per arm; the plan has 800.
#> fallback  +/-0.25  A tenth of the baseline SD: a convention, for when nothing else is known.
#>           ✔ Deciding equivalence needs at least 742 rows per arm; the plan has 800.
#> 
#> Choose one before the data arrive and give it to best_plan().
```

Here a change has to save at least a quarter of a minute to pay for
itself, so the team takes ±0.25. The rows line says whether the planned
800 users per page can ever show that the pages are equivalent; a ROPE
is never chosen to fit the sample size.

## 2. Plan the test

The plan fixes everything that decides the result: the ROPE, the size,
the looks and their rules, and the scale of the priors, taken from the
month before so it doesn’t move with the data.

``` r

plan <- best_plan(
  minutes, arm,
  reference = "old", rope = 0.25, n = 800, better = "lower",
  looks = best_looks(4), baseline = baseline,
  allocation = c(0.5, 0.5)
)
plan
#> Plan for minutes: arm against old
#>   ROPE: -0.25 to 0.25 (lower is better)
#>   Rows per arm at the last look: 800
#>   4 looks (O'Brien-Fleming spending, two-sided, alpha 0.05): rules 0.9999+, 0.9985, 0.9908, 0.9780
#>   Prior on the difference: 95% of the prior lies between -4.8 and 4.8, centred on no difference. It counts as about 2 rows per arm of data.
#>   Seed 1, plan bfad43f0
#> 
#> What the plan does, from 20,000 simulated experiments:
#>  difference  ship  harm equivalent undecided rows per arm
#>        -0.5 52.2%  0.0%       0.0%     47.8%          731
#>       -0.25  2.9%  0.0%       0.2%     96.9%          798
#>           0  0.0%  0.0%       1.7%     98.3%          800
#>        0.25  0.0%  2.6%       0.2%     97.1%          798
#>         0.5  0.0% 52.3%       0.0%     47.7%          732
#> 
#> best_assumptions(plan) lists what the plan assumes; best_power(plan = plan) checks it with the plan's model.
#> 
```

Checking the data at every look and stopping on a good result raises the
rate of false positives. The plan spends that rate across the four looks
with O’Brien-Fleming spending (Lan & DeMets, 1983): the first look needs
overwhelming evidence, and the last is close to a test without looks.

``` r

autoplot(plan)
```

![](ab-testing_files/figure-html/unnamed-chunk-5-1.png)

The table under the plan comes from 20,000 simulated tests under the
normal approximation. For each true difference it gives how often the
test ships, stops for harm, stops as equivalent or ends undecided, and
the rows per page it uses on average. With a difference on a ROPE limit
the test ships in about 2.5% of tests, the error rate spent on that
side. At 800 users per page and this spread, a difference of twice the
ROPE leads to shipping only about half the time;
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
below says how much a larger test would gain.

## 3. Check what the plan assumes

``` r

best_assumptions(plan)
#> ? confirm The plan, the ROPE and the rules were fixed before the data.
#>           Plan created 2026-12-18 07:14:40 UTC. Changing them after seeing
#>           results voids the error rates.
#> ✔ ok      The largest number of rows is fixed.
#>           800 rows per arm. Looks may move or be skipped; extending the
#>           experiment beyond this size raises the error rate.
#> ✔ ok      The estimate at each look is close to normal.
#>           The rules come from the normal distribution. Pocock checked them
#>           with unknown variance down to 5 rows per arm between looks; this
#>           plan adds at least 200. Heavy tails need more rows;
#>           validation/plans.R measures the error rates of the t model.
#> ✔ ok      The prior is weak next to the data at the first look.
#>           Standard error at the first look: 0.25; prior SD of the difference:
#>           2.5. The rules treat the posterior probability as the z
#>           statistic's; that holds when the first is well below the second.
#> ✔ ok      The scale of the priors does not move with the data.
#>           Fixed in the plan from the baseline.
#> ✔ ok      Arms keep their planned shares at every look.
#>           Each look tests the arm sizes before reading the effect.
#> ? confirm Every row adds the same information: the outcome's spread and the effect stay the same over the experiment.
#>           Novelty or learning effects change the effect with time. The status
#>           warns when estimates drift across looks.
#> 
#> 0 warnings, 2 to confirm.
```

Some assumptions can be checked from the plan: the number of rows
between looks, the weight of the prior at the first look, the fixed
scale. Others only the team can confirm, such as fixing the plan before
seeing data.

## 4. Power

[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
runs the whole plan on simulated data with the t model, look by look,
and counts each decision. With a plan, it also reports the rows the test
is expected to use. Each simulation refits the model at every look, so
it takes time; with `future.apply` installed it runs in parallel under
[`future::plan()`](https://future.futureverse.org/reference/plan.html).

``` r

best_power(difference = -0.5, sd = sd(baseline), plan = plan, n_sims = 200)
```

## 5. Look at the running test

Each look passes all rows so far and the previous status. The first look
comes after 200 users per page:

``` r

first <- checkout[c(1:200, 801:1000), ]
status <- best_monitor(plan, first)
status
#> Action: → continue
#> 
#> Look 1 at 25% of the planned rows (200 in the smallest arm). A decision at this
#> look needs a probability above 99.99%+. Continue: the probability that new is
#> better by more than the ROPE is 99.12%. Next planned look at 50% (400 rows per
#> arm).
```

The arm sizes are tested against the planned allocation before the
effect is read, because a broken assignment biases every estimate
(Larsen et al., 2024). Two more looks:

``` r

second <- checkout[c(1:400, 801:1200), ]
status <- best_monitor(plan, second, previous = status)
third <- checkout[c(1:600, 801:1400), ]
status <- best_monitor(plan, third, previous = status)
status
#> Action: ! retry
#> 
#> Look 3 at 75% of the planned rows (600 in the smallest arm). A decision at this
#> look needs a probability above 99.08%. The fit is not reliable enough to act
#> on: it did not converge, or a decision probability is within Monte Carlo error
#> of the rule. Run the look again on the same data with best_monitor(plan, data,
#> status, sampler = best_sampler("precise")).
#> 
#> Looks so far:
#>  look rows    rule                estimate   action
#>     1  25% 0.9999+  -0.795 [-1.25, -0.343] continue
#>     2  50%  0.9985 -0.523 [-0.833, -0.215] continue
#>     3  75%  0.9908 -0.572 [-0.827, -0.308]    retry
autoplot(status)
```

![](ab-testing_files/figure-html/unnamed-chunk-9-1.png)

The timeline shows the estimate at each look. An estimate that drifts
across looks points to effects that change with time, such as novelty;
the status warns about it.

A status is a list: `status$action` is one of `"continue"`, `"ship"`,
`"stop_equivalent"`, `"stop_harm"`, `"stop_srm"`, `"stop_undecided"` or
`"retry"`, ready for a scheduler, and `status$explanation` says the same
in words. `"retry"` means the fit can’t be trusted, because it did not
converge or a probability sits within Monte Carlo error of the rule.

## 6. Error rates of the t model

The rules come from the normal distribution. With the t model,
heavy-tailed data and interim looks, they hold approximately. The
package’s validation study measures how often each plan ships when the
true difference lies on the ROPE limit, where shipping is a false
positive, with three priors on the difference:

``` r

rates <- utils::read.csv(system.file(
  "validation", "plans.csv",
  package = "best2"
))
rates[, c("plan", "prior", "target", "ship", "lower", "upper")]
#>                        plan      prior target       ship      lower       upper
#> 1                  one look    default  0.050 0.03666667 0.02353402 0.053756905
#> 2                  one look  skeptical  0.050 0.00000000 0.00000000 0.004972177
#> 3                  one look optimistic  0.050 0.29666667 0.26107555 0.333986196
#> 4  O'Brien-Fleming, 4 looks    default  0.025 0.02666667 0.01569651 0.041688231
#> 5  O'Brien-Fleming, 4 looks  skeptical  0.025 0.00000000 0.00000000 0.004972177
#> 6  O'Brien-Fleming, 4 looks optimistic  0.025 0.17166667 0.14294665 0.203178939
#> 7  Pocock spending, 4 looks    default  0.025 0.02166667 0.01194068 0.035494004
#> 8  Pocock spending, 4 looks  skeptical  0.025 0.00000000 0.00000000 0.004972177
#> 9  Pocock spending, 4 looks optimistic  0.025 0.18000000 0.15068017 0.212041062
#> 10 Pocock constant, 4 looks    default  0.025 0.02166667 0.01194068 0.035494004
#> 11 Pocock constant, 4 looks  skeptical  0.025 0.00000000 0.00000000 0.004972177
#> 12 Pocock constant, 4 looks optimistic  0.025 0.18000000 0.15068017 0.212041062
```

`target` is the rate the rules aim for, and `lower` and `upper` bound
the measured rate from 600 simulated tests. With the default prior every
plan stays at or near its target; the skeptical prior never ships at the
ROPE limit, at a cost in power. A prior centred at twice the ROPE ships
six to seven times as often as planned, because the rules assume that
the data, not the prior, decide.
[`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)
explains how to choose a prior.

## 7. Many tests

A team that runs many tests learns what effects to expect. The winner of
a single test is partly lucky, so its estimate is too large.
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
fits the distribution of true effects across past tests and pulls each
estimate toward it (Azevedo et al., 2019):

``` r

set.seed(1)
true <- 0.2 * rt(40, 2)
past <- data.frame(
  test = paste("test", 1:40),
  lift = true + rnorm(40, 0, 0.3),
  se = 0.3
)
shrunk <- best_shrink(past, lift, se, label = test, cost = 0.1)
shrunk
#> 40 experiments, t distribution of true effects
#>   typical effect 0.0439, scale 0.153, nu 1.51
#>   estimates moved a median 66% of the way to the typical effect
#>   launch rule (shrunken estimate above 0.1): 9 of 40 (test 1, test 12, test 14, test 16, test 19, test 25, test 27, test 28, test 39)
#> 
#> # A tibble: 40 × 8
#>    label   estimate std.error     mean  lower upper p_above_cost launch
#>    <chr>      <dbl>     <dbl>    <dbl>  <dbl> <dbl>        <dbl> <lgl> 
#>  1 test 1   0.319         0.3  0.142   -0.191 0.598        0.546 TRUE  
#>  2 test 2   0.0565        0.3  0.0485  -0.315 0.415        0.366 FALSE 
#>  3 test 3  -0.161         0.3 -0.0235  -0.473 0.309        0.248 FALSE 
#>  4 test 4  -0.256         0.3 -0.0550  -0.523 0.279        0.206 FALSE 
#>  5 test 5  -0.409         0.3 -0.120   -0.625 0.235        0.126 FALSE 
#>  6 test 6   0.0546        0.3  0.0487  -0.315 0.413        0.374 FALSE 
#>  7 test 7  -0.305         0.3 -0.0739  -0.558 0.276        0.172 FALSE 
#>  8 test 8   0.00989       0.3  0.0391  -0.334 0.397        0.344 FALSE 
#>  9 test 9  -0.110         0.3 -0.00448 -0.399 0.339        0.266 FALSE 
#> 10 test 10  0.215         0.3  0.0973  -0.233 0.482        0.463 FALSE 
#> # ℹ 30 more rows
```

``` r

autoplot(shrunk)
```

![](ab-testing_files/figure-html/unnamed-chunk-12-1.png)

Noisy estimates near the typical effect move most. The launch rule keeps
the tests whose shrunken estimate exceeds the cost of a launch.
Shrinkage improves the estimates as a group; it does not control the
error rate of any one test.

## References

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
<https://doi.org/10.1257/pandp.20191003>

Kruschke, J. K. (2018). Rejecting or accepting parameter values in
Bayesian estimation. *Advances in Methods and Practices in Psychological
Science, 1*(2), 270-280. <https://doi.org/10.1177/2515245918771304>

Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries
for clinical trials. *Biometrika, 70*(3), 659-663.
<https://doi.org/10.1093/biomet/70.3.659>

Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., &
Stevens, N. T. (2024). Statistical challenges in online controlled
experiments: A review of A/B testing methodology. *The American
Statistician, 78*(2), 135-149.
<https://doi.org/10.1080/00031305.2023.2257237>
