# When to trust the numbers

Every method has a place where it works and a place where it doesn’t,
and most packages keep quiet about the second one. We looked for it on
purpose. We simulated experiments with a known truth, made them smaller,
rarer, more skewed and more unequal until something broke, and wrote
down where. This article is the map that came out: what you can trust,
what you can’t, and what to do instead.

The short version: **with a few dozen rows per group and the model that
fits your data, the intervals are right. The wrong model, a tiny arm
with a long tail, repeated users and the winners of many tests are what
can fool you.** best2 checks for most of these and warns you. The rest
of the article is for the day you see one of those warnings.

``` r

library(best2)
library(ggplot2)
stored <- function(name) {
  read.csv(system.file("validation", name, package = "best2"))
}
map <- stored("stress.csv")
percent <- function(x, digits = 0) sprintf("%.*f%%", digits, 100 * x)
signed <- function(x) sub("^[+-]0%$", "0%", sprintf("%+.0f%%", 100 * x))
```

## Which family for which data?

The first decision is also the one that matters the most. Start from the
question and not from the shape of the data:

| You want to compare | Use | Holds from about | Watch out for |
|----|----|----|----|
| The typical value, with outliers that should not count | `"student"` (the default) | 10 rows per group | The center is not the mean when the values are skewed |
| The mean or the total: revenue, time, cost | `"mean"` | 50 rows per group of the same size | A small group next to a large one |
| The mean, with few rows and values that you know are lognormal | `"lognormal"`, or `"hurdle"` with zeros | 20 rows per group | Any other shape |
| A conversion rate | `"binomial"` | A handful of conversions | Several rows per user |
| Counts of events per user | `"count"` | 50 rows per group | A few users with most of the events |
| Ratings: stars, satisfaction | [best_ratings()](https://jospablo777.github.io/best2/reference/best_ratings.html) | 20 ratings per group | Several ratings per person |
| The time until something happens | `"survival"` | 100 units per group | A horizon that nobody has reached yet |

## The map

Each point below is one kind of data, analysed hundreds of times with
the defaults. It shows how often the 95% interval held the true
difference. The grey band is the error we accept, 92.5% to 97.5%
(Bradley, 1978).

![Coverage of the 95% interval for each kind of data, by
family](when-to-trust_files/figure-html/unnamed-chunk-2-1.png)

Of the 175 kinds of data where the family answers the question, the
interval was right in 92% to 100% of the tests. The orange points are
the ones to fear: there the interval can be right in as few as 77% of
them. Let’s go through the problems one by one.

## 1. A lognormal or hurdle model for data that aren’t lognormal

Revenue is skewed, the lognormal is skewed, so people put them together.
But the mean of a lognormal comes from a formula,
$`\exp(\mu + \sigma^2/2)`$, and not from the data. With another shape
the formula gives another number:

| Revenue, 20,000 visits per group, 10% buy | `hurdle`: error of the mean | Right intervals | Wrong launches | `mean`: error of the mean | Right intervals | Wrong launches |
|:---|---:|---:|---:|---:|---:|---:|
| Gamma, shape 0.5 (many tiny values) | +234% | 83% | 25% | 0% | 95% | 5% |
| Weibull, shape 0.7 | +85% | 87% | 22% | 0% | 95% | 6% |
| Gamma, shape 2 | +5% | 98% | 5% | 0% | 96% | 4% |
| Two kinds of buyers | -8% | 89% | 3% | 0% | 95% | 5% |

A wrong launch is a probability above 95% that the effect is larger than
it really is; it should happen in 5% of the tests.

**What best2 does.**
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
compares the mean of the model with the mean of the data in each group,
and warns you when they disagree by more than chance. **What to do.**
Use `family = "mean"`. You lose a little precision when the data are
really lognormal, and you lose nothing otherwise.
[`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
goes through an example.

## 2. A small group next to a large one

Many tests begin by giving the change to 10% of the users. With skewed
values, such as revenue, the mean of a small group is usually *below*
its true value, and now and then far above it, when a big buyer falls in
it. With groups of equal size both sides suffer the same, and it
cancels. With a small one it doesn’t:

| Rows in the reference | Rows in the treatment | Treatment looks worse | Treatment looks better | Tests with a warning |
|---:|---:|---:|---:|---:|
| 500 | 500 | 4.5% | 4.4% | 0% |
| 500 | 50 | 20.2% | 0.2% | 100% |
| 1,000 | 500 | 8.2% | 2.9% | 42% |
| 5,000 | 500 | 12.8% | 1.2% | 100% |
| 45,000 | 5,000 | 7.4% | 2.9% | 47% |

These are tests where nothing changed, so both columns should say 5%.

**What best2 does.** Fits with `family = "mean"` and
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
measure this and warn you. **What to do.** Don’t stop a rollout because
revenue “looks worse” in the first 10%. Wait for more rows in the small
group, or look at conversions, which need far fewer.

## 3. Rows that are not independent

Ten visits of one user are not ten users. If you analyse visits as if
they were, the interval is too narrow, and no amount of data fixes it.
This is the one that we can’t see from the outside, so tell us who is
who:

``` r

set.seed(1)
users <- data.frame(user = 1:300, page = rep(c("old", "new"), 150))
users$taste <- rnorm(300)
visits <- users[rep(1:300, each = 5), ]
visits$minutes <- 10 + visits$taste + rnorm(1500)
fit <- best_fit(visits, minutes, page, reference = "old", seed = 1)
assumptions <- best_assumptions(fit, data = visits, cluster = user)
warning <- assumptions[grepl("independent", assumptions$assumption), ]
cat(strwrap(warning$detail, 72), sep = "\n")
#> 1,500 rows of 300 values of user. The variance of the difference is 2.7
#> times that of independent rows. Rows of the same user are alike, so the
#> interval should be 1.6 times as wide.
```

**What to do.** One row per user.
[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
adds them up and
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
compares ratios such as revenue per visit. The same goes for stores,
classrooms and days.

There is a kinder version of this problem: the same people in *both*
groups, such as before and after. There the interval is too wide, and
the effect hides behind the differences between people. Give
`best_fit(pair = )` the column that links the two rows.

## 4. Very few rows

With 5 to 20 rows per group the default prior still gives honest
intervals, and that took us some work:
[`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)
tells the story. But honest doesn’t mean useful. The interval will be
wide, and a wide interval that excludes zero tends to come with an
estimate that is too large. Look at the whole interval and not at its
middle, and before the test ask
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
how many rows you need.

Rare conversions are the same problem with another face. Three
conversions against seven say very little, whatever the number of
visitors.

## 5. A prior that counts more than you think

`best_priors("independent")` gives each conversion rate a Beta(1, 1)
prior. It looks innocent: any rate is as likely as any other. In truth
it says that a rate of 60% is as likely as one of 1%, and with rare
events that counts. With 2 conversions expected in 1,000 visitors it
made the rates about 27% too high, and with 10, 6%.

**What to do.** Keep the default, which looks at the pooled rate first.
And when you bring your own prior, run
[`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
and see if the answer moves.

## 6. A horizon that nobody has reached

If the test has run for 25 days, retention at day 30 is a guess.
`best_fit(family = "survival")` warns you and guesses with a constant
rate. When the real rate was rising, the interval held the truth in as
few as 88% of the tests. **What to do.** Choose a horizon that some
users of every group have reached.

## 7. The winners of many tests

One honest test is honest. The best of forty is not: we picked it
because it was the best, and part of that was luck. Its estimate is too
large on average, and its interval is wrong more often than 5% of the
time. This is true for forty tests and also for the best of eight
treatments in one test.

**What best2 does.**
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
corrects a collection of tests, `best_pairs(pool = TRUE)` the groups of
one test, and
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
the total that a program of launches will bring.

**What it can’t do.** When most changes do nothing at all, which is
common, nobody can tell the few good ones apart with certainty. We asked
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
for a list of launches with at most 10% of useless ones:

| 200 tests where the true effects are | Useless, `"t"` (default) | Launches | Useless, `"nonparametric"` | Launches |
|:---|---:|---:|---:|---:|
| Effects from a bell curve | 8.1% | 8.4 | 8.6% | 8.0 |
| A few large effects | 10.7% | 23.4 | 9.4% | 21.0 |
| Many small effects, some large | 16.9% | 34.8 | 10.6% | 21.5 |
| 80% of the changes do nothing | 20.4% | 10.8 | 14.9% | 7.3 |
| 80% do nothing, the rest all the same | 33.0% | 37.9 | 14.4% | 18.8 |

If you suspect that you live in the world of the last two rows, ask for
a stricter list, such as `fdr = 0.05`.

## 8. Looking before the end

Looking at the results every day for two weeks, and stopping the first
time that they look clear, turns an error of 5% into one of 22%, and 28%
after four weeks. Bayesian probabilities don’t save you from it. With
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
and
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
you can look as often as the plan says, with the error under control;
[`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
shows how. Without a plan, choose the size first and look once.

## 9. The people who used it

We offer a feature to half of the users and some of them try it.
Comparing those who tried it with those who didn’t says more about the
people than about the feature. Compare the groups as they were assigned,
with
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
and use
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)
for the effect on those who tried it.
[`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.md)
has a trial where the wrong comparison doubles the effect.

## Do the warnings ring?

A check that never rings is a decoration. So we broke each assumption on
purpose, hundreds of times, and counted the warnings. We also counted
them in data where everything was fine:

| Assumption | How we broke it | Rows per group | Warns when it holds | Warns when it’s broken |
|:---|:---|---:|---:|---:|
| Symmetric arms | lognormal values, log SD 1 | 500 | 0.0% | 100% |
| Tails of similar weight | one arm normal, the other t with 1.5 df | 500 | 0.0% | 90% |
| A measurement, not a rating | ratings from 1 to 5 | 500 | 0.0% | 100% |
| Independent rows | 5 rows per user, correlation 0.2 | 500 | 0.0% | 100% |
| Assignment in the planned shares | 10% of one arm lost | 5,000 | 0.0% | 100% |
| Covariates from before the test | the treatment moves the covariate by 0.3 SD | 500 | 0.0% | 85% |
| Predictions like the data | two separate groups of values | 500 | 0.0% | 100% |
| No row decides the mean | one value 100 SDs away | 500 | 0.0% | 100% |
| Counts like a negative binomial | half of the units always at zero | 2,000 | 0.0% | 100% |
| Censoring unrelated to the arm | one arm loses units twice as fast | 1,000 | 0.0% | 100% |

They are good at finding large problems in samples of this size. In a
small sample they will miss most of them, because the data can’t show
their shape yet. No warning means “we didn’t find a problem”. It doesn’t
mean “there is no problem”.

## A checklist

Before the test:

1.  Decide what you compare, the mean or the typical value, and pick the
    family.
2.  Set the ROPE: the smallest difference that would change what you do.
3.  Plan the size with
    [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
    and the looks with
    [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md).

After the test, and before you read the result:

4.  [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
    on the raw data: is the split right, is anybody in two groups?
5.  One row per user.
6.  Read the warnings of
    [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
    Each one says what to do.
7.  `best_assumptions(fit, data, cluster = )` for what you take for
    granted.

And when the decision is large, simulate data like yours with
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
run your own analysis on them, and see if it finds the truth that you
planted. It’s the best hour you can spend.

## References

Bradley, J. V. (1978). Robustness? *British Journal of Mathematical and
Statistical Psychology, 31*(2), 144-152.
https://doi.org/10.1111/j.2044-8317.1978.tb00581.x
