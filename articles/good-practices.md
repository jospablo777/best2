# Good practices and pitfalls

Most wrong conclusions don’t come from a wrong formula. They come from a
good formula used on the wrong rows, at the wrong moment, or to answer
another question. We made these mistakes on purpose, thousands of times,
with simulated data where we knew the truth. This guide shows what each
one looks like, how much damage it does, and what to do instead.

You can read it in ten minutes, and come back to the
[checklist](#checklist) before each test.

``` r

library(best2)
library(ggplot2)
```

## The whole guide in one table

| Do | Don’t | Because |
|----|----|----|
| Analyse one row per user, the unit that you assigned | Feed the table of events or sessions | The intervals come out too narrow, and “wins” appear from nothing |
| Decide once, or at the looks of a plan | Look every day and stop when it looks good | With no effect at all, 39% of the tests “win” |
| Say which difference is too small to matter, with `rope` | Celebrate any difference above zero | With enough rows everything is above zero |
| Choose between the mean and the typical value first | Let the default choose for you | In skewed data they can even have opposite signs |
| Compare the groups by their difference | See if their two intervals overlap | Intervals can overlap with a clear difference |
| Say “we don’t know yet” when the interval is wide | Say “there is no effect” | No evidence of a difference isn’t evidence of no difference |
| Adjust for what you knew before the test | Adjust for what the test could change | The adjustment removes part of the effect |
| Shrink the winner of many tests | Quote the best number of forty | Part of that number is luck |

## The route of a test

Most of the good practices happen before the data arrive. By the time
you fit the model, the important decisions should already be written
down.

![Three steps of a test, before, during and after, with the functions of
each one](good-practices_files/figure-html/unnamed-chunk-3-1.png)

[`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
walks this route with an example, step by step. If yours is a study and
not an online test, the route is the same with other names: the
protocol, the collection, the analysis.

## The model for each question

Start from the question and leave the histogram for later:

![Decision tree from the question to the argument family of
best_fit()](good-practices_files/figure-html/unnamed-chunk-4-1.png)

The names in quotes are the values of `family` in
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).
The last question is the one that people skip. Revenue, cost and total
time are means, because somebody will multiply them. Page load time,
reaction time and test scores are usually about the typical case, and
there the default protects you from a few crazy values.

## The pitfalls, one by one

### 1. Rows that aren’t units

You assigned users, but the table has one row per session. Ten sessions
of the same person look like each other, so they don’t bring ten times
the information. Here are forty tests **where nothing changed**, with
the same data analysed in two ways:

![Intervals of forty tests without effect, by row and by user. Many more
of the intervals by row miss
zero](good-practices_files/figure-html/unnamed-chunk-5-1.png)

In our stored study of this mistake, the 95% interval held the truth in
61% of the tests with raw rows, and in 96% after adding the rows up by
user.

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
looks for this. If some other column of your data repeats, with all its
rows in the same group and alike, you get a warning:

``` r

set.seed(1)
users <- data.frame(
  user = 1:600, page = rep(c("old", "new"), 300), own = rnorm(600)
)
sessions <- users[rep(1:600, 1 + rpois(600, 3)), ]
sessions$minutes <- 10 + sessions$own + rnorm(nrow(sessions))
sessions$own <- NULL
fit <- best_fit(sessions, minutes, page, reference = "old", seed = 1)
#> Warning: The rows are not independent: `user` repeats, and its rows are alike.
#> ✖ Each value of `user` has 3.9 rows on average, all in one group. The intervals
#>   should be about 1.7 times as wide.
#> ℹ Fit one row per `user`: `best_aggregate()` adds them up, and `best_ratio()`
#>   compares a ratio such as revenue per session.
```

**Do this:** `best_aggregate(sessions, user, page, minutes)` gives one
row per user, and
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
compares minutes per session with the right interval. Keep the id in the
data that you give to
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
because it can only warn you about a column that it sees.

### 2. Stopping when it looks good

![Probability that B is better in twenty tests without effect, as rows
arrive. Several cross 95 percent at some
moment](good-practices_files/figure-html/unnamed-chunk-7-1.png)

The probability of a test without effect wanders up and down all the
time. If you stop the first time it’s above 95%, you take the noise at
its best moment. Looking after every pair of rows up to 1,000 per group,
39% of the tests with no effect had a winner. Bayesian probabilities
don’t protect you from this.

**Do this:** choose the size with
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
and decide once, or write a plan with
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
and look when it says. If you decide the same test twice with more data,
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
warns you.

### 3. Above zero and too small to matter

A result says how sure we are and how large the change is. The region of
practical equivalence (ROPE) states which changes are too small to
matter, and with it every result falls in one of these cases:

![Six intervals against the region of practical equivalence, with what
can be said about each
one](good-practices_files/figure-html/unnamed-chunk-8-1.png)

The second row is the trap of large samples: “certainly” above zero, and
useless. The fifth one is the trap of small samples. The interval holds
zero, so people write “there is no effect”. The data say something else:
it could be anything between -2 and 4.

**Do this:** `best_fit(..., rope = 0.5)` with the smallest difference
that would change what you do, chosen before you look.

### 4. The typical value is not the mean

![Two skewed distributions. Their centers are nearly equal and their
means are not](good-practices_files/figure-html/unnamed-chunk-9-1.png)

Both statements are true. The default model answers about the typical
value, because it doesn’t let a few large purchases decide. If your
question is money, you want the mean: `family = "mean"`.
[`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
goes deeper.

### 5. Many rows with the same value

Revenue per visitor is mostly zeros. With more than half of the rows on
one value, the t model collapses: its scale goes to zero and the
interval with it. The original `BEST` gives you that interval, very
narrow and very wrong. best2 refuses those data. From a quarter of the
rows on, it warns you when that value pulls the center away from the
other rows.
[`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md)
tells the story with charts.

**Do this:** `family = "mean"` for what each visitor brings, and
`family = "binomial"` for how many buy.

### 6. Looking at each group and not at the difference

![The intervals of two groups overlap and the interval of their
difference doesn't hold
zero](good-practices_files/figure-html/unnamed-chunk-10-1.png)

Two intervals can overlap while the difference is clearly not zero. The
error of a difference is smaller than the sum of the two errors. So
don’t compare bars by eye. Every function of best2 reads the difference
itself.

### 7. Adjusting for something that the test changed

Adjusting for the behaviour before the test is the cheapest way to get a
narrower interval. But it must be *before*:

![A covariate measured before the change helps. One measured after the
change takes away part of the
effect](good-practices_files/figure-html/unnamed-chunk-11-1.png)

If the new page makes people visit more pages, and you adjust for the
number of pages, you ask “what does the change do, without the part that
it does through more pages?”. That answer leaves out a part of the
effect. When a covariate differs between the groups by more than chance,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
tells you.

### 8. The best of many

![Estimates of sixty tests against their true effects. The ones that
look best are mostly above the
line](good-practices_files/figure-html/unnamed-chunk-12-1.png)

Every estimate here is honest. What’s not honest is to pick the highest
ones and quote them, because being lucky is part of how they got there.
The same happens with the best of eight designs, and with the subgroup
that “responded”.

**Do this:**
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
for a collection of tests, `best_pairs(pool = TRUE)` for many groups,
and
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
before you promise the sum of a year of launches.

### 9. A small group with a long tail

A careful rollout gives the change to 10% of the users. With revenue,
the small group usually looks *worse* than it is, because the big buyers
are rare and fall in the large group.

![False alarms by size of the treatment group, for skewed
revenue](good-practices_files/figure-html/unnamed-chunk-13-1.png)

**Do this:** for revenue use groups of equal size, or wait.
`best_fit(family = "mean")` warns you when the shape and the sizes are a
problem.

### 10. Cause without a coin

If users chose their group, a difference tells you that the groups are
different. It doesn’t say that the change did it. People who click on
the new feature were already more active. No model repairs this
completely.

**Do this:** assign at random when you can. When you can’t, adjust for
what you knew before, say it in the report, and read section 7 of
[`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.md).
If you assigned an offer and only some used it,
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)
gives the effect on those who did.

## Patterns and anti-patterns

| Anti-pattern | How to recognise it | Pattern |
|----|----|----|
| **The fisher.** One metric after another until something moves | “It didn’t change revenue, but look at scrolls” | One metric that decides, chosen before; guardrails with [`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md) |
| **The surgeon.** One subgroup after another | “It works for women over 40 on Android” | Treat it as an idea for the next test, or pool the groups |
| **The optimist.** Rounds “83%” up to “it works” | The decision was made before the test | Write the rule first: [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md), then [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md) |
| **The silencer.** [`suppressWarnings()`](https://rdrr.io/r/base/warning.html) around the fit | No warnings in any report, ever | `best_notes(fit)` in the report |
| **The copycat.** The prior of last year’s blog post | Nobody can say what the prior believes | The default, or [`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md) and [`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md) |
| **The gardener.** Removes the outliers that hurt | The rule came after seeing the result | Keep them. The default model resists them |
| **The collector.** Waits for “just one more week” | The size changes with the result | [`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md) says what that week is worth |
| **The accountant.** Adds the wins of the year | The sum is larger than the growth of the company | [`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md) |

## What best2 tells you by itself

You don’t have to remember this guide. These are the warnings that best2
can give, and what each one asks from you. `best_notes(fit)` shows the
ones of your fit, and
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md)
the whole list, with the smaller notes too:

| What it means | What to do |
|:---|:---|
| Several rows come from the same user, store or day, and they look alike. The fit counts each row as a new unit, so it is too sure. | Fit one row per unit, with best_aggregate(), or a ratio with best_ratio(). |
| The groups don’t have the sizes of the plan. Something adds or loses units in one of them, and those units are seldom like the rest. | Find the cause before reading the effect. best_check_data() looks by segment and by day. |
| One value holds a quarter of a group or more, and the interval of the center misses the center of the other rows. | For revenue or cost per unit use family = “mean”. Or compare the share at that value and the other rows apart. |
| The outcome has a few whole values, like the stars of a rating. The distance between two of them means nothing. | Compare ratings with best_ratings(), and counts with family = “count”. |
| The difference in centers is not the difference in means, because the values are skewed. | Decide which one answers your question. For means use family = “mean”. |
| The mean that the model computes is not the mean of the data, because they are not lognormal. | Use family = “mean”. |
| A small group with a long tail: its mean looks too low most of the time, because the large values are rare. | Collect more rows in the small group, or use groups of equal size. |
| The units with more exposure have another rate, and the model takes one rate for all of them. Its rate is then different from the total count over the total exposure. | Compare the totals with best_ratio(). |
| A few rows move the result. | Look at those rows. Correct the errors, keep the true values, and say what you did. |
| Nobody in one group was followed up to the horizon, so the end of its curve is a guess. | Use a shorter horizon, or wait. |
| There are few rows for so many covariates, and the adjustment can do more harm than good. | Keep one or two: the same metric before the test is the best one. |
| One arm has a single value of a covariate that varies in the others, so the adjustment guesses outside the data. | Compare the rows the arms share, or leave the covariate out. |
| The same test was decided before with fewer rows. Deciding again and again finds winners where there are none. | Plan the looks with best_plan() and follow them with best_monitor(). |
| The test has not reached its planned size. | Wait, or plan early looks with best_looks(). |
| The effect is not the same at each look. | Look at the timeline. best_exposure() separates a first impression from what stays. |
| Your prior and the data contradict each other, and the result is a compromise that neither of them supports. With few rows it can sit on the prior and ignore the data. | Fit without `effect` in best_priors() to see what the data say. Then look for the mistake: the units of the prior are a common one. |
| The answer depends on the prior as much as on the data. | Report the result with both priors, or collect more data. |
| The record has only significant results. The lost ones are what teaches how often a change does nothing. | Add every finished test to the record. |
| The early metrics say little about the long-term one. | Find better ones, or wait for the long-term metric. |
| The chains don’t agree yet, so the numbers can change with another run. | Refit with sampler = best_sampler(“precise”), and don’t use this fit. If the warning comes back, leave out the covariates or use the normal model. |
| The sampler failed in some corner of the model, and the interval can be wrong there. | Refit with sampler = best_sampler(adapt_delta = 0.999). If the warning comes back, leave out the covariates or use the normal model. |

In a script that runs every night, treat a warning as a stop and not as
a decoration:

``` r

fit <- tryCatch(
  best_fit(sessions, minutes, page, reference = "old"),
  best2_warning_repeated_units = function(w) {
    by_user <- best_aggregate(sessions, user, page, minutes)
    best_fit(by_user, minutes, page, reference = "old")
  }
)
```

## What best2 can’t do

No warning means that we didn’t find a problem. It doesn’t mean that
there is none. These are the limits that we know, with their size
measured in
[`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.md):

- **It can’t see how the data were collected.** Bots, double clicks,
  users with two accounts, a log that lost a day.
  [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
  sees some of the traces.
- **It can’t see a column that isn’t there.** Give it the id of the
  user.
- **With a few dozen rows it won’t notice most of the problems** that it
  checks, because the data can’t show their shape yet.
- **The lognormal and the hurdle families need lognormal values.** With
  another shape the mean can be several times too high. You get a
  warning; prefer `family = "mean"`.
- **In a collection where most changes do nothing, no list of winners is
  clean.** Ask for a stricter one.
- **It answers about your users, now.** Another country, another season
  or a bigger launch are other questions.

## Checklist

Before:

The question in one sentence, with one metric, the mean or the typical
value.

The smallest difference that would change what we do

The unit that we assign, and its id in the data

The size and the looks, written down

An A/A test of the metric, at least once

After, and before reading the effect:

[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md):
the groups have the planned size and nobody is in both.

One row per unit

`best_notes(fit)` and `best_check(fit, data)`: every message was read.

Covariates from before the test only

In the report:

The difference with its interval, in the units of the business

What is too small to matter, and where the interval falls

How many metrics, groups and looks there were, and which of them won

What we still don’t know

## Where to go next

[`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.md)
has the map with numbers,
[`vignette("recorded-behaviour")`](https://jospablo777.github.io/best2/articles/recorded-behaviour.md)
every result that we stored, and
[`vignette("troubled-test")`](https://jospablo777.github.io/best2/articles/troubled-test.md)
is an exercise: a test with several of these problems at the same time,
and how to find each one.
