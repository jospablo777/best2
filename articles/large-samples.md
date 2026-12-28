# Large samples

More data, narrower interval. That’s the deal, and it’s why we wait two
weeks for a test to finish. But some years ago, working with the
original `BEST` package, we saw highest density intervals (HDIs) that
got narrow too fast when the sample was large. An interval that is too
narrow is worse than a wide one, because it looks like certainty and
it’s not.

So we went after it. We brought back the original `BEST`, gave it the
same data as best2, from 100 rows per group to 100,000, and then took
best2 alone up to 10 million. This article is what we found, and what to
watch when your table has millions of rows.

The short version: **the sampler of `BEST` was fine. The problem is the
model when many rows repeat the same value, and it gets worse with more
data.** best2 refuses those data and tells you what to use.

``` r

library(best2)
library(ggplot2)
stored <- function(name) {
  read.csv(system.file("validation", name, package = "best2"))
}
original <- stored("large-best.csv")
width <- stored("large-width.csv")
coverage <- stored("large-coverage.csv")
percent <- function(x, digits = 0) sprintf("%.*f%%", digits, 100 * x)
```

## How fast an interval must shrink

With the square root of the number of rows. For 100 times the data, the
interval must be 10 times narrower:

``` math
\text{width of the 95\% HDI} \approx 2 \times 1.96 \times \frac{s}{\sqrt{n}},
```

where $`s`$ depends on the data and on what we estimate, and not on
$`n`$. This gives us a simple test. Multiply the width by $`\sqrt n`$:
the result must stay the same for any size. If it falls, the interval is
shrinking faster than the data allow.

## What the original BEST does

We ran `BEST` 0.5.4 (Kruschke, 2013) on data from known shapes. The two
groups differ, so there is something to find:

![Width of the 95% HDI of the original BEST by rows per group, for three
kinds of data](large-samples_files/figure-html/unnamed-chunk-2-1.png)

With normal data there’s nothing strange. The width times $`\sqrt n`$ is
5.54 with 1,000 rows and 5.55 with 100,000; theory says 5.54. The same
happens with a few large outliers, and with the t distribution. `BEST`
does what it promises, only slowly: one run with 100,000 rows per group
took about 11 minutes, for a tenth of the steps of its default.

Now look at the pink points.

## The collapse

In those data 60% of the rows are zero and the other 40% are amounts,
20% larger in one of the groups. Any revenue table looks like this, and
most look worse. The means are clearly different, 0.13 apart. With only
100 rows per group, the HDI of `BEST` has a width of 0.0010 and sits
exactly on zero. It says “no difference”, and with a certainty that no
data set of 100 rows can give. R-hat is fine. Nothing warns you.

The t distribution has a center, a scale and the degrees of freedom
$`\nu`$. If one value holds a share $`f`$ of the rows, the model can put
the center on that value and make the scale $`\sigma`$ as small as it
wants. Each repeated row multiplies the likelihood by $`1/\sigma`$, and
each of the others by about $`\sigma^\nu`$. Together,

``` math
L(\sigma) \propto \sigma^{\,n\,[\nu (1 - f) - f]},
```

and when $`f > \nu / (1 + \nu)`$ the exponent is negative: the
likelihood grows without limit as $`\sigma`$ goes to zero. Fernández and
Steel (1999) described this problem for the t model. `BEST` allows
$`\nu`$ down to 1, so it starts when one value holds half of the rows.
From there the “width” that we read is the lower limit of the prior on
$`\sigma`$ and not something that the data said. And $`n`$ is in the
exponent, so more data make the collapse deeper.

A large sample is where you find this. With 50 people in a study, two of
them rarely share a value. With a million visits, most spend nothing,
half of the delays are 0 minutes, and the price of the cheapest plan
appears 300,000 times.

This is what best2 does with the same data:

``` r

set.seed(1)
spend <- function(n) rbinom(n, 1, 0.4) * rlnorm(n)
visits <- data.frame(
  page = rep(c("old", "new"), each = 10000),
  spend = c(spend(10000), 1.2 * spend(10000))
)
best_fit(visits, spend, page, reference = "old")
#> Error in `best_fit()`:
#> ! 60% of "old" and 60% of "new" is the single value 0; the t model can't
#>   describe that.
#> ℹ With so many equal values, the most likely t distribution has a scale of 0 at
#>   0, and the fit collapses there.
#> ℹ Use `family = "mean"`: it compares the means per row, zeros included.
#> ℹ `family = "hurdle"` also tells the share above zero from the size of the
#>   other values, which must be lognormal.
```

It stops a little before the limit, at 45% of equal values, and names
what to use. The mean is the question here, so:

``` r

best_fit(visits, spend, page, reference = "old", family = "mean", seed = 1)
#> spend: new minus old
#> Estimates the difference in means, whatever the shape of the values.
#> 
#>   0.178  95% HDI [0.127, 0.223]
#> 
#>   new higher with probability >99%
#> 
#> old: 10,000 rows, new: 10,000 rows. Normal model, default priors; means
#> compared. Another seed would move the limits by about 0.0023.
```

## Too sure with skewed data

The orange points have a smaller problem, and one that is harder to see.
They follow their line, but the line is too low. A t distribution is
symmetric and these data are not, so the model counts more information
than there is. In repeated experiments with 100,000 rows per group, the
95% interval of `BEST`’s model held the true difference in 83% of them.
More data don’t fix it, because the interval and the error shrink at the
same speed.

best2 checks how much the center really varies in your data and widens
the interval when the model is too sure (Müller, 2013). In the same
experiments its intervals held the truth in 94%.
`best_priors("classic")` switches this off, because its job is to
reproduce `BEST`.

## best2 with millions of rows

best2 doesn’t read every row in each step. It sorts each group in at
most 100 bins and keeps the count, the mean and the spread of each one
([`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)).
An error so small that nobody sees it with 1,000 rows can be larger than
the whole interval with 10 million. So we measured it against that
interval:

With six shapes and up to 10 million rows, the largest error of the bins
is 0.0001 standard errors. It’s not there.

Then we repeated whole experiments with a known truth, 100,000 and 1
million rows per group:

| Analysis | 100,000 rows: right intervals | Width over the needed one | 1 million: right intervals | Width over the needed one |
|:---|---:|---:|---:|---:|
| t model, t data | 94.5% | 0.97 | 95.2% | 0.99 |
| t model, normal data | 94.8% | 0.99 | 95.2% | 1.00 |
| t model, skewed data | 94.5% | 1.00 | 95.5% | 0.98 |
| mean, skewed data | 94.6% | 0.98 | 95.0% | 1.02 |
| covariate of correlation 0.8 | 96.4% | 1.03 | 93.5% | 0.95 |
| lognormal | 93.6% | 0.98 | 93.5% | 0.96 |
| conversions | 95.2% | 1.02 | 95.4% | 1.03 |
| counts | 93.7% | 1.00 | 94.5% | 1.00 |
| survival | 94.4% | 1.01 | 94.0% | 0.98 |

The column of widths compares what the interval says with how much the
estimates really vary; 1 is perfect. A fit with 10 million rows per
group took 3 seconds on our laptop, using one core.

## What a large sample can’t fix

The sampling error is now tiny. Every other error is still there with
its full size, and the interval doesn’t know about it. This is what we
would check, in this order:

1.  **The size of the difference.** With a million rows, a difference of
    0.4% of a standard deviation is “certainly” above zero, and useless.
    Set a region of practical equivalence, `rope =`, before you look,
    and let
    [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
    use it. With large samples this is the question that decides, and
    not if the effect is different from zero.

``` r

set.seed(4)
times <- data.frame(
  page = rep(c("old", "new"), each = 1e6),
  seconds = rnorm(2e6, rep(c(60, 60.04), each = 1e6), 10)
)
fit <- best_fit(times, seconds, page, reference = "old", rope = 0.5, seed = 1)
best_decide(fit)
#> = new and old are practically equivalent: the difference is within -0.5 and 0.5
#>   (probability >99%).
#> The 95% HDI is 0.42 ROPE widths inside the limit (new - old).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision  
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>     
#> 1 new - old rope        -0.5        0.5       0        1        0 equivalent
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

2.  **The question.** The center and the mean are different numbers when
    the data are skewed. With 100 rows the interval is wide enough to
    hold both. With a million it holds one of them.
    [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
    helps you to choose.

3.  **Independent rows.** A million rows from 5,000 users are closer to
    5,000 rows. `best_assumptions(fit, data, cluster = user)` measures
    it, and
    [`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
    gives one row per user.

4.  **Random assignment.** Meng (2018) showed that a small defect in how
    the data were collected, invisible in a small sample, dominates the
    error in a very large one: the more data, the surer we are of the
    wrong number.
    [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
    looks at the group sizes. Tests where both groups get the same thing
    show the rest, and the next section uses them.

There’s also good news. With this much data, the prior stops being a
discussion, and you can afford a shorter test or a smaller effect.
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
tells you how many rows you need; it’s often much less than what you
have.

## Three questions when the interval is tiny

With a million rows
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
is almost always sure. Being sure is not the end of the decision, so it
answers three more questions.

### How far from the limit?

Suppose that we said that half a second matters, and the new page takes
0.55 seconds less:

``` r

set.seed(5)
edge <- data.frame(
  page = rep(c("old", "new"), each = 1e6),
  seconds = rnorm(2e6, rep(c(60, 59.45), each = 1e6), 10)
)
edge_fit <- best_fit(
  edge, seconds, page,
  reference = "old", rope = 0.5, better = "lower", seed = 1
)
best_decide(edge_fit)
#> For new - old, P(lower) is 0.954, within Monte Carlo error of the 0.95
#> threshold (MCSE 0.0034).
#> ℹ Refit with `sampler = best_sampler("precise")` before deciding?
#> ✔ new is lower than old by more than 0.5 (probability 95.4%).
#> ! Right at the limit (new - old): the whole 95% HDI is within 10% of the width
#>   of the ROPE from its limit. The effect is about as large as the smallest one
#>   that you said matters.
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 new - old rope        -0.5        0.5   0.954   0.0462        0 better  
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

The rule says “better”, and it’s right: 0.55 is more than 0.5. But 0.55
and 0.45 are the same thing to anyone waiting for a page, and one of
them wins and the other loses. Every limit has a nearest neighbour.
best2 can’t remove that, so it tells you when you are there.
`rope_distance` has the distance from the interval to the limit in
widths of the ROPE, and `at_edge` is `TRUE` when the whole interval is
within a tenth of a width.

### Is it worth it?

If you know what the change costs, the limit can go. Say that the new
page needs servers that cost us as much as 0.4 seconds per visit:

``` r

value <- best_decide(edge_fit, cost = 0.4)
#> For new - old, P(lower) is 0.954, within Monte Carlo error of the 0.95
#> threshold (MCSE 0.0034).
#> ℹ Refit with `sampler = best_sampler("precise")` before deciding?
value[, c("net_gain", "action", "expected_regret", "break_even")]
#> # A tibble: 1 × 4
#>   net_gain action expected_regret break_even
#>      <dbl> <chr>            <dbl> <lgl>     
#> 1    0.124 act                  0 FALSE
```

Now each effect counts for its size. A change that gains a bit more than
it costs is worth a bit, and one that gains a bit less loses a bit, with
no jump between them. When the gain and the cost are about the same,
`break_even` is `TRUE` and you can choose by other reasons.

This rule needs a good prior more than the other one does. We simulated
a program of tests where most changes do little
(`validation/expected-value.R`). With 100 rows per group, deciding by
the expected value got 31% of the possible gain with a prior taken from
the real effects, and 14% with a flat prior, less than the 18% of the
ROPE rule. So take the prior from your past tests with
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
and
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md);
best2 reminds you when it matters. With a million rows all of them do
the same.

### Is the number itself right?

More rows remove the noise of the sample. The errors of the assignment,
of the logs and of the analysis stay as they were (Schuemie et al.,
2018). To see them we need tests whose answer we know: two groups that
get the same page. Their difference should be noise, and anything beyond
the noise is ours.

``` r

same_page <- data.frame(
  difference = c(
    0.21, -0.35, 0.08, 0.42, -0.15, -0.28, 0.31, 0.05, -0.19, 0.12
  ),
  error = 0.05
)
bias <- best_bias(same_page, difference, error)
bias
#> Bias that more rows don't remove: SD 0.263, 95% equal-tailed interval [0.17,
#> 0.467]
#> From 10 tests with no true effect.
#> The narrowest 95% interval of a test is ±0.575, with any number of rows. Give
#> this result to best_decide(bias = ).
```

In these ten tests (invented) the differences are several times larger
than their errors. That is the size of the mistake that this system
makes by itself, and no number of rows makes it smaller.
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
can count it:

``` r

best_decide(edge_fit, bias = bias)
#> For new - old, no number of rows can show practical equivalence.
#> ℹ The bias alone gives an interval of ±0.575, wider than the ROPE. Reduce the
#>   bias, or widen the ROPE if smaller differences don't matter.
#> ! Undecided: no zone holds more than 95% (below 53%, inside 47%, above <1%).
#> Includes a bias that more rows don't remove, ±0.575 at 95%.
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 new - old rope        -0.5        0.5   0.528    0.472  0.00075 undecided
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

A minute ago we were sure. Now we aren’t, and the million rows didn’t
change.

Does it matter much? In `validation/bias.R` every test has a bias with
an SD of a tenth of the SD of the outcome. The usual 95% interval held
the truth in 57% of the tests with 1,000 rows per group, and in 3% with
a million. More data made it worse, because the interval closed around a
wrong number. With
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md)
and a few tests of the same page against itself, it held the truth in at
least 94%.

[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
doesn’t replace those tests. It splits one data set at random, which
tells you if the metric behaves, and a random split has none of the
errors of a real assignment.

## Run it yourself

`validation/large-samples.R` and `validation/large-samples-best.R` in
the repository have everything above. The second one builds a container
with the original `BEST` and the version of JAGS of its time, so it will
still run when those packages are gone. [The README of that
folder](https://github.com/jospablo777/best2/tree/main/validation)
explains how to repeat each study and compare your numbers with ours.

## References

Fernández, C., & Steel, M. F. J. (1999). Multivariate Student-*t*
regression models: Pitfalls and inference. *Biometrika, 86*(1), 153-167.
https://doi.org/10.1093/biomet/86.1.153

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
https://doi.org/10.1037/a0029146

Meng, X.-L. (2018). Statistical paradises and paradoxes in big data (I):
Law of large populations, big data paradox, and the 2016 US presidential
election. *The Annals of Applied Statistics, 12*(2), 685-726.
https://doi.org/10.1214/18-AOAS1161SF

Müller, U. K. (2013). Risk of Bayesian inference in misspecified models,
and the sandwich covariance matrix. *Econometrica, 81*(5), 1805-1849.
https://doi.org/10.3982/ECTA9097

Schuemie, M. J., Hripcsak, G., Ryan, P. B., Madigan, D., & Suchard, M.
A. (2018). Empirical confidence interval calibration for
population-level effect estimation studies in observational healthcare
data. *Proceedings of the National Academy of Sciences, 115*(11),
2571-2577. https://doi.org/10.1073/pnas.1708282114
