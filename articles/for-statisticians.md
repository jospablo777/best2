# For statisticians: the evidence, question by question

This article collects what a methodologist needs to judge best2. Each
section states a question, names the study that answers it, and gives
its numbers. The numbers are read from the stored results when the
article is built. A number in parentheses is the Monte Carlo standard
error (MCSE) of the value before it ([Morris et al.
2019](#ref-morris2019), Table 6). Percentages carry their MCSE in
points.

The scripts are in
[`validation/`](https://github.com/jospablo777/best2/tree/main/validation).
Each one states its aims, data, estimands, methods, performance measures
and number of experiments in the structure of Morris et al.
([2019](#ref-morris2019)). The limits that a result must respect were
committed before the study ran; a test of the package compares both
dates, the commit of the code with the commit of each result, and the
MD5 sum of each file with the one that the run recorded. `manifest.csv`
has the command, commit, versions and minutes of every result.

## Every limit and its verdict

The table has the range of each result over the cells of its study. A
result passes when it is inside its limits, or outside by less than two
MCSEs. Section 5 of
[`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)
has the claims of every function.

| Study | Result | Lowest | Highest | Limits | Passed |
|:---|:---|---:|---:|---:|:---|
| `inference.R` | coverage | 0.938 | 0.966 | 0.925 to 0.975 | yes |
| `inference.R` | wrong ships | 0.0275 | 0.056 | 0 to 0.075 | yes |
| `inference.R` | bias over SE | -0.0762 | 0.0163 | -0.1 to 0.1 | yes |
| `inference.R` | posterior SD over SE | 0.977 | 1.1 | 0.9 to 1.1 | yes |
| `inference.R` | intervals below the truth | 0.0205 | 0.054 | 0.0125 to 0.0375 | no, 1 of 15 |
| `inference.R` | intervals above the truth | 0.0085 | 0.0275 | 0.0125 to 0.0375 | yes |
| `inference.R` | share of fits that converge | 1 | 1 | 0.99 to 1 | yes |
| `inference.R` | coverage of the wrong model | 0.0345 | 0.0345 | 0 to 0.5 | yes |
| `sbc.R` | corrected p-value, after any repetition | 0.118 | 1 | 0.05 to 1 | yes |
| `sbc.R` | corrected p-value, negative controls | 0 | 0 | 0 to 0.05 | yes |
| `small-samples.R` | coverage from 3 rows on | 0.944 | 0.996 | 0.925 to 1 | yes |
| `one-group.R` | coverage from 3 rows on | 0.929 | 0.961 | 0.925 to 1 | yes |
| `population.R` | coverage over effects | 0.949 | 0.996 | 0.925 to 0.975 | no, 7 of 20 |
| `monitoring.R` | ships at the limit, plans | 0.0077 | 0.0263 | 0 to 0.0375 | yes |
| `monitoring.R` | the same, rule for one look read daily | 0.213 | 0.235 | 0.1 to 1 | yes |
| `rope.R` | wrong ships | 0.0215 | 0.0455 | 0 to 0.075 | yes |
| `stability.R` | message on the threshold | 0.945 | 0.945 | 0.9 to 1 | yes |
| `stability.R` | change of decision without a message | 0 | 0.00102 | 0 to 0.01 | yes |
| `multiplicity.R` | family-wise rate | 0.0175 | 0.049 | 0 to 0.075 | yes |
| `dependence.R` | coverage, one row per user | 0.94 | 0.968 | 0.925 to 0.975 | yes |
| `dependence.R` | false warnings | 0 | 0.042 | 0 to 0.075 | yes |
| `dependence.R` | warnings with a strong dependence | 0.973 | 1 | 0.9 to 1 | yes |
| `adjustment.R` | coverage where no warning comes | 0.934 | 0.966 | 0.925 to 0.975 | yes |
| `adjustment.R` | bias over SE | -0.132 | 0.109 | -0.1 to 0.1 | yes |
| `adjustment.R` | width with a useless covariate | 0.993 | 1.01 | 0 to 1.05 | yes |
| `large-covariates.R` | coverage, arms that differ in the covariate | 0.942 | 0.964 | 0.925 to 0.975 | yes |
| `large-samples.R` | coverage | 0.935 | 0.964 | 0.925 to 0.975 | yes |
| `large-samples.R` | posterior SD over SE | 0.946 | 1.03 | 0.9 to 1.1 | yes |
| `large-samples.R` | bias over SE | -0.0841 | 0.0586 | -0.1 to 0.1 | yes |
| `large-samples.R` | share of fits that converge | 1 | 1 | 0.99 to 1 | yes |
| `large-samples.R` | width over the one of theory | 0.945 | 1.02 | 0.9 to 1.1 | yes |
| `large-samples.R` | error of the bins, in SEs | -0.0000587 | 0.000101 | -0.01 to 0.01 | yes |
| `large-samples.R` | coverage, the model of BEST with skewed data | 0.82 | 0.83 | 0 to 0.925 | yes |
| `bias.R` | coverage, the bias counted | 0.934 | 1 | 0.925 to 1 | yes |
| `prior-conflict.R` | false alarms, the prior is right | 0 | 0.015 | 0 to 0.02 | yes |
| `prior-conflict.R` | a wrong prior found, 20 rows or more | 0.995 | 1 | 0.95 to 1 | yes |
| `prior-removed.R` | coverage, the estimate without a chosen prior | 0.928 | 0.978 | 0.925 to 0.975 | yes |
| `prior-removed.R` | its bias toward that prior, over its SD | -0.112 | 0.129 | -0.1 to 0.1 | yes |
| `prior-removed.R` | coverage of the fit, a chosen prior that is right | 0.939 | 0.956 | 0.925 to 0.975 | yes |
| `prior-removed.R` | RMS error of the log Bayes factor of two rates | 0.0673 | 0.157 | 0 to 0.3 | yes |
| `prior-removed.R` | promised less real chance of a decision | -0.0111 | 0.000447 | -0.03 to 0.03 | yes |
| `frequentist-agreement.R` | false alarms of the classical comparison | 0 | 0.0025 | 0 to 0.02 | yes |
| `frequentist-agreement.R` | a wrong prior named by it, 8 rows or more | 1 | 1 | 0.95 to 1 | yes |
| `frequentist-agreement-families.R` | its false alarms in the other models | 0 | 0.0075 | 0 to 0.02 | yes |
| `frequentist-agreement-families.R` | a wrong prior named by it in them | 0.998 | 1 | 0.95 to 1 | yes |
| `expected-value.R` | gain over the ROPE rule, right prior | 1 | 1.75 | 1 to Inf | yes |
| `expected-value.R` | stated over realised regret, right prior | 0.985 | 1 | 0.95 to 1.05 | yes |
| `group-sizes.R` | false alarms, one look | 0.00084 | 0.00108 | 0 to 0.0015 | yes |
| `group-sizes.R` | false alarms, 20 looks | 0.00725 | 0.00755 | 0 to 0.02 | yes |
| `sampler.R` | fits that fail | 0 | 0.001 | 0 to 0.01 | yes |
| `zeros.R` | false positives, default route | 0.015 | 0.0605 | 0.025 to 0.075 | no, 1 of 12 |
| `zeros.R` | power lost, default route | 0 | 0.036 | 0 to 0.1 | yes |
| `matched-rates.R` | paired width over unpaired | 0.536 | 1 | 0 to 1.03 | yes |
| `matched-rates.R` | coverage, fewer than 10 units that differ | 0.936 | 1 | 0.925 to 1 | yes |
| `matched-rates.R` | misses below, fewer than 10 units that differ | 0 | 0.0355 | 0 to 0.0375 | yes |
| `matched-rates.R` | misses above, fewer than 10 units that differ | 0 | 0.031 | 0 to 0.0375 | yes |
| `matched-rates.R` | posterior SD over SE, fewer than 10 units that differ | 1.06 | 2.1 | 0.9 to 2.5 | yes |
| `count-exposure.R` | coverage, the same rate at every exposure | 0.922 | 0.962 | 0.925 to 0.975 | yes |
| `count-exposure.R` | false alarms of the rate and the exposure | 0 | 0.031 | 0 to 0.05 | yes |
| `count-exposure.R` | rates that fall with the exposure, detected | 0.939 | 1 | 0.9 to 1 | yes |
| `time-order.R` | false alarms of the order in time | 0 | 0.028 | 0 to 0.05 | yes |
| `time-order.R` | autocorrelation of 0.6 in 144 months, detected | 0.947 | 0.947 | 0.85 to 1 | yes |
| `time-order.R` | false alarms of the trend | 0.003 | 0.005 | 0 to 0.05 | yes |
| `time-order.R` | rise in 144 months, detected | 1 | 1 | 0.9 to 1 | yes |
| `time-order.R` | false alarms of the placebos | 0 | 0.0225 | 0 to 0.1 | yes |
| `time-order.R` | rise found by the placebos | 0.998 | 0.998 | 0.9 to 1 | yes |
| `paired-lift.R` | coverage, lift of a paired fit | 0.941 | 0.962 | 0.925 to 0.975 | yes |

`inference-functions.R` has 63 more limits, one or more per function,
and 62 results are inside. Outside: `pairs_pooled_winner_bias` (section
9).

The interval of `family = "mean"` misses on one side in the scenario
`revenue_sparse_mean`, where 1% of the visitors buy and the treatment
multiplies their amounts by 1.6: 5.4% of the intervals lie below the
true difference and 0.9% above it. Section 15 has the reason.

Two limits are broken on the side of caution, by the prior on the
spreads of version 0.2.0 (section 4). With 15 rows per arm, in the
scenario `small`, the posterior SD is 1.105 times the empirical standard
error, above the limit of 1.10 by less than its MCSE of 0.018. Over a
population of effects, arms with fewer than 20 rows hold the truth in up
to 99.6% of the tests, above 97.5%.

## 1. The estimand

The number called `difference` estimates one quantity per family, and
every print names it. A test of the package fails when the printed
estimand and the family disagree.

| `family` | The difference is in | Other quantities in the draws |
|----|----|----|
| `"student"` | centers, the location of a Student-t distribution | standardized effects, ratio of scales |
| `"mean"` | means |  |
| `"binomial"` | rates (risk difference) | log odds ratio |
| `"count"` | mean counts per unit or per unit of exposure | rate ratio |
| `"lognormal"` | means, if the values are lognormal | ratio of medians |
| `"hurdle"` | means per row, zeros included, if the positive values are lognormal | share above zero |
| `"survival"` | mean time without the event up to the horizon | survival at the horizon |

The location of a Student-t distribution is the mean only for symmetric
values. The scenario `wrong_model` of the main study reads the default
model as if it estimated the mean of revenue: its 95% interval holds the
mean in 3.5% of the experiments. The print of the fit,
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
and
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
say so for skewed values. For data with many zeros
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
stops and recommends `family = "mean"`.

With covariates the estimand is the effect on the population that the
units come from, at equal covariates. When the slopes differ between the
arms, its variance has a term for the sampling of the covariate means
that the usual adjusted variance leaves out ([Lin 2013,
307](#ref-lin2013)). best2 adds it.

## 2. Coverage with the defaults

| Scenario | Coverage | Wrong ships | Bias / SE | Posterior SD / SE | Converged |
|:---|---:|---:|---:|---:|---:|
| normal | 94.5% (0.5) | 5.1% (0.5) | 0.00 (0.02) | 1.01 (0.02) | 100.0% |
| unequal | 94.2% (0.5) | 5.1% (0.5) | -0.00 (0.02) | 0.99 (0.02) | 100.0% |
| small | 96.6% (0.4) | 2.8% (0.4) | -0.08 (0.02) | 1.10 (0.02) | 100.0% |
| heavy tails | 94.5% (0.5) | 4.8% (0.5) | 0.00 (0.02) | 0.99 (0.02) | 100.0% |
| outliers | 94.3% (0.5) | 5.3% (0.5) | -0.03 (0.02) | 0.99 (0.02) | 100.0% |
| skewed | 95.9% (0.4) | 5.0% (0.5) | -0.00 (0.02) | 1.02 (0.02) | 100.0% |
| revenue | 95.2% (0.5) | 4.9% (0.5) | -0.03 (0.02) | 0.99 (0.02) | 100.0% |
| revenue mean | 94.3% (0.5) | 4.9% (0.5) | -0.03 (0.02) | 0.98 (0.02) | 100.0% |
| revenue sparse | 95.4% (0.5) | 5.1% (0.5) | 0.02 (0.02) | 1.09 (0.02) | 100.0% |
| revenue sparse mean | 93.8% (0.5) | 3.0% (0.4) | 0.01 (0.02) | 1.00 (0.03) | 100.0% |
| conversion | 94.1% (0.5) | 5.6% (0.5) | 0.01 (0.02) | 0.99 (0.02) | 100.0% |
| orders | 94.8% (0.5) | 4.6% (0.5) | 0.00 (0.02) | 1.01 (0.02) | 100.0% |
| retention | 94.8% (0.5) | 5.0% (0.5) | -0.01 (0.02) | 1.00 (0.02) | 100.0% |
| before after | 94.0% (0.5) | 4.9% (0.5) | -0.02 (0.02) | 0.98 (0.02) | 100.0% |
| four arms | 94.3% (0.3) | 5.2% (0.3) | -0.00 (0.02) | 0.98 (0.02) | 100.0% |

`inference.R`, 2,000 experiments per scenario. Wrong ships are the
experiments with a posterior probability above 95% for a difference
larger than the true one. Limits: coverage of 92.5% to 97.5%, the
liberal criterion of Bradley ([1978](#ref-bradley1978)), up to 7.5% of
wrong ships, a bias of 0.1 standard errors and a posterior SD within 10%
of the empirical standard error. Coverage goes from 93.8% to 96.6%.

The lift of a paired fit needs the mean of the reference, and the model
describes the differences alone. At each draw of the mean difference we
take the mean of the reference from its regression on the differences,
with flat priors, so the lift counts that pairs with a high start may
change more. Its interval held the truth in 94.1% to 96.2% of the tests,
with 8 to 100 pairs (`paired-lift.R`). With the mean of the reference
fixed at its estimate the lowest coverage is 89.8%.

## 3. Calibration of the computation

Simulation-based calibration ([Talts et al. 2018](#ref-talts2018))
covers 18 designs: the Student-t model with 5, 20 and 200 rows per arm,
with and without a covariate, every other family with 20 rows, and
priors on the effect chosen by the user (much narrower than what the
rows say, a mixture, and with the errors of the centers of section 6).
Each design has 1,000 simulated data sets and 127 draws per fit, thinned
by the smallest effective sample size ([Talts et al.
2018](#ref-talts2018), algorithm 2). The test quantities include the log
likelihood and the log prior, which find errors that the parameters hide
([Modrák et al. 2025](#ref-modrak2025), sec. 6.1). The statistic is the
gamma of Säilynoja et al. ([2022](#ref-sailynoja2022)) with the
correction of Holm ([1979](#ref-holm1979)) within each design. A fit
runs again with twice the draws until it has twice as many effective
draws as ranks, up to 16,000 steps per chain. A fit can stay short of
that when its posterior has two modes, such as an arm of 5 rows whose
scale is hundreds of times smaller than the other’s, where the t model
can set one row aside;
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
says on such data that the chains disagree. 1 of the 20,000 fits stayed
short.

When 18 correct designs are tested at 5%, one or more fall below in up
to 60% of the runs. A design that does is simulated again with ten times
as many data sets, and that result decides. 2 of the 18 fell below 0.05
in the first run: Student-t, 20 rows (0.027) and Student-t, 20 rows,
narrow prior and errors (0.037). Simulated again 10,000 times with other
seeds, they pass: Student-t, 20 rows 0.24, Student-t, 20 rows, narrow
prior and errors 1.00.

The two negative controls, a prior of the wrong width and a model that
does not see some rows, have corrected p-values below 0.001.
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
has the charts of the rank distributions.

Calibration fixes the scale of the prior. The default prior of best2
takes its scale from the data, and no joint distribution exists from
which calibration could draw. Section 4 measures what that costs.

An independent implementation agrees. The same likelihood and priors
written for brms ([Bürkner 2017](#ref-burkner2017)) give, over 30 data
sets, a mean gap in the posterior mean of the difference of 0.0004
(0.0023) posterior SDs.

## 4. Very small samples and the double use of the data

`small-samples.R` compares the default prior, the priors of the original
BEST ([Kruschke 2013](#ref-kruschke2013)), Welch’s interval and Yuen’s
trimmed means ([1974](#ref-yuen1974)) on the same 2,000 data sets per
cell.

![Lines of coverage against rows per arm for four methods, with equal
and with unequal spreads.
](for-statisticians_files/figure-html/fig-small-1.png)

Figure 1: Coverage of the 95% intervals for true differences of 0 to 4
SDs (one line each). Dashed: 92.5% and 97.5%.

From 3 rows per arm on, the smallest size of the study, the coverage of
the default prior goes from 94.5% to 99.7%.
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
prints a message below that size, which no study tests. Up to version
0.1 the prior on the spreads had an SD of 1, and with 3 rows per arm
some differences were held in 92% of the tests. The present prior holds
them, and pays with width: at 3 rows its intervals are about a quarter
wider than those of version 0.1. The classic priors cover nearly always,
with intervals 1.4 times as wide at 5 rows.

One group against a fixed value, or the differences of some pairs, has
half the rows of a comparison of two, and `one-group.R` measures it with
3,000 data sets per cell. The same draws weighted to the prior on the SD
of version 0.1, 2.5 times narrower, show why the default changed: with
the SD of the data as its scale, the narrow half-normal makes the
intervals of a few rows narrower than the t interval, and they miss.

| Rows | Default prior | Prior on the SD up to 0.1 | Classic priors | t interval |
|-----:|--------------:|--------------------------:|---------------:|-----------:|
|    3 |         92.9% |                     85.2% |          99.6% |      94.3% |
|    4 |         94.5% |                     90.3% |          98.5% |      94.4% |
|    5 |         95.5% |                     91.7% |          97.5% |      94.9% |
|    6 |         95.3% |                     92.1% |          96.7% |      94.5% |
|    8 |         95.5% |                     93.5% |          95.7% |      94.7% |
|   10 |         95.1% |                     93.4% |          95.4% |      94.5% |

Lowest coverage over the distances, with one group and with pairs
{.table .caption-top}

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
prints its message below 3 rows or pairs.

A small test that finds a difference exaggerates it ([Gelman and Carlin
2014](#ref-gelman2014)). The table has the share of intervals that leave
out zero, and among them the share with the wrong sign (type S) and the
size of the estimate over the true one (type M), for equal spreads and
the default prior.

| Rows per arm | True difference, SDs |       Power |     Type S |      Type M |
|-------------:|---------------------:|------------:|-----------:|------------:|
|            5 |                  0.5 |  3.4% (0.4) | 1.5% (1.5) | 2.87 (0.08) |
|            5 |                  1.0 | 10.4% (0.7) | 0.0% (0.0) | 1.69 (0.03) |
|           10 |                  0.5 | 13.0% (0.8) | 0.0% (0.0) | 2.25 (0.03) |
|           10 |                  1.0 | 44.2% (1.1) | 0.0% (0.0) | 1.29 (0.01) |
|           20 |                  0.5 | 28.7% (1.0) | 0.0% (0.0) | 1.64 (0.01) |
|           20 |                  1.0 | 85.2% (0.8) | 0.0% (0.0) | 1.06 (0.01) |

Coverage at one true value is a frequentist property. A posterior
promises something else: coverage on average over the effects of the
prior. `population.R` draws the true parameters of each experiment from
a fixed population and fits with the defaults, whose scale comes from
the same data.

| Rows per arm | SD of the effects | 50% interval | 80% interval | 95% interval |
|-------------:|------------------:|-------------:|-------------:|-------------:|
|            3 |               0.2 |  63.8% (1.1) |  93.3% (0.6) |  99.6% (0.1) |
|            5 |               0.2 |  60.5% (1.1) |  88.8% (0.7) |  98.8% (0.2) |
|           10 |               0.2 |  56.4% (1.1) |  86.2% (0.8) |  98.2% (0.3) |
|           20 |               0.2 |  53.9% (1.1) |  82.3% (0.9) |  96.8% (0.4) |
|          200 |               0.2 |  49.6% (1.1) |  79.3% (0.9) |  95.1% (0.5) |
|            3 |               0.5 |  63.7% (1.1) |  92.1% (0.6) |  99.1% (0.2) |
|            5 |               0.5 |  60.6% (1.1) |  89.5% (0.7) |  98.8% (0.2) |
|           10 |               0.5 |  54.9% (1.1) |  85.0% (0.8) |  97.4% (0.4) |
|           20 |               0.5 |  55.0% (1.1) |  83.4% (0.8) |  96.4% (0.4) |
|          200 |               0.5 |  48.9% (1.1) |  80.0% (0.9) |  94.9% (0.5) |
|            3 |               1.0 |  59.0% (1.1) |  89.0% (0.7) |  98.2% (0.3) |
|            5 |               1.0 |  58.2% (1.1) |  87.3% (0.7) |  98.2% (0.3) |
|           10 |               1.0 |  54.0% (1.1) |  84.5% (0.8) |  97.9% (0.3) |
|           20 |               1.0 |  53.8% (1.1) |  83.7% (0.8) |  96.9% (0.4) |
|          200 |               1.0 |  50.3% (1.1) |  79.8% (0.9) |  95.0% (0.5) |
|            3 |               2.5 |  60.9% (1.1) |  88.7% (0.7) |  97.7% (0.3) |
|            5 |               2.5 |  56.6% (1.1) |  85.9% (0.8) |  97.8% (0.3) |
|           10 |               2.5 |  54.4% (1.1) |  84.5% (0.8) |  97.6% (0.3) |
|           20 |               2.5 |  52.0% (1.1) |  83.0% (0.8) |  96.3% (0.4) |
|          200 |               2.5 |  49.8% (1.1) |  81.2% (0.9) |  95.3% (0.5) |

With fewer than 20 rows per arm the 95% intervals hold the truth more
often than 97.5%: the prior on the spreads keeps them wide when a few
rows can’t tell how much the values vary. Someone with one experiment
and no knowledge of the population should read the coverage at fixed
values. Someone who runs many experiments and takes the prior from them
with
[`as_prior()`](https://jospablo777.github.io/best2/reference/as_prior.md)
can use the average.

## 5. Error rates when the test is watched

| Strategy | Ships at the ROPE limit | Rows, at the limit | Ships at 3 times the limit | Rows, at 3 times |
|:---|---:|---:|---:|---:|
| one look | 4.9% (0.2) | 1,000 | 99.7% (0.0) | 1,000 |
| every day | 21.3% (0.3) | 838 | 99.9% (0.0) | 182 |
| plan, 4 looks | 2.3% (0.1) | 997 | 99.4% (0.1) | 616 |
| plan, every day | 2.2% (0.1) | 995 | 99.3% (0.1) | 522 |
| plan and peeks | 20.5% (0.3) | 828 | 99.8% (0.0) | 188 |
| plan, futility | 2.2% (0.1) | 544 | 98.9% (0.1) | 613 |
| Bayes factor | 0.8% (0.1) | 995 | 93.3% (0.2) | 488 |
| mSPRT | 0.8% (0.1) | 990 | 93.3% (0.2) | 488 |
| every day, fits | 21.8% (1.8) | 835 | 100.0% (0.0) | 185 |

`monitoring.R`, 20 daily looks at up to 1,000 rows per arm. Reading the
rule for one analysis every day ships 21.3% of the changes at the limit,
and 23.5% with 30 looks. A posterior probability does not protect
against peeking; Johari et al. ([2017](#ref-johari2017)) show the same
for p-values. Plans with a spending function ([Lan and DeMets
1983](#ref-lan1983)) keep the rate, also when looks are added, because
the boundary is computed from the fraction of rows that has arrived. The
plan with four looks has the boundaries of the frequentist
group-sequential test, so its row is that test too. The Bayes factor
plan is the one-sided form of the mixture sequential test of Johari et
al. ([2017](#ref-johari2017)) and needs no schedule.

[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
follows a plan.
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
warns when the same experiment is decided again with more rows. With
Bayes factor looks
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
also gives an interval that holds the difference at every look at once.

## 6. The part of the prior in a decision

![Three curves against the SD of the prior. All of them reach 5% for
wide priors; the one centred on the expected effect starts at
27%.](for-statisticians_files/figure-html/fig-prior-1.png)

Figure 2: Probability that a difference exactly on the limit of the ROPE
ships, by the center and the SD of a normal prior, with 400 rows per
arm. Dashed: the 5% of the rule.

`prior-decision.R` has exact values for a normal outcome. A prior of SD
0.1 centred on the hoped effect ships 27.4% of the changes that sit on
the limit. The default, centred on no effect with 2.5 SDs of the
outcome, the width that rstanarm gives to coefficients ([Gabry and
Goodrich 2026](#ref-gabry2026)), ships 5.0%.

[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
gives the answer of a reader with a skeptical prior, normal around zero
with the limit of the ROPE as its SD, and says when it differs from the
one of the fit, as Kruschke ([2021, 1288](#ref-kruschke2021)) asks. The
prior of the fit comes out before the skeptical one goes in. With a
small ROPE that prior is narrow and the data can contradict it. The
column `skeptical_p` measures it with the prior predictive p-value of
Box ([1980](#ref-box1980)), which Held ([2019](#ref-held2019), sec. 3)
uses to judge skeptical priors, and below 1% the print says so.
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md)
and
[`best_power()`](https://jospablo777.github.io/best2/reference/best_power.md)
measure the error rates of any prior before the test.
`autoplot(type = "prior_predictive")` draws the data that a prior
expects.

[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
compares a prior given by the user with the data by the prior predictive
check of Box ([1980](#ref-box1980)): the probability, over the prior and
the error of the estimate, of an estimate at least as far from the
middle of the prior as the one at hand ([Evans and Moshonov
2006](#ref-evans2006)). Below 1% it warns. The estimate has to come
without that prior. The t model runs twice when the user gives one. The
first run has the default prior on the effect, and dividing it out
leaves what the data say. The other models run once, and the prior is
divided out of their posterior, for all the comparisons at once, since
they share the reference. That works while the data say more than the
prior: the posterior variance has to be below half of the prior variance
for every combination of the effects, and the division has to move them
by less than 2 posterior SDs. Otherwise the rows give the estimate:
means for the normal model and for the logs of lognormal values, log
odds for conversions and log rates for counts. With covariates the
slopes follow the centers, and a wrong prior moves both, so there those
models run again with the default prior too. Up to version 0.3.0 the
check only divided. The model estimates the spread of the data, so a
narrow prior far from them makes that spread large, the posterior
repeats the prior, and nothing is left to divide.

`prior-conflict.R` measures both checks. The present one rings in 0.0%
to 1.5% of the fits whose prior is right, over designs, sizes and
widths. When the middle of the prior lies 6 SDs of its predictive
distribution away, it rings in 99.5% to 100.0% of the fits from 20 rows
per arm on, and in 78.0% to 100.0% with 5. The one of 0.3.0 found 21% of
the priors with a tenth of the standard error of the estimate, on
average over the designs.

The registry, the skeptical reader, the Bayes factors of a fit or a
plan,
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md)
and
[`best_predictive_success()`](https://jospablo777.github.io/best2/reference/best_predictive_success.md)
need the same estimate without the prior. `prior-removed.R` measures it
in 16 designs: skewed values, covariates, five arms, conversions, counts
with a few heavy users, values with zeros. The priors are 0.1 to 3
standard errors wide, and their middle is the true effect or lies 3
standard errors away. The 95% interval of the estimate held the truth in
92.8% to 97.8% of the tests, and its bias toward the prior is at most
0.13 of its SD. Up to version 0.3.1 the prior stayed in for conversions,
counts and lognormal values, and with three or more arms the priors of
the other comparisons stayed in for all of them.

The same study draws the effect from the prior of the fit and looks at
the fit itself. Its 95% equal-tailed interval held the truth in 93.9% to
95.6% of the tests, and the posterior SD is 0.95 to 1.03 times the error
of the estimate. Skewed values and counts with heavy users vary more
than their models allow. In the t model the centers then have a normal
error of their own, which gives the data the sandwich covariance
([Müller 2013](#ref-muller2013)). In the model of counts the rows of
such an arm weigh less (the magnitude adjustment of [Ribatet et al.
2009](#ref-ribatet2009), sec. 2.1).
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
has the formulas.

## 7. The ROPE and the rule

The default rule decides when the posterior gives a zone more than 95%.
Schwaferts and Augustin ([2020](#ref-schwaferts2020)) derive it from a
loss with constant costs inside and outside the region, where 95% stands
for a range of cost ratios from 1/19 to 19, and criticize that range as
arbitrary (p. 16). `cost_ratio` takes the ratio of the real decision, or
one for a wrong difference and another for a wrong equivalence.

The rule of Kruschke ([2018](#ref-kruschke2018)) asks the 95% highest
density interval to lie in one zone. Schwaferts and Augustin
([2020](#ref-schwaferts2020)) show that it answers a question about
intervals. Its answer also depends on the scale, since an HDI of a ratio
is not the exponential of the HDI of its logarithm.

| Rule | ROPE, SDs | Wrong ships at the limit | Equivalent, without a difference |
|:---|---:|---:|---:|
| probability | 0.1 | 4.5% (0.5) | 0.0% (0.0) |
| HDI | 0.1 | 2.5% (0.3) | 0.0% (0.0) |
| probability | 0.2 | 4.5% (0.5) | 75.4% (1.0) |
| HDI | 0.2 | 2.1% (0.3) | 61.1% (1.1) |
| probability | 0.3 | 4.5% (0.5) | 99.2% (0.2) |
| HDI | 0.3 | 2.8% (0.4) | 97.9% (0.3) |

`rope.R`. With conversions of 5% and 6.5% the HDI rule gives different
decisions on the ratio and on its logarithm in 5.7% of the data sets.
The probability rule cannot.

![For each data set, the probability of a relevant difference falls and
the probability of equivalence rises as the ROPE
widens.](for-statisticians_files/figure-html/fig-rope-1.png)

Figure 3: Posterior probability of each zone as the ROPE widens, for the
data sets of the package. Dashed: the 95% of the rule.

Between the two curves there is a range of widths where the data decide
nothing. The ROPE has to come from the costs of the decision and be
fixed before the data ([Kruschke 2018, 276–78](#ref-kruschke2018)).

## 8. Decisions on the edge

| Probability | Fits with the message | Pairs of seeds that disagree | Disagree without a message |
|---:|---:|---:|---:|
| 0.930 | 1.1% (0.4) | 0.0% (0.0) | 0.0% (0.0) |
| 0.940 | 40.3% (2.4) | 1.7% (0.4) | 0.1% (0.1) |
| 0.945 | 81.5% (1.6) | 20.2% (1.5) | 0.0% (0.0) |
| 0.950 | 94.5% (0.6) | 48.7% (0.6) | 0.1% (0.0) |
| 0.955 | 70.2% (1.7) | 17.6% (1.7) | 0.0% (0.0) |
| 0.960 | 20.6% (1.5) | 1.8% (0.6) | 0.0% (0.0) |
| 0.970 | 1.4% (0.6) | 0.0% (0.0) | 0.0% (0.0) |

`stability.R`: 20 data sets with the threshold of 95% placed at a known
posterior probability, and 100 seeds each.
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
gives a message when a probability is within two MCSEs of its threshold,
computed from the effective sample size of the indicator ([Vehtari et
al. 2021](#ref-vehtari2021), sec. 4.3).
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md)
repeats such a look with ten times the draws.

With the 4,000 draws of the default sampler the limits of a 95% HDI have
an MCSE of 0.08 posterior SDs, and those of the equal-tailed interval
0.05. Kruschke ([2021, 1286](#ref-kruschke2021)) asks for 10,000
effective draws for the limits of an HDI; `best_sampler("precise")`
takes 40,000.

Two more edges appear with large samples. The first is an effect next to
the limit of the ROPE, where the rule is sure and the effect is about
the smallest relevant one. `at_edge` marks the decisions whose whole HDI
lies within 0.1 widths of the ROPE from the limit. That fraction is our
choice and has no error rate behind it.

`cost` replaces the zones by the expected value: act when
$`E[\Delta \mid y] > c`$, with the expected loss of the chosen action,
$`E[\max(0, \pm(\Delta - c)) \mid y]`$, beside it. `expected-value.R`
compares both rules over one million tests per cell, with effects from
$`N(0, 0.1^2)`$ and a cost of 0.05 SDs, which is also the ROPE.

| Effects | Rows per arm | ROPE rule | Value, flat prior | Value, normal prior |
|:--------|-------------:|----------:|------------------:|--------------------:|
| normal  |          100 |     17.8% |             14.0% |               31.1% |
| normal  |        1,000 |     64.6% |             84.0% |               84.7% |
| normal  |       10,000 |     94.4% |             98.2% |               98.2% |
| t, 3 df |          100 |     27.6% |            -15.7% |               25.8% |
| t, 3 df |        1,000 |     67.8% |             73.6% |               77.4% |
| t, 3 df |       10,000 |     92.9% |             97.1% |               97.2% |

The numbers are the share of the gain of a rule that knows the true
effects. With the right prior the expected value is optimal by
construction. With a flat prior and small tests it is worse than the
ROPE rule, and it loses money with effects of long tails. The default
prior of best2 is close to flat at that scale, so the print of
`best_decide(cost = )` warns when the decision depends on it. The rule
has no control of the errors at zero: with a cost of 0 it adopts half of
the changes that do nothing.

The second edge is bias. An A/A test $`i`$ has
$`x_i \sim N(0, s_i^2 + \tau^2)`$, and
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md)
gives the posterior of $`\tau`$ under a uniform prior ([Gelman
2006](#ref-gelman2006), sec. 7). `best_decide(bias = )` adds a draw of
$`N(0, \tau^2)`$ to each draw of the difference, so the uncertainty
about $`\tau`$ enters too. It is the calibration with negative controls
of Schuemie et al. ([2018](#ref-schuemie2018)), with the mean of the
bias fixed at 0 because the assignment is symmetric.

| Rows per arm | Bias ignored | Known | 5 A/A tests | 30 A/A tests | 10 tests run twice |
|---:|---:|---:|---:|---:|---:|
| 1,000 | 57.0% (1.1) | 95.0% (0.5) | 97.8% (0.3) | 95.0% (0.5) | 96.0% (0.4) |
| 100,000 | 6.2% (0.5) | 95.2% (0.5) | 96.2% (0.4) | 95.5% (0.5) | 95.2% (0.5) |
| 1,000,000 | 2.8% (0.4) | 94.2% (0.5) | 96.9% (0.4) | 94.1% (0.5) | 95.3% (0.5) |

`bias.R`, coverage of the 95% HDI when each test has a bias with an SD
of 0.1. The method assumes that the biases of the A/A tests and of the
test at hand come from one normal distribution. A bias that appears only
with the treatment, such as a redirect that slows one arm, never shows
in an A/A test.

## 9. Many metrics, many arms, many experiments

| Metrics | Correlation | Any metric wins, each alone | best_decide_metrics() |
|--------:|------------:|----------------------------:|----------------------:|
|       1 |         0.0 |                  5.1% (0.5) |            4.2% (0.5) |
|       2 |         0.0 |                 10.1% (0.7) |            3.5% (0.4) |
|       5 |         0.0 |                 22.1% (0.9) |            3.6% (0.4) |
|      10 |         0.0 |                 41.2% (1.1) |            4.9% (0.5) |
|       1 |         0.5 |                  5.0% (0.5) |            4.9% (0.5) |
|       2 |         0.5 |                  9.2% (0.6) |            4.5% (0.5) |
|       5 |         0.5 |                 15.6% (0.8) |            3.8% (0.4) |
|      10 |         0.5 |                 24.9% (1.0) |            4.0% (0.4) |

`multiplicity.R`: every metric is exactly on the limit of its ROPE.
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md)
controls the family-wise rate, and so do `best_plan(treatments = )` for
several arms: with seven treatments on the limit, 1.8% of the tests ship
one, and 21.6% when each arm is read alone.

The arm that looks best is partly lucky. With seven treatments its lead
is 1.07 posterior SDs too large, and -0.00 with
`best_pairs(pool = TRUE)`.

Over many experiments, `best_shrink(fdr = 0.1)` aims at 10% of useless
launches. With 200 tests the share goes from 6.6% to 15.1% over five
distributions of true effects; the largest values belong to worlds where
80% of the changes do nothing (`launches.R`).

## 10. Dependence between rows and between units

| Rows per user | Correlation | Coverage, rows as independent | Coverage, one row per user | best_fit() warns |
|---:|---:|---:|---:|---:|
| 5 | 0.00 | 95.0% (0.7) | 95.0% (0.7) | 0.0% (0.0) |
| 5 | 0.02 | 93.6% (0.8) | 94.6% (0.7) | 11.2% (1.0) |
| 5 | 0.05 | 91.9% (0.9) | 95.1% (0.7) | 87.7% (1.0) |
| 5 | 0.10 | 89.5% (1.0) | 94.0% (0.8) | 100.0% (0.0) |
| 5 | 0.30 | 82.0% (1.2) | 95.6% (0.6) | 100.0% (0.0) |
| 20 | 0.00 | 94.0% (0.8) | 94.5% (0.7) | 0.3% (0.2) |
| 20 | 0.02 | 91.0% (0.9) | 94.9% (0.7) | 100.0% (0.0) |
| 20 | 0.05 | 83.3% (1.2) | 95.5% (0.7) | 100.0% (0.0) |
| 20 | 0.10 | 75.1% (1.4) | 94.6% (0.7) | 100.0% (0.0) |
| 20 | 0.30 | 59.1% (1.6) | 96.8% (0.6) | 100.0% (0.0) |

`dependence.R`, 400 users per arm. The warning comes from a test at the
0.1% level of the correlation within users.
[`best_check_interference()`](https://jospablo777.github.io/best2/reference/best_check_interference.md)
compares a test by unit with a test by cluster: it rings in 4.2% of the
pairs without interference and in 84.4% when the two effects differ by
three standard errors. Tests that alternate in time have their own
negative controls in
[`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md).

### Rows in the order of time

| Monthly series | Months | HDI leaves out zero | Width needed | Width that the check gives | Order warns | Trend warns | Ljung-Box warns |
|:---|---:|---:|---:|---:|---:|---:|---:|
| independent | 72 | 3.9% (0.6) | 0.96 | 0.97 | 1.0% (0.3) | 0.3% (0.2) | 2.9% (0.5) |
| season | 72 | 1.3% (0.4) | 0.72 | 1.01 | 0.6% (0.2) | 0.4% (0.2) | 98.1% (0.4) |
| autocorrelation 0.3 | 72 | 14.6% (1.1) | 1.29 | 1.19 | 15.2% (1.1) | 2.0% (0.4) | 19.4% (1.3) |
| autocorrelation 0.6 | 72 | 33.1% (1.5) | 1.99 | 1.51 | 61.6% (1.5) | 5.3% (0.7) | 86.8% (1.1) |
| autocorrelation 0.6, season | 72 | 18.0% (1.2) | 1.42 | 1.34 | 35.4% (1.5) | 4.4% (0.6) | 100.0% (0.0) |
| trend | 72 | 96.7% (0.6) |  | 1.27 | 26.1% (1.4) | 20.5% (1.3) | 2.5% (0.5) |
| autocorrelation 0.6, arms in turns | 72 | 6.0% (0.8) | 0.95 | 0.94 | 1.6% (0.4) | 0.9% (0.3) | 87.5% (1.0) |
| independent | 144 | 6.3% (0.8) | 1.03 | 0.98 | 1.5% (0.4) | 0.5% (0.2) | 2.4% (0.5) |
| season | 144 | 1.0% (0.3) | 0.73 | 0.90 | 0.0% (0.0) | 0.4% (0.2) | 100.0% (0.0) |
| autocorrelation 0.3 | 144 | 13.9% (1.1) | 1.31 | 1.25 | 33.8% (1.5) | 1.7% (0.4) | 39.3% (1.5) |
| autocorrelation 0.6 | 144 | 31.9% (1.5) | 1.96 | 1.68 | 94.7% (0.7) | 3.3% (0.6) | 100.0% (0.0) |
| autocorrelation 0.6, season | 144 | 19.9% (1.3) | 1.53 | 1.36 | 58.7% (1.6) | 4.2% (0.6) | 100.0% (0.0) |
| trend | 144 | 100.0% (0.0) |  | 1.86 | 100.0% (0.0) | 100.0% (0.0) | 88.6% (1.0) |
| autocorrelation 0.6, arms in turns | 144 | 3.5% (0.6) | 0.94 | 0.97 | 2.8% (0.5) | 0.0% (0.0) | 99.7% (0.2) |

Before against after with no effect, 5% expected. Widths: times that of
independent rows, medians {.table .caption-top}

`time-order.R`. The first half of each series is compared with the
second. A season shared by both halves widens the interval and gives
fewer false positives. An autocorrelation of 0.6 leaves out zero in
31.9% of the series with nothing in them, and a slow rise in 100.0%.
`best_assumptions(time = )` compares the long-run variance of the
difference ([Newey and West 1987](#ref-newey1987)), with the bandwidth
of Lazarus et al. ([2018](#ref-lazarus2018)) in whole seasons, with that
of independent rows. The test of Ljung and Box finds any
autocorrelation, harmful or not: it warns in 98.1% of the series whose
only pattern is a season. With 72 months our check misses the
autocorrelation of 0.6 in 38.4% of the series, and the width that it
gives is too small, so below 100 values it never says that all is well.

[`best_placebo()`](https://jospablo777.github.io/best2/reference/best_placebo.md)
repeats the comparison at up to 20 earlier dates, and warns when more
than a fifth of them leave out zero. With independent months it warns in
2.2% of the series, with a season in 0.0%, with an autocorrelation of
0.6 in 66.2% and with the rise in 99.8%.

## 11. Covariates

Adjustment with one slope per arm cannot lose precision in large
samples, also with unequal arms ([Lin 2013](#ref-lin2013), corollary
1.1); with one common slope it can ([Freedman 2008](#ref-freedman2008)).
In the design of Lin ([2013](#ref-lin2013), Table 1) with 75% treated,
the SD of the estimate (times 1,000) is 80 (2) for best2, 95 (2) without
the covariate and 182 (4) with a common slope.

Over the 38 cells of `adjustment.R` (families, equal and unequal arms,
useful and useless covariates, slopes that differ, many covariates) the
coverage with covariates goes from 93.4% to 97.2%. A useless covariate
leaves the width as it was, at most 1.01 times. Many useless covariates
cost width, and their intervals hold the effect more often than 95%.
Below 10 rows per covariate in an arm the arms share one set of slopes,
the regression without interactions of Lin ([2013, 296](#ref-lin2013)),
and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
says so. Shared slopes assume that the covariates act alike in every
arm, and
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
asks to confirm it.

Above 1,000 rows per arm the slopes come from least squares. Their error
moves the center of an arm by as much as its covariates differ from
those of the others, and best2 took the slopes as known up to version
0.3.1. With randomized arms that is harmless. `large-covariates.R` puts
the arms 0, 1 or 2 SDs of the covariate apart, in ten designs, and the
95% equal-tailed interval held the truth in 94.2% to 96.4% of the tests.
With arms 2 SDs apart the interval of 0.3.1 held it in 84.4%.

| Covariates            | Units in all |    Coverage | Width over no covariates |
|:----------------------|-------------:|------------:|-------------------------:|
| 2 rows per covariate  |           20 | 97.2% (0.5) |              1.14 (0.01) |
| 3 rows per covariate  |           30 | 96.9% (0.5) |              1.11 (0.01) |
| 5 rows per covariate  |           50 | 96.0% (0.6) |              1.06 (0.00) |
| 10 rows per covariate |          100 | 95.9% (0.6) |              1.07 (0.00) |
| 20 rows per covariate |          200 | 94.7% (0.7) |              1.03 (0.00) |

## 12. Large data

Above 1,000 rows per arm the likelihood uses about 100 weighted points
per arm. The largest error of the center, over six shapes and up to 10
million rows, is 10^{-4} standard errors. Against fits of every row, 0
of 288 comparisons of means and quantiles differ by more than 5% of a
posterior SD and more than the Monte Carlo error. With 100,000 and
1,000,000 rows the coverage goes from 93.5% to 96.4%.
[`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md)
has the details and the comparison with the original BEST.

## 13. The sampler

| Data | Fits that fail a limit | With divergences | Smallest effective sample | Median |
|:---|---:|---:|---:|---:|
| 3 rows | 0.0% (0.0) | 0.0% (0.0) | 737 | 1,945 |
| 3 rows, classic priors | 1.0% (0.3) | 0.0% (0.0) | 244 | 916 |
| 5 rows | 0.0% (0.0) | 0.0% (0.0) | 833 | 2,179 |
| 20 rows | 0.0% (0.0) | 0.0% (0.0) | 961 | 2,554 |
| 800 rows | 0.0% (0.0) | 0.0% (0.0) | 2,008 | 2,712 |
| Cauchy, 50 rows | 0.0% (0.0) | 0.0% (0.0) | 875 | 1,593 |
| strong skew, 300 rows | 0.1% (0.1) | 0.0% (0.0) | 786 | 1,555 |
| two peaks, 300 rows | 0.0% (0.0) | 0.0% (0.0) | 2,173 | 2,875 |
| covariate, correlation 0.95 | 0.0% (0.0) | 0.0% (0.0) | 1,828 | 2,810 |
| revenue, means | 0.0% (0.0) | 0.0% (0.0) | 2,073 | 2,873 |
| conversions, 0.2% | 0.0% (0.0) | 0.0% (0.0) | 1,191 | 2,116 |
| counts | 0.0% (0.0) | 0.0% (0.0) | 1,949 | 2,628 |
| lognormal, 100 rows | 0.0% (0.0) | 0.0% (0.0) | 2,160 | 2,720 |

`sampler.R`, 1,000 fits per kind of data. The limits are those of
Vehtari et al. ([2021, 671–72](#ref-vehtari2021)): R-hat below 1.01 and
at least 400 effective draws in the bulk and in the tails. A fit with
divergences is sampled again with smaller steps, and a warning comes if
a limit still fails. The same seed gives identical draws on one machine,
with one process or with several. Across systems the draws differ in
their last digits and the chains drift apart; the checks of the package
on Linux, macOS and Windows compare new fits with the stored answers and
accept only differences within the Monte Carlo error.

## 14. The check of the group sizes

| Units | 0% of one arm lost | 1% of one arm lost | 2% of one arm lost | 5% of one arm lost | 10% of one arm lost |
|---:|---:|---:|---:|---:|---:|
| 1,000 | 0.08% (0.01) | 0.12% (0.01) | 0.17% (0.01) | 0.66% (0.03) | 4.75% (0.07) |
| 10,000 | 0.11% (0.01) | 0.29% (0.02) | 1.12% (0.03) | 22.55% (0.13) | 96.70% (0.06) |
| 100,000 | 0.09% (0.01) | 4.48% (0.07) | 45.49% (0.16) | 100.00% (0.00) | 100.00% (0.00) |
| 1,000,000 | 0.09% (0.01) | 95.73% (0.06) | 100.00% (0.00) | 100.00% (0.00) | 100.00% (0.00) |

Share of alarms of the chi-square test at p \< 0.001 (`group-sizes.R`).
Read at each of 20 looks it rings in 0.73% to 0.76% of the healthy
tests, so a check at every look costs little.

## 15. Revenue with many zeros

| Share of zeros | Log SD | Default | Family of the data | Mean | Welch | Capped |
|---:|---:|---:|---:|---:|---:|---:|
| 0% | 0.5 | 3.9% (0.4) | 4.2% (0.5) | 4.4% (0.5) | 4.4% (0.5) | 4.4% (0.5) |
| 50% | 0.5 | 4.3% (0.5) | 4.5% (0.5) | 4.3% (0.5) | 4.4% (0.5) | 4.4% (0.5) |
| 90% | 0.5 | 4.8% (0.5) | 4.8% (0.5) | 4.8% (0.5) | 4.6% (0.5) | 4.7% (0.5) |
| 99% | 0.5 | 5.0% (0.5) | 4.4% (0.5) | 5.0% (0.5) | 4.9% (0.5) | 5.0% (0.5) |
| 0% | 1.5 | 4.9% (0.5) | 4.6% (0.5) | 4.9% (0.5) | 4.8% (0.5) | 4.9% (0.5) |
| 50% | 1.5 | 6.0% (0.5) | 5.8% (0.5) | 4.9% (0.5) | 4.9% (0.5) | 4.8% (0.5) |
| 90% | 1.5 | 5.5% (0.5) | 5.8% (0.5) | 4.7% (0.5) | 4.7% (0.5) | 5.5% (0.5) |
| 99% | 1.5 | 4.5% (0.5) | 5.0% (0.5) | 4.5% (0.5) | 4.7% (0.5) | 5.3% (0.5) |
| 0% | 2.5 | 5.4% (0.5) | 5.1% (0.5) | 3.8% (0.4) | 4.0% (0.4) | 4.4% (0.5) |
| 50% | 2.5 | 4.9% (0.5) | 4.0% (0.4) | 2.9% (0.4) | 3.0% (0.4) | 6.0% (0.5) |
| 90% | 2.5 | 4.5% (0.5) | 4.2% (0.5) | 2.6% (0.4) | 2.4% (0.3) | 4.2% (0.5) |
| 99% | 2.5 | 1.5% (0.3) | 4.5% (0.5) | 1.5% (0.3) | 1.5% (0.3) | 4.8% (0.5) |

False positives at 5%, with 5,000 visitors per arm {.table .caption-top}

`zeros.R`. The zeros alone do not lower the rate of false positives. The
tail does: when one value holds a large share of the sum of squares, it
enters the numerator and the denominator of the t statistic, whose size
then stays near 1. The zeros make it worse because they leave fewer
values above zero.

A conservative test costs power. The largest loss of power of the
default route against the best method that keeps its false positives
within the limits, over lifts of 2%, 5% and 10%, is 4 points, and that
of `family = "mean"` is 30 points. The default route recommends the
hurdle family when one value holds a tenth of the spread and at least
200 values per arm are above zero and pass two tests of the lognormal
shape, the one of its mean and the one of Shapiro and Wilk on the logs.
It recommends the comparison of means otherwise, and a message says when
one value holds much of the spread.

The skewness of two means cancels in their difference when the arms have
the same size and the same spread. A treatment that multiplies the
amounts changes the spread too. `mean-tail.R` measures it:

| Rows per arm | Buyers | Log SD | Factor | Interval below the truth | Interval above the truth | Message |
|---:|---:|---:|---:|---:|---:|---:|
| 2,000 | 10% | 0.8 | 0.62 | 2.1% (0.1) | 3.1% (0.2) | 27% (0) |
| 2,000 | 10% | 0.8 | 1.00 | 2.3% (0.1) | 2.3% (0.2) | 27% (0) |
| 2,000 | 10% | 0.8 | 1.20 | 2.7% (0.2) | 2.0% (0.1) | 27% (0) |
| 2,000 | 10% | 0.8 | 1.60 | 3.4% (0.2) | 1.8% (0.1) | 28% (0) |
| 50,000 | 10% | 0.8 | 0.62 | 2.4% (0.2) | 2.7% (0.2) | 0% (0) |
| 50,000 | 10% | 0.8 | 1.00 | 2.4% (0.2) | 2.9% (0.2) | 0% (0) |
| 50,000 | 10% | 0.8 | 1.20 | 2.9% (0.2) | 2.4% (0.2) | 0% (0) |
| 50,000 | 10% | 0.8 | 1.60 | 2.4% (0.2) | 2.2% (0.1) | 0% (0) |
| 20,000 | 1% | 1.5 | 0.62 | 0.8% (0.1) | 4.9% (0.2) | 97% (0) |
| 20,000 | 1% | 1.5 | 1.00 | 2.2% (0.1) | 2.1% (0.1) | 97% (0) |
| 20,000 | 1% | 1.5 | 1.20 | 2.9% (0.2) | 1.4% (0.1) | 97% (0) |
| 20,000 | 1% | 1.5 | 1.60 | 4.9% (0.2) | 1.0% (0.1) | 97% (0) |
| 5,000 | 5% | 1.5 | 0.62 | 0.9% (0.1) | 4.8% (0.2) | 96% (0) |
| 5,000 | 5% | 1.5 | 1.00 | 2.2% (0.1) | 2.1% (0.1) | 96% (0) |
| 5,000 | 5% | 1.5 | 1.20 | 2.6% (0.2) | 1.3% (0.1) | 96% (0) |
| 5,000 | 5% | 1.5 | 1.60 | 4.4% (0.2) | 1.0% (0.1) | 96% (0) |
| 5,000 | 10% | 1.5 | 0.62 | 1.1% (0.1) | 4.4% (0.2) | 91% (0) |
| 5,000 | 10% | 1.5 | 1.00 | 2.0% (0.1) | 2.3% (0.1) | 90% (0) |
| 5,000 | 10% | 1.5 | 1.20 | 2.9% (0.2) | 1.7% (0.1) | 91% (0) |
| 5,000 | 10% | 1.5 | 1.60 | 4.4% (0.2) | 1.4% (0.1) | 91% (0) |
| 5,000 | 10% | 2.5 | 0.62 | 0.1% (0.0) | 8.0% (0.3) | 100% (0) |
| 5,000 | 10% | 2.5 | 1.00 | 1.4% (0.1) | 1.3% (0.1) | 100% (0) |
| 5,000 | 10% | 2.5 | 1.20 | 3.0% (0.2) | 0.5% (0.1) | 100% (0) |
| 5,000 | 10% | 2.5 | 1.60 | 8.2% (0.3) | 0.1% (0.0) | 100% (0) |

Both columns of misses should be 2.5%. With a factor above 1 the
interval lies below the truth too often, so a large effect looks smaller
than it is. The message `best2_message_long_tail` comes when one value
holds 20% of the spread of an arm. The skewness of these samples is too
noisy to correct the interval with it.

[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
splits one data set many times. Given its rows the splits are
independent, so its binomial test is valid for the rate of those rows.
Over 400 data sets per cell the rates vary 0.9 to 1.0 times as much as
independent tests would with a log SD of 0.5, and 2.9 to 4.7 times with
2.5. With long tails the result of one data set does not carry over to
the next.

## 16. Agreement with the usual tests

| Data | Gap, SEs | Width ratio | Disagree | Coverage, best2 | Coverage, classical |
|:---|---:|---:|---:|---:|---:|
| normal, 20 rows | -0.09 (0.00) | 1.03 (0.00) | 6.6% (1.1) | 94.4% (1.0) | 93.8% (1.1) |
| normal, 200 rows | -0.01 (0.00) | 1.00 (0.00) | 2.8% (0.7) | 94.2% (1.0) | 94.4% (1.0) |
| heavy tails, 200 rows | 0.00 (0.03) | 0.74 (0.00) | 31.8% (2.1) | 95.0% (1.0) | 95.2% (1.0) |
| revenue, 2,000 rows | 0.00 (0.00) | 1.00 (0.00) | 1.2% (0.5) | 95.6% (0.9) | 95.8% (0.9) |
| covariate, 200 rows | 0.00 (0.00) | 1.01 (0.00) | 2.4% (0.7) | 96.6% (0.8) | 96.6% (0.8) |
| conversions, 2,000 rows | -0.02 (0.00) | 0.99 (0.00) | 0.4% (0.3) | 95.6% (0.9) | 95.4% (0.9) |

`tools.R`: Welch’s t-test, CUPED with one pooled slope ([Deng et al.
2013](#ref-deng2013)) for the covariate, and the test of two proportions
for conversions. The answers agree except with heavy tails, where the
Student-t model gives extreme values less weight and its interval is
0.74 times as wide.

## 17. Limits fixed in advance, and what changed

`inference-tolerances.csv` has 133 limits, each with its reason. 14 were
written or changed after a result was seen. 5 of them, in the scenario
`small`, became stricter: they were written for the pull of a default
prior of 1 SD, which is now 2.5 SDs. The others keep the value of the
general rule. The limit of `sbc` gained the repetition of section 3, the
one of `adjustment` is read where
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
gives no warning (section 11), and the one of `one_group` was written
when another study gave too low a coverage with 5 rows (section 4).

`default-prior.R` chose the width of 2.5 SDs, so it is no independent
evidence for it. The evidence is in sections 2, 4 and 5.

## Known limitations

Each row has a situation that a study found to fail, or that the package
cannot analyse, and the message that covers it.
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md)
explains every message.

| Situation | What fails | Message |
|:---|:---|:---|
| Fewer than 3 rows in an arm, or fewer than 3 in one group or pairs | Not tested: the studies start at 3 | `best2_message_small_arm` |
| The default model read as a comparison of means, with skewed values | The interval holds the mean in 3.5% | `best2_warning_skew`, `best2_warning_large_mass` |
| Positive values that are not lognormal, in the lognormal and hurdle families | Means up to 4.0 times the true ones | `best2_warning_lognormal_mean` |
| Counts in small arms where a few units have most of the events (one in ten has fifteen times the rate of the others) | Coverage of 88.0% with 50 units per arm | `best2_message_count_widened` |
| Counts whose rate changes with the exposure | The rate of the model up to 49.8% above the total count over the total exposure | `best2_warning_exposure_rate` |
| Means of values with a long tail, arms of different size | The small arm looks worse in 25.1% and not in 5% | `best2_warning_mean_skewness` |
| Means when one value holds much of the spread | False positives down to 1.5%, and little power | `best2_message_long_tail` |
| Means of values with a long tail that the treatment multiplies | Intervals below the true difference in up to 8.2% of the tests, and not 2.5% | `best2_message_long_tail` |
| Several rows per unit, read as independent | Coverage down to 53.8% | `best2_warning_repeated_units` |
| Two periods of a series with an autocorrelation of 0.6 | The interval leaves out zero in 31.9% of the series with no change | `best2_message_arms_apart` |
| Deciding again as the rows arrive, without a plan | 23.5% of wrong ships in 30 looks | `best2_warning_peeking` |
| Nobody followed up to the horizon of a survival test | Coverage down to 91.0% | `best2_warning_horizon` |
| Fewer than 10 rows per covariate in an arm | Shared slopes, wrong if the covariates act differently in each arm; intervals up to 1.14 times as wide, with a coverage up to 97.2% | `best2_warning_few_rows_per_covariate` |
| A record of experiments with only the significant ones | The distribution of the true effects cannot be learned | `best2_warning_only_winners` |

Three more have no warning, since the data cannot show them. The winner
among several pooled arms keeps a part of its luck (section 9);
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
prints that with three arms or more. Lists of launches hold more useless
changes than asked when most changes do nothing (section 9). Arms with
fewer than 20 rows have intervals wider than they need over a population
of effects (section 4).

## References

Box, George E. P. 1980. ‘Sampling and Bayes’ Inference in Scientific
Modelling and Robustness’. *Journal of the Royal Statistical Society:
Series A* 143 (4): 383–430. <https://doi.org/10.2307/2982063>.

Bradley, James V. 1978. ‘Robustness?’ *British Journal of Mathematical
and Statistical Psychology* 31 (2): 144–52.
<https://doi.org/10.1111/j.2044-8317.1978.tb00581.x>.

Bürkner, Paul-Christian. 2017. ‘Brms: An R Package for Bayesian
Multilevel Models Using Stan’. *Journal of Statistical Software* 80 (1):
1–28. <https://doi.org/10.18637/jss.v080.i01>.

Deng, Alex, Ya Xu, Ron Kohavi, and Toby Walker. 2013. ‘Improving the
Sensitivity of Online Controlled Experiments by Utilizing Pre-Experiment
Data’. *Proceedings of the Sixth ACM International Conference on Web
Search and Data Mining*, 123–32.
<https://doi.org/10.1145/2433396.2433413>.

Evans, Michael, and Hadas Moshonov. 2006. ‘Checking for Prior-Data
Conflict’. *Bayesian Analysis* 1 (4): 893–914.
<https://doi.org/10.1214/06-BA129>.

Freedman, David A. 2008. ‘On Regression Adjustments to Experimental
Data’. *Advances in Applied Mathematics* 40 (2): 180–93.
<https://doi.org/10.1016/j.aam.2006.12.003>.

Gabry, Jonah, and Ben Goodrich. 2026. *Prior Distributions for Rstanarm
Models*. <https://mc-stan.org/rstanarm/articles/priors.html>.

Gelman, Andrew. 2006. ‘Prior Distributions for Variance Parameters in
Hierarchical Models (Comment on Article by Browne and Draper)’.
*Bayesian Analysis* 1 (3): 515–34. <https://doi.org/10.1214/06-BA117A>.

Gelman, Andrew, and John Carlin. 2014. ‘Beyond Power Calculations:
Assessing Type S (Sign) and Type M (Magnitude) Errors’. *Perspectives on
Psychological Science* 9 (6): 641–51.
<https://doi.org/10.1177/1745691614551642>.

Held, Leonhard. 2019. ‘The Assessment of Intrinsic Credibility and a New
Argument for $`p < 0.005`$’. *Royal Society Open Science* 6 (3): 181534.
<https://doi.org/10.1098/rsos.181534>.

Holm, Sture. 1979. ‘A Simple Sequentially Rejective Multiple Test
Procedure’. *Scandinavian Journal of Statistics* 6 (2): 65–70.

Johari, Ramesh, Pete Koomen, Leonid Pekelis, and David Walsh. 2017.
‘Peeking at A/B Tests: Why It Matters, and What to Do about It’.
*Proceedings of the 23rd ACM SIGKDD International Conference on
Knowledge Discovery and Data Mining*, 1517–25.
<https://doi.org/10.1145/3097983.3097992>.

Kruschke, John K. 2013. ‘Bayesian Estimation Supersedes the t Test’.
*Journal of Experimental Psychology: General* 142 (2): 573–603.
<https://doi.org/10.1037/a0029146>.

Kruschke, John K. 2018. ‘Rejecting or Accepting Parameter Values in
Bayesian Estimation’. *Advances in Methods and Practices in
Psychological Science* 1 (2): 270–80.
<https://doi.org/10.1177/2515245918771304>.

Kruschke, John K. 2021. ‘Bayesian Analysis Reporting Guidelines’.
*Nature Human Behaviour* 5: 1282–91.
<https://doi.org/10.1038/s41562-021-01177-7>.

Lan, K. K. Gordon, and David L. DeMets. 1983. ‘Discrete Sequential
Boundaries for Clinical Trials’. *Biometrika* 70 (3): 659–63.
<https://doi.org/10.1093/biomet/70.3.659>.

Lazarus, Eben, Daniel J. Lewis, James H. Stock, and Mark W. Watson.
2018. ‘HAR Inference: Recommendations for Practice’. *Journal of
Business & Economic Statistics* 36 (4): 541–59.
<https://doi.org/10.1080/07350015.2018.1506926>.

Lin, Winston. 2013. ‘Agnostic Notes on Regression Adjustments to
Experimental Data: Reexamining Freedman’s Critique’. *The Annals of
Applied Statistics* 7 (1): 295–318.
<https://doi.org/10.1214/12-AOAS583>.

Modrák, Martin, Angie H. Moon, Shinyoung Kim, et al. 2025.
‘Simulation-Based Calibration Checking for Bayesian Computation: The
Choice of Test Quantities Shapes Sensitivity’. *Bayesian Analysis* 20
(2): 461–88. <https://doi.org/10.1214/23-BA1404>.

Morris, Tim P., Ian R. White, and Michael J. Crowther. 2019. ‘Using
Simulation Studies to Evaluate Statistical Methods’. *Statistics in
Medicine* 38 (11): 2074–102. <https://doi.org/10.1002/sim.8086>.

Müller, Ulrich K. 2013. ‘Risk of Bayesian Inference in Misspecified
Models, and the Sandwich Covariance Matrix’. *Econometrica* 81 (5):
1805–49. <https://doi.org/10.3982/ECTA9097>.

Newey, Whitney K., and Kenneth D. West. 1987. ‘A Simple, Positive
Semi-Definite, Heteroskedasticity and Autocorrelation Consistent
Covariance Matrix’. *Econometrica* 55 (3): 703–8.
<https://doi.org/10.2307/1913610>.

Ribatet, Mathieu, Daniel Cooley, and Anthony C. Davison. 2009. *Bayesian
Inference from Composite Likelihoods, with an Application to Spatial
Extremes*. arXiv. <https://doi.org/10.48550/arXiv.0911.5357>.

Säilynoja, Teemu, Paul-Christian Bürkner, and Aki Vehtari. 2022.
‘Graphical Test for Discrete Uniformity and Its Applications in
Goodness-of-Fit Evaluation and Multiple Sample Comparison’. *Statistics
and Computing* 32: 32. <https://doi.org/10.1007/s11222-022-10090-6>.

Schuemie, Martijn J., George Hripcsak, Patrick B. Ryan, David Madigan,
and Marc A. Suchard. 2018. ‘Empirical Confidence Interval Calibration
for Population-Level Effect Estimation Studies in Observational
Healthcare Data’. *Proceedings of the National Academy of Sciences* 115
(11): 2571–77. <https://doi.org/10.1073/pnas.1708282114>.

Schwaferts, Patrick, and Thomas Augustin. 2020. *Bayesian Decisions
Using Regions of Practical Equivalence (ROPE): Foundations*. No. 235.
Department of Statistics, LMU Munich.
<https://epub.ub.uni-muenchen.de/74222/>.

Talts, Sean, Michael Betancourt, Daniel Simpson, Aki Vehtari, and Andrew
Gelman. 2018. *Validating Bayesian Inference Algorithms with
Simulation-Based Calibration*. arXiv.
<https://doi.org/10.48550/arXiv.1804.06788>.

Vehtari, Aki, Andrew Gelman, Daniel Simpson, Bob Carpenter, and
Paul-Christian Bürkner. 2021. ‘Rank-Normalization, Folding, and
Localization: An Improved R-hat for Assessing Convergence of MCMC’.
*Bayesian Analysis* 16 (2): 667–718.
<https://doi.org/10.1214/20-BA1221>.

Yuen, Karen K. 1974. ‘The Two-Sample Trimmed t for Unequal Population
Variances’. *Biometrika* 61 (1): 165–70.
<https://doi.org/10.1093/biomet/61.1.165>.
