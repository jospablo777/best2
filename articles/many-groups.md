# More than two groups

Two groups make a tidy question: is B better than A? Life seldom brings
only two. A school tries four reading programs, a farm compares five
fertilizers, a team has six versions of a page. The question then splits
into three: which one is the best, which ones differ from each other,
and how much of the winner’s lead is luck.

In this article we answer the three with one fit. The data are
simulated, so at the end we can open the envelope and see if we got it
right.

``` r

library(best2)
library(ggplot2)
```

## 1. One fit for all the groups

A school district gives four reading programs to 120 students each. The
scores follow a normal distribution with a mean of 100 and an SD of 15
for the current program.
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md)
draws them and keeps the truth aside:

``` r

scores <- best_simulate("normal",
  n = 120, lift = c(0, 0.04, 0.07),
  arms = c("current", "stories", "phonics", "tutoring"), seed = 12
)
scores
#> # A tibble: 480 × 2
#>    arm         y
#>    <fct>   <dbl>
#>  1 current  77.8
#>  2 current 124. 
#>  3 current  85.6
#>  4 current  86.2
#>  5 current  70.0
#>  6 current  95.9
#>  7 current  95.3
#>  8 current  90.6
#>  9 current  98.4
#> 10 current 106. 
#> # ℹ 470 more rows
```

We decide before looking that a difference under 2 points changes
nothing for a student. That is our ROPE.

``` r

fit <- best_fit(scores, y, arm, rope = 2, seed = 1)
fit
#> y: 4 arms against current (reference)
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>  arm      difference 95% HDI     P(higher than current)
#>  stories  -0.8       [-4.3, 2.9] 33%                   
#>  phonics  3.7        [0.3, 7.0]  98%                   
#>  tutoring 7.4        [4.0, 10.6] >99%                  
#> 
#> current: 120 rows, stories: 120 rows, phonics: 120 rows, tutoring: 120 rows.
#> Student-t model, default priors.
```

One fit, and not six separate comparisons. Every group gets its own
center and its own spread, and all of them help to learn how heavy the
tails are.

## 2. See them all at once

``` r

autoplot(fit, type = "arms")
```

![Posterior of the difference of each program from the current
one](many-groups_files/figure-html/unnamed-chunk-5-1.png)

Each row is a program against the current one. The grey band is the
ROPE, and the number at the right is the probability of being better by
more than it. If you want the data behind the curves,
`type = "estimation"` puts every student above and the differences
below, on the same order of groups:

``` r

autoplot(fit, type = "estimation")
```

![Scores of each program above, differences from the current
below](many-groups_files/figure-html/unnamed-chunk-6-1.png)

`type = "groups"` draws the four distributions in rows, and
`type = "overview"` joins everything in one figure to share.

## 3. Which one is the best?

``` r

best_rank(fit)
#> Arms ranked by y (higher is better)
#> 
#>   tutoring  ███████████████████▌ best  98%, expected rank 1.0, within the ROPE of the best >99%
#>   phonics   ▌··················· best   2%, expected rank 2.0, within the ROPE of the best 19%
#>   current   ···················· best  <1%, expected rank 3.3, within the ROPE of the best <1%
#>   stories   ···················· best  <1%, expected rank 3.7, within the ROPE of the best <1%
#> 
#> Part of a lead is luck, more so with many arms: best_pairs(fit, pool = TRUE)
#>   takes some of it away.
```

`p_best` is the chance that each program is the best of the four. Look
at `p_near_best` too: it is the chance of being within the ROPE of the
best, and that is often the question that matters. When two programs are
both near the best, we can choose the cheaper one and sleep well.

## 4. Which ones differ from each other?

With four groups there are six pairs, and only three of them involve the
current program.
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md)
has them all:

``` r

pairs <- best_pairs(fit)
pairs
#> 6 pairs by y
#>   median, 95% HDI and chance that the first is higher
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#>   stories - current   -0.835  [-4.33, 2.91]   33%  undecided
#>   phonics - current      3.7  [0.296, 7]      98%  undecided
#>   tutoring - current    7.41  [3.97, 10.6]   >99%  better
#>   phonics - stories     4.51  [0.779, 8.1]   >99%  undecided
#>   tutoring - stories    8.22  [4.66, 12.1]   >99%  better
#>   tutoring - phonics    3.72  [-0.08, 7.21]   98%  undecided
#>   2 of 6 differ from zero when all are judged at once (95% band).
```

``` r

autoplot(pairs)
```

![Difference of every pair of programs with its
interval](many-groups_files/figure-html/unnamed-chunk-9-1.png)

Two kinds of interval, for two kinds of question. If we came with one
pair in mind, we read the thick line. If we are walking down the list to
see which pairs stand out, luck has six chances to fool us, so we read
the thin one: it holds the six differences at the same time with 95%
probability.

## 5. How much of the lead is luck?

The program that comes out first was probably good and also a bit lucky.
The more groups we compare, the more luck there is in the first place.
`pool = TRUE` takes that into account. It lets the groups learn from
each other: when they look alike, the estimates move toward their common
mean, and when they are clearly apart, they stay where they are (Gelman
et al., 2012).

``` r

pooled <- best_pairs(fit, pool = TRUE)
pooled
#> 6 pairs by y
#>   median, 95% HDI and chance that the first is higher
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#>   stories - current   -0.651  [-3.9, 2.92]     35%  undecided
#>   phonics - current     3.42  [0.226, 6.85]    98%  undecided
#>   tutoring - current     6.8  [3.23, 10.4]    >99%  better
#>   phonics - stories     4.08  [0.47, 7.72]     99%  undecided
#>   tutoring - stories     7.5  [3.74, 11.4]    >99%  better
#>   tutoring - phonics    3.41  [-0.159, 6.73]   97%  undecided
#>   2 of 6 differ from zero when all are judged at once (95% band).
#>   Pooled: the arms moved 8% of the way to their common mean.
#>   The one that looks best keeps a part of its luck.
```

When should we pool? When the groups are versions of one idea and we
would not be surprised if they were all about the same, such as programs
for the same course or colors of one button. When one group is a true
control that receives nothing, or the treatments have little in common,
we read the plain differences.

In our simulations, with four alike groups of 200, pooling lowered the
error of the differences and took away the bias of the winner
([`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)
has the numbers).

## 6. The envelope

``` r

attr(scores, "truth")
#> # A tibble: 4 × 6
#>   arm          n  mean    sd difference   lift
#>   <chr>    <dbl> <dbl> <dbl>      <dbl>  <dbl>
#> 1 current    120   100    15          0 0     
#> 2 stories    120   100    15          0 0     
#> 3 phonics    120   104    15          4 0.0400
#> 4 tutoring   120   107    15          7 0.0700
```

That is the table that real life never gives us. `stories` is the same
as the current program, `phonics` adds 4 points and `tutoring` 7.
Compare it with what the fit said: the intervals should hold these
numbers, and 95 times out of 100 they do.

## 7. Plan it before the data

How many students do we need to pick the right program? With several
treatments,
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
takes one difference for each and answers three questions: how often we
will pick the best one, how often we will declare that some program is
better, and how often we will do it for a program that isn’t.

``` r

best_power(
  n = 120, difference = c(0, 4, 7), sd = 15, rope = 2, n_sims = 40,
  sampler = best_sampler(chains = 2, iter = 1500), seed = 1
)
#> Chance of each decision with 3 treatments, from 40 simulated experiments
#> 
#>   treatment 1, true difference 0: better <1% (95% HDI <1% to 7%)
#>   treatment 2, true difference 4: better 28% (95% HDI 16% to 42%)
#>   treatment 3, true difference 7: better 78% (95% HDI 63% to 88%)
#> 
#>   picks the best arm: 92% (95% HDI 82% to 98%)
#>   declares some treatment better: 80% (95% HDI 66% to 90%)
#>   declares better one that does not beat the ROPE: <1% (95% HDI <1% to 7%)
```

We ran 40 simulations to keep this page quick; use 500 or more for a
real plan.

If we want to look at the data while they arrive, the plan must know how
many treatments there are. Each one is a new chance to be fooled, so
they share the error rate of the plan:

``` r

plan <- best_plan(y, arm,
  reference = "current", rope = 2, n = 120, sd = 15, treatments = 3,
  looks = best_looks(3), baseline = c(85, 100, 115),
  sampler = best_sampler("precise")
)
plan
#> Plan for y: arm against current
#>   ROPE: -2 to 2 (higher is better)
#>   Rows per arm at the last look: 120
#>   3 treatments, which share the error rate of 0.05
#>   3 looks (O'Brien-Fleming spending, two-sided, alpha 0.0167 for each treatment): rules 0.9999+, 0.9988, 0.9921
#>   Prior on the difference: 95% of the prior lies between -73 and 73, centred on no difference. It counts as less than 1 row per arm of data.
#>   Seed 1, plan bb106643
#> 
#> What the plan does, from 20,000 simulated experiments where one treatment has
#> the difference and the others have none:
#>  difference ship ship another harm equivalent undecided rows per arm
#>          -4 0.0%         0.1% 0.0%       0.0%     99.9%          120
#>          -2 0.0%         0.0% 0.0%       0.0%    100.0%          120
#>           0 0.0%         0.0% 0.0%       0.0%     99.9%          120
#>           2 0.8%         0.1% 0.0%       0.0%     99.1%          120
#>           4 8.1%         0.0% 0.0%       0.0%     91.9%          119
#> 
#> best_assumptions(plan) lists what the plan assumes; best_power(plan = plan) checks it with the plan's model.
```

The table shows the price. With the same students, three treatments need
stronger evidence than one, and a difference that a test of two groups
would find often ends undecided here. It is better to learn that now
than after the school year. The early rules are so strict that they need
many draws to be checked, hence the precise sampler. At each look,
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
judges every program on its own and ships the best of those that pass:

``` r

half <- scores[unlist(lapply(0:3, function(k) 120 * k + 1:60)), ]
best_monitor(plan, half)
#> Action: → continue
#> 
#> Look 1 at 50% of the planned rows (60 in the smallest arm). A decision at this
#> look needs a probability above 99.98%. Continue: the probability that tutoring
#> is better by more than the ROPE is 99.88%. Next planned look at 67% (80 rows
#> per arm). If it runs to the planned size, the test is likely to end better with
#> probability 97.34%, worse <0.01%, equivalent <0.01% and undecided 2.66% (Zaidi
#> et al., 2025).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#> Treatments:
#>       arm            estimate P(better)    alone
#>   stories 0.906 [-4.28, 6.07]    33.61% continue
#>   phonics   6.53 [1.55, 11.6]    96.10% continue
#>  tutoring   9.82 [4.89, 14.8]    99.88% continue
```

## References

Gelman, A., Hill, J., & Yajima, M. (2012). Why we (usually) don’t have
to worry about multiple comparisons. *Journal of Research on Educational
Effectiveness, 5*(2), 189-211.
https://doi.org/10.1080/19345747.2011.618213
