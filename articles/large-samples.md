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
#> ! 60% of "old" is the single value 0; the t model can't describe that.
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
#> compared.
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
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> A single analysis at the planned size. Deciding again as data arrive needs a
#> plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 11
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision  
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>     
#> 1 new - old rope        -0.5        0.5       0        1        0 equivalent
#> # ℹ 3 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>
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
    looks at the group sizes, and an A/A test with
    [`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
    looks at the whole pipeline.

There’s also good news. With this much data, the prior stops being a
discussion, and you can afford a shorter test or a smaller effect.
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
tells you how many rows you need; it’s often much less than what you
have.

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
