# Retention and time to an event

Many tests ask how long something takes: how long until a new user
churns, until a first purchase, until a support ticket comes back. These
outcomes have a twist that the other families don’t: when we look at the
data, some users are still waiting. A user who joined five days ago and
is still active hasn’t churned yet, but we don’t know when, or whether,
they will. Dropping these users makes the arm look worse than it is, and
treating their five days as a churn time is wrong too. They are
*censored*: we know their time is at least five days.

The survival family handles censoring, and compares the arms by the
quantity we find easiest to explain: the mean time without the event up
to a horizon, the restricted mean survival time (Royston & Parmar,
2013).

``` r

library(best2)
```

## An example: churn after a new onboarding

We simulated a test of a new onboarding flow. Users joined over the
test, so each was followed for a different time, between 10 and 60 days.
The new flow makes users stay a little longer: the mean time to churn
goes from 32 to 40 days.

``` r

set.seed(4)
n <- 2000
users <- data.frame(
  onboarding = factor(rep(c("old", "new"), each = n), levels = c("old", "new"))
)
churn <- rexp(2 * n, rate = ifelse(users$onboarding == "new", 1 / 40, 1 / 32))
followed <- runif(2 * n, 10, 60)
users$days <- pmin(churn, followed)
users$churned <- churn <= followed
head(users)
#>   onboarding     days churned
#> 1        old  5.49122    TRUE
#> 2        old 35.28260   FALSE
#> 3        old 27.77938    TRUE
#> 4        old 13.26165   FALSE
#> 5        old 20.06875    TRUE
#> 6        old 16.90017   FALSE
```

`days` is the time each user was seen, and `churned` says whether that
time ended in a churn (`TRUE`) or whether the user was still active when
the data were taken (`FALSE`). We tell
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
which column is which, and the horizon of the comparison, here the first
30 days:

``` r

retention_fit <- best_fit(users, days, onboarding,
  family = "survival", event = churned, horizon = 30, rope = 0.5,
  seed = 1
)
retention_fit
#> days: new minus old
#> Estimates the difference in mean time without the event up to 30.
#> 
#>   1.67  95% HDI [1.01, 2.30]
#> 
#>   new higher with probability >99%
#>   Inside +/-0.5 (too small to matter): <1%
#>   Higher by more than 0.5: >99%
#>   Lower by more than 0.5: <1%
#> 
#> old: 1,064 events in 2,000 units by 30, new: 938 events in 2,000 units by 30.
#> Survival curves of any shape; mean time without the event up to 30 compared.
#> Another seed would move the limits by about 0.021.
```

Over their first 30 days, users of the new onboarding stay active about
a day and a half longer on average. The simulation’s true gain over
those 30 days is 1.64 days, smaller than the 8-day gap in mean time to
churn, because the horizon cuts off the long lives where most of that
gap sits. We chose the ROPE of half a day before looking at the data.
The chart shows where the gain comes from:

``` r

autoplot(retention_fit, type = "survival")
```

![Survival curves of the old and new onboarding up to day
30](retention_files/figure-html/unnamed-chunk-4-1.png)

Each line is the share of users still active at each day, and the band
around it is its 95% equal-tailed interval at that day. The area under a
line up to day 30 is that arm’s restricted mean, so the gap between the
two areas is the difference in the title. The share still active at day
30 is in
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
as `survival_difference`, for the team that reports “30-day retention”.

## Why the hazard ratio is left out

Survival analysis usually reports a hazard ratio, and we left it out on
purpose. Users differ in how likely they are to churn, and the ones most
likely to churn leave first. As the test goes on, the users who remain
are the sturdier ones, so the hazard of the whole arm bends down even
when every user’s own hazard stays the same (Koenker & Gu, 2026, p. 144,
example 8.1). With that heterogeneity, a change that cuts every user’s
hazard by the same fraction shows a population hazard ratio that drifts
towards 1 over time, and a single hazard ratio averages over that drift.
The restricted mean and the survival at a fixed horizon don’t have this
problem: they are statements about the arm as a whole, in days and in
percentages, and they keep their meaning whatever the shape of the
hazards (Royston & Parmar, 2013).

## What the fit assumes

Three things matter, and
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
lists them with the checks it can run:

``` r

best_assumptions(retention_fit)
#> 4 hold, 0 need attention, 4 for you to confirm
#> 
#> ? confirm Time starts at assignment and each unit appears once.
#>           Times must run from the moment a unit entered its arm. Units that
#>           enter, leave and return need one row per unit, such as the first
#>           churn.
#> ? confirm Units were assigned to the arms at random, in the planned shares.
#>           Give the planned shares as best_fit(allocation = ) to test the arm
#>           sizes against them.
#> ? confirm The horizon was fixed before looking at the data.
#>           The restricted mean depends on the horizon; a horizon chosen after
#>           seeing the curves can make any gap look large.
#> ? confirm Units in one arm don't change the outcomes of the other arm.
#>           Shared resources, markets or social contact between arms bias the
#>           difference (interference).
#> ✔ ok      Censoring is unrelated to the outcome.
#>           Censored before the horizon: old 23%, new 25%; censoring hazards
#>           compared piece by piece (chi-square p = 0.59). Units still waiting
#>           when the data were taken are censored; units removed for reasons
#>           tied to the event (support tickets, refunds) are not, and bias the
#>           comparison.
#> ✔ ok      Enough units are followed until the horizon.
#>           At the last event before the horizon the arms still followed 492
#>           (old), 584 (new) units. The prior counts as half a unit, <1% of
#>           what the model knows there in the smallest arm.
#> ✔ ok      The sampler converged.
#>           R-hat below 1.01 and bulk and tail ESS of at least 400.
#> ✔ ok      The data, not the prior, decide the difference.
#>           The data dominate the prior for every parameter.
```

- **Censoring is unrelated to the outcome.** Users still active when the
  data were taken are censored, and that is fine. Users removed for a
  reason tied to churn (refunds, banned accounts) are not, and they bias
  the comparison. The check compares the censoring hazards of the arms
  piece by piece; an arm that loses users to censoring faster is a
  warning sign.
- **Time starts at assignment.** Count from the moment a user entered
  the arm. If users signed up before they were assigned, their sign-up
  date is too early.
- **The horizon is fixed before the data.** The restricted mean depends
  on the horizon, and a horizon chosen after seeing the curves can make
  any gap look large. We pick it from the decision: “30-day retention”
  because that is the number the business tracks.
- **Some users were followed up to the horizon.** If the test has run
  for 25 days, nobody knows what happens on day 30.
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  warns you when no user of an arm was seen that long.

The model behind the fit makes no assumption about the shape of the
curves, and its posterior is exact;
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
writes it out with its validation. For a classical view,
[`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
gives the Kaplan-Meier restricted mean with a jackknife standard error,
which agrees closely with the Bayesian estimate here:

``` r

best_frequentist(retention_fit, users)
#> Frequentist results next to the Bayesian ones
#> A second view of the same data, not independent confirmation.
#> The Bayesian row estimates the difference in mean time without the event up to
#> 30.
#> 
#> new - old
#>   Bayesian, 95% HDI                   1.67  [1.01, 2.30]  decision: better
#>   Kaplan-Meier RMST, 95% CI           1.67  [0.96, 2.38]  p < 0.001, TOST p = 1  decision: better
#> 
#> TOST p below 0.05 means the 90% CI lies inside the ROPE (Schuirmann, 1987).
```

## References

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time:
An alternative to the hazard ratio for the design and analysis of
randomized trials with a time-to-event outcome. *BMC Medical Research
Methodology, 13*, 152. https://doi.org/10.1186/1471-2288-13-152
