# Reading the result of a test

The test is over and the fit is in. This vignette is about what we read
next, and about the things a single number can’t tell us: whether
“undecided” means the same as “no difference”, why a surprising win
deserves suspicion, and what an A/B test quietly assumes about the
people in it.

``` r

library(best2)
fit <- best_fit(
  checkout, minutes, arm,
  reference = "old", rope = 0.25, better = "lower", seed = 1
)
```

## 1. The words of a decision

[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
answers with one of five words, always from the side of the treatment:

``` r

best_decide(fit)
#> For new - old, P(lower) is 0.943, within Monte Carlo error of the 0.95
#> threshold (MCSE 0.0062).
#> ℹ Refit with `sampler = best_sampler("precise")` before deciding?
#> ! Undecided: no zone holds more than 95% (below 94%, inside 6%, above <1%).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 new - old rope       -0.25       0.25   0.943   0.0572        0 undecided
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

Here the new page is faster by more than a quarter of a minute with
probability 94%, just short of the 95% the rule asks for, and so close
that another seed could tip it, which the message says. The verdict is
undecided.

- **better** and **worse**: the difference is beyond the ROPE in that
  direction with the probability the rule asks for.
- **equivalent**: the difference is inside the ROPE, too small to
  matter, with that probability. This is a finding: the change does
  nothing that matters.
- **undecided**: none of the three zones is probable enough. This is not
  the same as equivalent. It means the test could not tell, usually
  because it was too small for the ROPE, and best2 says how many rows
  equivalence would need.
- **invalid**: the arm sizes don’t match the planned allocation, so the
  assignment is suspect and no effect is read.

Under the verdict there is a line on how far the interval is from the
limit of the ROPE, in widths of the ROPE. “Right at the limit” means
that the decision is sure and the effect is still about the smallest one
that we said matters; that happens in very large tests, and
[`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md)
has an example. If we know what the change costs, `cost =` adds the
action with the larger expected value, and `bias =` counts the errors
that more rows don’t remove.

So close to the rule, 94% and 96% are the same evidence, even if one
ships and the other doesn’t. Gelman and Stern (2006) showed the same for
p-values: the difference between a significant result and one that is
not is often not significant itself.
[Optimizely](https://www.optimizely.com/field-notes/articles/p-value-rules-that-mislead-and-the-rule-that-helps)
points out what it costs (Zhang, 2026): the test with p = 0.06 goes to
the archive, and nobody learns from it. We keep the rule, because it
holds the error rate over many tests, and we read the size and the
interval to know what this one found.

We find it useful to say “undecided” out loud in meetings. “No
significant difference” gets heard as “no difference”, and those are
very different claims.

## 2. Where in the distribution it acted

A difference in centers says how the typical user moved.
[`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md)
shows the difference at each decile, from the data and from the model:

``` r

q <- best_quantile_effects(fit, checkout)
q[, c("prob", "difference", "band_lower", "band_upper", "model", "disagree")]
#> # A tibble: 9 × 6
#>    prob difference band_lower band_upper  model disagree
#>   <dbl>      <dbl>      <dbl>      <dbl>  <dbl> <lgl>   
#> 1   0.1     -0.224     -0.587   0.139    -0.434 FALSE   
#> 2   0.2     -0.295     -0.636   0.0473   -0.433 FALSE   
#> 3   0.3     -0.370     -0.740   0.000388 -0.426 FALSE   
#> 4   0.4     -0.404     -0.768  -0.0392   -0.426 FALSE   
#> 5   0.5     -0.494     -0.816  -0.173    -0.423 FALSE   
#> 6   0.6     -0.517     -0.905  -0.129    -0.420 FALSE   
#> 7   0.7     -0.420     -0.927   0.0861   -0.420 FALSE   
#> 8   0.8     -0.274     -0.836   0.287    -0.419 FALSE   
#> 9   0.9     -0.288     -1.11    0.537    -0.416 FALSE
```

The band covers all deciles at once, so we read it when asking which
part of the distribution moved. When a decile disagrees with the model,
the arms differ in shape and the t model’s single shift misses it;
`autoplot(fit, type = "shift")` draws the same comparison.

## 3. Surprising results need more evidence

The share of significant results at the 5% level that are false is not
5%. How often it is wrong depends on how many of the ideas we test
really work. Kohavi et al. (2022, sec. 3) put it plainly: surprising
results require strong evidence. With the success rates reported in
their table 2:

``` r

best_false_positive_risk(c(0.33, 0.15, 0.10, 0.08))
#> # A tibble: 4 × 4
#>   success_rate alpha power false_positive_risk
#>          <dbl> <dbl> <dbl>               <dbl>
#> 1         0.33  0.05   0.8              0.0597
#> 2         0.15  0.05   0.8              0.150 
#> 3         0.1   0.05   0.8              0.220 
#> 4         0.08  0.05   0.8              0.264
```

If one idea in ten works, about one significant win in five is false.
When a result looks too good, we ask for a replication, a stricter
level, or a prior built from past tests with
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
which pulls lucky winners back toward what is typical.

## 4. Many metrics

Looking at ten metrics and celebrating whichever one moved is the same
mistake as peeking.
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md)
makes the rule explicit before the data: ship when a success metric wins
and no guardrail gets worse. The success metrics share the error rate;
the guardrails need no correction for false positives, because they can
only block a ship, but they do need more power, since every one of them
has to pass (Schultzberg et al., 2024).

## 5. Several arms, and ratios

With more than two arms the question changes from “is B better than A?”
to “which one do we ship?”.
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
reads all the arms together: the chance that each is the best, its
expected rank, and the chance that it is within the ROPE of the best,
which is what we look at when two arms are close and either would do.

``` r

set.seed(1)
layouts <- data.frame(
  layout = rep(c("A", "B", "C", "D"), each = 300),
  minutes = rnorm(1200, rep(c(10, 9.6, 9.5, 10.2), each = 300), 2)
)
layout_fit <- best_fit(layouts, minutes, layout,
  reference = "A", rope = 0.2, better = "lower", seed = 1
)
best_rank(layout_fit)
#> Arms ranked by minutes (lower is better)
#> 
#>   C  █████████████████▋·· best  88%, expected rank 1.1, within the ROPE of the best >99%
#>   B  ██▍················· best  12%, expected rank 1.9, within the ROPE of the best 49%
#>   A  ···················· best  <1%, expected rank 3.4, within the ROPE of the best <1%
#>   D  ···················· best  <1%, expected rank 3.6, within the ROPE of the best <1%
#> 
#> No arm is clearly the best: C leads with 88%.
#> Part of a lead is luck, more so with many arms: best_pairs(fit, pool = TRUE)
#>   takes some of it away.
```

Here C is probably the fastest, but B is within the ROPE of the best
almost half the time, so if B is cheaper to keep, the data don’t argue
against it.
[`vignette("many-groups")`](https://jospablo777.github.io/best2/articles/many-groups.md)
goes on from here: every pair of arms, how much of the winner’s lead is
luck, and how to plan such a test.

Some metrics are ratios: revenue per session, clicks per impression.
When the randomized unit is the user and users have many sessions, the
sessions are not independent, and treating them as rows understates the
uncertainty. We sum each user’s numerator and denominator with
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
and compare the ratios with
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
which uses the delta method for the standard error (Deng et al., 2018):

``` r

set.seed(2)
sessions <- data.frame(user = rep(1:4000, times = rpois(4000, 4) + 1))
sessions$arm <- ifelse(sessions$user %% 2 == 0, "old", "new")
sessions$revenue <- rexp(nrow(sessions), ifelse(sessions$arm == "new", 0.95, 1))
users <- best_aggregate(sessions, user, arm, revenue, rows = "sessions")
best_ratio(users, revenue, sessions, arm, reference = "old", rope = 0.02)
#> revenue per sessions, by the delta method
#> 
#>   new - old: 1.065 against 0.9952, difference 0.0694 [0.041, 0.0978], lift +7.0% [+4.1%, +10.0%]; better
#> 
#> Intervals: 95% under a flat prior, equal to the confidence intervals of the delta method.
```

### Who used it, and who didn’t

We offer a new feature to half of the users and only some of them try
it. Somebody will ask: “And how much did it do for the ones who used
it?” It’s a good question with a tempting wrong answer, which is to
compare the users who tried it with those who didn’t. The people who try
new things were different before the test.

A trial in Indonesia shows how wrong it gets (Sommer & Zeger, 1991).
Vitamin A was offered to the children of some villages, and one in five
of them did not receive it:

``` r

children <- data.frame(
  offered = rep(c("no", "yes"), c(11588, 12094)),
  took = rep(c(FALSE, FALSE, TRUE), c(11588, 2419, 9675)),
  survived = rep(
    c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE),
    c(11514, 74, 2385, 34, 9663, 12)
  )
)
best_uptake(children, survived, offered, took)
#> survived: the offer and the people who took it (took)
#> 
#> yes - no
#>   Everybody who was offered it:  0.00258  95% HDI [0.000728, 0.0044]
#>   People the offer moved:        80%
#>   Those people:                  0.00323  95% HDI [0.000969, 0.00556]
#> 
#> ! Comparing who took it with who didn't would say 0.00647. Don't: they chose,
#> and they were different before the test.
```

The vitamin saved about 3 children in 1,000 of those who took it.
Comparing the ones who took it with all the others says 6, twice as
many, because the families who didn’t take it were worse off to begin
with.
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)
uses only what was random, the offer. It can do it because the offer
changes nothing for the people who ignore it (Angrist et al., 1996), and
that’s the part to think about: if your invitation annoys the people who
don’t accept it, the answer is wrong.

To decide on a launch, though, look at the effect of the offer. After
the launch people will also be free to ignore it.

## 6. What a test assumes about people

An A/B test compares two worlds that differ only in the change. That
needs each user’s outcome to depend only on their own arm: no
interference between users, the first part of the stable unit treatment
value assumption (Imbens & Rubin, 2015, sec. 1.6.1). Three common ways
it fails:

- On a social network, a user who sees a new feature changes what their
  friends see. LinkedIn found these spillovers across its experiments
  (Xu et al., 2015).
- In a marketplace, buyers in one arm compete with buyers in the other
  for the same items, so one arm’s gain can be the other’s loss.
- A shared budget, a shared server or a shared inventory couples the
  arms.

When interference is likely, the user-level estimate is biased, in
either direction. One way to check is to run the same change twice at
once, randomized by user and randomized by cluster (groups of connected
users), and compare the two estimates; a gap is evidence of interference
(Saveski et al., 2017). We fit each design with best2, the cluster
design with one row per cluster
([`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
builds it), and
[`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md)
tests the gap between the two estimates.

Tests can also interfere with each other. Most platforms let a user take
part in many tests at once, and one test can change the effect of
another: red ad text works on a grey background and disappears on a red
one. Such interactions are rarer than people fear. The Microsoft
Experimentation Platform compared, for every pair of concurrent tests in
four products, each test’s effect within the arms of the other; three
products showed no interactions, and the fourth showed them in 1 of
50,000 pairs of tests and metrics, none with effects in opposite
directions (Jeng, 2023). When we suspect two tests touch the same thing,
we run the same check with
`best_check_interaction(data, outcome, group, other)`, which also flags
the case that would change a decision: significant effects in opposite
directions.

## 7. When the arms were not randomized

Matched control groups, before-and-after comparisons and staged rollouts
by region are useful, but they are not random assignment. best2
estimates the difference between the groups it is given; with random
assignment that difference is the effect of the change, and without it
the groups can differ for reasons that have nothing to do with the
change. Methods for that case rest on assumptions about how units ended
up in each group (Imbens & Rubin, 2015, part III), and best2 does not
make them. We report such comparisons as differences between groups and
keep the word effect for randomized tests.

One design sits in between. When users can’t be split, because a change
applies to a whole market at once (prices, dispatch, a ranking that
every user shares), the arms can take turns: the market runs one version
for an hour, then the other, in an order chosen at random. That is a
switchback experiment (Bojinov et al., 2023), and
[`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md)
writes its schedule:

``` r

schedule <- best_switchback("2026-03-02",
  days = 14, hours = 2, washout = 0.25, arms = c("old", "new"), seed = 1
)
autoplot(schedule)
```

![Schedule of two weeks of two-hour blocks, each colored by its
arm](reading-results_files/figure-html/unnamed-chunk-8-1.png)

Look at the picture as a photo and its negative. The second week repeats
the first with the colors swapped, so each block has a mirror at the
same hour of the same weekday.
[Bolt](https://medium.com/bolt-labs/tips-and-considerations-for-switchback-test-designs-d1bd7c493024)
pairs its days in this way (O’Connell & Bentes, 2022). When we subtract
one block from its mirror, Friday night goes away by itself. The first
15 minutes of each block run and are not read, because the market still
remembers the previous one;
[Statsig](https://www.statsig.com/blog/switchback-experiments) calls it
the burn-in (Stewart, 2023).

`best_blocks(trips, wait, when, schedule)` takes the events, drops those
15 minutes, and returns one row per pair with its `difference`. That
column goes to
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
as one group with `reference = 0`. The sample is the number of pairs, 84
here, even if there were a million trips. It feels like a waste, and it
is the honest number: trips of the same hour share the same weather, the
same traffic and the same version.

## References

Angrist, J. D., Imbens, G. W., & Rubin, D. B. (1996). Identification of
causal effects using instrumental variables. *Journal of the American
Statistical Association, 91*(434), 444-455.
https://doi.org/10.1080/01621459.1996.10476902

Bojinov, I., Simchi-Levi, D., & Zhao, J. (2023). Design and analysis of
switchback experiments. *Management Science, 69*(7), 3759-3777.
https://doi.org/10.1287/mnsc.2022.4583

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
metric analytics: A practical guide with novel ideas. In *Proceedings of
the 24th ACM SIGKDD International Conference on Knowledge Discovery &
Data Mining* (pp. 233-242). https://doi.org/10.1145/3219819.3219919

Gelman, A., & Stern, H. (2006). The difference between “significant” and
“not significant” is not itself statistically significant. *The American
Statistician, 60*(4), 328-331. https://doi.org/10.1198/000313006X152649

Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
social, and biomedical sciences: An introduction*. Cambridge University
Press. https://doi.org/10.1017/CBO9781139025751

Jeng, M. (2023, August 2). *A/B interactions: A call to relax*.
Microsoft Research, Experimentation Platform.
https://www.microsoft.com/en-us/research/articles/a-b-interactions-a-call-to-relax/

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
https://doi.org/10.1145/3534678.3539160

O’Connell, G., & Bentes, C. (2022, November 24). Tips and considerations
for switchback test designs. *Bolt Labs*.
https://medium.com/bolt-labs/tips-and-considerations-for-switchback-test-designs-d1bd7c493024

Saveski, M., Pouget-Abadie, J., Saint-Jacques, G., Duan, W., Ghosh, S.,
Xu, Y., & Airoldi, E. M. (2017). Detecting network effects: Randomizing
over randomized experiments. In *Proceedings of the 23rd ACM SIGKDD
International Conference on Knowledge Discovery and Data Mining*
(pp. 1027-1035). https://doi.org/10.1145/3097983.3098192

Schultzberg, M., Ankargren, S., & Frånberg, M. (2024). Risk-aware
product decisions in A/B tests with multiple metrics. *arXiv*.
https://doi.org/10.48550/arXiv.2402.11609

Sommer, A., & Zeger, S. L. (1991). On estimating efficacy from clinical
trials. *Statistics in Medicine, 10*(1), 45-52.
https://doi.org/10.1002/sim.4780100110

Stewart, M. (2023, November 14). Switchback experiments: Overview and
considerations. *Statsig blog*.
https://www.statsig.com/blog/switchback-experiments

Xu, Y., Chen, N., Fernandez, A., Sinno, O., & Bhasin, A. (2015). From
infrastructure to culture: A/B testing challenges in large scale social
networks. In *Proceedings of the 21th ACM SIGKDD International
Conference on Knowledge Discovery and Data Mining* (pp. 2227-2236).
https://doi.org/10.1145/2783258.2788602

Zhang, Q. (2026, July 28). The broken compass of p-values: The rule that
misleads and the rule that helps. *Optimizely Field Notes*.
https://www.optimizely.com/field-notes/articles/p-value-rules-that-mislead-and-the-rule-that-helps
