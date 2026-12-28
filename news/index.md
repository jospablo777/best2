# Changelog

## best2 0.4.0

We compared two periods of real monthly sales, before and after a date,
and wrote down what best2 didn’t tell us. This version fixes those
findings.

### New

- [`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md)
  repeats a before-and-after comparison at earlier dates, where nothing
  happened (Bertrand et al., 2004). If those dates show differences too,
  the one at the date of interest is no evidence of a change.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws them all.
  [`vignette("before-and-after")`](https://jospablo777.github.io/best2/articles/before-and-after.md)
  has an example with the law that made seat belts compulsory in Great
  Britain ([\#61](https://github.com/jospablo777/best2/issues/61)).
- `best_assumptions(time = )` takes the column with the date of each
  row. It checks that the groups ran at the same time, that the outcome
  has no trend of its own, and that rows close in time are no more alike
  than the rest. A season shared by both periods does no harm, and the
  check doesn’t warn about it.
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  and
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  also say when one group comes entirely after the other in a column of
  dates ([\#61](https://github.com/jospablo777/best2/issues/61)).
- [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  has the lift of a paired fit, relative to the mean of the reference
  rows, with the uncertainty of that mean. It used to be `NA`
  ([\#62](https://github.com/jospablo777/best2/issues/62)).
- The print of a fit says by how much another seed would move the limits
  of the interval, and the one of
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  as a share of their width, so nobody has to quote digits that are
  noise. `best_sampler("precise")` halves it
  ([\#63](https://github.com/jospablo777/best2/issues/63)).

### Fixes

- `best_assumptions(cluster = )` with fewer than 30 clusters and nothing
  found says “confirm” in place of “ok”. So few can’t show that the rows
  are independent (Cameron & Miller, 2015)
  ([\#64](https://github.com/jospablo777/best2/issues/64)).
- The print of
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  says in plain words that its error rates are those of one analysis at
  a size chosen before the data, and what to use for more than one
  ([\#65](https://github.com/jospablo777/best2/issues/65)).
- Charts write 100,000 on their axes in place of 1e+05, and so do the
  limits of a ROPE. In the exceedance chart, two marks at the same
  height share one label and no longer cover each other
  ([\#66](https://github.com/jospablo777/best2/issues/66)).
- The sentence about the HDI of a ratio is part of the print of
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md).
  It was a message shown once per session, so a report rendered twice in
  one session lost it
  ([\#67](https://github.com/jospablo777/best2/issues/67)).
- [`library(best2)`](https://github.com/jospablo777/best2) works in
  webR, where rstan doesn’t exist. Functions that need no fit run there,
  and
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  says why it can’t
  ([\#68](https://github.com/jospablo777/best2/issues/68)).
- [`?best_style`](https://jospablo777.github.io/best2/reference/best_style.md)
  shows how to give each theme of a Quarto page its own chart
  ([\#69](https://github.com/jospablo777/best2/issues/69)).

## best2 0.3.2

We ran the package on 214 comparisons of data sets that come with R,
read what it said about each one, and fixed what was wrong. Then we did
the same with priors chosen by the user, and compared the results with
integrals, simulations and the rows themselves.

### Fixes

- A percentage beside a limit is written so that it doesn’t contradict
  it. A probability of 0.9496 next to a limit of 95% reads “94.96%”, one
  row is “1 row”, and a number that rounds to zero has no minus sign
  ([\#25](https://github.com/jospablo777/best2/issues/25)).
- The advice to refit with more draws changes once you follow it, with
  more warmup, `adapt_delta` or a simpler model. The last look of
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  always gives an answer: with 40,000 draws and chains that agree it
  decides, and says when the call is close
  ([\#26](https://github.com/jospablo777/best2/issues/26)).
- [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  says when the data contradict the prior of the skeptical reader, in
  place of asking for more data. The new column `skeptical_p` has the
  p-value of Box (1980) for that prior
  ([\#27](https://github.com/jospablo777/best2/issues/27)).
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  warns about a value that repeats when it pulls the center away from
  the other rows, and gives the interval of the center and the center of
  those rows. It used to warn about any value with a quarter of a group,
  such as one of Michelson’s speeds of light, which pulls nothing. A
  large share of one value in the second group is no longer hidden by a
  small one in the first, and the lognormal and hurdle families name the
  value of your data in place of its logarithm
  ([\#28](https://github.com/jospablo777/best2/issues/28)).
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  no longer warns about counts without zeros when the model expects
  none, or about groups because they hardly overlap. It compares both
  with simulated data, and says whether there are more zeros than the
  model allows or fewer
  ([\#29](https://github.com/jospablo777/best2/issues/29)).
- The comparison with classical results in
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  warns when our answer is far from every classical one. It used to look
  at the trimmed means alone, and with 5 rows per group it warned about
  half of the fits or more with nothing wrong. Where the classical
  interval can’t judge (few rows or events, very skewed data) both
  answers appear without a verdict
  ([\#30](https://github.com/jospablo777/best2/issues/30)).
- The same comparison no longer warns about healthy counts with
  `exposure`. The classical answer is a ratio of sums, where each unit
  weighs as much as its exposure, and the model gives the units more
  even weights. With very different exposures, such as sessions per
  user, the two answers differ by chance, and 10% to 25% of our healthy
  fits got a warning, whatever their size. Now both answers appear
  without a verdict there, and in very uneven counts of small groups.
  Means with covariates are compared with two standard errors of the
  regression, because in small groups one of them can be twice the
  other. The interval of the ratio in
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  has Welch’s degrees of freedom: with 10 rows per group it held the
  truth in 88% to 93% of our simulations, and now in 91% to 96%
  ([\#35](https://github.com/jospablo777/best2/issues/35)).
- Counts with `exposure` warn when the rate changes with the exposure.
  The model takes one rate for all the units of a group. If people with
  many sessions buy less in each one, that rate is not the total of
  orders over the total of sessions, and nothing said so. In the
  insurance claims of
  [`MASS::Insurance`](https://rdrr.io/pkg/MASS/man/Insurance.html) the
  fit found 5.4 more claims per 100 policyholders with large engines,
  and the totals give 4.6.
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  and
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  show both rates, and
  [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
  compares the totals
  ([\#36](https://github.com/jospablo777/best2/issues/36)).
- In counts with `exposure` and a few heavy users, the widening of the
  interval gives each unit the weight it has in the model. With 200
  users per group and sessions that differ much between them, the 95%
  interval of a rate held the truth in 89% of our simulations, and now
  in 94% ([\#36](https://github.com/jospablo777/best2/issues/36)).
- Calculations in the arguments of
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md),
  such as `sales / visits`, end in an error that says what to write. A
  quotient used to fit its numerator without a word
  ([\#31](https://github.com/jospablo777/best2/issues/31)).
- The reports of lognormal and hurdle fits name the difference in means
  and the priors on the logs.
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  counts the units that a survival fit follows until the horizon
  ([\#32](https://github.com/jospablo777/best2/issues/32)).
- The interval of the regression in
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  has the degrees of freedom of Bell and McCaffrey (2002). With 10 rows
  in one group and 100 in the other, the 95% interval held the truth in
  92% of our simulations, and now in 95%. The tests of one group are
  called “One-sample t”, “Paired t” and “Trimmed t”; they were called
  “Welch t” and “Yuen trimmed”, the names of tests of two groups
  ([\#33](https://github.com/jospablo777/best2/issues/33)).
- A table of results prints as a plain tibble when you choose or add
  columns. `best_pairs(fit)[, 1:3]` used to end in an error
  ([\#34](https://github.com/jospablo777/best2/issues/34)).
- With covariates and more than 1,000 rows in a group, the interval
  counts the error of the slopes. We took the slopes as known. That is
  right when the groups were assigned at random, and too sure when they
  differ in the covariate. The difference in price between fair and
  ideal diamonds, adjusted for weight, had an SD of 47 dollars; it has
  one of 55 now, and a regression per group gives 54
  ([\#45](https://github.com/jospablo777/best2/issues/45)).
- A lognormal or hurdle fit says when it has too few rows for its means,
  which depend on the spread of the logs, and points to the medians. In
  those fits
  [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  stored the mean and the SD of draws that can be enormous: for 11
  patients of
  [`MASS::Cushings`](https://rdrr.io/pkg/MASS/man/Cushings.html), -2e17
  with a standard error of 1e19. What it stores now agrees with the
  interval ([\#46](https://github.com/jospablo777/best2/issues/46)).
- `best_sensitivity(method = "refit")` keeps all the settings of the
  fit. It lost the scale of a plan, and stopped with an error for
  lognormal fits with missing values in a covariate
  ([\#47](https://github.com/jospablo777/best2/issues/47)).
- When the chains don’t agree and your prior contradicts the data, the
  advice is to settle that conflict. It used to be a longer run, which
  doesn’t help ([\#48](https://github.com/jospablo777/best2/issues/48)).
- A fit with `prior_only = TRUE` says so in its print, its report and
  its charts, also with three groups or more. The functions that need a
  result, such as
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
  [`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
  and
  [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
  refuse it. They used to read the draws of the prior as the result of a
  test, and
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  compared them with your rows
  ([\#52](https://github.com/jospablo777/best2/issues/52)).
- With a decimal comma, `options(OutDec = ",")`,
  [`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md)
  answered `NA` for every candidate,
  `autoplot(fit, type = "predictive")` failed, the chart of the effect
  lost its intervals, and
  [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  wrote numbers that can’t be read again in a registry of an older
  version. All the texts follow the mark now, and numbers in a list are
  apart by a semicolon: `[-1,5; 7,5]` in
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md),
  `Normal(0; 7,98)` in a prior
  ([\#56](https://github.com/jospablo777/best2/issues/56)).
- An undecided comparison among several says which one it is. The print
  of three groups or more names the covariates, and gives the
  probability of a lower value when lower is better. The report gives
  both thresholds of a decision and lists what is left for you to
  confirm, and calls the values skewed only when that widens an interval
  by more than 10%. The prints of lognormal, hurdle and count fits say
  whose the priors are. A metric without a value, such as a lift over a
  negative reference, is told once and not once per group
  ([\#55](https://github.com/jospablo777/best2/issues/55)).
- The Monte Carlo error of a Bayes factor, the note of a decision near
  its threshold and the close looks of
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  count the noise of the widening for skewed values. In
  [`MASS::anorexia`](https://rdrr.io/pkg/MASS/man/anorexia.html) the log
  Bayes factor varied by 0.036 between seeds and the error said 0.023;
  now it says 0.033. The looks of a plan with Bayes factors also count
  the error of the variance
  ([\#57](https://github.com/jospablo777/best2/issues/57)).
- The package asks for ggplot2 3.5.2 or later. With 3.4.4, the version
  of Ubuntu 24.04, the effect chart and the overview failed when they
  were saved.
- When the effect size by SD is undefined,
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  points to the probability of superiority, and says that `d_scale`
  isn’t comparable to Cohen’s d. The help gives an example: in
  `smart_drug` they are 0.63 and 0.33.
- The labels of the exceedance curve keep clear of the line. With
  `better = "lower"` they could fall outside the panel, and in the
  overview the name of a group could lose its upper part.

### Fixes for a prior of your own

These change fits with `best_priors(effect = )`. The numbers of a fit
with the default priors stay as they were.

- Your prior counts once. The skeptical reader of
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
  [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md),
  the Bayes factors of
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
  [`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md)
  and
  [`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md)
  need what the data say without the prior of the fit. In conversions,
  counts, lognormal and hurdle fits that prior stayed in and passed for
  data. A plan with Bayes factors could launch a page that sold exactly
  as much as the old one, because its prior expected more
  ([\#38](https://github.com/jospablo777/best2/issues/38)).
- With three or more groups, the priors of all the comparisons come out
  together. The comparisons share the reference, and a prior left in one
  of them moved the others. In `chickwts`, with a prior of 50 g around
  no difference, the registry stored -6 g for linseed against horsebean.
  The chickens of those two groups differ by 59 g
  ([\#41](https://github.com/jospablo777/best2/issues/41)).
- Data that vary more than the model allows, such as skewed values or
  counts with a few heavy users, count for less against your prior. We
  used to correct the spread after the prior had acted, and a narrow
  prior came out wider than it went in. Covariates with a different
  slope in each group had the same problem, and now your prior acts on
  the effect in the population
  ([\#42](https://github.com/jospablo777/best2/issues/42)).
- A prior far from a few rows no longer passes for skewed values. With
  8.9, 9.6, 10, 10.4 and 11.1 against 0, and a prior of 2.5 SDs around
  0, we gave an SD of 4.1 where the exact posterior has 1.8
  ([\#42](https://github.com/jospablo777/best2/issues/42)).
- With a prior of yours the t model runs twice, first with the default
  prior. It takes about twice as long: 0.3 seconds with 20 rows per
  group and 1.1 with 500,000. The first run says what the data say
  without your prior.
- A prior much narrower than the data no longer makes the fit slow. With
  a prior of 0.1 g, the weights of `chickwts` took 46 seconds and the
  chains didn’t converge; now they take less than one. Fits with
  `prior_only = TRUE` improve in the same way
  ([\#43](https://github.com/jospablo777/best2/issues/43)).
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  compares your prior with the data on the scale of the prior: the log
  odds ratio for conversions, the log rate ratio for counts, the
  difference of the logs for lognormal and hurdle fits. Those last two
  had no check at all. With several groups, it shows the comparison
  where a mixture loses most of its weight
  ([\#40](https://github.com/jospablo777/best2/issues/40)).
- With covariates and more than 1,000 rows in a group, the check of the
  prior and two of the assumptions read an outcome that was adjusted
  twice. A prior that agreed with the data got the warning that it
  contradicts them, and ratings passed for measurements
  ([\#39](https://github.com/jospablo777/best2/issues/39)).
- With few rows,
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  finds more of the priors that contradict the data. We gave 30
  comparisons with 5 to 20 rows per group priors that lay 3 to 5
  standard deviations away. It warned in 152 of the 180 fits, and now it
  warns in 175 ([\#44](https://github.com/jospablo777/best2/issues/44)).
- With covariates, what the data say no longer depends on your prior. A
  prior far from the data moves the slopes as well, and taking it out
  left a wrong answer. For the ozone of July against May at the same
  temperature, with a prior of 80 give or take 5, the registry stored
  45.6 with a standard error of 0.9. The data say -15.7 with one of
  11.1. Now the run with the default prior answers. The other families
  have that run when your prior contradicts the data or says more than
  they do ([\#49](https://github.com/jospablo777/best2/issues/49)).
- [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
  is right for conversions with `best_priors("independent")` and for
  rates measured on the same units (`pair`). Those fits have no prior on
  the log odds ratio, and it divided one out all the same. When
  everybody in a group converts, the result had no meaning
  ([\#37](https://github.com/jospablo777/best2/issues/37)).
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  takes your prior out before it compares the centers with the means.
  The pull of a narrow prior used to count as skewness: the weights of
  `chickwts`, with a prior of 100 g less for casein, got the advice to
  use `family = "mean"`, also in a fit that had it.
  [`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
  makes the same comparison
  ([\#50](https://github.com/jospablo777/best2/issues/50)).
- The comparison with the classical results judges the answer without
  your prior, shows it, and says when the prior is what sets yours
  apart. It used to warn about nearly every narrow prior, right or
  wrong, and ask whether the sampler had failed. In
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  the weight of your prior is for you to confirm, and no longer a
  warning ([\#51](https://github.com/jospablo777/best2/issues/51)).
- [`prior_summary()`](https://mc-stan.org/rstantools/reference/prior_summary.html)
  describes the priors of the model that you fitted, and says whose they
  are. It wrote “default” for any prior on the effect, and described the
  spread and the `nu` of the t model for conversions and counts
  ([\#53](https://github.com/jospablo777/best2/issues/53)).
- The report counts a prior for one group, or for pairs, as the rows it
  is worth. It gave twice that number
  ([\#54](https://github.com/jospablo777/best2/issues/54)).

### Studies

- Three studies are new. `validation/prior-removed.R` measures what the
  data say once your prior is out, `validation/large-covariates.R` the
  interval of large samples whose groups differ in a covariate, and
  `validation/count-exposure.R` the counts with different exposures.
- `validation/sbc.R` has six more designs, with priors chosen by the
  user. The eighteen right designs pass, two of them after the
  repetition with 10,000 data sets, and the two wrong ones fail. The two
  studies of the agreement with the classical results have fits with a
  right and with a wrong prior.
- We ran 32 of the 53 studies again. One result is still outside its
  limits, the same as before: after pooling, the best of several arms
  keeps a bias of 0.2 posterior SDs, and the limit is 0.1.
- In `validation/default-prior.R` nothing changes for the default prior.
  A prior of 2.5 SDs around a value 10 SDs away holds the truth in 73%
  of the tests with 5 rows, and it was 79% with the intervals that were
  too wide. The default prior adds the distance for that reason, and
  holds it in 95%.
- The other studies keep their results. For 19 of them we ran the first
  24 experiments of each case with 0.3.1 and with 0.3.2. In 15 every
  number is the same. In the other four, only fits with a prior of the
  user or with covariates in large samples change. We repeated the
  twenty cases of `validation/population.R` that have such a prior 1,000
  times each, and their coverage agrees with the stored one. The other
  two studies don’t use the code that changed.
  `validation/accepted-changes.csv` keeps this evidence, and the
  manifest the commit that produced each result.

## best2 0.3.1

Five errors that we found while preparing a talk with real data.

### Fixes

- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  finds a prior of yours that contradicts the data however narrow it is,
  and
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  warns about it. With a prior of 0 give or take 50 g, ten penguins of
  4.9 kg weighed 9 g and the check said “ok”: the posterior repeated the
  prior, and the check looked at the posterior alone. Now it compares
  the prior with the rows (`validation/prior-conflict.R`). The
  probability it reports is also right far from the prior
  ([\#19](https://github.com/jospablo777/best2/issues/19)).
- Ages, temperatures, weights in grams and small samples of any whole
  number are no longer called ordinal.
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  and
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  share one rule: few whole numbers that repeat, on a scale up to 10, or
  up to 100 in steps of 5 or more
  ([\#20](https://github.com/jospablo777/best2/issues/20)).
- With a decimal comma, `options(OutDec = ",")`, prints, reports and
  chart titles give no warnings, and an interval reads `[-0,4; 3,4]` in
  place of `[-0,4, 3,4]`
  ([\#21](https://github.com/jospablo777/best2/issues/21)).
- When most rows of several groups are one value, the error names all of
  them with their shares
  ([\#22](https://github.com/jospablo777/best2/issues/22)).
- With one group compared with a value, the chart names that value,
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  counts rows in place of rows per arm, and
  [`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md)
  leaves `n_reference` empty
  ([\#23](https://github.com/jospablo777/best2/issues/23)).

### Studies

- `validation/prior-conflict.R` is new. The other studies were not run
  again for this version: `validation/same-answers.R` compares the
  draws, effects, decisions, checks and refusals of 35 data sets between
  0.3.0 and 0.3.1, and they differ only in the texts and warnings above.

## best2 0.3.0

### New

- [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  tells how far the interval is from the limit of the ROPE, in widths of
  the ROPE (`rope_distance`), and marks the decisions whose whole
  interval lies within a tenth of a width of the limit (`at_edge`). A
  very large test is sure of those, and the effect is about the smallest
  one that matters.
- `best_decide(cost = )` adds the action with the larger expected value:
  act when the expected gain is above the cost per row, with the loss
  expected from that choice, and whether the two are nearly the same
  (`break_even`). With the prior of the real effects it gains more than
  the rule of the ROPE. With a flat prior and 100 rows per arm it gains
  less, so the print warns when the default prior decides
  (`validation/expected-value.R`).
- [`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md)
  measures, from A/A tests or tests that ran twice, the bias that more
  rows don’t remove, and `best_decide(bias = )` counts it (Schuemie et
  al., 2018). When every test has a bias of 0.1 SDs, the usual 95%
  interval of a test with a million rows per arm holds the truth in 3%
  of the tests, and the one that counts the bias in 94% or more
  (`validation/bias.R`).
- When the bias alone is wider than the ROPE,
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  says that no number of rows can show equivalence.

### Documentation

- [`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md)
  has a section on the three questions that a tiny interval leaves open.
  It said that
  [`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
  looks at the whole pipeline; that function splits one data set, so it
  sees the metric and not the assignment or the logs.

### Fixes

- Some columns of a decision, such as
  `decision[, c("contrast", "action")]`, print as a table. The print
  stopped with an error of
  [`switch()`](https://rdrr.io/r/base/switch.html).

### Studies

- Two studies are new, `validation/bias.R` and
  `validation/expected-value.R`. The nine studies that use
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  were not run again for this version: without the new arguments it
  gives the same decisions, messages and warnings as 0.2.0 in the 623
  cases of `validation/same-decisions.R`.
  `validation/accepted-changes.csv` keeps that evidence, and the
  manifest the commit that produced each result.

## best2 0.2.0

### New

- `best_fit(family = "binomial", pair = )` compares rates measured on
  the same units, from 2 to 10 arms: models answering the same test
  items, raters judging the same cases, tests run on the same patients.
  The 0/1 values of a unit form a pattern; a Dirichlet prior on the
  patterns gives exact draws, and each arm’s rate keeps the pairing of
  the units (Gelman et al., 2013, sec. 3.4).
  `validation/matched-rates.R` checks it from 50 to 100,000 units. When
  fewer than 10 units separate two arms,
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  says that the interval leans on the prior.
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  gives the paired t test,
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  the assumptions of the design, and
  `best_sensitivity(method = "refit")` changes the weight of the prior.
- [`vignette("comparing-models")`](https://jospablo777.github.io/best2/articles/comparing-models.md):
  comparing machine learning models on the same test items, the luck of
  the best of many versions, cross-validation folds, AUC and PR-AUC,
  recall within an alert budget, and fair comparisons in production.
- [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
  reports the Monte Carlo SE of the log Bayes factor.

### Defaults that changed

- The prior on the spread of each arm is half-normal with 2.5 SDs of the
  outcome, not 1. With one group of 3 rows the 95% interval held the
  truth in 85% to 87% of the tests, and with the wider prior in 93% to
  95% (`validation/one-group.R`). Small arms pay with width: at 3 rows
  per arm the intervals are about a quarter wider, at 10 rows 5% to 6%,
  and over a population of effects arms below 20 rows hold the truth
  more often than 97.5% (`validation/population.R`).
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  says that the answer leans on the prior below 3 rows per arm, not 5,
  and below 3 rows or pairs for one group, not 6. From 3 on every cell
  of `validation/small-samples.R` and `validation/one-group.R` holds the
  truth; fewer rows were not tested.
- When an arm has fewer than 10 rows per covariate, the arms share one
  set of slopes. Their own slopes made the interval up to 1.34 times too
  wide, and Project STAR’s standard error 1.27 times the published one.
  The first line of the print says when the slopes are shared, and the
  precision gain it reports charges each arm its share of the shared
  slopes.
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  and
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  then compare the fit with the regression that shares the slopes too,
  with HC2 errors, which stay valid without interactions (Lin, 2013,
  theorem 2), and with CUPED on one slope fitted within the arms.
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  adds that the covariates act alike in every arm.

### Fixes

- `best_power(fit = )` simulated every pilot as continuous data and
  analysed it with the t model, conversions included. A conversion pilot
  now draws 0/1 data and is analysed as conversions, a fit of means as
  means; lognormal, hurdle, survival and paired fits are refused.
- `best_pairs(pool = TRUE)` refuses arms measured on the same units:
  pooling takes each arm’s noise as its own.
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  refuses an empty data frame and covariates that are a linear
  combination of others.
- posterior’s warning that it capped an effective sample size no longer
  reaches the user; best2 judges the capped values in its own checks.
- Numbers that round to zero print as 0.0, not -0.0.
- The two-arm check names the function that called it, from a frame or a
  call.
- The share of the unadjusted variance that the print reports for
  covariates can pass 100%, when the slopes cost more degrees of freedom
  than they explain; it printed as “\>99%” next to a gain below 1 times
  the rows.
- The CUPED row of
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  adds the error of the estimated slopes to Yuen’s standard error. CUPED
  takes them as known, which made the interval too narrow in small arms:
  with one covariate
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  warned of disagreement in 4% of correct fits with 8 rows per arm and
  2% with 15, against 1% intended, and in 1% and 0% now.
  `validation/frequentist-agreement-families.R` has cells with 8 and 15
  rows.
- [`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md)
  given a fit as `baseline` says that it chooses priors before fitting,
  and names
  [`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
  and the prior predictive chart for the priors of a fit.
- A paired 0/1 outcome given without `family` stops at once and names
  `family = "binomial"` with `pair`. It warned that the outcome looked
  ordinal and then failed on the point mass of the differences.

### The checks follow the new defaults

- Every study ran again for this version. Two limits are broken on the
  side of caution by the wider prior on the spreads, and
  [`vignette("for-statisticians")`](https://jospablo777.github.io/best2/articles/for-statisticians.md)
  says so: the posterior SD with 15 rows per arm is 1.105 times the
  spread of the estimates, and over a population of effects small arms
  cover more than 97.5%.
- `validation/sbc.R` counts the fits whose draws stay short of the
  thinning target after 16,000 steps: 1 of 14,000, an arm of 5 rows with
  a scale 640 times smaller than the other’s, where the posterior has
  two modes and
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  says that the chains disagree.
- A stored result is out of date when code that it can reach changed
  since its run, and not when only comments, or entries of the defaults
  that its files don’t read, changed.
- `validation/sbc.R` draws the true spreads from the wider prior, and
  below 10 rows per covariate one slope shared by the arms, as
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  now fits. It stops if the two disagree on sharing.
- `validation/tools.R` gives brms the same prior on the spreads as
  best2, and the test of the exact posterior integrates over that prior.

## best2 0.1.1

### Fixes

- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  warns when the arms don’t overlap in a covariate: when a covariate
  can’t vary within one arm as it does in the data, such as a level of a
  category that the arm lacks. Some slopes of that arm then come from
  the prior alone, and the adjusted difference is a guess outside the
  data (Imbens & Rubin, 2015, sec. 14.7). The print no longer claims a
  gain in precision for such a fit, and
  [`glance()`](https://generics.r-lib.org/reference/glance.html) gives
  `NA` for it. Comparing the islands of the Palmer penguins adjusted for
  species gave an interval nine times as wide as without, with no word
  of why.
- When equivalence can’t be shown,
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  counts both arms in the rows it says are needed. With arms of 151 and
  68 rows it asked for 214 rows per arm and said there were 151; it now
  asks for about 143 per arm, the equal arms that would give the same
  precision, and names both sizes.
- `best_power(fit = )` with a fit of more than two arms stopped with an
  error of rlang (“`call` must be a defused call, not an environment”).
  It now says that it compares two arms and how many the fit has.
- [`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md)
  stops when the outcome is constant. Rounding left a standard error
  near 1e-15, and the check reported an interaction of that size with a
  p-value.
- [`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md)
  and
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  print as many decimals as the print of the fit, from the width of each
  interval. Before, a row of
  [`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md)
  could read `33 [-83.1, 150]`, and
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  gave grams with three decimals.

### Documentation

- [`vignette("penguins")`](https://jospablo777.github.io/best2/articles/penguins.md)
  is a tutorial with the Palmer penguins: the sexes of Adelie penguins,
  two species that weigh about the same, the three species at once, a
  comparison of islands that only works within the species they share,
  and the two birds of a nest as pairs. The t test sits beside each
  answer. The data ship as `palmer_penguins`, which is
  [`datasets::penguins`](https://rdrr.io/r/datasets/penguins.html) (in
  base R from 4.5 on) with the nest of each bird (Gorman, Williams &
  Fraser, 2014).
- The home page of the site explains how best2 compares two groups: each
  step of a fit in a picture, the model as a diagram, a small version of
  the model that runs in the page beside Welch’s t test, and the error
  rates of daily reading from the stored monitoring study. The README
  follows it.

### Tests

- Tests now reach most of the branches that none reached before: the
  errors for wrong input, the warning branch of every assumption and
  check, and the wording of reports and prints for the less common fits
  (three arms, counts with exposure, the normal model of the means,
  fixed normal tails, prior only, chosen priors, pairs and binned arms).
  Writing them found the errors of
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  and
  [`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md)
  above.

### Results run again

- The studies that depend on the changed files ran again from one
  commit. Their numbers are the same: the changes touch messages and
  prints.

## best2 0.1.0

### The console

- Fitting no longer fills the console with “package ‘rstan’ was built
  under R version …”. In consoles that can’t fork, such as Positron,
  RStudio and those of Windows, `rstan` started new R processes for each
  fit, which took seconds and printed their loading warnings. The chains
  now run in background sessions that start once, stay for the next fits
  and print nothing. `fit$version` keeps those versions, with the R
  version that each package was built under.
- A fit that takes more than half a second shows what it is doing: its
  stage (starting, warming up, sampling), how many chains are ready, the
  share done, the time so far and the time left.
- [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md),
  `best_aa(method = "model")` and the refits of
  [`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
  use all the cores by themselves, without
  [`future::plan()`](https://future.futureverse.org/reference/plan.html).
- A fit with divergent transitions is sampled again with shorter steps
  before anybody is warned. In 1,200 data sets with two to five rows per
  group none was left.
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  starts with those steps.
- [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  repeats a doubtful look with more draws by itself and no longer asks
  you to do it.

### Messages

- A fit keeps its warnings and messages. Its print says how many there
  are, and the new
  [`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md)
  shows them again with what each one means, what to do and where to
  read more. Without a fit it gives the whole list.
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  finds repeated users by itself: when the rows of a column such as a
  user id are alike and always in one group, it warns that the rows are
  not independent and how much wider the intervals should be.
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  says when groups of nearly the same size are too unequal for a split
  in equal parts, when a covariate differs between the groups by more
  than chance, and when a value with a quarter of the rows or more pulls
  the center. With skewed values it gives both differences, of the
  centers and of the means.
- The print of a fit warns that a clear difference from few rows tends
  to be too large, and asks whether a clear and tiny one matters when
  there is no ROPE.
- [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  warns when its record has only significant tests, and says when the
  tests are too few to learn from.
  [`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
  says when no arm is clearly the best.
  [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  includes the warnings of the fit.
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  separates two questions about a prior of your own: whether it moves
  the result, which is for you to confirm, and whether the data
  contradict it, a new check with a known error rate (Box, 1980). The
  old one rang in 12% of the fits whose prior was right.
- Long lines of the prints break at the width of the console.
- Every print of an effect says what the number estimates: a difference
  in centers, in means, in rates or in restricted mean times.
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  says when an arm has fewer than 5 rows, or one group or a paired
  comparison fewer than 6 (`one-group.csv`), where the answer leans on
  the prior, and when one value holds so much of the spread that a
  comparison of means sees few differences.
- A comparison of means also says that a large change looks smaller than
  it is when one value holds a fifth of the spread. With 1% of buyers
  and a treatment that multiplies what they spend by 1.6, 5% of the
  intervals lie below the true difference and 1% above it, and each
  should be 2.5% (`mean-tail.csv`).
- [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  says when a treatment that looks better or worse would not for a
  reader with a skeptical prior, and gives that answer in the column
  `skeptical` (Kruschke, 2021, p. 1288). `cost_ratio` takes two numbers,
  the cost of a wrong difference and the one of a wrong equivalence
  (Schwaferts & Augustin, 2020, sec. 3.2).
- [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  gives, with Bayes factor looks, an interval that holds the difference
  at every look at once (Johari et al., 2017, eqs. 10 and 11).
- [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
  gives `prior_needed`, how likely the favoured hypothesis had to be
  before the data for a posterior probability of 95% (Kruschke, 2021,
  fig. 2).
- `autoplot(best_diagnose(fit), type = "ecdf")` compares the chains
  without bins, with the simultaneous band of Säilynoja et al. (2022).

### Defaults that changed

- The prior on a difference: SD of 2.5 SDs of the outcome, before 1. The
  narrow one missed large differences in small samples
  (`default-prior.csv`).
- The bins that stand for the rows of a large test: 100, before 200. The
  center moves by less than 0.0004 standard errors (`compression.csv`).
- `adapt_delta` of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md):
  0.99, before 0.95. The old value left divergences in programs with few
  tests.
- New limits for messages: 5 rows in an arm (`small-samples.csv`), a
  fifth of the spread in one value (`mean-tail.csv`) and a quarter of
  the rows with one value. A value that repeats pulls the center toward
  it by about its share of the rows: 23% to 27% of the way at the limit,
  in three shapes.
- Intervals of adjusted fits are for the effect on the population, and
  were for the units of the test (`adjustment.csv`).

### Results run again

- Every file of `inst/validation/` was computed again, since the changes
  of the default prior, of the Stan code and of the adjusted intervals
  touch all of them. `validation/manifest.csv` has the commit, the date,
  the minutes and the versions of each one, and a test fails when the
  code is newer than a result.
- Each study states its aims, data, estimand, methods and performance
  measures, and each number has its Monte Carlo error (Morris et al.,
  2019).
- `sbc.csv` and `small-samples.csv` described the prior of 1 SD. Both
  studies are new: 12 designs and two wrong models in the first, and 3
  to 20 rows per group in the second.
- A design that falls below the limit of the calibration study is
  simulated again with ten times as many data sets, and that result
  decides. The rule was added after two of the 12 designs fell below it
  by chance (`sbc-repeat.csv`).
- `adjustment.csv` takes the place of the four files about covariates of
  conversions, counts, revenue and lognormal values.
- The small classes of Project STAR in `published.csv` were held to a
  posterior SD within 15% of the published standard error. With a slope
  per school in each arm, about two classes per covariate, their SD is
  now 1.27 times that error, and the test asks for a value between 1 and
  the widening that `adjustment.R` measured with two rows per covariate
  (1.34).
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  warns in that case. The other three studies keep the limit of 15%.

### Documentation

- New articles:
  [`vignette("good-practices")`](https://jospablo777.github.io/best2/articles/good-practices.md),
  with diagrams of what to do and what not to do, the pitfalls, patterns
  and anti-patterns, and a checklist;
  [`vignette("troubled-test")`](https://jospablo777.github.io/best2/articles/troubled-test.md),
  an exercise with a test that looked great and wasn’t; and
  [`vignette("recorded-behaviour")`](https://jospablo777.github.io/best2/articles/recorded-behaviour.md),
  with every result of every study.

- The README and
  [`vignette("best2")`](https://jospablo777.github.io/best2/articles/best2.md)
  introduce best2 as a way to compare any groups without p-values, with
  an example from a study next to the A/B test.

- Every result in the articles can be repeated. `validation/` has the
  list of the studies, a runner that records the commit, the versions
  and the MD5 sum of each result, and a container with the original
  `BEST`.

- The site has a dark mode. The charts of its home page follow the theme
  of the site; they used to follow the theme of the computer, with pale
  text on a white page.

- best2 has a logo: a drinking cap with one bottle per group, whose
  tubes meet in the posterior of their difference.

- `validation/compare-best.R` compares 16 runs of `best2` with 16 runs
  of `BEST` 0.5.4 on four data sets. The largest of the 48 gaps between
  their posteriors is 2% of a posterior standard deviation, within Monte
  Carlo error. The reference of the tests used to be one run of `BEST`.

- `citation("best2")` gives the package and Kruschke (2013).

- The vignettes and the README are Quarto documents (`.qmd`), built with
  the `quarto` vignette engine.

- Every method is attributed to the study it comes from. The README
  names the work behind each function and lists the full references;
  every help page that cites a work lists it under References; and each
  source file whose comments cite a work ends with its full reference.
  New attributions include the highest density interval from sorted
  draws (Chen & Shao, 1999), the bootstrap (Efron, 1979), the sup-t band
  (Montiel Olea & Plagborg-Møller, 2019), Pareto-smoothed leave-one-out
  (Vehtari et al., 2017, 2024), Kendall’s tau (Kendall, 1938) and the
  trimmed t of Yuen and Dixon (1973).

### Changes that came out of testing best2 against the truth

[`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)
describes how. Each of these gave wrong answers in data that people
have, so results can differ from those of earlier versions.

- The default prior on a difference is now 2.5 SDs of the outcome wide;
  it was 1 SD. With 5 to 20 rows per arm and a large true difference,
  the narrow one pulled the estimate toward zero, and the 95% interval
  missed the truth in up to 13% of the studies.
  [`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)
  shows both.
- Fixed: with covariates whose slopes differ between the arms, the
  interval was that of the effect on the units of the test. It left out
  the uncertainty about the mean of the covariates in their population
  (Lin, 2013, p. 307). With slopes of 0 and 2 and 200 rows per arm, the
  95% interval held the population effect in 82% of the tests. With
  equal slopes nothing changes.
- The warning about positive values that are not lognormal sees much
  more with few rows. It adds the test of Shapiro and Wilk (1965) on the
  logs to the test of the mean. With 100 rows from a Weibull
  distribution with shape 0.3, whose lognormal mean is wrong by orders
  of magnitude, it warned in 4% of the samples and now does in 81%.
- When
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  refuses values with many zeros it recommends the family for them:
  `"hurdle"` when the tail is so long that a comparison of means sees
  almost nothing and the values above zero are lognormal, and `"mean"`
  otherwise. The error has the name of that family in `cnd$family`.
- [`?best_aa`](https://jospablo777.github.io/best2/reference/best_aa.md)
  says what its p-values are about: the rows of the data, and no other
  sample of the metric.
- Fits with very few rows are sampled better: the center is now sampled
  relative to the current scale and not to a fixed one. With three rows
  per group the smallest effective sample size of 48 data sets went from
  208 to 990, and with the priors of `BEST` the share of fits with
  divergences from 100% to 17%. The posterior is the same.
- Fits with covariates are four to five times faster, and others up to
  twice: the likelihood is computed arm by arm, and the chains start at
  the least squares slopes. The example of
  [`?checkout`](https://jospablo777.github.io/best2/reference/checkout.md)
  with 1,600 rows went from 19 to 4 seconds on one core. The bins that
  stand for the rows of large tests are 100 and no longer 200; their
  error stays below 0.0004 standard errors.
- Comparisons of means and fits of lognormal and hurdle outcomes are
  about three times faster with thousands of rows: the normal likelihood
  needs only the mean, the count and the sum of squares of each group,
  so the fit takes one point per group and gives the same posterior.
- Fixed: with the classic priors, two nearly equal values in a group of
  three stopped
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  with “The sampler failed to start”.
- Fixed:
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  refused groups of two rows, saying that half of the rows had the same
  value.
- Fixed: a fit of one group with a distant reference was pulled to it.
  Ten values around 102 compared with 0 gave a center of 50.
- The centers of the t model now have the spread that the data support
  (Müller, 2013). With skewed values the model alone was too sure: the
  95% interval held the difference in 82% to 93% of the tests.
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  says when it widened an interval. Nothing changes for symmetric data.
- Large samples, from 10,000 to 10 million rows per group: the intervals
  hold the truth and shrink with the square root of the rows.
  [`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md)
  shows it next to the original `BEST`, whose interval collapses to
  nearly no width when one value holds more than half of a group, as
  zeros do in revenue.
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  refuses those data and names the family to use (Fernández & Steel,
  1999).
- Fixed: the sample ratio test of `best_check_data(unit = )` counted
  rows. A change that made people come back looked like a broken
  assignment. It counts units now, in each segment and among the
  triggered ones too, and the check by segment names the segment that
  explains the mismatch.
- New `best_fit(family = "mean")`: the difference in means for values of
  any shape, zeros included.
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  warns when the mean of a lognormal or hurdle fit is not the mean of
  the data. With amounts of another shape, such as many tiny ones, the
  model gave means more than three times too high.
- `family = "survival"` estimates the curves without assuming a shape
  (Hjort, 1990). Its constant hazard over 20 pieces was biased when the
  hazard rises, and with 5,000 units per arm the interval could miss the
  truth in 73% of the tests.
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  also warns when no unit of an arm was followed up to the `horizon`.
- Conversions: the prior on the mean of the log odds is centred at the
  pooled rate. Centred at 50%, it inflated the rates of rare events.
- [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  gives more careful probabilities of beating the cost, so its list of
  launches has fewer false ones. With 200 tests where most changes did
  nothing, lists asked for 10% held 20% to 32%. And
  [`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
  no longer overstates the total of such a program.
- `best_assumptions(fit, data = , cluster = )` tests whether the rows of
  one user, store or day resemble each other, and says how much wider
  the interval should be. With `data` it also compares the covariates of
  the arms.
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  judged the balance of the covariates by a fixed limit, which rang by
  chance in small samples; it now uses a test.
- [`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md)
  estimates the effect that stays with a model of how the first
  impression fades (Hohnhold et al., 2015). The average of the days that
  looked settled held the true lasting effect in 13% of the tests when
  the novelty halved every five days.
- Fixed: the guardrails of
  [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  took the priors of the main metric, in its units, and could not be
  0/1. They now use default priors and the binomial model for 0/1
  metrics; `best_guardrail(family = )` sets another.
- [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  and
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  take `family = "mean"`.
- Fixed: `best_sensitivity(method = "refit")` refitted a comparison of
  means as one of centers, and its priors “half” and “twice as wide”
  were not those of the default.
- `best_fit(family = "mean")` and
  [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
  warn when one arm is too small for values with a long tail. In a
  rollout to 10% of the users the small arm looked worse in 13% to 25%
  of the tests without a difference, instead of 5%.
- Fixed: `best_check(fit, data)` and the predictions with `newdata`
  failed for a fit of one group.
- [`posterior_predict()`](https://mc-stan.org/rstantools/reference/posterior_predict.html)
  and
  [`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md)
  refuse fits that compare means with a normal model, which doesn’t
  describe single values.
- Fixed: the status of a test warned of a drifting effect when the last
  three estimates moved in one direction, which half of the tests with a
  constant effect do. It now compares the rows that arrived between the
  looks and rings by chance in 1% of the tests.
- Fixed:
  [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  called its highest density intervals equal-tailed, and wrote “center”
  for fits that compare means. It also tells when the spread of the
  centers or of the counts was widened.
- Hints for skewed values and zeros point to `family = "mean"` first;
  they used to send to the lognormal families.
- [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  prints a table that names its interval and each metric; it is still a
  tibble. Ranks and pairs line up their numbers, and ranks have bars.
- Fixed:
  [`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
  stopped with an error when one estimate of a nonparametric program lay
  dozens of standard errors from the others.
- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  of a shrinkage result finds standard errors that are too large, such
  as SDs given by mistake (Efron, 2010, ch. 6).
- Fixed:
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  missed a value that repeats, such as zeros, in arms with fewer than
  1,000 rows.

### Fitting

- New `best_fit(pair = )` for the same units measured twice, twins or
  matched stores: it compares the differences within the pairs (Imbens &
  Rubin, 2015, ch. 10). On the television experiment of their table 10.1
  it gives the published effect, and the interval is about half as wide
  as without pairs.

- New
  [`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md):
  the effect on the people who took the treatment, when only part of
  those who were offered it did (Angrist et al., 1996). Comparing the
  people who used a feature with the rest is not an answer; in the
  published trial of the example it doubles the effect.

- New
  [`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md)
  compares stars, satisfaction and other ratings with their order alone
  (Cliff, 1993; Chechile, 2020), and its chart shows the share of each
  answer.
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  used to say “use an ordinal model” and leave it there.

- Covariates can be categories. A text or factor column, such as the
  device or the country, gets one slope per level except the most
  common; it used to be an error that asked for indicator columns.

- Fixed: a covariate whose name has a space stopped
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  with an obscure error.

- Fixed: a prediction for new rows with a missing covariate filled it
  with the mean of those new rows, and gave `NaN` for a single one. It
  now takes the mean of the data of the fit.

- `autoplot(type = "adjustment")` goes from the raw difference to the
  adjusted one, one step per covariate, with steps that do not depend on
  their order (Gelbach, 2016).
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  warns when the adjusted estimate lies outside the raw interval and
  names the covariate behind it.

- Fixed: charts of fits with covariates drew the raw outcome against a
  model of the adjusted outcome, so a good fit looked far too narrow.
  The `"predictive"`, `"groups"`, `"estimation"`, `"prior_predictive"`
  and Kruschke-style charts now draw the adjusted outcome and say so on
  the axis.
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  compares the adjusted outcome too, and runs its predictive statistics
  on fits with covariates, which it used to skip;
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  judges symmetry and tails after the adjustment.

- The labels of the exceedance chart no longer overlap when lower is
  better, also in the narrow panel of the overview, and dots shrink with
  the width given to
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- Fixed: the captions of dark charts called the white reference line
  black.

- The predictive chart keeps its axis on the central data and states how
  many dots lie beyond it, so one extreme value no longer squeezes the
  rest into a few columns.

- Conversions, counts and revenue with covariates compare means with a
  normal model. These fits no longer report `superiority` and `overlap`,
  draw charts of single values, or warn about the shape of the outcome,
  since that model describes the means only.

- Fixed: predictions of lognormal and hurdle fits came from a normal
  distribution, with negative values and no zeros.
  [`posterior_predict()`](https://mc-stan.org/rstantools/reference/posterior_predict.html),
  [`posterior_epred()`](https://mc-stan.org/rstantools/reference/posterior_epred.html)
  and
  [`log_lik()`](https://mc-stan.org/rstantools/reference/log_lik.html)
  now use each family’s own distribution, with the covariate slopes on
  the log scale, so `bayesplot` and `loo` read these fits correctly.

- `best_fit(family = "survival")` compares the time until an event, such
  as churn or a first purchase, when some units are still waiting (right
  censoring): a survival curve in each arm with an exact posterior,
  compared by the restricted mean survival time up to a `horizon` and by
  survival at the horizon (Royston & Parmar, 2013). Hazard ratios are
  left out: under heterogeneity they drift over time even for a constant
  effect (Koenker & Gu, 2026, p. 144).
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  adds a comparison of the arms’ censoring hazards and a Kaplan-Meier
  restricted mean; `autoplot(type = "survival")` draws the curves;
  [`vignette("retention")`](https://jospablo777.github.io/best2/articles/retention.md)
  walks through an example.

- [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  says when the posterior draws are exact; it used to describe a sampler
  run for conversions with independent priors too.

- `best_fit(family = "count")` compares mean counts per unit, such as
  orders or errors per user, with a negative binomial model: each arm
  has its own rate and dispersion, so counts may vary more than a
  Poisson model allows. `exposure` gives rates per session or per day.
  Rows are merged by distinct count, so a million rows per arm fit in
  under a second. The draws hold `rate_ratio`;
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  compares the dispersion and the share of zeros of each arm with the
  model, and
  [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
  works on the log rate ratio. When an arm’s counts vary more than the
  negative binomial allows, such as with a few heavy users, its interval
  uses the observed variance (the sandwich variance; Müller, 2013): in
  `validation/count-family.R` that took a mixture with heavy users from
  83% to 96% coverage. With covariates, counts take the linear
  adjustment CUPED uses, which holds whatever their distribution (Lin,
  2013): a negative binomial regression averaged over the covariates
  drifts from the arm means when its mean model is wrong.

- `best_fit(family = "hurdle", covariates = )` fits revenue per visit
  with the linear adjustment, as for conversions and counts; it used to
  refuse covariates.

- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  asks lognormal fits with covariates to confirm that the spread of the
  log outcome does not change with the covariates; when it grows, the
  means come out 3% to 4% low in `validation/lognormal-spread.R`.

- [`best_quality()`](https://jospablo777.github.io/best2/reference/best_quality.md)
  scores an experiment at its design, execution and decision from the
  plan, the fit and the decision: a plan fixed before the data, power
  for effects twice the ROPE limit, false ships, the arm sizes,
  convergence, a ROPE unchanged since the plan, and decisions taken once
  or at planned looks. `best_registry_add(quality = )` stores the score,
  so a program can follow its quality over time. A low-power alert at
  one week of runtime raised the share of well-powered tests by 10
  points at Booking.com (Mueller, 2024).

- [`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md)
  says whether it is worth collecting more data: the expected regret of
  deciding today, how much of it more rows would remove, and, given how
  many units the decision will reach, the number of extra rows that
  earns the most (Raiffa & Schlaifer, 1961; Feit & Berman, 2019).
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the curve.

- [`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md)
  says what a test, or a year of launches, brings in total. For one test
  it takes the difference per unit to the units it will reach, to money
  after the cost, and to the whole business (Deng & Hu, 2015), with the
  uncertainty of the effect and of how long it lasts. For a program it
  adds up the shrunken effects of the launches, over time, next to the
  sum of the raw estimates, which the winner’s curse makes too large.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws both. It warns when the outcome is skewed and the centers are
  not the means a total needs.

- More than two groups:
  [`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md)
  compares every arm with every other, with intervals for one pair and a
  band that holds all of them at once, and `pool = TRUE` pulls like arms
  toward each other, which takes the luck out of the winner (Gelman et
  al., 2012). `autoplot(type = "arms")` is a new chart of every
  treatment against the reference, and `"groups"`, `"estimation"`,
  `"overview"` and `"survival"` now draw any number of arms.
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  takes one `difference` per treatment and says how often the best one
  is picked. `best_plan(treatments = )` splits the error rate among the
  treatments and
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  ships the best of those that pass; a plan used with three or more arms
  used to fail with an obscure error. See
  [`vignette("many-groups")`](https://jospablo777.github.io/best2/articles/many-groups.md).

- Fixed:
  [`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md)
  and
  [`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md)
  failed with rare conversions, when a day or a segment had no event in
  either arm. They now pool the variance of each arm over the days for
  0/1 outcomes, which also keeps the rate of false alarms at its level.

- Fixed:
  [`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md)
  divided by the center of the group, and not by the reference value, in
  the lift of a fit with one group.

- [`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md)
  takes a schema and a table, `c("sales", "orders")`.

- [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
  reads the names of `allocation`; it used to take the shares in sorted
  order of the arms whatever their names.

- Conversion rates: the default prior on the mean log odds is centred at
  the pooled rate, with an SD of 2, as it was for counts. The old one,
  Normal(0, 1) as in Gronau et al. (2021), is centred on a rate of 50%
  and pulled rare rates up: by 18% with 20 conversions per arm and a
  rate of 0.1%. Results with hundreds of conversions don’t change. Use
  `best_priors(center = prior_normal(0, 1))` for the old prior.

- Fixed:
  [`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md)
  gave `NA`, and not `FALSE`, as its recommendation when no version of
  the metric passed, and
  [`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md)
  failed when nobody had seen one of the prices.

- [`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
  takes a fifth of the memory on large data, with the same results.

- [`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
  says which rows have no unit or no arm; one missing identifier used to
  stop it with an obscure error. It is eight times faster on millions of
  rows and keeps the type of the identifiers.

- Fixed:
  [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  appended rows to a file of an older version, which had fewer columns,
  under the wrong names. It now completes the old rows. Names such as
  “007” stay text.

- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md),
  [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  and
  [`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md)
  refuse data that are not those of the fit. They used to compare the
  fit with the wrong rows, or stop with an obscure error.

- [`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md)
  shows the effect by days since each unit’s first exposure, finds the
  day from which it no longer moves, and gives the effect that stays. It
  separates a first impression (novelty or aversion) from the long run
  (Hohnhold et al., 2015; Sadeghi et al., 2022), tests the days before
  the exposure, and warns when the change makes units leave.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the days.

- Long runs show a progress bar in the console, with the time left and
  the answer so far, such as the share of tests that decide “better”
  while
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  simulates. It stays out of scripts and reports. Turn it off with
  `options(best2.progress = FALSE)`.

- [`best_diagnose()`](https://jospablo777.github.io/best2/reference/best_diagnose.md)
  shows whether the sampler did its job: R-hat, bulk and tail effective
  sample sizes and Monte Carlo error of every parameter, divergences,
  treedepth, energy, and how much the limits of the interval would move
  with another seed (Vehtari et al., 2021; Betancourt, 2016, 2018).
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws rank histograms, traces, autocorrelation and the growth of the
  effective sample size.

- Fixed: a hurdle fit forgot the divergences of its two parts, and a
  conversion fit that did not converge gave no warning.

- [`best_switchback()`](https://jospablo777.github.io/best2/reference/best_switchback.md)
  plans an experiment where a whole market takes turns between two
  versions (Bojinov et al., 2023), with a mirror of every block at the
  same hour and weekday and a washout after each switch.
  [`best_blocks()`](https://jospablo777.github.io/best2/reference/best_switchback.md)
  turns the events into one difference per pair of blocks, ready for
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

- `autoplot(type = "centers")` draws each arm on its own, and
  `type = "overview"` works for every family, with rates as percentages.

- [`best_simulate()`](https://jospablo777.github.io/best2/reference/best_simulate.md)
  draws experiments whose truth is known, from nine kinds of outcome, to
  try an analysis or a plan before trusting it with real data.

- `best_check_data(outcome = )` compares the units that never reached
  the change. They must look like an A/A test; a difference among them
  means that the trigger or the logging is wrong (Machmouchi & Gupta,
  2021).

- [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
  tests the denominators of the arms and says when they differ, since
  the ratio can then move on its own (Machmouchi & Gupta, 2021).

- [`best_price()`](https://jospablo777.github.io/best2/reference/best_price.md)
  reads a price test: the share who buy at each tested price, the profit
  per visitor after a unit cost, the probability that each price earns
  the most and the profit given up by choosing it. The share who buy is
  made to fall with the price (Dunson & Neelon, 2003), which lowers its
  error in small tests (`validation/price-tests.R`), and the result says
  how much an untested price between two others could earn at most
  (Koenker & Gu, 2026, sec. 10.1.1).
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the demand curve and the profit.

- Every assumption of
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  that can fail now says what to do about it; nine did not. The row on
  the spread of counts still said that intervals rest on the model’s
  variance, though they use the observed one where it is larger.

- Fixed: the 95% intervals of `best_shrink(effects = "nonparametric")`
  were too narrow when true effects vary smoothly. They held 80% to 87%
  of the true effects, because the kernel that smooths the fitted points
  was too narrow. The intervals now come from the smooth estimate of
  Efron (2016) and hold 94.7% to 100% across six shapes of effects
  (`validation/shrink-intervals.R`). Shrunken estimates, probabilities
  and launches do not change.

- `best_shrink(df = )` takes the degrees of freedom of each standard
  error. A small test can look precise by luck; its estimate now gets
  the t likelihood that allows for it (Koenker & Gu, 2026, sec. 6.3).
  `pool_se = TRUE` also lets tests of the same outcome share information
  on its spread (Smyth, 2004). With 3 rows per arm the squared error of
  the shrunken estimates was 34% above that of a fit that knows the true
  standard errors; `df` brought it to 10% and pooling to less than 1%
  (`validation/small-tests.R`).

- [`best_calibrate()`](https://jospablo777.github.io/best2/reference/best_calibrate.md)
  checks the predictions of
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  against follow-up measurements, such as holdbacks after launch, and
  widens or narrows every predictive interval so the follow-ups fall
  inside at the stated level: split-sample conformal calibration
  (Koenker & Gu, 2026, sec. 11.6; Romano et al., 2019). It repairs
  intervals made too narrow by standard errors that are too small, and
  leaves good ones almost as they are.

- [`best_check_interaction()`](https://jospablo777.github.io/best2/reference/best_check_interaction.md)
  checks whether a concurrent test changes this test’s effect: the
  effect in each arm of the other test, Cochran’s Q across them,
  Benjamini-Hochberg across outcomes, a separate flag for significant
  effects in opposite directions, and a test that the two assignments
  are independent. Microsoft found such interactions in 1 of 50,000
  pairs of tests and metrics in one product and none in three others
  (Jeng, 2023).

- Fixed:
  [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  divided the log-scale effect prior of lognormal and hurdle fits out of
  a difference in outcome units. Only the Student-t prior sits on the
  difference, so only it is divided out.

- Fixed: `best_sensitivity(method = "refit")` tried the classic priors
  on conversion fits, which refuse them, and refitted lognormal and
  hurdle fits as Student-t fits. Each family now gets alternatives on
  its own scale.

- [`best_surrogate_index()`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md)
  predicts a long-term outcome from short-term ones learned on
  historical data, so a test can estimate an effect on, for example, a
  year of revenue from its first weeks (Athey et al., 2019); the help
  states the two assumptions this rests on.

- [`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md)
  writes the query that aggregates a table in the database to counts per
  arm and value (or successes and trials for conversions), so only
  counts reach R; `best_fit(weights = )` fits them.

- `best_fit(weights = )` takes a column of counts, for tables aggregated
  by value in a database: each row stands for that many units.

- Fixed: chains that never moved passed the convergence check, because
  their R-hat can’t be computed and was left out. A parameter that stays
  constant (other than a fixed `nu`) now fails the check.

- Fixed: with covariates in the model, the sampler was scaled by the raw
  spread of each arm; a covariate that explains most of the outcome left
  it slow or stuck. It is now scaled by the residual spread, and a
  covariate that predicts the outcome exactly is an error that says so.

- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  fits the Student-t model of Kruschke (2013) to two or more arms. The
  effect is treatment minus reference, in outcome units.

- Large data are reduced to weighted points: 10^6 rows per arm fit in
  about two seconds, and the fit object stays under 1 MB. Each arm is
  sorted once, and the data checks, robust estimates, stored quantiles
  and compression read that copy.

- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  refuses an arm where one value holds 45% of the rows or more (90% of
  nu / (1 + nu) for the smallest nu of the prior). There the t
  likelihood has no maximum and the scale collapses onto that value.

- Covariates get one slope per arm, centred at the mean over all arms
  (Lin, 2013). Above 1,000 rows per arm the slopes are estimated first
  by least squares (Deng et al., 2013).
  `missing_covariate = "indicator"` keeps rows with missing covariate
  values.

- New arguments `rope`, `better` and `allocation` (sample ratio mismatch
  check). `seed = NULL` stores the drawn seed in the fit.

- [`best_sampler()`](https://jospablo777.github.io/best2/reference/best_sampler.md)
  holds the sampler settings. `cores = "auto"` runs chains in parallel
  when the data are large enough to gain from it.

- Convergence is checked with rank-normalized R-hat below 1.01 and bulk
  and tail effective sample sizes of at least 400 (Vehtari et al.,
  2021). Warnings name the quantity that failed and the fix.

- Input errors are raised before sampling, with a class for each
  problem. Checks report ordinal outcomes, point masses at the edge of
  the range, ties and sample ratio mismatch.

### Families

- Lognormal fits take covariates: the slopes are on the log scale, and
  each arm’s mean is averaged over the covariates of all units, so the
  difference stays a difference in means over the test’s population.
- Conversions take covariates:
  `best_fit(family = "binomial", covariates = )` fits a normal model of
  the 0/1 outcome with a slope per arm, the linear adjustment CUPED
  applies to conversion metrics, which estimates the difference in
  proportions in large tests (Lin, 2013).
- `best_fit(family = "binomial")` compares conversion rates with the
  logistic model of Gronau et al. (2021): with two arms, the log odds
  are their mean minus and plus half the log odds ratio. It accepts 0/1
  or logical rows, or counts with `trials`, and fits on the counts, so
  the time does not grow with the rows. The prior is set on the log odds
  ratio. The Gronau et al. Appendix D example is reproduced to two
  decimals. `preset = "independent"` gives uniform priors on each rate
  and exact beta draws without sampling.
- A 0/1 or logical outcome with the default family is an error that
  points to the binomial family. Effects gain the odds ratio for
  conversions, and superiority and overlap are computed exactly for two
  Bernoulli arms.
- `best_fit(family = "lognormal")` fits a normal model to the log of a
  positive outcome and compares the arm means, exp(mu + sigma^2 / 2), in
  outcome units. The draws keep the log-scale parameters and the ratio
  of medians.
- `best_fit(family = "hurdle")` models outcomes with many zeros, such as
  revenue per visitor, in two parts: the share above zero (binomial)
  times the lognormal mean of the positive values. The draws keep both
  parts.
- An outcome whose point mass is at zero with positive values above it
  now gets a hint to use the hurdle family.
- [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  and
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  take `family = "binomial"`;
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  simulates conversions from `rate`.
- Checks, assumptions, reports and charts know the families. Charts that
  need the t model (such as `"groups"`, `"predictive"`, `"shift"` and
  `"pit"`) give an error that lists the charts available for the family.

### Reading a fit

- [`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
  ranks the arms of a test with several arms: the probability that each
  is the best, its expected rank (Laird & Louis, 1989), the probability
  that it is within the ROPE of the best, and a heatmap of the pairwise
  probabilities. With `fdr` or `capacity`, it selects the arms that beat
  the reference by more than the ROPE under a false discovery rate and a
  limit on how many (Koenker & Gu, 2026, prop. 7.4).
- [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md)
  compares ratio metrics, such as revenue per session, from one row per
  randomized unit with the unit’s sums, with the delta-method variance
  of Deng et al. (2018, eq. 6), the relative lift, and a decision by the
  ROPE rule.
- [`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md)
  gives the difference between the arms at each decile, from the data
  (Harrell-Davis deciles, pointwise intervals and a simultaneous sup-t
  band) and as the t model implies, and flags deciles where the two
  disagree (Rousselet et al., 2017).
- `best_estimate(fit, overstate = )` gives one number to plan with when
  overstating the benefit costs more than understating it: the posterior
  quantile at 1 / (1 + overstate) on the side of the benefit (Koenker &
  Gu, 2026, sec. 2.1.1).
- `best_decide(cost_ratio = )` states how many times worse a wrong
  decision is than no decision, and sets the threshold to k / (1 + k)
  (Koenker & Gu, 2026, sec. 7.1); `cost_ratio = 19` is the default
  threshold of 0.95.
- [`print()`](https://rdrr.io/r/base/print.html) shows the estimate, its
  interval and the probabilities inside and outside the ROPE. Printed
  digits follow the interval and the Monte Carlo error.
- [`tidy()`](https://generics.r-lib.org/reference/tidy.html) and
  [`glance()`](https://generics.r-lib.org/reference/glance.html) use
  broom column names and add R-hat and effective sample sizes.
- [`posterior_predict()`](https://mc-stan.org/rstantools/reference/posterior_predict.html),
  [`posterior_epred()`](https://mc-stan.org/rstantools/reference/posterior_epred.html),
  [`log_lik()`](https://mc-stan.org/rstantools/reference/log_lik.html)
  and
  [`prior_summary()`](https://mc-stan.org/rstantools/reference/prior_summary.html)
  methods work with `bayesplot` and `loo`.
- [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
  sets the default or classic priors, a prior on the effect in outcome
  units, and the prior on the degrees of freedom.
- [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  and
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  summarize the effect.
- [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the effect, a quantile dotplot, exceedance probabilities and the
  fitted groups.

### Checks and reporting

- [`best_check_overlap()`](https://jospablo777.github.io/best2/reference/best_check_overlap.md)
  checks whether two tests running on the same users interact: the
  change in one test’s effect between the arms of the other, with HC2
  standard errors (MacKinnon & White, 1985).
- [`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md)
  tests for interference between units by comparing the estimate of a
  half randomized by unit with that of a half randomized by cluster, the
  design of Saveski et al. (2017).
- [`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
  turns event data into one row per randomized unit, with each outcome
  summed and the rows counted, ready for
  [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  or, as numerator and denominator, for
  [`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md);
  a unit found in two arms is an error.
- `best_report(plan = )` adds a paragraph on the plan the test followed:
  when it was fixed and its hash, the ROPE, the size and the looks,
  whether the data reached the planned size, and the plan’s simulated
  rates of shipping at the ROPE limit and at twice the limit.
- [`best_check_stability()`](https://jospablo777.github.io/best2/reference/best_check_stability.md)
  estimates the difference in each day or week of a test and checks that
  the periods agree (Cochran’s Q and I^2), that the difference does not
  drift (Kendall’s tau), and that the two halves match; a fading effect
  points to novelty.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the periods.
- [`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
  runs the checks that come before any analysis: the sample ratio over
  all arms with observed and expected counts, by segment and by day with
  Benjamini-Hochberg adjustment (Fabijan et al., 2019), units found in
  more than one arm or with repeated rows, and the balance of covariates
  measured before assignment. With `trigger`, it checks that the share
  of units reaching the changed part of the product is the same in every
  arm, and the sample ratio among the triggered units.
- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  of a
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result tests the corpus from the data: its size, whether it was
  filtered on significance (the share of significant estimates against
  what the fitted distribution expects), and, given `shipped`,
  `program`, `time` or `metric`, whether it holds winners only, pools
  programs that differ, has drifted, or mixes metrics. Each of these can
  keep an empirical Bayes prior from being calibrated (Schultzberg &
  Frånberg, 2026).
- [`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md)
  tries the usual fixes of a heavy-tailed metric on historical data
  (caps at the 99.9th, 99th and 95th percentiles of all rows, and a log
  scale), checks each with simulated A/A tests, reports the rows each
  needs for the same relative lift and how far it moves the mean, and
  recommends the least aggressive version that passes, with the cap to
  fix in the plan. On revenue with 90% zeros, the cap at the 99.9th
  percentile passed where the raw metric failed and needed a third of
  the rows. With `n`, each version also gets its minimum detectable
  effect at that size (Kohavi et al., 2022, eq. 1).
- The monitoring timeline draws nested 50%, 80% and 95% intervals at
  each look, with the same thickness legend as the effect chart, and
  writes the action of each look above it (Koenker & Gu, 2026, sec. 6.4,
  fan plots).
- At an interim look,
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  says how the test is likely to end at the planned size, and points out
  when a decision is unlikely, where stopping for futility adds no false
  positives.
- [`best_registry_add()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  and
  [`best_registry_read()`](https://jospablo777.github.io/best2/reference/best_registry_add.md)
  keep every test’s result in a CSV file, one row per contrast, with the
  estimate and standard error freed of the fit’s prior, ready for
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md).
  Keeping the nulls and the losers too is what makes a prior from past
  tests honest.
- `autoplot(shrink, type = "compare", other = )` plots the shrunken
  estimates of two fits of the same experiments against each other, to
  see where the choice of distribution changes the answer (Koenker & Gu,
  2026, Fig. 4.6).
- [`best_threshold_sweep()`](https://jospablo777.github.io/best2/reference/best_threshold_sweep.md)
  shows, for a set of past tests fitted by
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md),
  how the launch bar trades the number of launches and their expected
  total gain against the share expected to be false (Koenker & Gu, 2026,
  pp. 119-121), with a chart in two panels.
- `best_power(difference = prior_normal(...))` takes a design prior for
  the true difference: each simulated test draws its own, and the shares
  are the assurance, the chance of each decision averaged over what is
  believed about the effect (O’Hagan et al., 2005). The design prior is
  separate from the analysis prior of the fits.
- [`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md)
  gives the probability that the analysis at the planned size will
  decide better, worse, equivalent or nothing, from an interim fit: the
  predictive probability of success of Zaidi et al. (2025), in closed
  form under their normal model. A low chance of any decision supports
  stopping for futility.
- `best_plan(cap = )` fixes the limits the outcome is capped at, as
  numbers or from
  [`best_metric()`](https://jospablo777.github.io/best2/reference/best_metric.md);
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  caps every row at each look and the baseline is capped the same way.
- [`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
  runs simulated A/A tests on historical data: random splits of the same
  rows, checked for a false positive rate at `alpha` and uniform
  p-values, and names the cause of a failure it finds in the data (one
  or two dominant values, rare events), as Microsoft and Twitch do
  before experiments (Mitchell et al., 2020; Sherman & Singh, 2021).
  `method = "model"` applies best2’s own fit and decision to each split.
- [`best_frequentist()`](https://jospablo777.github.io/best2/reference/best_frequentist.md)
  lays classical results next to the posterior: Welch’s and Yuen’s
  tests, two one-sided tests against the ROPE, two proportions for
  conversions, Lin’s regression and Yuen’s test on the CUPED-adjusted
  outcome with covariates, and the one-sample versions. The CUPED
  outcome uses each arm’s own slopes, as the t model does, because one
  pooled slope can be less precise than no adjustment when the arms
  differ in size (Lin, 2013, sec. 4.2). With more than two arms,
  covariates are centred at their mean over all arms; centring at the
  mean of the two compared arms gave 26% false positives at the 5% level
  in a simulation with unequal slopes (Zhang et al., 2026, sec. 6). The
  print says what each row estimates: centers (Bayesian, Yuen) or means
  (Welch, Lin). Read them as a second view of the same data, and as a
  fallback when the Bayesian fit can’t be trusted. Each test matches its
  reference implementation (t.test(), prop.test(), WRS2::yuen()).
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  adds a frequentist agreement check: a gap of more than 1 standard
  error, or an interval width ratio outside 0.67 to 1.5, points to a
  prior that dominates, a model that misses the data or a sampler
  problem. The limits lie beyond the 99th percentiles of the package’s
  simulations.
- [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  runs the convergence, centers-and-means, sample ratio, predictive
  statistics, prior sensitivity, influence (Pareto k), empirical
  superiority and covariate balance checks, each with a status and a
  sentence.
- [`best_sensitivity()`](https://jospablo777.github.io/best2/reference/best_sensitivity.md)
  measures prior and likelihood sensitivity by power-scaling
  (`priorsense`), or refits under other priors in parallel with
  `future.apply`.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  of a refit draws the difference under each prior.
- [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  writes the paragraphs the Bayesian analysis reporting guidelines ask
  for, with the decision, the sensitivity and the checks when given, and
  the references it cites.
- New charts: `"prior_predictive"` (data the priors expect), `"shift"`
  (difference at each decile against the model) and `"pit"` (LOO-PIT
  ECDF with simultaneous bands).
- Charts use the first installed of Inter, IBM Plex Sans, Source Sans 3,
  Roboto, Avenir Next, Segoe UI, Helvetica Neue, Noto Sans and Arial, or
  the family in `options(best2.font = )`. The family is registered for
  the PDF and PostScript devices, so
  [`ggsave()`](https://ggplot2.tidyverse.org/reference/ggsave.html)
  works with every device.
- New vignettes:
  [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md),
  [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md)
  and
  [`vignette("migrating-from-best")`](https://jospablo777.github.io/best2/articles/migrating-from-best.md).
  Validation summaries ship in `inst/validation/`.

### A/B tests

- [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  returns `"invalid"` when the arm sizes failed the sample ratio check,
  since a broken assignment biases every estimate (Fabijan et al.,
  2019); `ignore_srm = TRUE` overrides it once the cause is known.
- `best_decide(planned_n = )` warns when the smaller arm holds less than
  90% of the planned size: an early look under a rule meant for one
  analysis.
- `best_decide(history = )` takes a
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result from past tests and adds `p_as_large`, the share of the effects
  past tests predict that are at least as large as this one; below 1%
  the print asks to check the implementation, the logging and the sample
  ratio before acting (Kohavi et al., 2022, sec. 3).
- [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  warns when the same experiment was decided before with fewer rows in
  the session: deciding again as data arrive is peeking, and a
  flat-prior rule P(B \> A) \> 0.95 checked after every pair of rows
  declared 45% of changes with no effect as wins (Schultzberg &
  Frånberg, 2026, table 2). The print says whether the error rates of a
  single analysis still hold. `options(best2.peeking = FALSE)` turns the
  check off.
- With covariates, the print of a fit says what they bought: the share
  of the outcome variance they explain, the variance of the difference
  against no adjustment, and the effective traffic multiplier (Deng et
  al., 2013; Lin, 2013). When adjustment moves the estimate by more than
  its SD, a line says why.
  [`glance()`](https://generics.r-lib.org/reference/glance.html) gains
  `variance_ratio`.
- [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  says when the reference center is below 5% of the spread, where the
  lift in percent swings with small changes.
- `best_looks(type = "bayes_factor")` plans looks at any time: it ships
  when the Bayes factor of an effect beyond the ROPE limit against one
  exactly at the limit passes 1 / alpha per side, and stops for harm by
  the same rule on the other side, so false ships at the limit stay
  below alpha / 2 however often the data are checked (Ville’s
  inequality). In the checkout example it shipped 0.5% of tests at the
  ROPE limit and 22% at twice the limit, against 2.5% and 51% for
  O’Brien-Fleming with ten looks: the guarantee costs power.
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  reports both Bayes factors.
- [`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md)
  decides from several metrics with the rule of Schultzberg, Ankargren
  and Frånberg (2024): ship when a success metric is better by more than
  its ROPE, with the success metrics sharing `alpha`, and every
  guardrail is no worse than its margin, at `alpha` without correction.
  The print gives the power to plan each metric for,
  `1 - beta / (G + 1)` with G guardrails, so the decision keeps its
  power.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws each metric’s interval against its limit, turned so that right
  is better.
- [`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md)
  gives the Bayes factor of an effect against no effect, with a proper
  prior on the effect: stopping the first time it exceeds 1 / alpha
  keeps false positives below alpha under any schedule of looks (Ville’s
  inequality; Schultzberg & Frånberg, 2026, sec. 3.2.1). The likelihood
  comes from the fit’s draws with its prior divided out; classic priors
  are refused (Lindley, 1957).
- [`best_false_positive_risk()`](https://jospablo777.github.io/best2/reference/best_false_positive_risk.md)
  gives the probability that a significant win is a false positive, from
  the level, the power and the share of ideas that work (Kohavi et al.,
  2022): about 22% at a success rate of 10%.
- [`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md)
  gives the power, the Type S error rate and the exaggeration ratio of a
  test for a plausible true difference (Gelman & Carlin, 2014), and
  [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  reports both errors from its simulations: how often decisive tests
  point the wrong way and how much the estimates of winners overstate
  the true difference.
- CUPED in planning: `best_plan(covariates = , correlation = )` fixes
  the covariates every look adjusts for and counts the gain in the
  operating characteristics, an SD reduced by sqrt(1 - correlation^2)
  (Deng et al., 2013).
  [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  adjusts each look for the planned covariates.
  `best_power(correlation = )` simulates a covariate with that
  correlation and analyses each experiment adjusted for it.
- Shrinkage: `best_shrink(effects = "nonparametric")` fits the
  distribution of true effects without assuming its shape (Kiefer &
  Wolfowitz, 1956; Koenker & Gu, 2026), `fdr =` launches the longest
  list within a target share of false launches, the print reports the
  estimated share of false launches, and
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  adds the `"curve"` and `"population"` charts. The print shows the
  expected total gain of the launch list, from the shrunken estimates,
  next to the larger total the raw estimates claim.
  [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  asks to confirm that the experiments include those that did not ship
  and are recent, and that one metric is pooled at a time.
  `robust_intervals = TRUE` adds the robust empirical Bayes confidence
  intervals of Armstrong, Kolesar and Plagborg-Moller (2022), which keep
  95% average coverage for any distribution of effects with the
  estimated spread; their critical values match the ebci package.
- [`best_rope()`](https://jospablo777.github.io/best2/reference/best_rope.md)
  turns costs, margins, past experiments and the baseline spread into
  candidate ROPEs, each with its meaning and the rows per arm needed
  before equivalence can be decided.
- [`best_looks()`](https://jospablo777.github.io/best2/reference/best_looks.md)
  computes boundaries for interim looks from O’Brien-Fleming, Pocock or
  linear spending functions (Lan & DeMets, 1983), or Pocock’s constant
  boundary. It reproduces Table 1 of Pocock (1977) to four decimals.
- [`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
  fixes the ROPE, size, looks, guardrails
  ([`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md)),
  priors, scale and seed before the data, and reports how often the plan
  ships, stops or ends undecided.
- [`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
  applies a plan at each look: it tests the arm shares, refits with the
  scale fixed by the plan, and returns an action with an explanation and
  the history of all looks.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws the timeline.
- [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  gives the chance of each decision, from a difference or a pilot fit,
  with or without a plan, with highest density intervals.
- [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  fits a t distribution of true effects across past experiments and
  gives shrunken estimates and a launch rule (Azevedo et al., 2019),
  with forest and shrinkage charts.
- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  lists the assumptions of a fit, plan, look or shrinkage result, checks
  those the object can show and marks the rest to confirm.
- [`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
  gains `scaling`, so repeated fits of one experiment keep the scale of
  their priors.
- [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
  follows a test from the ROPE to the decision.

### Priors made plain

- Printing priors says what they believe in words, and in outcome units
  with `print(priors, scale = )`: the range that holds 95% of the prior
  on the difference, the spread of each arm, and the share of the prior
  on heavy tails and on nearly normal data.
- [`best_prior_guide()`](https://jospablo777.github.io/best2/reference/best_prior_guide.md)
  lists the sensible priors for an analysis or a plan (default,
  plausible range, past experiments, skeptical, classic), with what each
  believes, when to use it and what it costs, and marks the recommended
  one.
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  draws them together;
  [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
  of
  [`best_priors()`](https://jospablo777.github.io/best2/reference/best_priors.md)
  draws one with the ROPE.
- [`prior_student_t()`](https://jospablo777.github.io/best2/reference/prior_distributions.md)
  gives a heavy-tailed prior on the effect.
  [`prior_from_beliefs()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  builds a prior from a best guess and a surprise threshold, in outcome
  units or percent, and
  [`prior_from_quantiles()`](https://jospablo777.github.io/best2/reference/prior_from_beliefs.md)
  from stated quantiles (Gronau et al., 2021).
- [`prior_mixture()`](https://jospablo777.github.io/best2/reference/prior_mixture.md)
  mixes an informative prior with the default, and
  [`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md)
  turns a
  [`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
  result into a robust prior for the next test: the predictive
  distribution of a new effect mixed with 20% of the default (Schmidli
  et al., 2014).
  [`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
  reports how much weight the informative part keeps after the data, and
  warns on conflict.
- Every prior reports how many rows per arm of data it counts as (Morita
  et al., 2008); the default counts as about 2.
- [`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
  of a plan warns when the prior on the difference is not centred at no
  difference.
- [`best_report()`](https://jospablo777.github.io/best2/reference/best_report.md)
  says when the analyst chose the prior on the difference.
- [`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md)
  explains priors for readers new to Bayesian methods.

### Output

- `best_style(width = 3.5)` fits a chart to one column of a paper or a
  phone: titles and subtitles wrap to the width, measured in the chart’s
  font, and the text shrinks with it. At 3.5 inches the default layout
  cuts titles off.
- Fixed: the label of your ROPE in `autoplot(type = "rope")` was cut off
  when the ROPE lay near the right edge of the chart.
- [`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md)
  flattens a fit and its decision into one row per contrast, or JSON,
  for dashboards and scheduled jobs.
- Fits report the 95% highest density interval (HDI) of Kruschke (2013)
  by default, and every print, chart title and legend names it (“95%
  HDI”). `options(best2.interval = "eti")` switches to equal-tailed
  intervals, named “95% ETI”.
  [`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
  follows the option.
- The effect chart draws 50%, 80% and 95% intervals as bars of
  decreasing thickness and the median as a dot, with a legend under the
  chart that names each one.
- The arms keep one pair of colours in light and dark mode, checked for
  contrast and colour blindness on white and near-black pages.
  `best_style(background = "transparent")` draws charts without a
  background, for pages of any colour. The README shows each chart in
  the version that matches the reader’s light or dark theme.
- Console output uses colour with a symbol and a word for each meaning:
  green for good or done, amber for warnings, red for harm and errors,
  blue for what you must confirm, grey for details. Colour turns off
  where it isn’t supported.
- [`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
  and `best_sensitivity(method = "refit")` no longer hang with a
  parallel
  [`future::plan()`](https://future.futureverse.org/reference/plan.html):
  fits in parallel workers sample on one core. Results are the same in
  parallel and in sequence.
- `best_monitor(sampler = )` reruns a look that returned `"retry"` with
  more draws; a retried look is replaced on the same data and kept once
  new rows arrive.
