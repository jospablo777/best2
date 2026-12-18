# Skewed outcomes, point masses and bounds

By default,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
describes each arm with a symmetric t distribution and compares their
centers. But many outcomes in experiments are not symmetric at all:
spend, time on a task, counts of events. In this vignette we will look
at how to tell when the center answers your question, and which family
to use when it doesn’t. We have `"binomial"` for conversions,
`"lognormal"` for positive skewed values, `"hurdle"` for values with
many zeros and `"count"` for counts of events. At the end, I also cover
outcomes with a hard limit and ordinal ratings.

``` r

library(best2)
```

## An example: spend per visit

Imagine that you work for an online shop, and the team wants to test a
new product page. Each visit either ends in a purchase or doesn’t, and a
purchase has a basket value. I simulated the data below so that the new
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
#> ! 70% of "old" is the single value 0; the t model can't describe that.
#> ℹ With so many equal values, the most likely t distribution has a scale of 0 at
#>   0, and the fit collapses there.
#> ℹ Use `family = "hurdle"`: it models the share above zero and the positive
#>   values in two parts, and compares the means per row.
```

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
refuses these data. When most rows share one value, the t distribution
that best fits them has a scale of zero at that value, and the sampler
collapses onto it. With fewer equal values,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
still fits but tells you about the point mass, because the t model puts
no probability on any single value. The message also names the family
made for these data; we will get there at the end of this vignette.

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
#> 
#>   3.5 points  95% HDI [1.7, 5.3]
#> 
#>   new higher with probability >99%
#> 
#> old: 1,501 of 5,000 (30.0%), new: 1,675 of 5,000 (33.5%). Logistic model (Gronau et al., 2021), default priors.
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
fit
#> spend: new minus old
#> 
#>   -5.2  95% HDI [-7.3, -3.0]
#> 
#>   new higher with probability <1%
#>   Inside +/-2 (too small to matter): <1%
#>   Higher by more than 2: <1%
#>   Lower by more than 2: >99%
#> 
#> old: 1,501 rows, new: 1,675 rows. Student-t model, default priors.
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
#> Warning: The centers differ by -5.2 and the means by 2.1.
#> ℹ `spend` is skewed, so the difference in centers is not the difference in
#>   means.
#> ℹ See `vignette("skewed-outcomes")`.
checks
#> ✔ ok      Sampler converged: R-hat at most 1.002, smallest effective sample size 2344.
#> ! warn    Centers and means (new - old): difference in centers -5.2, difference in raw means 2.1. They disagree: the outcome is skewed, so the center is not the mean. See vignette("skewed-outcomes").
#> - skipped Sample ratio: not checked; give allocation to best_fit() to check the assignment.
#> ✔ ok      Predictive skewness of old: observed 3.65, 32% of simulated data sets are larger.
#> ! warn    Predictive 5% quantile of old: observed 7.99, <1% of simulated data sets are larger. The model does not reproduce it.
#> ! warn    Predictive 95% quantile of old: observed 169, <1% of simulated data sets are larger. The model does not reproduce it.
#> ✔ ok      Predictive skewness of new: observed 5.1, 30% of simulated data sets are larger.
#> ! warn    Predictive 5% quantile of new: observed 6.16, <1% of simulated data sets are larger. The model does not reproduce it.
#> ! warn    Predictive 95% quantile of new: observed 194, <1% of simulated data sets are larger. The model does not reproduce it.
#> ✔ ok      Prior sensitivity: the data dominate the prior for every parameter.
#> ✔ ok      Frequentist agreement (new - old): Bayesian -5.2 [-7.27, -3.02], Yuen trimmed -4.42 [-7.4, -1.45]; gap -0.51 SE, interval width ratio 0.71.
#> ✔ ok      Influence: no single row dominates the fit (all Pareto k below 0.7).
#> ✔ ok      Superiority: observed 0.462 (ties counted half), model 0.456.
#> - skipped Balance: no covariates to compare.
#> 
#> ! 5 checks need attention.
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

![](skewed-outcomes_files/figure-html/unnamed-chunk-10-1.png)

A model that only moves and stretches a symmetric shape implies a band
that changes slowly across the deciles. When the points leave the band,
the arms differ in shape, and a single difference in centers can’t tell
the whole story.

## Which question are you asking?

The center answers “how much does a typical buyer spend?”. It follows
the bulk of the data and pays little attention to the rare large
baskets. For times and scores this is often what we want, because a few
extreme values there come from errors or from a different process.

The mean answers “how much revenue does a buyer bring?”. Revenue adds
up, so the totals depend on the tail that the center ignores. If your
decision rests on totals (and in a shop it usually does), the difference
in centers is the wrong number, and we need a model of the whole
distribution.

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
#> 
#>   0.7  95% HDI [-3.9, 5.7]
#> 
#>   new higher with probability 61%
#> 
#> old: 1,501 rows, new: 1,675 rows. Lognormal model; means compared.
```

I simulated the data with a mean basket of 54.8 on the old page and 60.4
on the new one, a difference of 5.6. In this sample the raw means differ
by only 2.1, and the interval covers both values. The new page has the
smaller log center and the larger log scale, so its mean can be higher
while its typical basket is smaller. For the typical basket we have the
ratio of medians, $`\exp(\mu_t - \mu_r)`$:

``` r

ratio <- as_draws_df(spend_fit)$ratio_medians
quantile(ratio, c(0.025, 0.5, 0.975))
#>      2.5%       50%     97.5% 
#> 0.8297181 0.8863762 0.9470625
```

The typical basket on the new page is about 89% of the old one, while
the mean basket is probably higher. Which one you report depends on the
decision you have to make. Before you report either, run
`best_assumptions(spend_fit)`: it checks that the log of each arm is
close to symmetric, which is what the lognormal family assumes.

When I have each buyer’s spend from before the test, I add its log as a
covariate:
`best_fit(buyers, spend, page, family = "lognormal", covariates = log_spend_before)`.
The slopes are on the log scale, one per arm, so the interval narrows as
it does with CUPED. The difference stays a difference in means: each
arm’s mean is averaged over the covariates of every buyer in the test,
not evaluated at the average buyer, whose mean on a skewed outcome would
be lower.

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
#> 
#>   2.2  95% HDI [0.4, 4.1]
#> 
#>   new higher with probability >99%
#> 
#> old: 5,000 rows, 1,501 above zero; new: 5,000 rows, 1,675 above zero. Hurdle model: share above zero times the lognormal mean of the positive values; means per row compared.
```

In the simulation the mean revenue per visit is 16.4 on the old page and
19.9 on the new one, so the true gain of 3.5 is inside the interval. The
draws keep both parts, `rate_*` for the share of buyers and
`positive_mu_*` for the mean basket, so we can see where the gain comes
from with the same fit:

``` r

draws <- as_draws_df(revenue_fit)
quantile(draws$rate_treatment - draws$rate_reference, c(0.025, 0.5, 0.975))
#>       2.5%        50%      97.5% 
#> 0.01696802 0.03460626 0.05364058
quantile(
  draws$positive_mu_treatment - draws$positive_mu_reference,
  c(0.025, 0.5, 0.975)
)
#>       2.5%        50%      97.5% 
#> -4.0631027  0.7499706  5.6271685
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

Here I simulate the orders of each user during a test of a new checkout,
where the true mean goes from 1.2 to 1.32 orders per user:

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
#> 
#>   0.099  95% HDI [0.005, 0.188]
#> 
#>   new higher with probability 98%
#> 
#> old: 3,664 events in 3,000 rows (1.22 per unit), new: 3,963 events in 3,000 rows (1.32 per unit). Negative binomial model; mean counts per unit compared.
```

The difference is in orders per user, and the rate ratio is in the draws
and in
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
for the team that prefers “10% more orders”. With one rate per arm, the
posterior of each rate sits at the arm’s mean count, so the estimate
never drifts from the raw means; what the model adds is the shape around
them, which sets the width of the interval. When a few heavy users make
an arm’s counts vary more than the negative binomial allows,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
tells you and widens that arm’s interval to the observed variance, so it
is never too narrow; in my checks this took such a mixture from 83% to
96% coverage.
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
compares the dispersion and the share of zeros of each arm with the
model:

``` r

best_check(orders_fit)
#> ✔ ok      Sampler converged: R-hat at most 1.001, smallest effective sample size 2443.
#> - skipped Sample ratio: not checked; give allocation to best_fit() to check the assignment.
#> ✔ ok      Dispersion (old): observed SD is 0.99 times the model's (predictive p = 0.57).
#> ✔ ok      Zeros (old): 47% observed, 47% predicted (predictive p = 0.45).
#> ✔ ok      Dispersion (new): observed SD is 0.99 times the model's (predictive p = 0.55).
#> ✔ ok      Zeros (new): 45% observed, 45% predicted (predictive p = 0.49).
#> ✔ ok      Prior sensitivity: the data dominate the prior for every parameter.
#> - skipped Frequentist agreement: not checked; give data to best_check() to compare with classical estimates.
#> 
#> ✔ No problems found.
```

When the units had different chances to produce events (days in the
test, sessions), give that column as `exposure`, and the rates become
events per day or per session. The classical check then uses the delta
method for a ratio of sums (Deng et al., 2018).

With covariates, such as each user’s orders in the month before the
test, the count family switches to the linear adjustment CUPED uses for
count metrics: a normal model of the count with a slope per arm. I chose
this on purpose. A negative binomial regression averaged over the
covariates estimates the arm means only when its log-linear mean model
is right; when it isn’t, its score weights the residuals by
$`1/(1 + m/\phi)`$, and the averaged means drift from the arm means. In
my checks with 200,000 users per arm and a mean that grew linearly with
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

When these checks fail at a bound, I recommend one of two things. Report
the difference in centers with that caveat, or transform the outcome
before fitting (the logarithm for positive values, the logit for
proportions). For positive values, the lognormal family above does the
transformation for you and still reports the difference in the original
units.

## Ordinal outcomes

Ratings on a scale of a few points are ordered categories, and the
distances between them are unknown.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns you when the outcome has 11 or fewer distinct values, because
metric models can get the effects on such data wrong, even their sign
(Liddell & Kruschke, 2018). Use an ordinal model for them.

## References

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
metric analytics: A practical guide with novel ideas. *KDD ’18*,
233-242. <https://doi.org/10.1145/3219819.3219919>

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
Bayesian inference for the A/B test. *Journal of Statistical Software,
100*(17), 1-39. <https://doi.org/10.18637/jss.v100.i17>

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman’s critique. *The Annals of Applied
Statistics, 7*(1), 295-318. <https://doi.org/10.1214/12-AOAS583>

Liddell, T. M., & Kruschke, J. K. (2018). Analyzing ordinal data with
metric models: What could possibly go wrong? *Journal of Experimental
Social Psychology, 79*, 328-348.
<https://doi.org/10.1016/j.jesp.2018.08.009>

Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond
differences in means: Robust graphical methods to compare two groups in
neuroscience. *European Journal of Neuroscience, 46*(2), 1738-1748.
<https://doi.org/10.1111/ejn.13610>
