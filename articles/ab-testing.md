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

## 1. Before the test: check the metric

Before we plan anything, we want to know that the metric behaves when
nothing changes. The cheapest way we know is to take data from before
the test, split them at random into two fake arms many times, and run
the test on each split. With no real difference, about 5% of the splits
should come out significant at the 5% level, and the p-values should
spread evenly between 0 and 1. Microsoft and Twitch run these simulated
A/A tests before their experiments (Mitchell et al., 2020; Sherman &
Singh, 2021).

``` r

best_aa(checkout, minutes_before, seed = 1)
#> Simulated A/A tests of minutes_before: 200 random splits of 1,600 rows
#> 
#>   Significant at 0.05: 6% (95% HDI 3% to 9%), expected 5%; binomial test p = 0.74
#>   Uniform p-values (Kolmogorov-Smirnov): p = 0.14
#>   All the splits use these rows; another sample can behave differently.
#> 
#> ✔ The metric behaves as it should when there is no effect.
```

The minutes behave. Revenue usually does not. Here is a made-up revenue
column where most visitors buy nothing and a few spend a lot:

``` r

set.seed(1)
visits <- data.frame(revenue = c(rep(0, 9000), rlnorm(1000, 3, 1.5)))
best_aa(visits, revenue, seed = 1)
#> Simulated A/A tests of revenue: 200 random splits of 10,000 rows
#> 
#>   Significant at 0.05: 2% (95% HDI <1% to 5.3%), expected 5%; binomial test p = 0.14
#>   Uniform p-values (Kolmogorov-Smirnov): p = 3.8e-06
#>   All the splits use these rows; another sample can behave differently.
#> 
#> ! The metric does not behave as it should when there is no effect, so A/B results on it can't be trusted as they are.
#> ! One value holds 65% of the spread, so every split's t statistic is near 1 in size and p-values gather near 0.32. Cap extreme values or use a log scale.
```

One purchase holds most of the spread, so every split’s test is decided
by which arm that purchase lands in. The tests almost never fire, and a
real effect would be hidden too.
[`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md)
tries the usual fixes, caps at high percentiles and a log scale, checks
each with the same A/A tests, and tells us how many rows each version
needs for the same relative lift:

``` r

metric <- best_metric(visits, revenue, seed = 1)
metric
#> Versions of revenue checked with simulated A/A tests (10,000 rows)
#> 
#>   ✖ raw: 2% false positives
#>   ✔ capped at 99.9th percentile: 6% false positives, needs 33% of the rows, mean moved -12.5%  <- recommended
#>   ✔ capped at 99th percentile: 6% false positives, needs 17% of the rows, mean moved -39.0%
#>   ✔ capped at 95th percentile: 4% false positives, needs 9% of the rows, mean moved -79.6%
#>   ✔ log(1 + y): 4% false positives
#> 
#> Rows: needed for the same relative lift as the raw metric. Mean moved: what a cap changes in the quantity estimated.
#> 
#> Fix the cap now and apply it to every row of both arms: values above 640.3 become that limit. Never choose it after seeing the result.
```

We take the least aggressive version that passes. Capping at the 99.9th
percentile fixes the test and needs about a third of the rows, but it
also moves the mean, so what we estimate is the mean of capped revenue.
The cap is fixed now, from these data, and applied to every row of both
arms: `best_plan(cap = metric)` stores it and every look applies it.
Choosing a cap after seeing the result, or arm by arm, raised false
positives to 43% in the study that Kohavi et al. (2022, sec. 6) cite
(André, 2022).

When the test data arrive, we check them before reading any effect.
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
tests the arm sizes against the planned shares, finds users that ended
up in both arms, and compares covariates measured before the test:

``` r

best_check_data(checkout, arm, covariates = minutes_before)
#> The data pass the checks before analysis.
#> 
#>   ✔ Sample ratio: old 800 (expected 800), new 800 (expected 800); p = 1.
#>   ✔ Balance: largest standardized difference -0.018 (minutes_before, new).
```

## 2. Choose the ROPE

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

## 3. Plan the test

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
#>   Prior on the difference: 95% of the prior lies between -12 and 12, centred on no difference. It counts as less than 1 row per arm of data.
#>   Seed 1, plan 574ef516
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
```

Checking the data at every look and stopping on a good result raises the
rate of false positives. The plan spends that rate across the four looks
with O’Brien-Fleming spending (Lan & DeMets, 1983): the first look needs
overwhelming evidence, and the last is close to a test without looks.

``` r

autoplot(plan)
```

![Rule at each of 4 looks, from \>99.99% to
97.80%.](ab-testing_files/figure-html/unnamed-chunk-8-1.png)

The table under the plan comes from 20,000 simulated tests under the
normal approximation. For each true difference it gives how often the
test ships, stops for harm, stops as equivalent or ends undecided, and
the rows per page it uses on average. With a difference on a ROPE limit
the test ships in about 2.5% of tests, the error rate spent on that
side. At 800 users per page and this spread, a difference of twice the
ROPE leads to shipping only about half the time;
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
below says how much a larger test would gain.

### A plan we can check any time

Spending functions need us to say in advance roughly when we will look.
When we can’t promise that, a Bayes factor plan lets us look whenever we
want. To ship, it weighs an effect beyond the ROPE limit against an
effect exactly at the limit, and stops when the data favour the first by
more than 40 to 1 (for a two-sided 5% plan). When the true effect sits
on the limit, that ratio can’t keep growing by chance, so the rate of
false ships stays below 2.5% however often we look (Schultzberg &
Frånberg, 2026, sec. 3.2.1):

``` r

anytime <- best_plan(
  minutes, arm,
  reference = "old", rope = 0.25, n = 800, better = "lower",
  looks = best_looks(10, type = "bayes_factor"), baseline = baseline
)
anytime
#> Plan for minutes: arm against old
#>   ROPE: -0.25 to 0.25 (lower is better)
#>   Rows per arm at the last look: 800
#>   Bayes factor looks, two-sided, alpha 0.05: ship when the Bayes factor of an effect beyond the ROPE limit against one at it passes 40 (excess beyond the limit: half of Normal(0, 0.5)); 10 looks planned, more allowed
#>   Prior on the difference: 95% of the prior lies between -12 and 12, centred on no difference. It counts as less than 1 row per arm of data.
#>   Seed 1, plan 6e51632c
#> 
#> What the plan does, from 20,000 simulated experiments:
#>  difference  ship  harm equivalent undecided rows per arm
#>        -0.5 22.0%  0.0%       0.0%     78.0%          738
#>       -0.25  0.5%  0.0%       4.1%     95.4%          798
#>           0  0.0%  0.0%      30.8%     69.2%          800
#>        0.25  0.0%  0.5%       4.3%     95.2%          798
#>         0.5  0.0% 21.4%       0.0%     78.6%          739
#> 
#> best_assumptions(plan) lists what the plan assumes; best_power(plan = plan) checks it with the plan's model.
```

The price is power. Here, with a true saving of half a minute, twice the
ROPE, this plan ships in about 22% of tests; the O’Brien-Fleming plan
with ten planned looks ships in about 51%. The guarantee is also
conservative: at the ROPE limit it ships about 0.5% of the time, well
under its 2.5% bound. We use it only when the looks really can’t be
scheduled.

## 4. Check what the plan assumes

``` r

best_assumptions(plan)
#> 5 hold, 0 need attention, 2 for you to confirm
#> 
#> ? confirm The plan, the ROPE and the rules were fixed before the data.
#>           Plan created 2026-12-28 07:31:37 UTC. Changing them after seeing
#>           results voids the error rates.
#> ? confirm Every row adds the same information: the outcome's spread and the effect stay the same over the experiment.
#>           Novelty or learning effects change the effect with time. From the
#>           second look on, the status tests it.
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
#>           6.1. The rules treat the posterior probability as the z
#>           statistic's; that holds when the first is well below the second.
#> ✔ ok      The scale of the priors does not move with the data.
#>           Fixed in the plan from the baseline.
#> ✔ ok      Arms keep their planned shares at every look.
#>           Each look tests the arm sizes before reading the effect.
```

Some assumptions can be checked from the plan: the number of rows
between looks, the weight of the prior at the first look, the fixed
scale. Others only the team can confirm, such as fixing the plan before
seeing data.

## 5. Power

[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
runs the whole plan on simulated data with the t model, look by look,
and counts each decision. With a plan, it also reports the rows the test
is expected to use. Each simulation refits the model at every look, so
it takes time; best2 shares the fits out among the cores of the computer
and shows how far it is.

``` r

best_power(difference = -0.5, sd = sd(baseline), plan = plan, n_sims = 200)
```

## 6. Look at the running test

Each look passes all rows so far and the previous status. The first look
comes after 200 users per page:

``` r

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
#> Action: → continue
#> 
#> Look 3 at 75% of the planned rows (600 in the smallest arm). A decision at this
#> look needs a probability above 99.08%. Continue: the probability that new is
#> better by more than the ROPE is 98.89%. Next planned look at 100% (800 rows per
#> arm). If it runs to the planned size, the test is likely to end better with
#> probability 86.69%, worse <0.01%, equivalent <0.01% and undecided 13.31% (Zaidi
#> et al., 2025).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#> Looks so far:
#>  look rows    rule                estimate   action
#>     1  25% 0.9999+  -0.799 [-1.26, -0.337] continue
#>     2  50%  0.9985  -0.523 [-0.869, -0.19] continue
#>     3  75%  0.9908 -0.573 [-0.854, -0.304] continue
autoplot(status)
```

![Estimate of the difference at 3 looks. The last look gave:
continue.](ab-testing_files/figure-html/unnamed-chunk-13-1.png)

The timeline shows the estimate at each look. The estimates of the looks
share their data, so they wander a little even when nothing changes. To
tell that from a real change, such as a novelty that wears off, the
status compares the rows that arrived between the looks and warns you
when the effect is not the same.

The calendar is one clock, and the age of each user in the test is
another. People click on something new because it is new, or they do
worse until they learn it. When we have one row per user and day,
[`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md)
lines up every user at the first day they met the change:

``` r

set.seed(1)
daily <- expand.grid(user = 1:600, day = -3:13)
daily$arm <- ifelse(daily$user %% 2 == 0, "new", "old")
habit <- rnorm(600, 20, 4)
curiosity <- ifelse(daily$day < 0, 0, 1 + 4 * exp(-daily$day / 2))
daily$minutes <- habit[daily$user] + rnorm(nrow(daily), 0, 4) +
  ifelse(daily$arm == "new", curiosity, 0)
exposure <- best_exposure(daily, minutes, arm, user, day, reference = "old")
exposure
#> minutes: new minus old by days since the first exposure
#> The effect moved at first and settled on day 5.
#> 
#>   whole window days 0 to 13: 2.11, 95% CI [1.45, 2.77]
#>   first days   days 0 to 4: 3.16, 95% CI [2.45, 3.86]
#>   settled      days 5 to 13: 1.53, 95% CI [0.851, 2.2]
#>   what stays  : 1.47, 95% HDI [0.73, 2.16]; the first impression halves every 2.0 days
#>   Before the exposure the arms looked alike (p = 0.16).
#>   Seen on every day: 100% of old and 100% of new
```

``` r

autoplot(exposure)
```

![Difference between the pages by days since the first
exposure](ab-testing_files/figure-html/unnamed-chunk-15-1.png)

We drew these data with an effect that starts at 5 minutes and ends
at 1. A test of three days would have promised more than three times
what stays. The line at the end is the number to take to the meeting:
the effect once the first impression has gone.
[`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md)
doesn’t simply average the days that look settled, because a slow fade
looks settled too. It models how the impression fades, and when it may
not be over, the interval gets wider and the print tells you to run
longer.
[Monzo](https://monzo.com/blog/how-we-measured-change-aversion-with-our-new-home-screen)
followed a new home screen in the same way: the time of a session rose
11% by the second day and settled by day 14, so they measured the effect
from there (Bryant, 2024). The grey days before the change are a free
test of the comparison, since nothing had changed yet and the difference
must be near zero.

A status is a list: `status$action` is one of `"continue"`, `"ship"`,
`"stop_equivalent"`, `"stop_harm"`, `"stop_srm"`, `"stop_undecided"` or
`"retry"`, ready for a scheduler, and `status$explanation` says the same
in words. `"retry"` means the fit can’t be trusted yet, because it did
not converge or a probability is so close to the rule that another run
of the sampler could change the action. At the last look the rule
decides anyway, and `status$close_call` tells you that it was close.

## 7. Decide once

[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
answers one question at one moment: the test is over, what do the data
say? If we call it again every morning on growing data and stop when it
says “better”, we are peeking, and its error rates no longer hold. In
the simulations of Schultzberg and Frånberg (2026, table 2), a rule that
shipped when the probability of being better passed 95%, checked after
every new pair of users with a flat prior, shipped 45% of changes that
did nothing. best2 notices when we decide on the same experiment twice
with more rows, and warns:

``` r

fit_200 <- best_fit(first, minutes, arm,
  rope = 0.25, better = "lower", seed = 1
)
fit_600 <- best_fit(third, minutes, arm,
  rope = 0.25, better = "lower", seed = 1
)
best_decide(fit_200)
#> ✔ new is lower than old by more than 0.25 (probability 99%).
#> The 95% HDI is 0.13 ROPE widths beyond the limit (new - old).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> ! A skeptical reader would not say so yet (new - old). With the prior of
#>   best_prior_guide() for skeptics, around 0 and as wide as the ROPE, the answer
#>   is undecided. More data would settle it.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 new - old rope       -0.25       0.25   0.987   0.0132        0 better  
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
decision_600 <- best_decide(fit_600)
#> Warning: This experiment was decided before with 400 rows; it now has 1,200.
#> ℹ Deciding again as data arrive inflates false positives: under a flat prior,
#>   P(B > A) > 0.95 checked after every pair of rows declared 45% of changes with
#>   no effect as wins (Schultzberg & Frånberg, 2026, table 2).
#> ℹ Plan the looks with `best_plan()` and `best_looks()`, and follow them with
#>   `best_monitor()`.
#> ℹ Turn this check off with `options(best2.peeking = FALSE)`.
decision_600
#> ✔ new is lower than old by more than 0.25 (probability >99%).
#> The 95% HDI is 0.098 ROPE widths beyond the limit (new - old).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> ! A skeptical reader would not say so yet (new - old). With the prior of
#>   best_prior_guide() for skeptics, around 0 and as wide as the ROPE, the answer
#>   is undecided. More data would settle it.
#> Decided 2 times on growing data: the error rates of a single analysis no longer
#> hold. Plan looks with best_plan().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 new - old rope       -0.25       0.25   0.990   0.0095        0 better  
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

The plans above are the way to look more than once. For a single
analysis we sometimes want one more number: how much more likely the
data are under an effect than under none.
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
gives it, for effects spread as the prior we state before the data:

``` r

best_bayes_factor(fit_600, prior = prior_normal(0, 0.5))
#> new - old: BF10 = 474 (log BF10 6.16, Monte Carlo SE 0.41)
#>   With effects spread as Normal(0, 0.5) on the difference, the data are 474 times more likely under an effect than under none.
#> To be 95% sure of an effect you had to give it a probability of at least 4%
#>   before the data.
#> 
#> Stopping the first time BF10 exceeds 1 / alpha keeps false positives below alpha under any schedule of looks, if the prior was fixed before the data.
#> 
#> # A tibble: 1 × 9
#>   contrast  direction estimate std_error  bf10 log_bf10 log_bf10_mcse
#>   <chr>     <chr>        <dbl>     <dbl> <dbl>    <dbl>         <dbl>
#> 1 new - old two_sided   -0.574     0.143  474.     6.16         0.413
#> # ℹ 2 more variables: prior_needed <dbl>, prior <chr>
```

### When it ends undecided

The next question in the meeting is always the same: do we run it one
more week?
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md)
answers it with numbers. Say that we stopped early, with 40 users on
each page, and that 20,000 checkouts will go through the winner:

``` r

first_days <- checkout[c(1:40, 801:840), ]
early_fit <- best_fit(first_days, minutes, arm, better = "lower", seed = 1)
#> The values are skewed, so the t model alone is too sure about the centers. The
#> interval of "new" was widened by 13%, to the spread the data support (Müller,
#> 2013).
#> ℹ For means or totals, use `family = "mean"`.
more <- best_more_data(early_fit, reach = 20000)
more
#> Today: ship new
#>   expected regret 0.13 minutes per unit, the most that more data can save
#>   85 more rows would save 0.0655 of it and change the decision with probability 23%
#>   for 20,000 units, 719 more rows earn the most: 2,130 minutes in total over deciding now
#>   With the default prior this is an upper estimate; a prior from past tests is sharper.
#>   A guide for one decision. To look again and again, use best_plan().
#> 
#> # A tibble: 41 × 5
#>     rows   value regret_left p_change net_gain
#>    <dbl>   <dbl>       <dbl>    <dbl>    <dbl>
#>  1     8 0.00313      0.127    0.0376     61.1
#>  2     9 0.00414      0.126    0.0458     81.2
#>  3    11 0.00638      0.123    0.0615    125. 
#>  4    13 0.00877      0.121    0.0757    173. 
#>  5    15 0.0112       0.119    0.0886    222. 
#>  6    18 0.0149       0.115    0.105     295. 
#>  7    21 0.0186       0.111    0.120     367. 
#>  8    24 0.0221       0.108    0.132     436. 
#>  9    28 0.0265       0.103    0.146     523. 
#> 10    33 0.0316       0.0983   0.161     625. 
#> # ℹ 31 more rows
```

``` r

autoplot(more)
```

![Total gain of collecting more rows against deciding
today](ab-testing_files/figure-html/unnamed-chunk-19-1.png)

The expected regret is what we expect to lose, per checkout, if we
decide today and are wrong. More rows remove part of it, but they also
cost something: half of the new users see the worse page while the test
runs, and fewer are left to enjoy the answer. The curve adds it all up,
and its top is the size that earns the most (Feit & Berman, 2019).

One warning before you take that number to a meeting. It rests on the
prior, and the default prior of best2 is vague on purpose: it takes
large effects for likely, so it expects to learn more than it will. In
our simulations, with the small effects that most tests have, it
promised about 1.4 times the value that arrived
([`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
has the table). With a prior built from your past tests the promise and
the reality agree, so use one if you have it.

Two companies reason in the same way.
[Deliveroo](https://deliveroo.engineering/2025/02/06/experimentation-principles.html)
has a principle that says to experiment only if the value of the
experiment outweighs its cost, and
[Datadog](https://docs.datadoghq.com/experiments/statistics/expected_regret_and_evsi/)
shows its users what one more week is worth. Here both sides are in the
units of your metric. Ask it once, to plan the next step. Asking it
every morning and stopping when the answer is convenient is still
peeking, and the error rates of the test no longer hold.

### What it brings in total

After “which one won” comes “how much is that a year”.
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
takes the difference per checkout to the whole. Say that 200,000
checkouts go through the page each year, that a minute of waiting costs
us 0.10 dollars, that the change costs 5,000, and that somewhere between
half and all of the effect will last:

``` r

impact <- best_impact(fit_600,
  reach = 200000, value = 0.1, cost = 5000, persistence = c(0.5, 1)
)
impact
#> Impact of new against old
#>   minutes over 200,000 units: -83,400, 95% HDI [-143,000, -38,400]
#>   from the centers of the arms; the raw means, which outliers can move, give -45,500. For a total of means refit with family = "mean".
#>   net value after a cost of 5,000: 3,340, 95% HDI [-1,160, 9,320]; it pays off with probability 92%
#>   Assumes that between 50% and 100% of the effect lasts.
```

``` r

autoplot(impact)
```

![Posterior of the net value of the new checkout
page](ab-testing_files/figure-html/unnamed-chunk-21-1.png)

The whole posterior goes through the arithmetic, so we get the
probability that the change pays for itself, and not one number that
looks certain. Read the line about the raw means as well. A total is a
sum, so it lives on means, and here a few very slow checkouts pull the
raw means away from the centers that the model estimates. When the two
differ a lot,
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
warns and points to a model for skewed data.

When the test ran on a part of the business, `coverage` gives the effect
on all of it. Coverage is the share of the metric that comes from that
part, and not the share of the users:
[Datadog](https://docs.datadoghq.com/experiments/statistics/global_lift/)
and
[Canva](https://www.canva.dev/blog/engineering/measuring-commerical-impact-at-scale/)
both explain it with a small example, where a lift of 10% in a part that
brings 20% of the metric lifts the whole by 2%.

## 8. The share of wins that are real

A significant result is not right 95% of the time. If only one idea in
ten really works, as reported for Booking.com, Google Ads and Netflix,
about 22% of significant wins at the usual 5% level and 80% power are
false (Kohavi et al., 2022, table 2):

``` r

best_false_positive_risk(c(0.33, 0.20, 0.10))
#> # A tibble: 3 × 4
#>   success_rate alpha power false_positive_risk
#>          <dbl> <dbl> <dbl>               <dbl>
#> 1         0.33  0.05   0.8              0.0597
#> 2         0.2   0.05   0.8              0.111 
#> 3         0.1   0.05   0.8              0.220
```

This is why we like a stricter bar for surprising results, and why a
prior from past tests, in the last section, helps.

## 9. Error rates of the t model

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
#>                        plan      prior target   ship      lower       upper
#> 1                  one look    default  0.050 0.0420 0.03378549 0.051387400
#> 2                  one look  skeptical  0.050 0.0000 0.00000000 0.001495997
#> 3                  one look optimistic  0.050 0.2975 0.27773911 0.317778824
#> 4  O'Brien-Fleming, 4 looks    default  0.025 0.0225 0.01659255 0.029631826
#> 5  O'Brien-Fleming, 4 looks  skeptical  0.025 0.0000 0.00000000 0.001495997
#> 6  O'Brien-Fleming, 4 looks optimistic  0.025 0.1745 0.15829217 0.191540476
#> 7  Pocock spending, 4 looks    default  0.025 0.0215 0.01573593 0.028491171
#> 8  Pocock spending, 4 looks  skeptical  0.025 0.0000 0.00000000 0.001495997
#> 9  Pocock spending, 4 looks optimistic  0.025 0.1740 0.15781159 0.191022334
#> 10 Pocock constant, 4 looks    default  0.025 0.0215 0.01573593 0.028491171
#> 11 Pocock constant, 4 looks  skeptical  0.025 0.0000 0.00000000 0.001495997
#> 12 Pocock constant, 4 looks optimistic  0.025 0.1780 0.16165760 0.195166084
```

`target` is the rate the rules aim for, and `lower` and `upper` bound
the measured rate from 600 simulated tests. With the default prior every
plan stays at or near its target; the skeptical prior never ships at the
ROPE limit, at a cost in power. A prior centred at twice the ROPE ships
six to seven times as often as planned, because the rules assume that
the data outweigh the prior.
[`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)
explains how to choose a prior.

## 10. Testing a price

A price test asks which price earns the most per visitor. Each visitor
sees one price, assigned at random, and buys or not:

``` r

price_test <- data.frame(
  price = c(9, 12, 15, 19),
  visitors = c(1500, 1500, 1500, 1500),
  buyers = c(141, 124, 96, 63)
)
prices <- best_price(price_test, price, buyers,
  visitors = visitors, unit_cost = 3, rope = 0.05
)
prices
#> Best tested price: 15 (profit 0.77 per visitor, 95% HDI 0.635 to 0.926)
#>   earns the most with probability 54%; choosing it gives up 0.0329 per visitor on average
#>   within 0.05 of the best with 95% probability: none yet
#>   an untested price between 15 and 19 could earn at most 1.03 per visitor
#> 
#> # A tibble: 4 × 12
#>   price visitors buyers demand demand_lower demand_upper profit profit_lower
#>   <dbl>    <dbl>  <dbl>  <dbl>        <dbl>        <dbl>  <dbl>        <dbl>
#> 1     9     1500    141 0.0945       0.0812       0.109   0.567        0.487
#> 2    12     1500    124 0.0829       0.0702       0.0961  0.746        0.632
#> 3    15     1500     96 0.0642       0.0529       0.0771  0.770        0.635
#> 4    19     1500     63 0.0423       0.0329       0.0528  0.678        0.526
#> # ℹ 4 more variables: profit_upper <dbl>, p_best <dbl>, expected_loss <dbl>,
#> #   p_near_best <dbl>
```

``` r

autoplot(prices)
```

![Share of visitors who buy and profit per visitor at four
prices](ab-testing_files/figure-html/unnamed-chunk-25-1.png)

More people buy at 9, but 12 and 15 earn more per visitor, since each
sale leaves more after the cost of 3. We look at `expected_loss` first:
it says how much profit per visitor we give up on average by choosing
each price. Here 15 is the best bet, and 12 is close, so we would keep
both in a longer test before closing the matter.

Someone who buys at 15 would also have bought at 12, so the share who
buy can only fall as the price rises, and
[`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md)
uses that (Dunson & Neelon, 2003; Koenker & Gu, 2026, sec. 10.1.1). It
helps most in small tests, where noise can make a higher price look more
popular. The test only knows the prices we tried. The grey boxes show
where demand can be between them, and the print gives the most an
untested price could earn.

Be careful with the long run. A short test doesn’t show refunds,
customers who don’t come back, or the ones who talk to each other about
who paid what.

## 11. Many tests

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
#>   typical effect 0.0477, scale 0.151, nu 1.48
#>   estimates moved a median 66% of the way to the typical effect
#>   launch rule (shrunken estimate above 0.1): 9 of 40 (test 1, test 12, test 14, test 16, test 19, test 25, test 27, test 28, test 39)
#>   expected total gain of these launches: 2.09 (the raw estimates say 4.66)
#>   about 27% of these launches would not beat 0.1
#> 
#> # A tibble: 40 × 8
#>    label   estimate std.error     mean  lower upper p_above_cost launch
#>    <chr>      <dbl>     <dbl>    <dbl>  <dbl> <dbl>        <dbl> <lgl> 
#>  1 test 1   0.319         0.3  0.138   -0.187 0.585        0.538 TRUE  
#>  2 test 2   0.0565        0.3  0.0502  -0.284 0.388        0.372 FALSE 
#>  3 test 3  -0.161         0.3 -0.0172  -0.440 0.318        0.248 FALSE 
#>  4 test 4  -0.256         0.3 -0.0493  -0.488 0.273        0.189 FALSE 
#>  5 test 5  -0.409         0.3 -0.118   -0.673 0.229        0.134 FALSE 
#>  6 test 6   0.0546        0.3  0.0501  -0.324 0.407        0.368 FALSE 
#>  7 test 7  -0.305         0.3 -0.0790  -0.577 0.252        0.175 FALSE 
#>  8 test 8   0.00989       0.3  0.0307  -0.342 0.380        0.334 FALSE 
#>  9 test 9  -0.110         0.3 -0.00498 -0.383 0.318        0.254 FALSE 
#> 10 test 10  0.215         0.3  0.0998  -0.228 0.490        0.463 FALSE 
#> # ℹ 30 more rows
```

``` r

autoplot(shrunk)
```

![Raw and shrunken estimates of 40 experiments; 9 clear the launch cost
of 0.1.](ab-testing_files/figure-html/unnamed-chunk-27-1.png)

Noisy estimates near the typical effect move most. The launch rule keeps
the tests whose shrunken estimate exceeds the cost of a launch.
Shrinkage improves the estimates as a group; it does not control the
error rate of any one test.

When some of the tests are small, with fewer than about 50 users, we
also give
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
the degrees of freedom of each standard error (`df`, about the number of
users minus 2). A small test can show a tiny standard error by pure
luck, and without `df` the model would trust it too much. If all the
tests measure the same thing on similar users, such as one experiment
read in many segments, `pool_se = TRUE` lets them share what they know
about its spread (Smyth, 2004).

Shrinkage is only as good as the record behind it. We keep every
finished test, the ones that shipped and the ones that didn’t, in a
registry file;
[`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
stores each result with the prior of its fit divided out, and
[`best_registry_read()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
gives them back for
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).

Before a test goes into the registry, we score it.
[`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md)
reads the plan, the fit and the decision, and checks each stage: was
there a plan before the data, did it have the power to find effects that
matter, did the arms keep their shares, did the decision use the planned
rule, and was the test decided once or only at planned looks.
Booking.com [treats this kind of quality as the main
measure](https://medium.com/booking-product/why-we-use-experimentation-quality-as-the-main-kpi-for-our-experimentation-platform-f4c1ce381b81)
of its experimentation platform (Perrin et al., 2021), and in a test on
its own process, telling experimenters after a week that their test was
underpowered raised the share of well-powered tests by 10 points
(Mueller, 2024):

``` r

quality <- best_quality(plan, fit_600, decision_600)
quality
#> Quality score 88%: 7 of 8 checks ok, 3 for you to confirm.
#> 
#> Design
#> ✔ ok      A plan was fixed before the data
#>           Plan 574ef516, created 2026-12-28 07:31:37 UTC, with ROPE [-0.25,
#>           0.25] and 4 looks.
#> ! warn    Power for effects that matter
#>           Ships an effect of -0.5 (twice the ROPE limit) with probability
#>           52%, below 80%. Plan more rows, use covariates, or accept that a
#>           real effect of this size will often go undetected.
#> ✔ ok      False ships with no effect
#>           With no effect the plan ships in <1% of tests.
#> ? confirm Guardrail metrics named
#>           No guardrails in the plan; confirm that no metric must be
#>           protected.
#> 
#> Execution
#> ✔ ok      The fit follows the plan
#>           Same outcome, arms and ROPE as the plan.
#> ? confirm Planned size reached
#>           Smallest arm 600 of 800 planned rows. Confirm that the test stopped
#>           at a planned look (best_monitor()).
#> ? confirm Arm sizes match the assignment
#>           Give allocation to best_fit() to test the arm sizes.
#> ✔ ok      The sampler converged
#>           R-hat below 1.01 and enough effective draws.
#> 
#> Decision
#> ✔ ok      Decided once, or at planned looks
#>           Decided 2 times, as the plan's looks allow.
#> ✔ ok      The decision used the planned rule
#>           Same ROPE and threshold as the plan.
#> ✔ ok      The result can be trusted
#>           No sample ratio mismatch voided the decision.
```

The power warning is the one from section 3: at 800 users per page, a
saving of twice the ROPE ships only about half the time. The score goes
into the registry with the result, so we can follow the quality of the
whole program:

``` r

best_registry_add("tests.csv", fit_600,
  experiment = "new checkout", metric = "minutes",
  decision = decision_600, quality = quality
)
past <- best_registry_read("tests.csv", metric = "minutes")
```

`best_assumptions(shrunk)` checks the record itself: whether it is large
enough, whether it was filtered to significant results, and, given which
tests shipped, which program ran them and when, whether it holds winners
only, pools programs that differ, or has drifted.

With the distribution of effects in hand, two more questions get
answers. How strict should the launch bar be?
[`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)
shows how the number of launches, their expected total gain and the
share of them expected to be false change with the bar:

``` r

sweep <- best_threshold_sweep(shrunk)
sweep
#> Launch bars across 40 past tests
#> 
#>   The largest expected gain, 2.09, comes at a bar of 0.5: 9 launches, about 27% of them false.
#> 
#> # A tibble: 3 × 5
#>   threshold launches  gain raw_gain false_launch_rate
#>       <dbl>    <int> <dbl>    <dbl>             <dbl>
#> 1      0.5         9  2.09     4.66             0.268
#> 2      0.74        5  1.85     3.58             0.145
#> 3      0.99        0  0        0               NA
```

Here the most lenient bar gives the largest expected gain, at the price
of about a quarter of the launches doing nothing. Look at the raw gain
next to it: the raw estimates of the same launches promise more than
twice as much. That gap is the winner’s curse, and it is why we plan
with the shrunken numbers.

A lenient bar sounds reckless until we count what a strict one leaves
behind. Agoda [makes this argument in
public](https://medium.com/agoda-engineering/why-we-use-lenient-p-value-thresholds-like-0-4-for-a-b-experiments-at-agoda-part-2-a50481cad144):
they ship with p-values up to 0.3 or 0.45, because the goal is the
largest sum of true improvements and not the smallest number of duds
(Intaraprasonk, 2023). They also name the two limits. Every launch has a
maintenance cost, which is the `cost` of
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
and the sum of the raw lifts of what they shipped is too high, so it
needs a correction or a second run. Their calculation takes the true
effects as normal; ours uses the distribution that
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
estimated. We would add a third limit: where one bad launch can do
lasting harm, the sum over many launches is the wrong goal, and a strict
bar is right.

The second question is what all those launches brought. The tempting
answer adds up the estimates of the winners, and it is too high, because
every winner was a little lucky.
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
adds up the shrunken effects and draws the two sums next to each other:

``` r

year <- best_impact(shrunk, date = as.Date("2026-01-05") + 7 * 0:39)
year
#> Impact of 9 launches out of 40 tests
#>   total: 2.91, 95% HDI [1.21, 4.77]
#>   the raw estimates add up to 5.56, 1.9 times as much: the winner's curse
#>   avoided, if every other test had shipped: 7.8, 95% HDI [4.76, 11]
#>   Assumes that the whole effect lasts (see `persistence`). The effects of the launches are taken to add up; only a holdback can check that.
```

``` r

autoplot(year)
```

![Sum of the shrunken effects over the year, below the raw
sum](ab-testing_files/figure-html/unnamed-chunk-32-1.png)

We simulated these tests, so for once we know the answer: the true
effects of the launched changes add up to 2.78. The shrunken total is
close to it and the raw one is almost twice as large. The line on what
the program avoided needs more care. It is true only if every rejected
change would have shipped without a test, and teams that don’t test are
often more careful than that, so we report it apart and never add it to
the gain (Stotz et al., 2026).

Do the shrunken predictions hold up after launch? When some launched
changes were measured again by a holdback group,
`best_calibrate(shrunk, holdbacks, lift, se, label = test)` compares
each holdback with its predictive interval and widens (or narrows) all
the intervals so the holdbacks fall inside at the level we ask for. The
guarantee holds in finite samples, whatever the shrinkage model, as long
as the new tests are like the ones measured again (Koenker & Gu, 2026,
sec. 11.6).

And is a new result believable? `best_decide(fit, history = shrunk)`
adds the share of the effects past tests predict that are at least as
large as the new estimate. When that share is tiny, we check the
implementation, the logging and the sample ratio before we celebrate.

## References

André, Q. (2022). Outlier exclusion procedures must be blind to the
researcher’s hypothesis. *Journal of Experimental Psychology: General,
151*(1), 213-223. https://doi.org/10.1037/xge0001069

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
https://doi.org/10.1257/pandp.20191003

Bryant, K. (2024, April 26). How we measured change aversion with our
new home screen. *Monzo blog*.
https://monzo.com/blog/how-we-measured-change-aversion-with-our-new-home-screen

Dunson, D. B., & Neelon, B. (2003). Bayesian inference on
order-constrained parameters in generalized linear models. *Biometrics,
59*(2), 286-295. https://doi.org/10.1111/1541-0420.00035

Feit, E. M., & Berman, R. (2019). Test & roll: Profit-maximizing A/B
tests. *Marketing Science, 38*(6), 1038-1058.
https://doi.org/10.1287/mksc.2019.1194

Intaraprasonk, V. (2023, December). Why we use lenient p-value
thresholds like 0.4 for A/B experiments at Agoda. *Agoda Engineering
blog*. [Part
1](https://medium.com/agoda-engineering/why-we-use-lenient-p-value-thresholds-like-0-4-for-a-b-experiments-at-agoda-part-1-e93c7c56e666)
and [part
2](https://medium.com/agoda-engineering/why-we-use-lenient-p-value-thresholds-like-0-4-for-a-b-experiments-at-agoda-part-2-a50481cad144).

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
https://doi.org/10.1145/3534678.3539160

Kruschke, J. K. (2018). Rejecting or accepting parameter values in
Bayesian estimation. *Advances in Methods and Practices in Psychological
Science, 1*(2), 270-280. https://doi.org/10.1177/2515245918771304

Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries
for clinical trials. *Biometrika, 70*(3), 659-663.
https://doi.org/10.1093/biomet/70.3.659

Larsen, N., Stallrich, J., Sengupta, S., Deng, A., Kohavi, R., &
Stevens, N. T. (2024). Statistical challenges in online controlled
experiments: A review of A/B testing methodology. *The American
Statistician, 78*(2), 135-149.
https://doi.org/10.1080/00031305.2023.2257237

Mitchell, C., Drake, A., Litz, J., & Vaz, G. (2020, October 21).
p-Values for your p-values: Validating metric trustworthiness by
simulated A/A tests. *Microsoft Research blog*.
https://www.microsoft.com/en-us/research/articles/p-values-for-your-p-values-validating-metric-trustworthiness-by-simulated-a-a-tests/

Mueller, M. J. I. (2024). *Meta-experiments: Improving experimentation
through experimentation*. arXiv.
https://doi.org/10.48550/arXiv.2406.16629

Perrin, C., Mueller, M., & Vermeer, L. (2021, May 12). Why we use
experimentation quality as the main KPI for our experimentation
platform. *Booking Product blog*.
https://medium.com/booking-product/why-we-use-experimentation-quality-as-the-main-kpi-for-our-experimentation-platform-f4c1ce381b81

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures
for A/B testing: An overview. *arXiv*.
https://doi.org/10.48550/arXiv.2608.12949

Sherman, J., & Singh, J. (2021, November 4). Simulated bootstrapped A/A
tests. *Twitch blog*.
https://blog.twitch.tv/en/2021/11/04/simulated-bootstrapped-aa-tests-1/

Smyth, G. K. (2004). Linear models and empirical Bayes methods for
assessing differential expression in microarray experiments.
*Statistical Applications in Genetics and Molecular Biology, 3*(1),
1-25. https://doi.org/10.2202/1544-6115.1027

Stotz, N., Müller, M. J. I., Alvarez, A., Anderson, K., Filev, R.,
Gregory, D., Haydon, M., et al. (2026). *Top challenges in online
experimentation: Insights from the 2026 Booking.com Experimentation
Conference*.
https://www.researchgate.net/publication/418210679_Top_Challenges_in_Online_Experimentation_Insights_from_the_2026_Bookingcom_Experimentation_Conference
