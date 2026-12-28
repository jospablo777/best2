# Skewed outcomes, point masses and bounds

By default,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
describes each arm with a symmetric t distribution and compares their
centers. But many outcomes in experiments are not symmetric at all:
spend, time on a task, counts of events. In this vignette we will look
at how to tell when the center answers your question, and which family
to use when it doesn’t. We have `"mean"` for the means of values of any
shape, `"lognormal"` for positive skewed values, `"hurdle"` for values
with many zeros, `"binomial"` for conversions and `"count"` for counts
of events. At the end, we also cover outcomes with a hard limit and
ordinal ratings.

``` r

library(best2)
```

## An example: spend per visit

Imagine that you work for an online shop, and the team wants to test a
new product page. Each visit either ends in a purchase or doesn’t, and a
purchase has a basket value. We simulated the data below so that the new
page lowers the typical basket but makes very large baskets more
frequent. Since we know the truth, we can check every answer against it.

``` r

set.seed(42)
n <- 5000
visits <- tibble::tibble(
  page = factor(rep(c("old", "new"), each = n), levels = c("old", "new")),
  bought = c(runif(n) < 0.30, runif(n) < 0.33),
  spend = 0
)
old <- visits$bought & visits$page == "old"
new <- visits$bought & visits$page == "new"
visits$spend[old] <- round(rlnorm(sum(old), 3.6, 0.9), 2)
visits$spend[new] <- round(rlnorm(sum(new), 3.55, 1.05), 2)
```

## Many zeros

Most visits end without a purchase, so most values of `spend` are 0.
This is what happens if we fit the default model anyway:

``` r

best_fit(visits, spend, page)
#> Error in `best_fit()`:
#> ! 70% of "old" and 66% of "new" is the single value 0; the t model can't
#>   describe that.
#> ℹ With so many equal values, the most likely t distribution has a scale of 0 at
#>   0, and the fit collapses there.
#> ℹ Use `family = "mean"`: it compares the means per row, zeros included.
#> ℹ `family = "hurdle"` also tells the share above zero from the size of the
#>   other values, which must be lognormal.
```

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
refuses these data. When most rows share one value, the t distribution
that best fits them has a scale of zero at that value, and the sampler
collapses onto it. With fewer equal values,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
still fits but tells you about the point mass, because the t model puts
no probability on any single value. The message also names the families
made for these data; we will get there soon.

There are two questions in these data, and each one has its own answer:
did more visits end in a purchase, and did buyers spend more?

``` r

dplyr::summarise(visits,
  buyers = sum(bought), visits = dplyr::n(),
  .by = page
)
#> # A tibble: 2 × 3
#>   page  buyers visits
#>   <fct>  <int>  <int>
#> 1 old     1501   5000
#> 2 new     1675   5000
```

Whether a visit ended in a purchase is a 0/1 outcome. The binomial
family fits the logistic model of Gronau et al. (2021) to the counts of
each arm, so the 10,000 rows cost the same time as two numbers per arm:

``` r

bought_fit <- best_fit(visits, bought, page, family = "binomial", seed = 1)
bought_fit
#> bought: new minus old
#> Estimates the difference in rates.
#> 
#>   3.5 points  95% HDI [1.5, 5.2]
#> 
#>   new higher with probability >99%
#> 
#> old: 1,501 of 5,000 (30.0%), new: 1,675 of 5,000 (33.5%). Logistic model
#> (Gronau et al., 2021), default priors. Another seed would move the limits by
#> about 0.069 points.
```

The new page converts about 3.5 more visits in 100 (the effect is in
percentage points). The prior sits on the log odds ratio, the scale
where conversion effects are usually stated, and
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
reports the odds ratio next to the other metrics. If you have to present
this to people outside the data team, “about 3 or 4 more sales for every
100 visits” is a sentence anyone can remember.

Now, the second question: the spend of the buyers.

## Centers and means

``` r

buyers <- visits[visits$bought, ]
fit <- best_fit(buyers, spend, page, rope = 2, seed = 1)
#> The values are skewed, so the t model alone is too sure about the centers. The
#> interval of "new" was widened by 21%, to the spread the data support (Müller,
#> 2013).
#> ℹ For means or totals, use `family = "mean"`.
fit
#> spend: new minus old
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   -5.2  95% HDI [-7.8, -2.6]
#> 
#>   new higher with probability <1%
#>   Inside +/-2 (too small to matter): <1%
#>   Higher by more than 2: <1%
#>   Lower by more than 2: >99%
#> 
#> old: 1,501 rows, new: 1,675 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.096.
#> 
#> 1 note about this fit: best_notes(fit)
```

The typical basket is about 5 lower on the new page. Before we call the
new page a failure, we should look at the raw means:

``` r

dplyr::summarise(buyers,
  median = median(spend), mean = mean(spend),
  .by = page
)
#> # A tibble: 2 × 3
#>   page  median  mean
#>   <fct>  <dbl> <dbl>
#> 1 old     38.4  56.3
#> 2 new     32.7  58.4
```

The sample mean is higher on the new page! A longer right tail pulls it
up.
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
compares the two differences, and it warns you when they disagree by
more than the uncertainty of both:

``` r

checks <- best_check(fit, data = buyers)
checks
#> ✔ ok      Sampler converged: R-hat at most 1.002, smallest effective sample
#>           size 2436.
#> ✔ ok      Centers and means (new - old): difference in centers -5.2, difference
#>           in raw means 2.1.
#> - skipped Sample ratio: not checked; give allocation to best_fit() to check the
#>           assignment.
#> ✔ ok      Predictive skewness of old: observed 3.65, 30% of simulated data sets
#>           are as large or larger.
#> ! warn    Predictive 5% quantile of old: observed 7.99, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ! warn    Predictive 95% quantile of old: observed 169, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ✔ ok      Predictive skewness of new: observed 5.1, 28% of simulated data sets
#>           are as large or larger.
#> ! warn    Predictive 5% quantile of new: observed 6.16, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ! warn    Predictive 95% quantile of new: observed 194, 0% of simulated data
#>           sets are as large or larger. The model does not reproduce it.
#> ✔ ok      Prior sensitivity: the data dominate the prior for every parameter.
#> ✔ ok      Frequentist agreement (new - old): Bayesian -5.19 [-7.76, -2.55],
#>           Yuen trimmed -4.42 [-7.4, -1.45] (gap -0.50 SE, interval width ratio
#>           0.87), Welch t 2.11 [-2.93, 7.15] (gap -2.84 SE, interval width ratio
#>           0.52).
#> ✔ ok      Influence: no single row dominates the fit (all Pareto k below 0.7).
#> ✔ ok      Superiority: observed 0.462 (ties counted half), model 0.455.
#> - skipped Balance: no covariates to compare.
#> 
#> ! 4 checks need attention.
```

The checks also show what the model misses. Both observed quantiles, 5%
and 95%, are higher than in almost every data set simulated from the
fit. A symmetric distribution fitted to these data predicts values below
the floor near zero and a right tail that is too short.

The shift chart of Rousselet et al. (2017) shows where the arms differ.
It compares the arms at each decile and draws, as a band, the difference
the t model implies:

``` r

autoplot(fit, type = "shift", data = buyers)
```

![Difference between new and old at 9 deciles, with the difference the t
model implies. The deciles agree with the model within their
uncertainty](skewed-outcomes_files/figure-html/unnamed-chunk-9-1.png)

A model that only moves and stretches a symmetric shape implies a band
that changes slowly across the deciles. When the points leave the band,
the arms differ in shape, and a single difference in centers can’t tell
the whole story.

## Centers or means: choosing the question

The center answers “how much does a typical buyer spend?”. It follows
the bulk of the data and pays little attention to the rare large
baskets. For times and scores this is often what we want, because a few
extreme values there come from errors or from a different process.

The mean answers “how much revenue does a buyer bring?”. Revenue adds
up, so the totals depend on the tail that the center ignores. If your
decision rests on totals (and in a shop it usually does), the difference
in centers is the wrong number, and we need a model of the means.

## Means, whatever the shape

The simplest way to compare means makes no promise about the shape of
the data. `family = "mean"` fits a normal distribution to each arm. The
values are not normal, and that’s fine: the mean of many of them is, so
the estimate is the sample mean and the interval has its standard error.
It works for spend, for times and also for all the visits, zeros
included:

``` r

mean_fit <- best_fit(visits, spend, page, family = "mean", seed = 1)
mean_fit
#> spend: new minus old
#> Estimates the difference in means, whatever the shape of the values.
#> 
#>   2.7  95% HDI [0.7, 4.6]
#> 
#>   new higher with probability >99%
#> 
#> old: 5,000 rows, new: 5,000 rows. Normal model, default priors; means compared.
#> Another seed would move the limits by about 0.052.
#> 
#> A clear difference, and a small one: less than 0.1 SDs. Does it matter? The
#>   argument `rope` sets the smallest one that does.
```

In the simulation the mean revenue per visit is 16.4 on the old page and
19.9 on the new one, so the true gain of 3.5 is inside the interval.

How many rows make “many”? We expected a hard answer and found a
pleasant one. With two arms of the same size, the skewness of one mean
cancels that of the other, and in our simulations 50 rows per arm were
enough even for very skewed values. With unequal arms it doesn’t cancel.
This is the usual start of a rollout, with 10% of the users on the new
version. With 5,000 visits against 500, where 5% of them buy, the small
arm looked worse in about 13% of the tests where nothing had changed,
instead of 5%.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
measures this and warns you, and the cure is more rows in the small arm.

| Values | Rows in each arm | Looks better (wanted 5%) | Looks worse (wanted 5%) | Tests with a warning |
|:---|:---|:---|:---|:---|
| lognormal, log SD 1 | 500 and 500 | 5.1% | 5.1% | 0% |
| lognormal, log SD 1 | 500 and 50 | 2.1% | 13.0% | 100% |
| lognormal, log SD 1 | 5,000 and 500 | 3.1% | 7.8% | 42% |
| lognormal, log SD 1 | 45,000 and 5,000 | 4.5% | 6.1% | 0% |
| conversions, 2% | 500 and 500 | 4.7% | 4.9% | 0% |
| conversions, 2% | 500 and 50 | 1.0% | 0.0% | 100% |
| conversions, 2% | 5,000 and 500 | 2.9% | 8.6% | 100% |
| conversions, 2% | 45,000 and 5,000 | 4.2% | 5.3% | 0% |
| revenue, 5% buy, log SD 1 | 500 and 500 | 5.0% | 4.6% | 0% |
| revenue, 5% buy, log SD 1 | 500 and 50 | 0.6% | 20.5% | 100% |
| revenue, 5% buy, log SD 1 | 5,000 and 500 | 1.8% | 13.1% | 100% |
| revenue, 5% buy, log SD 1 | 45,000 and 5,000 | 2.9% | 8.0% | 47% |

The price is precision. A model of the shape, when the shape is right,
squeezes more out of the same rows. That is what the next two families
are for.

## Positive skewed values

For positive values with a long right tail, the lognormal family fits a
normal model to the log of the outcome in each arm. The mean of an arm
with log center $`\mu`$ and log scale $`\sigma`$ is
$`\exp(\mu + \sigma^2 / 2)`$, so the tail enters the mean through
$`\sigma`$. The difference comes back in the outcome’s units, which is
what your stakeholders will ask for:

``` r

spend_fit <- best_fit(buyers, spend, page, family = "lognormal", seed = 1)
spend_fit
#> spend: new minus old
#> Estimates the difference in means, if the values are lognormal.
#> 
#>   0.8  95% HDI [-4.0, 5.4]
#> 
#>   new higher with probability 62%
#> 
#> old: 1,501 rows, new: 1,675 rows. Lognormal model, default priors; means
#> compared. Another seed would move the limits by about 0.18.
```

We simulated the data with a mean basket of 54.8 on the old page and
60.4 on the new one, a difference of 5.6. In this sample the raw means
differ by only 2.1, and the interval covers both values. The new page
has the smaller log center and the larger log scale, so its mean can be
higher while its typical basket is smaller. For the typical basket we
have the ratio of medians, $`\exp(\mu_t - \mu_r)`$:

``` r

ratio <- as_draws_df(spend_fit)$ratio_medians
quantile(ratio, c(0.025, 0.5, 0.975))
#>      2.5%       50%     97.5% 
#> 0.8285906 0.8870072 0.9487102
```

The typical basket on the new page is about 89% of the old one, while
the mean basket is probably higher. Which one you report depends on the
decision you have to make.

> **The lognormal mean is only as good as the shape**
>
> The formula $`\exp(\mu + \sigma^2 / 2)`$ gives the mean when the logs
> are normal, and something else when they aren’t. Many tiny amounts are
> enough to break it. We fitted data from a gamma distribution, which to
> the eye is one more skewed shape, and the model gave means more than
> three times the real ones. That’s why
> [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
> compares the mean of the model with the mean of the data in each arm
> and warns you when they disagree by more than chance (a specification
> test in the sense of Hausman, 1978). If you see that warning, use
> `family = "mean"`.

| Values | Rows | Lognormal mean over the mean of the data | Tests with a warning |
|:---|---:|:---|:---|
| lognormal, log SD 0.5 | 30 | 1.00 | 0% |
| lognormal, log SD 0.5 | 100 | 1.00 | 0% |
| lognormal, log SD 0.5 | 1000 | 1.00 | 0% |
| lognormal, log SD 1 | 30 | 1.02 | 1% |
| lognormal, log SD 1 | 100 | 1.01 | 0% |
| lognormal, log SD 1 | 1000 | 1.00 | 1% |
| lognormal, log SD 2 | 30 | 1.25 | 1% |
| lognormal, log SD 2 | 100 | 1.17 | 0% |
| lognormal, log SD 2 | 1000 | 1.04 | 0% |
| gamma, shape 0.5 | 30 | 2.65 | 41% |
| gamma, shape 0.5 | 100 | 3.01 | 98% |
| gamma, shape 0.5 | 1000 | 3.29 | 100% |
| gamma, shape 2 | 30 | 1.04 | 9% |
| gamma, shape 2 | 100 | 1.05 | 44% |
| gamma, shape 2 | 1000 | 1.05 | 100% |
| Weibull, shape 0.7 | 30 | 1.66 | 21% |
| Weibull, shape 0.7 | 100 | 1.76 | 81% |
| Weibull, shape 0.7 | 1000 | 1.85 | 100% |
| two kinds of buyers | 30 | 0.94 | 29% |
| two kinds of buyers | 100 | 0.93 | 93% |
| two kinds of buyers | 1000 | 0.92 | 100% |

With 30 rows the warning misses most of these cases, because nobody can
tell the shapes apart with 30 rows. In samples that small prefer
`family = "mean"`, unless you know from past data that the logs are
normal.

When we have each buyer’s spend from before the test, we add its log as
a covariate:
`best_fit(buyers, spend, page, family = "lognormal", covariates = log_spend_before)`.
The slopes are on the log scale, one per arm, so the interval narrows as
it does with CUPED. The difference stays a difference in means: each
arm’s mean is averaged over the covariates of every buyer in the test.
The mean at the average buyer would be lower on a skewed outcome.

## Revenue per visit

Revenue per visit mixes our two questions, because a visit brings
nothing unless it ends in a purchase. The hurdle family fits both parts
at once: the share of rows above zero gets the binomial model, and the
positive values get the lognormal model. The mean per row is the share
times the mean of the positive values. This time we fit all the visits,
zeros included:

``` r

revenue_fit <- best_fit(visits, spend, page, family = "hurdle", seed = 1)
revenue_fit
#> spend: new minus old
#> Estimates the difference in means per row, zeros included, if the values above
#> zero are lognormal.
#> 
#>   2.2  95% HDI [0.4, 4.1]
#> 
#>   new higher with probability >99%
#> 
#> old: 5,000 rows, 1,501 above zero; new: 5,000 rows, 1,675 above zero. Hurdle
#> model, default priors: share above zero times the lognormal mean of the
#> positive values; means per row compared. Another seed would move the limits by
#> about 0.059.
```

The answer is close to that of the model of the means above. What we
gain here are the two parts in the draws, `rate_*` for the share of
buyers and `positive_mu_*` for the mean basket, so we can see where the
gain comes from with the same fit:

``` r

draws <- as_draws_df(revenue_fit)
quantile(draws$rate_treatment - draws$rate_reference, c(0.025, 0.5, 0.975))
#>       2.5%        50%      97.5% 
#> 0.01613185 0.03470657 0.05334175
quantile(
  draws$positive_mu_treatment - draws$positive_mu_reference,
  c(0.025, 0.5, 0.975)
)
#>      2.5%       50%     97.5% 
#> -3.869972  0.751375  5.535898
```

Most of the gain comes from more visits ending in a purchase; the change
in the mean basket is small and uncertain. One caveat: the two parts are
fitted as independent. That holds when the chance of buying says nothing
about how much a buyer spends, so think about whether it holds for your
product before you trust the split.

With each visitor’s revenue from before the test,
`best_fit(visits, spend, page, family = "hurdle", covariates = spend_before)`
fits the linear adjustment CUPED applies to revenue: a normal model of
the revenue per visit with a slope per arm. You lose the split into
buyers and baskets, but you keep the difference in means per visit, and
Lin (2013) shows that this adjustment estimates it whatever the
distribution of the revenue, zeros and long tail included.

## Counts of events

Orders per user, support tickets, crashes per session: many metrics
count events. Counts are whole numbers, often zero, and their spread
grows with their mean. The t model reads a handful of distinct integers
as an ordinal rating and warns you, and the difference in centers is
again the wrong number when the business adds up orders. The count
family fits a negative binomial model in each arm, with the arm’s own
rate and its own dispersion $`\phi`$, so the variance $`m(1 + m/\phi)`$
can be much larger than the Poisson variance $`m`$. Counts per user
almost always need that extra spread; a Poisson model would give
intervals that are too narrow.

Here we simulate the orders of each user during a test of a new
checkout, where the true mean goes from 1.2 to 1.32 orders per user:

``` r

set.seed(7)
checkout <- rep(c("old", "new"), each = 3000)
users <- tibble::tibble(
  checkout = factor(checkout, levels = c("old", "new")),
  orders = rnbinom(6000, mu = ifelse(checkout == "old", 1.2, 1.32), size = 0.8)
)
orders_fit <- best_fit(users, orders, checkout, family = "count", seed = 1)
orders_fit
#> orders: new minus old
#> Estimates the difference in mean counts per unit.
#> 
#>   0.099  95% HDI [0.005, 0.188]
#> 
#>   new higher with probability 98%
#> 
#> old: 3,664 events in 3,000 rows (1.22 per unit), new: 3,963 events in 3,000
#> rows (1.32 per unit). Negative binomial model, default priors; mean counts per
#> unit compared. Another seed would move the limits by about 0.0049.
```

The difference is in orders per user, and the rate ratio is in the draws
and in
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
for the team that prefers “10% more orders”. The posterior of each rate
sits at the arm’s mean count, so the estimate never drifts from the raw
means; what the model adds is the shape around them, which sets the
width of the interval. When a few heavy users make an arm’s counts vary
more than the negative binomial allows,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
tells you and widens that arm’s interval to the observed variance, so it
is never too narrow; in our checks this took such a mixture from 83% to
96% coverage.
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
compares the dispersion and the share of zeros of each arm with the
model:

``` r

best_check(orders_fit)
#> ✔ ok      Sampler converged: R-hat at most 1.001, smallest effective sample
#>           size 2443.
#> - skipped Sample ratio: not checked; give allocation to best_fit() to check the
#>           assignment.
#> ✔ ok      Dispersion (old): observed SD is 0.99 times the model's (predictive p
#>           = 0.57).
#> ✔ ok      Zeros (old): 47% observed, 47% predicted (predictive p = 0.45).
#> ✔ ok      Dispersion (new): observed SD is 0.99 times the model's (predictive p
#>           = 0.55).
#> ✔ ok      Zeros (new): 45% observed, 45% predicted (predictive p = 0.49).
#> ✔ ok      Prior sensitivity: the data dominate the prior for every parameter.
#> - skipped Frequentist agreement: not checked; give data to best_check() to
#>           compare with classical estimates.
#> 
#> ✔ No problems found.
```

When the units had different chances to produce events (days in the
test, sessions), give that column as `exposure`, and the rates become
events per day or per session. The classical check then uses the delta
method for a ratio of sums (Deng et al., 2018).

This model takes one rate for all the units of an arm. Think of people
who visit the shop every day and buy once a month. Per session they buy
much less than the others, and one rate can’t describe both. The model
then gives a rate that is not the total of orders over the total of
sessions, and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns you. If that total is what your report needs,
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
compares it whatever the rate of each person:

``` r

set.seed(8)
visitors <- tibble::tibble(
  checkout = factor(checkout, levels = c("old", "new")),
  sessions = ceiling(rlnorm(6000, 1.5, 1)),
  # Orders grow with the square root of the sessions.
  orders = rnbinom(6000,
    mu = ifelse(checkout == "old", 0.5, 0.55) * sqrt(sessions), size = 2
  )
)
per_session <- best_fit(visitors, orders, checkout,
  family = "count", exposure = sessions, seed = 1
)
#> Warning: The rate of "new" changes with `sessions`: it is 0.23 in the model and 0.179
#> for the total of `orders` over the total of `sessions`.
#> ✖ The model takes one rate for all the units of an arm, so the difference in
#>   rates of this fit can be wrong.
#> ℹ `best_ratio(data, orders, sessions, checkout)` compares the totals.
best_ratio(visitors, orders, sessions, checkout)
#> orders per sessions, by the delta method
#> 
#>   new - old: 0.1794 against 0.16, difference 0.0194 [0.00701, 0.0318], lift +12.1% [+4.2%, +20.6%]
#> 
#> Intervals: 95% under a flat prior, equal to the confidence intervals of the delta method.
```

With covariates, such as each user’s orders in the month before the
test, the count family switches to the linear adjustment CUPED uses for
count metrics: a normal model of the count with a slope per arm. We
chose this on purpose. A negative binomial regression averaged over the
covariates estimates the arm means only when its log-linear mean model
is right; when it isn’t, its score weights the residuals by
$`1/(1 + m/\phi)`$, and the averaged means drift from the arm means. In
our checks with 200,000 users per arm and a mean that grew linearly with
past orders, the averaged means came out 13% above the true ones. The
linear adjustment estimates the difference in means whatever the
distribution of the counts (Lin, 2013), and with thousands of users per
arm, the usual size of these tests, its normal approximation is
accurate.

## Bounds

Scores on a 0 to 100 scale, response times above a physical minimum and
similar outcomes have hard limits. Far from the limits the t model works
well, but near a limit its predictions spill past it. Two checks will
show you this:

- the predictive 5% or 95% quantile in
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  falls outside the simulated range;
- the PIT chart, `autoplot(fit, type = "pit", data = ...)`, leaves its
  band, because no observed value lies beyond the limit where the model
  puts part of its predictions.

When these checks fail at a bound, we recommend one of two things.
Report the difference in centers with that caveat, or transform the
outcome before fitting (the logarithm for positive values, the logit for
proportions). For positive values, the lognormal family above does the
transformation for you and still reports the difference in the original
units.

## Ordinal outcomes

Stars, satisfaction from 1 to 5, pain from 0 to 10. A rating tells us
which answer is better and not by how much: who says that the step from
1 to 2 stars is as large as the step from 4 to 5?
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns you when the outcome looks like a rating, because models that take
it as a measurement can get the effect wrong, even its sign (Liddell &
Kruschke, 2018).

[`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md)
uses only the order. It takes a random customer from each group and asks
who gave more stars, the question behind the Mann-Whitney test
(Chechile, 2020):

``` r

set.seed(1)
reviews <- data.frame(
  packaging = rep(c("old", "new"), each = 400),
  stars = c(
    sample(1:5, 400, TRUE, c(0.10, 0.10, 0.20, 0.35, 0.25)),
    sample(1:5, 400, TRUE, c(0.12, 0.06, 0.12, 0.30, 0.40))
  )
)
ratings <- best_ratings(reviews, stars, packaging, reference = "old", top = 4)
ratings
#> stars  ratings from 1 to 5
#> 
#> A random rating of new against one of old:
#>   higher 41%, the same 25%, lower 33%
#>   net +8 points, 95% HDI [+1, +16]
#>   new tends to be rated higher with probability 98%
#>   ratings of 4 or more: +5 points, 95% HDI [-2, +12]
```

The chart shows what an average would hide. The new packaging brings
more 5 stars and also a few more 1 stars, and the middle empties. Some
people love it and some don’t:

``` r

autoplot(ratings)
```

![Share of each star rating with the old and the new
packaging](skewed-outcomes_files/figure-html/unnamed-chunk-21-1.png)

## References

Chechile, R. A. (2020). A Bayesian analysis for the Mann-Whitney
statistic. *Communications in Statistics - Theory and Methods, 49*(3),
670-696. https://doi.org/10.1080/03610926.2018.1549247

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
metric analytics: A practical guide with novel ideas. *KDD ’18*,
233-242. https://doi.org/10.1145/3219819.3219919

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
Bayesian inference for the A/B test. *Journal of Statistical Software,
100*(17), 1-39. https://doi.org/10.18637/jss.v100.i17

Hausman, J. A. (1978). Specification tests in econometrics.
*Econometrica, 46*(6), 1251-1271. https://doi.org/10.2307/1913827

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman’s critique. *The Annals of Applied
Statistics, 7*(1), 295-318. https://doi.org/10.1214/12-AOAS583

Liddell, T. M., & Kruschke, J. K. (2018). Analyzing ordinal data with
metric models: What could possibly go wrong? *Journal of Experimental
Social Psychology, 79*, 328-348.
https://doi.org/10.1016/j.jesp.2018.08.009

Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond
differences in means: Robust graphical methods to compare two groups in
neuroscience. *European Journal of Neuroscience, 46*(2), 1738-1748.
https://doi.org/10.1111/ejn.13610
