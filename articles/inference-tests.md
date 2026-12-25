# The inference tests

Software can run without an error and still give a wrong number. Unit
tests don’t see it: they check that the code does what its author meant,
and the author may have meant the wrong thing. Statistical software
needs one more kind of test. We draw data from a distribution whose
truth we know, we run the analysis that a user would run, and we ask if
the answer is right. We call them inference tests.

This article shows what we tested, the error we accept, and what came
out, with the cases that failed. The tables and charts read the stored
results of the studies, and the package fails its own checks if one of
them leaves its limits.

``` r

library(best2)
library(ggplot2)
stored <- function(name) {
  read.csv(system.file("validation", name, package = "best2"))
}
limits <- stored("inference-tolerances.csv")
study <- stored("inference.csv")
claims <- stored("inference-functions.csv")
```

## 1. Where the data come from

[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md)
draws experiments of nine kinds. Each one is a distribution that others
have used to describe that type of outcome:

| Scenario | Distribution | What it stands for | Source |
|----|----|----|----|
| `normal` | Normal | Scores and measurements | The textbook case. Real scores are seldom so tidy (Micceri, 1989) |
| `heavy_tails` | Student-t, 3 degrees of freedom | Measurements with more extremes | Kruschke (2013), the model of this package |
| `outliers` | 90% normal, 10% from a normal five times as wide | A few broken readings | The contaminated normal |
| `skewed` | Lognormal | Times, sizes and amounts | Limpert et al. (2001) |
| `revenue` | 90% zeros, the rest lognormal | Spend per visitor | A hurdle on the lognormal |
| `conversion` | Bernoulli | Yes or no |  |
| `orders` | Negative binomial | Counts of purchases | Greenwood and Yule (1920); Ehrenberg (1959) |
| `retention` | Weibull, seen until the follow-up ends | Time until a customer leaves | Weibull (1951) |
| `before_after` | Two correlated normals | An outcome and its value before the test |  |

``` r

names <- c(
  "normal", "heavy_tails", "outliers", "skewed", "revenue", "conversion",
  "orders", "retention", "before_after"
)
drawn <- do.call(rbind, lapply(names, function(name) {
  data <- best_simulate(name, n = 2000, lift = 0, seed = 1)
  y <- if (name == "retention") data$time else data$y
  # Each panel shows the middle 99% of its values.
  range <- quantile(y, c(0.005, 0.995))
  data.frame(scenario = name, y = y[y >= range[1] & y <= range[2]])
}))
drawn$scenario <- factor(drawn$scenario, levels = names)
ggplot(drawn, aes(y)) +
  geom_histogram(bins = 30, fill = "#2F7FE6") +
  facet_wrap(~scenario, scales = "free") +
  labs(x = NULL, y = NULL, title = "The nine outcomes of best_simulate()") +
  theme_minimal() +
  theme(axis.text.y = element_blank(), panel.grid = element_blank())
```

![Histograms of nine simulated outcomes, one panel per
scenario](inference-tests_files/figure-html/unnamed-chunk-2-1.png)

The truth travels with the data, so anyone can repeat the exercise at
home:

``` r

visits <- best_simulate("revenue", n = 5000, lift = 0.15, seed = 7)
attr(visits, "truth")
#> # A tibble: 2 × 6
#>   arm           n  mean    sd difference  lift
#>   <chr>     <dbl> <dbl> <dbl>      <dbl> <dbl>
#> 1 control    5000  5     21.2       0    0    
#> 2 treatment  5000  5.75  24.4       0.75 0.150
```

## 2. How much error we accept

We wrote the limits before we ran any study, and the history of the
repository shows it: the file with the limits was committed first. A
test of the package compares both dates. When a limit changes after a
result was seen, the file keeps the old one and the reason.

| Quantity | From | To | Reason |
|:---|:---|:---|:---|
| coverage | 0.9250 | 0.9750 | Bradley’s (1978) liberal criterion: an error rate of 5% may lie between 2.5% and 7.5%. |
| miss_low | 0.0125 | 0.0375 | Each side of a 95% interval should miss in 2.5% of the tests; the same criterion, half to one and a half times the rate. |
| miss_high | 0.0125 | 0.0375 | As on the other side. |
| false_ship | 0.0000 | 0.0750 | With the true effect on the limit of the ROPE, shipping is an error and the 95% rule allows 5%. An upper limit only: shipping less is safe. |
| bias_ratio | -0.1000 | 0.1000 | Bias over the spread of the estimates. At 0.1 a 95% normal interval still covers 94.9%. |
| spread_ratio | 0.9000 | 1.1000 | Posterior SD over the real spread of the estimates. At 0.9 an interval meant to cover 95% covers 92.2%, the edge of the first criterion. |
| converged | 0.9900 | 1.0000 | The sampler must work without help in at least 99 of 100 tests. |

The criterion of Bradley (1978) is the anchor. It says that a procedure
meant to err 5% of the time is acceptable when it errs between 2.5% and
7.5%. The other limits follow from it, or are stricter.

## 3. Exact answers

Some posteriors can be computed without any sampler. With two groups,
the center of one meets the other only in the prior, so we can add up
the whole posterior on a grid of numbers, in plain R. It takes longer
and it works only in small problems, but it shares no code with Stan.
The tests of the package compute it for the Student-t model with all its
priors, for conversion rates and for the shrinkage of many experiments,
and the fits must agree within their Monte Carlo error. They do.

We also compare with the software that came before. In 16 runs on each
of four data sets, the posteriors of best2 and of `BEST` (Kruschke,
2013) differ by 2% of a posterior standard deviation at most, which is
what two runs of `BEST` differ from each other. Simulation-based
calibration (Talts et al., 2018) draws the parameters from the prior,
simulates the data, and checks that the truth falls anywhere in the
posterior with the same frequency. We did it for every family, and
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
has the charts. A program that shares no code with ours, brms, gives the
same posterior for the same model
([`vignette("for-statisticians")`](https://jospablo777.github.io/best2/articles/for-statisticians.md)).

And then real studies, whose answers were published long before best2
existed. Imbens and Rubin (2015) print the data, or tell where to find
them, of four experiments on people: job training for men out of work
(LaLonde, 1986; [data of Dehejia and
Wahba](https://users.nber.org/~rdehejia/nswdata2.html), 1999), a
television program that teaches to read, small classes in schools of
Tennessee, and vitamin A for children (Sommer & Zeger, 1991). We
repeated each analysis with the function made for it:

| Effect of | With | Published | best2 |
|:---|:---|---:|---:|
| job training on yearly earnings, thousands of dollars | family = “mean” | 1.79 (0.63) | 1.79 (0.68) |
| the same, with the wrong shape | family = “hurdle” | 1.79 (0.63) | 1.74 (1.1) |
| a television program on reading scores | pair = school | 13.4 (4.6) | 13.2 (5.7) |
| small classes on mathematics scores | covariates = school | 0.241 (0.092) | 0.224 (0.1) |
| vitamin A on survival, for the children who took it | best_uptake() | 0.0032 (0.0012) | 0.00323 (0.0012) |

Estimate and, in brackets, its standard error or posterior SD {.table
.caption-top}

The estimates agree. The earnings of these men include 31% of zeros and
the rest are not lognormal, so the hurdle model, which we put there on
purpose, gives a much wider answer, and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns about it. The small classes have a wider answer too, for another
reason. Each school is a covariate, with about two classes per school in
each group. Below 10 rows per covariate in a group the groups share one
set of slopes (Lin, 2013, p. 296), and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
says so. The posterior SD is 1.14 times the published standard error.
Our study of adjustment measured intervals 1.14 times as wide as needed
with two rows per covariate, holding the truth in 97.2% of the tests.

## 4. Thousands of experiments

For each scenario we drew 2,000 experiments, fitted each one with the
defaults, and compared the interval with the truth.

![Share of intervals that hold the truth in each
scenario](inference-tests_files/figure-html/unnamed-chunk-7-1.png)

| Scenario | Coverage | Misses below | Misses above | Wrong ships | Bias / SE | Posterior SD / real spread |
|:---|---:|---:|---:|---:|---:|---:|
| normal | 94.5% (0.5) | 2.6% (0.4) | 2.6% (0.4) | 5.1% (0.5) | 0.00 | 1.01 |
| unequal | 94.2% (0.5) | 2.9% (0.4) | 2.7% (0.4) | 5.1% (0.5) | 0.00 | 0.99 |
| small | 96.6% (0.4) | 2.1% (0.3) | 1.4% (0.3) | 2.8% (0.4) | -0.08 | 1.10 |
| heavy_tails | 94.5% (0.5) | 2.4% (0.3) | 2.4% (0.3) | 4.8% (0.5) | 0.00 | 0.99 |
| outliers | 94.3% (0.5) | 2.8% (0.4) | 2.6% (0.4) | 5.3% (0.5) | -0.03 | 0.99 |
| skewed | 95.9% (0.4) | 2.4% (0.3) | 1.8% (0.3) | 5.0% (0.5) | 0.00 | 1.02 |
| revenue | 95.2% (0.5) | 2.6% (0.4) | 2.4% (0.3) | 4.9% (0.5) | -0.03 | 0.99 |
| revenue_mean | 94.3% (0.5) | 3.1% (0.4) | 2.4% (0.3) | 4.9% (0.5) | -0.03 | 0.98 |
| revenue_sparse | 95.4% (0.5) | 3.0% (0.4) | 2.5% (0.3) | 5.1% (0.5) | 0.02 | 1.09 |
| revenue_sparse_mean | 93.8% (0.5) | 5.4% (0.5) | 0.9% (0.2) | 3.0% (0.4) | 0.01 | 1.00 |
| conversion | 94.1% (0.5) | 3.0% (0.4) | 2.5% (0.3) | 5.6% (0.5) | 0.01 | 0.99 |
| orders | 94.8% (0.5) | 2.6% (0.4) | 2.4% (0.3) | 4.6% (0.5) | 0.00 | 1.01 |
| retention | 94.8% (0.5) | 2.2% (0.3) | 2.8% (0.4) | 5.0% (0.5) | -0.01 | 1.00 |
| before_after | 94.0% (0.5) | 3.4% (0.4) | 2.4% (0.3) | 4.9% (0.5) | -0.02 | 0.98 |
| four_arms | 94.3% (0.3) | 2.8% (0.2) | 2.6% (0.2) | 5.2% (0.3) | 0.00 | 0.98 |

In parentheses, the Monte Carlo standard error in points (Morris et al.,
2019). A *wrong ship* is the worst case for a decision: the true effect
lies exactly on the limit of the ROPE, where shipping is an error, and
the rule asks for 95%. It should happen in 5% of the experiments or
fewer.

`revenue` and `revenue_mean` are the same data with two families,
`"hurdle"` and `"mean"`, and `revenue_sparse` has 99% of zeros and a
longer tail. `small` has 15 rows per group. Its first limits were wider,
since the first default prior pulled its estimates; the prior is now
wide enough to leave them alone, and the row has the same limits as the
others.

`revenue_sparse_mean` is the row that fails. It compares the means of
the data of `revenue_sparse`, and its misses are not shared between the
two sides: 5.4% of the intervals lie below the truth and 0.9% above it.
The treatment multiplies a few very large amounts, so the group with the
largest mean has also the largest spread, and a large effect looks
smaller than it is.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
tells you when one value decides that much.

### The other numbers

The difference is not the only number that people copy into a slide.
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
also gives the lift in percent, effect sizes, the probability of
superiority, the overlap, and odds and rate ratios.

We computed the truth of each one from two million raw values, without
the formulas of the package, and compared: 31 combinations of a number
and a kind of data, with 1,000 experiments each. The 95% HDI held the
truth in 93% to 99% of them.

### Data of other shapes

We also gave the default model data from shapes that it doesn’t have:
one value in a hundred fifty times too large, two separate peaks, skewed
values, and a Cauchy distribution, which has no mean. Each row is 500
experiments with 300 rows per group:

| Data | 95% HDIs that hold the truth | Width against Welch’s interval |
|:---|---:|---:|
| Normal, 1% of outliers | 93.8% | 23% |
| Normal, 5% of outliers on one side | 94.4% | 27% |
| Student-t, 2.2 degrees of freedom | 94.2% | 57% |
| Cauchy | 94.4% | 5% |
| Uniform | 94.8% | 100% |
| Two separate peaks | 95.6% | 100% |
| Lognormal, log SD 0.8 | 96.0% | 71% |
| Lognormal, log SD 1.5 | 95.8% | 20% |
| Gamma, shape 0.5 | 95.4% | 64% |

The last column is the reason to use this model. Here the change moves
every value by the same amount, so both intervals look for the same
number. Welch’s is also right for most of these data, but an outlier
makes it huge. With one outlier in a hundred, the interval of best2 is
about four times narrower, and it holds the truth just as often. A four
times narrower interval is what sixteen times the rows would give to
Welch’s test.

### A test that has to fail

A test that cannot fail says nothing, so we planted an error. We gave
the Student-t model data on revenue and compared its answer with the
difference in means. That model estimates the center of the group, and
the center of revenue is far from its mean. The interval held the truth
in 3% of the experiments, so the test sees the problem.
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
sees it too, and points to the model that fits.

## 5. One claim for each function

The functions around a fit also promise things: that a probability is a
probability, that an alarm rings when it should and stays quiet when it
shouldn’t. Each promise has its own simulated experiments and its own
limits:

| Claim | Result | Limits | Experiments | Reason |
|:---|---:|:---|---:|:---|
| ratio coverage | 0.950 | 0.925 to 0.975 | 4,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| aggregate coverage | 0.956 | 0.925 to 0.975 | 1,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| raw rows coverage | 0.613 | 0 to 0.9 | 1,000 | Negative control: several rows per user without best_aggregate() must fail. |
| uptake coverage | 0.951 | 0.925 to 0.975 | 4,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| pair coverage | 0.958 | 0.925 to 0.975 | 1,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| ratings coverage | 0.936 | 0.925 to 0.975 | 4,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| cluster false alarm | 0.013 | 0 to 0.02 | 4,000 | The test of independent rows works at the 0.1% level; revenue has longer tails than its normal approximation. |
| notes false alarm | 0.004 | 0 to 0.01 | 2,000 | Any warning or note of best_fit() about healthy data. Three tests at the 0.1% level. |
| notes units false alarm | 0.003 | 0 to 0.01 | 2,000 | The test of independent rows works at the 0.1% level. |
| notes units detected | 1.000 | 0.9 to 1 | 2,000 | 400 users with five rows each, with a correlation of 0.2. |
| notes sizes detected | 1.000 | 0.9 to 1 | 2,000 | One group of 5,000 lost 10% of its users. |
| notes covariate detected | 0.998 | 0.9 to 1 | 2,000 | The treatment moves the covariate by about 0.3 SD, 1,000 rows per group. |
| sample ratio by unit false alarm | 0.002 | 0 to 0.005 | 2,000 | The change adds visits and no users are missing; the test works at the 0.1% level. |
| drift false alarm | 0.010 | 0 to 0.02 | 4,000 | The test of a changing effect between looks works at the 1% level. |
| surrogate coverage | 0.950 | 0.925 to 0.975 | 1,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| quantile model coverage | 0.952 | 0.925 to 0.975 | 1,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| quantile data coverage | 0.940 | 0.925 to 0.975 | 1,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| quantile band coverage | 0.925 | 0.925 to 1 | 1,000 | The band must hold all nine deciles together; wider is safe. |
| welch coverage | 0.954 | 0.925 to 0.975 | 1,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| yuen coverage | 0.956 | 0.925 to 0.975 | 1,000 | Bradley’s (1978) liberal criterion for a 95% interval. |
| tost error | 0.041 | 0 to 0.075 | 1,000 | An error rate of 5%, with Bradley’s (1978) upper limit. |
| predictive interval coverage | 0.943 | 0.925 to 0.975 | 1,500 | Bradley’s (1978) liberal criterion for a 95% interval. |
| rank calibration | 0.007 | 0 to 0.07 | 1,500 | Largest gap between a stated probability and how often the event happened, over five bins of 800 or more cases. The noise alone reaches about 0.04. |
| rank false share | 0.045 | 0 to 0.3 | 1,500 | Asked for at most 20% false arms; one and a half times the target. |
| pairs band coverage | 0.954 | 0.925 to 1 | 2,000 | The band must hold all six differences of four arms together. |
| pairs pooled coverage | 0.959 | 0.925 to 0.975 | 2,000 | Intervals of best_pairs(pool = TRUE) over arms drawn from a normal distribution; Bradley’s (1978) liberal criterion. |
| pairs pooled error | 0.679 | 0 to 1 | 2,000 | Mean squared error with pooling over that without it. Above 1 pooling would do harm where it is meant to help. |
| pairs pooled winner bias | 0.196 | -0.1 to 0.1 | 2,000 | Mean error of the best arm’s estimate against the others, over the posterior SD, with pooling: the winner’s curse must be gone. |
| predictive success calibration | 0.009 | 0 to 0.07 | 4,000 | Largest gap between a stated probability and how often the event happened, over five bins of 800 or more cases. The noise alone reaches about 0.04. |
| power gap student | 0.007 | 0 to 0.06 | 1,000 | Gap between best_power() and 1,000 experiments made by other code; its Monte Carlo standard error is 0.022. |
| power gap binomial | 0.015 | 0 to 0.06 | 1,000 | As for the Student-t model. |
| power gap count | 0.021 | 0 to 0.06 | 1,000 | As for the Student-t model. |
| power gap arms | 0.024 | 0 to 0.06 | 1,000 | The same for three treatments, the largest gap of the three. |
| power gap best | 0.006 | 0 to 0.06 | 1,000 | The same for the chance to pick the best of four arms. |
| plan binomial false ship | 0.024 | 0 to 0.0375 | 2,000 | Four looks that spend 2.5% on this side; one and a half times that. |
| plan arms false ship | 0.026 | 0 to 0.0375 | 1,000 | Three treatments exactly on the ROPE limit and three looks: the chance that any of them ships, under the 2.5% of one side, one and a half times. |
| metrics false win | 0.030 | 0 to 0.075 | 1,500 | An error rate of 5%, with Bradley’s (1978) upper limit. |
| metrics false guardrail | 0.037 | 0 to 0.075 | 1,500 | An error rate of 5%, with Bradley’s (1978) upper limit. |
| calibrate coverage | 0.959 | 0.925 to 1 | 1,000 | The guarantee is at least 95% (Koenker & Gu, 2026, sec. 11.6). |
| false launch gap | 0.026 | 0 to 0.05 | 1,000 | Gap between the stated and the real share of false launches. |
| launch fdr | 0.094 | 0 to 0.15 | 1,000 | Asked for at most 10% false launches; one and a half times the target. |
| design gap | 0.022 | 0 to 0.05 | 4,000,000 | Largest relative gap of power, Type S and Type M errors against a simulation. |
| interaction false alarm | 0.052 | 0 to 0.075 | 4,000 | An error rate of 5%, with Bradley’s (1978) upper limit. |
| exposure false alarm | 0.051 | 0 to 0.075 | 2,000 | best_exposure() on an effect that never moves says that it moved. |
| exposure before false alarm | 0.011 | 0 to 0.015 | 2,000 | A level of 1%, one and a half times. |
| exposure detected | 1.000 | 0.9 to 1 | 2,000 | A first impression that fades must be noticed. |
| exposure settled coverage | 0.932 | 0.925 to 0.975 | 2,000 | The interval after the settling day against the effect that stays; Bradley’s (1978) liberal criterion. |
| rare rate error | 0.015 | -0.05 to 0.05 | 2,000 | Mean relative error of the conversion rate with 20 events per arm and a rate of 0.1%. Written after a trial showed 18% with the old prior. |
| rare coverage | 0.957 | 0.925 to 0.975 | 2,000 | The difference of those rates; Bradley’s (1978) liberal criterion. |
| switchback coverage | 0.950 | 0.925 to 0.975 | 1,000 | Pairs of mirrored blocks with a daily pattern, correlated blocks and an effect that takes minutes to fade; Bradley’s (1978) criterion. |
| switchback events coverage | 0.365 | 0 to 0.9 | 1,000 | Negative control: events read as if they were independent must fail. |
| switchback no washout coverage | 0.669 | 0 to 0.9 | 1,000 | Negative control: without a washout, what carries over must bias it. |
| interference false alarm | 0.048 | 0 to 0.075 | 1,000 | An error rate of 5%, with Bradley’s (1978) upper limit. |
| overlap false alarm | 0.011 | 0 to 0.015 | 4,000 | A level of 1%, one and a half times. |
| stability false alarm | 0.024 | 0 to 0.05 | 4,000 | All its checks together. |
| data false alarm | 0.015 | 0 to 0.05 | 4,000 | All its checks together. |
| interaction detected | 0.978 | 0.9 to 1 | 4,000 | A problem of four standard errors. |
| overlap detected | 0.923 | 0.9 to 1 | 4,000 | A problem of four standard errors. |
| stability detected | 0.952 | 0.9 to 1 | 4,000 | An effect that fades to nothing. |
| data detected | 0.997 | 0.9 to 1 | 4,000 | 47% against 53% of 10,000 units. |
| check false alarm | 0.012 | 0 to 0.1 | 600 | Share of healthy fits where any of the checks of best_check() warns, in the worst scenario. |
| assumptions false alarm | 0.047 | 0 to 0.1 | 600 | The same for best_assumptions(). |
| aa false positive | 0.049 | 0.025 to 0.075 | 200 | Healthy metrics must pass their A/A tests. |

One result is outside its limits, and we leave it in the table.
`best_pairs(pool = TRUE)` corrects the luck of the best of several
groups, and the best still comes out too high by 0.20 posterior SDs,
when we had asked for 0.10 at most. Without pooling it is 0.84. We have
a prior that takes away all the luck, and we don’t use it, because it
also takes away real differences when the groups are really different.
Of the two errors, we prefer the small one.

## 6. What the tests taught us

Each row below gave wrong answers in data that people have, and none of
them made the code stop or complain:

| What was wrong | What it did | What we did |
|----|----|----|
| The default prior on a difference was 1 SD wide | With 5 to 20 rows per group and a large effect, the interval missed the truth in up to 13.5% of the tests | It is now 2.5 SDs wide ([`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)) |
| One group far from its reference | Ten values around 102 compared with 0 gave a center of 50 | The distance counts in the width of the prior |
| The prior on conversion rates was centred at 50% | It inflated the rates of rare events | It is centred at the rate of all the groups together |
| The t model with skewed values | It was too sure: 82% of its intervals held the truth in the worst case | The interval takes the spread that the data support (Müller, 2013) |
| Lognormal means of values that aren’t lognormal | Revenue three times too high | A warning, and `family = "mean"` |
| Constant hazards in pieces for the time to an event | With a hazard that rises, 27% of the intervals held the truth | Curves without a shape (Hjort, 1990) |
| Lists of launches asked to hold 10% of useless ones | With 200 tests, 20% to 32% when most changes did nothing | The smaller of two probabilities |
| The total of a program of launches | 13% to 29% too high | [`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md) repeats the selection and subtracts its luck |
| The effect that stays after a novelty | With a slow fade, the days that looked settled held the truth in 13% of the tests | [`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md) models the fading: 94% to 96% |
| The check of the group sizes counted visits and not users | A change that brings people back looked like a broken split | It counts users |
| “The prior matters” read as “the prior is wrong” | It rang in 12% of the fits whose prior was right | A check of the contradiction itself (Box, 1980) |
| The check of your own prior against the data | A narrow prior and the posterior look the same, so the check said “ok” to ten penguins of 4.9 kg that weighed 9 g | It compares the prior with what the data say without it, and [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md) warns ([`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)) |
| The same check with few rows | It trimmed two of every five rows, and with 5 of them it missed half of the priors that were far away, or more | It reads a run of the model without that prior |
| Covariates whose slopes differ between the groups | The interval held the effect on the population in 82% of the tests | It includes the sampling of the covariates (Lin, 2013, p. 307) |
| The slopes of the covariates in large samples, taken as known | With 1,500 rows per group and covariates 2 SDs apart, the interval held the truth in 84% of the tests | Their error enters the draws |
| One group, or pairs, with 3 to 5 rows | The interval held the truth in 85% to 92% of the tests, since the prior on the spread kept it narrow | The prior on the spread is 2.5 SDs wide, and from 3 rows on the interval holds the truth; [`vignette("for-statisticians")`](https://jospablo777.github.io/best2/articles/for-statisticians.md) has the numbers |
| A slope per group with two rows per covariate | Intervals 1.34 times as wide as needed, and for the small classes a posterior SD 1.27 times the published standard error | Below 10 rows per covariate the groups share their slopes (Lin, 2013) |
| Groups of three to five rows | The sampler moved slowly, and with the priors of `BEST` nearly every fit had divergences | The center is sampled relative to the current scale, and a fit with divergences is repeated with smaller steps |
| “The estimate drifts” after three looks | It rang in half of the healthy tests | It tests the new rows of each look, and rings in 1% |
| “The classical answer is another one” | With 5 rows per group it rang in half of the healthy fits or more, and so did a narrow prior chosen by the user, however right it was | It rings when our answer, without that prior, is far from every classical one, and gives no verdict where those are poor approximations |
| One rate for all the visitors of a group | When the frequent visitors buy less in each session, the rate was up to 50% above the total of orders over the total of sessions | A warning, and [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md) compares the totals |
| Your own prior read as data | With a prior that expected more sales, a plan with Bayes factors launched a page that sold exactly as much as the old one | The registry, the skeptical reader and the plans take your prior out first, in all the groups at once |
| Your own prior in a fit with covariates | A prior far from the data moves the slopes too. The registry stored 46 more units of ozone in July where the data say 16 fewer | The model runs with the default prior too, and that is what the data say |
| The mean of lognormal values with few rows | For 11 patients with means of 2.4 and 5.5, the registry stored -180,000,000,000,000,000 | A message says that the rows are too few for a mean, and the registry follows the interval |
| Skewed values or a few heavy users against a narrow prior | The answer came out wider than the prior itself | The prior meets the data with the spread that their rows show (Müller, 2013; Ribatet et al., 2009) |
| The Bayes factor of conversions with uniform priors | It took out a prior that the fit never had. With 20 and 30 sales of 40 visits it said 5.5, and the exact one is 4.1 | It weighs the draws as the default model does |

We fixed them, we ran the studies again, and the numbers in this article
are the ones after the fix.

Some limits remain, because the data cannot say more: groups of very
different size with long tails, horizons that nobody has reached, the
winners of a search where most changes do nothing.
[`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.md)
is the map of those edges, with what best2 does at each one and what you
can do, and
[`vignette("recorded-behaviour")`](https://jospablo777.github.io/best2/articles/recorded-behaviour.md)
has every result.

## 7. Run them yourself

The studies are scripts in the `validation` folder of the repository.
They use all the cores but two:

``` r

# From the root of the repository:
# Rscript validation/inference.R
# Rscript validation/inference-functions.R
# One function only, with a tenth of the experiments:
# Rscript validation/inference-functions.R 0.1 ratio
# Again, compared with the stored numbers:
# Rscript validation/run.R --check inference.R 2000
```

The [README of that
folder](https://github.com/jospablo777/best2/tree/main/validation) has
the list of the studies and the question of each one. Its file
`manifest.csv` says which command, which version of the code and which
machine produced each number, and the tests of the repository fail when
the code is newer than a result.

Every time the tests of the package run, they check the stored results
against the limits, fit the first experiment of each scenario again to
see that the model still gives the stored answer, and draw 240 new
experiments. If we change a model and forget to run the studies again,
the tests fail.

You can do the same with your own pipeline, and we recommend it before a
test that matters. Draw data that look like yours with
[`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md),
with an effect that you choose, run your code from start to end, and see
if it finds what you put there.

## References

Box, G. E. P. (1980). Sampling and Bayes’ inference in scientific
modelling and robustness. *Journal of the Royal Statistical Society:
Series A, 143*(4), 383-430. https://doi.org/10.2307/2982063

Bradley, J. V. (1978). Robustness? *British Journal of Mathematical and
Statistical Psychology, 31*(2), 144-152.
https://doi.org/10.1111/j.2044-8317.1978.tb00581.x

Dehejia, R. H., & Wahba, S. (1999). Causal effects in nonexperimental
studies: Reevaluating the evaluation of training programs. *Journal of
the American Statistical Association, 94*(448), 1053-1062.
https://doi.org/10.1080/01621459.1999.10473858

Ehrenberg, A. S. C. (1959). The pattern of consumer purchases. *Applied
Statistics, 8*(1), 26-41. https://doi.org/10.2307/2985810

Greenwood, M., & Yule, G. U. (1920). An inquiry into the nature of
frequency distributions representative of multiple happenings. *Journal
of the Royal Statistical Society, 83*(2), 255-279.
https://doi.org/10.2307/2341080

Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta
processes in models for life history data. *The Annals of Statistics,
18*(3), 1259-1294. https://doi.org/10.1214/aos/1176347749

Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
social, and biomedical sciences*. Cambridge University Press.
https://doi.org/10.1017/CBO9781139025751

Kruschke, J. K. (2013). Bayesian estimation supersedes the t test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
https://doi.org/10.1037/a0029146

LaLonde, R. J. (1986). Evaluating the econometric evaluations of
training programs with experimental data. *The American Economic Review,
76*(4), 604-620.

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman’s critique. *The Annals of Applied
Statistics, 7*(1), 295-318. https://doi.org/10.1214/12-AOAS583

Limpert, E., Stahel, W. A., & Abbt, M. (2001). Log-normal distributions
across the sciences: Keys and clues. *BioScience, 51*(5), 341-352.
https://doi.org/10.1641/0006-3568(2001)051\[0341:LNDATS\]2.0.CO;2

Micceri, T. (1989). The unicorn, the normal curve, and other improbable
creatures. *Psychological Bulletin, 105*(1), 156-166.
https://doi.org/10.1037/0033-2909.105.1.156

Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
studies to evaluate statistical methods. *Statistics in Medicine,
38*(11), 2074-2102. https://doi.org/10.1002/sim.8086

Müller, U. K. (2013). Risk of Bayesian inference in misspecified models,
and the sandwich covariance matrix. *Econometrica, 81*(5), 1805-1849.
https://doi.org/10.3982/ECTA9097

Ribatet, M., Cooley, D., & Davison, A. C. (2009). *Bayesian inference
from composite likelihoods, with an application to spatial extremes*.
arXiv. https://doi.org/10.48550/arXiv.0911.5357

Talts, S., Betancourt, M., Simpson, D., Vehtari, A., & Gelman, A.
(2018). Validating Bayesian inference algorithms with simulation-based
calibration. *arXiv*. https://doi.org/10.48550/arXiv.1804.06788

Weibull, W. (1951). A statistical distribution function of wide
applicability. *Journal of Applied Mechanics, 18*(3), 293-297.
https://doi.org/10.1115/1.4010337
