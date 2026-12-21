# Everything we measured

This is the reference behind the other articles. It has every result
that we stored: how each model behaves with each kind of data, each
promise of each function, each alarm, and also what went wrong. You
don’t need to read it from top to bottom. Look for the data that
resemble yours, and see what happened when we knew the truth.

If you want the conclusions and not the tables, go to
[`vignette("good-practices")`](https://jospablo777.github.io/best2/articles/good-practices.md)
or
[`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.md).
[`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.md)
explains how the experiments were made.

## How to read the tables

- **Right intervals**: how many of the 95% intervals held the true
  difference. We accept 92.5% to 97.5% (Bradley, 1978). Above that the
  interval is wider than it needs to be, which is safe. Below, it’s too
  sure.
- **Wrong launches** and **wrong stops**: how often the model said, with
  more than 95% probability, that the effect is larger or smaller than
  it really is. Each one should be 5%.
- **Spread**: the width that the model gives over the width that it
  needs. 1 is perfect, and above 1 is careful.
- **Group error**: how far the mean or the rate of the reference group
  is from the truth.
- A number in parentheses is the Monte Carlo standard error of the
  number before it (Morris et al., 2019, Table 6): another run of the
  study would move the result by about that much. For percentages it is
  in points.

## 1. The models, one kind of data at a time

199 kinds of data, 98,614 fits.

### The default: the typical value (`family = "student"`)

With values from a bell curve the intervals are right from 5 rows per
group. With outliers, heavy tails, or a group that varies more than the
other, also. With strong skew the spread of the model is corrected
(Müller, 2013), and the intervals hold. The classic priors are too wide
with 5 rows. When the values are rounded so much that one of them holds
nearly half of the group,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
refuses the data.

| Data | Rows per group | Right intervals | Wrong launches | Wrong stops | Spread | Refused |
|:---|---:|---:|---:|---:|---:|---:|
| Normal, difference of 0 SD | 5 | 94.6% (1.0) | 6.6% (1.1) | 3.4% (0.8) | 1.09 (0.04) |  |
| Normal, difference of 0 SD, classic priors | 5 | 99.2% (0.4) | 1.2% (0.5) | 0.8% (0.4) | 2.01 (0.07) |  |
| Normal, difference of 0.5 SD | 5 | 96.8% (0.8) | 2.0% (0.6) | 4.8% (1.0) | 1.24 (0.04) |  |
| Normal, difference of 0.5 SD, classic priors | 5 | 99.2% (0.4) | 1.0% (0.4) | 0.8% (0.4) | 1.93 (0.07) |  |
| Normal, difference of 2 SD | 5 | 93.0% (1.1) | 2.2% (0.7) | 9.4% (1.3) | 1.16 (0.04) |  |
| Normal, difference of 2 SD, classic priors | 5 | 99.6% (0.3) | 0.8% (0.4) | 1.8% (0.6) | 1.95 (0.07) |  |
| Normal, difference of 0 SD | 10 | 96.6% (0.8) | 3.8% (0.9) | 3.8% (0.9) | 1.13 (0.04) |  |
| Normal, difference of 0 SD, classic priors | 10 | 95.2% (1.0) | 6.0% (1.1) | 3.0% (0.8) | 1.17 (0.04) |  |
| Normal, difference of 0.5 SD | 10 | 95.2% (1.0) | 2.6% (0.7) | 5.8% (1.0) | 1.10 (0.04) |  |
| Normal, difference of 0.5 SD, classic priors | 10 | 97.0% (0.8) | 3.8% (0.9) | 3.8% (0.9) | 1.22 (0.04) |  |
| Normal, difference of 2 SD | 10 | 95.8% (0.9) | 2.0% (0.6) | 6.4% (1.1) | 1.16 (0.04) |  |
| Normal, difference of 2 SD, classic priors | 10 | 96.8% (0.8) | 3.0% (0.8) | 4.8% (1.0) | 1.18 (0.04) |  |
| Normal, difference of 0 SD | 20 | 93.6% (1.1) | 4.8% (1.0) | 5.0% (1.0) | 1.05 (0.03) |  |
| Normal, difference of 0 SD, classic priors | 20 | 97.8% (0.7) | 2.2% (0.7) | 3.4% (0.8) | 1.11 (0.04) |  |
| Normal, difference of 0.5 SD | 20 | 96.0% (0.9) | 3.2% (0.8) | 6.0% (1.1) | 1.06 (0.03) |  |
| Normal, difference of 0.5 SD, classic priors | 20 | 94.6% (1.0) | 5.0% (1.0) | 4.8% (1.0) | 1.04 (0.03) |  |
| Normal, difference of 2 SD | 20 | 96.0% (0.9) | 3.8% (0.9) | 4.2% (0.9) | 1.06 (0.03) |  |
| Normal, difference of 2 SD, classic priors | 20 | 95.2% (1.0) | 3.8% (0.9) | 4.8% (1.0) | 1.06 (0.03) |  |
| Normal, difference of 0 SD | 50 | 95.6% (0.9) | 4.0% (0.9) | 6.0% (1.1) | 1.01 (0.03) |  |
| Normal, difference of 0.5 SD | 50 | 95.0% (1.0) | 4.6% (0.9) | 5.8% (1.0) | 1.03 (0.03) |  |
| Normal, difference of 2 SD | 50 | 93.8% (1.1) | 5.0% (1.0) | 6.6% (1.1) | 0.99 (0.03) |  |
| Normal, difference of 0 SD | 200 | 96.4% (0.8) | 5.2% (1.0) | 4.6% (0.9) | 1.02 (0.03) |  |
| Normal, difference of 0.5 SD | 200 | 95.8% (0.9) | 3.6% (0.8) | 6.2% (1.1) | 1.02 (0.03) |  |
| Normal, difference of 2 SD | 200 | 93.2% (1.1) | 5.6% (1.0) | 6.0% (1.1) | 0.96 (0.03) |  |
| Normal, one group with three times the SD | 20 | 95.2% (1.0) | 4.6% (0.9) | 4.8% (1.0) | 1.03 (0.03) |  |
| The small group has three times the SD |  | 93.8% (1.1) | 5.0% (1.0) | 5.0% (1.0) | 1.07 (0.04) |  |
| The large group has three times the SD |  | 96.0% (0.9) | 3.4% (0.8) | 4.8% (1.0) | 1.11 (0.04) |  |
| Student-t, 2.2 degrees of freedom | 30 | 97.4% (0.7) | 3.0% (0.8) | 3.2% (0.8) | 1.26 (0.04) |  |
| Student-t, 2.2 degrees of freedom | 300 | 94.4% (1.0) | 6.2% (1.1) | 6.4% (1.1) | 0.95 (0.03) |  |
| Cauchy | 30 | 97.4% (0.7) | 3.4% (0.8) | 3.0% (0.8) | 1.22 (0.04) |  |
| Cauchy | 300 | 94.2% (1.0) | 5.0% (1.0) | 6.4% (1.1) | 0.97 (0.03) |  |
| Normal, 1% of outliers | 30 | 95.4% (0.9) | 4.4% (0.9) | 3.4% (0.8) | 1.05 (0.03) |  |
| Normal, 1% of outliers | 300 | 94.0% (1.1) | 5.6% (1.0) | 4.4% (0.9) | 1.00 (0.03) |  |
| Normal, 5% of outliers on one side | 30 | 96.4% (0.8) | 4.0% (0.9) | 2.8% (0.7) | 1.11 (0.04) |  |
| Normal, 5% of outliers on one side | 300 | 95.4% (0.9) | 6.2% (1.1) | 3.4% (0.8) | 1.00 (0.03) |  |
| Uniform | 30 | 95.0% (1.0) | 4.6% (0.9) | 4.0% (0.9) | 1.06 (0.03) |  |
| Uniform | 300 | 95.0% (1.0) | 5.0% (1.0) | 3.4% (0.8) | 1.00 (0.03) |  |
| Two separate peaks | 30 | 96.2% (0.9) | 5.0% (1.0) | 6.0% (1.1) | 1.01 (0.03) |  |
| Two separate peaks | 300 | 95.0% (1.0) | 5.2% (1.0) | 4.8% (1.0) | 0.99 (0.03) |  |
| Lognormal, log SD 0.8 | 30 | 96.4% (0.8) | 3.8% (0.9) | 4.6% (0.9) | 1.15 (0.04) |  |
| Lognormal, log SD 0.8 | 300 | 96.4% (0.8) | 4.2% (0.9) | 4.0% (0.9) | 1.04 (0.03) |  |
| Values: gamma_shift | 30 | 95.6% (0.9) | 3.6% (0.8) | 5.0% (1.0) | 1.17 (0.05) |  |
| Values: gamma_shift | 300 | 95.2% (1.0) | 3.8% (0.9) | 4.2% (0.9) | 1.08 (0.03) |  |
| Lognormal, log SD 1.5 | 30 | 96.4% (0.8) | 6.4% (1.1) | 3.0% (0.8) | 1.14 (0.04) |  |
| Lognormal, log SD 1.5 | 300 | 95.4% (0.9) | 5.2% (1.0) | 3.4% (0.8) | 1.01 (0.03) |  |
| Rounded to whole numbers | 30 | 94.3% (2.5) | 5.7% (2.5) | 8.0% (2.9) | 0.97 (0.07) | 82% |
| Rounded to whole numbers | 300 | 100.0% (0.0) | 3.8% (3.8) | 0.0% (0.0) | 1.02 (0.14) | 95% |
| Normal | 20,000 | 94.0% (1.1) | 5.2% (1.0) | 4.2% (0.9) | 0.98 (0.03) |  |
| Normal, far from zero |  | 95.6% (0.9) | 4.8% (1.0) | 4.0% (0.9) | 1.04 (0.03) |  |
| Normal, six groups | 30 | 95.2% (1.0) | 1.8% (0.6) | 6.0% (1.1) | 1.07 (0.03) |  |

### Conversions (`family = "binomial"`)

The default holds from a rate of 0.0005 to one of 0.995. When almost
nobody or almost everybody converts and the group is small, the interval
is wider than it needs to be. The independent Beta(1, 1) priors push
rare rates up: look at the last column.

| Data | Rows per group | Right intervals | Wrong launches | Wrong stops | Spread | Group error | Right lifts |
|:---|---:|---:|---:|---:|---:|---:|---:|
| Rate 0.0005, relative lift 0 | 20,000 | 96.8% (0.8) | 3.4% (0.8) | 4.8% (1.0) | 1.12 (0.04) | -2.9% (1.3) | 96.2% (0.9) |
| Rate 0.0005, relative lift 0.3 | 20,000 | 96.8% (0.8) | 3.2% (0.8) | 4.6% (0.9) | 1.10 (0.04) | -1.9% (1.3) | 97.0% (0.8) |
| Rate 0.002, relative lift 0 | 1,000 | 100.0% (0.0) | 0.4% (0.3) | 0.4% (0.3) | 1.72 (0.06) | -11.3% (2.4) | 100.0% (0.0) |
| Rate 0.002, relative lift 0, independent priors | 1,000 | 98.6% (0.5) | 2.6% (0.7) | 2.0% (0.6) | 1.32 (0.04) | 38.0% (3.2) | 98.6% (0.5) |
| Rate 0.002, relative lift 0.3 | 1,000 | 98.6% (0.5) | 0.4% (0.3) | 5.6% (1.0) | 1.54 (0.05) | -3.2% (2.4) | 99.0% (0.4) |
| Rate 0.002, relative lift 0.3, independent priors | 1,000 | 98.8% (0.5) | 1.6% (0.6) | 2.8% (0.7) | 1.32 (0.04) | 34.4% (3.0) | 98.8% (0.5) |
| Rate 0.002, relative lift 0 | 20,000 | 95.8% (0.9) | 4.6% (0.9) | 4.4% (0.9) | 1.04 (0.03) | -1.0% (0.7) | 96.0% (0.9) |
| Rate 0.002, relative lift 0.3 | 20,000 | 95.4% (0.9) | 4.6% (0.9) | 4.0% (0.9) | 1.04 (0.03) | -0.0% (0.7) | 95.8% (0.9) |
| Rate 0.01, relative lift 0 | 1,000 | 96.8% (0.8) | 4.8% (1.0) | 3.0% (0.8) | 1.13 (0.04) | -3.6% (1.3) | 96.0% (0.9) |
| Rate 0.01, relative lift 0, independent priors | 1,000 | 96.0% (0.9) | 4.0% (0.9) | 5.2% (1.0) | 1.07 (0.03) | 5.9% (1.4) | 95.4% (0.9) |
| Rate 0.01, relative lift 0.3 | 1,000 | 96.4% (0.8) | 2.8% (0.7) | 5.4% (1.0) | 1.11 (0.04) | -1.0% (1.3) | 95.8% (0.9) |
| Rate 0.01, relative lift 0.3, independent priors | 1,000 | 96.8% (0.8) | 5.4% (1.0) | 4.6% (0.9) | 1.07 (0.03) | 5.2% (1.4) | 96.4% (0.8) |
| Rate 0.01, relative lift 0 | 20,000 | 94.8% (1.0) | 4.2% (0.9) | 5.0% (1.0) | 0.99 (0.03) | 0.2% (0.3) | 94.6% (1.0) |
| Rate 0.01, relative lift 0.3 | 20,000 | 93.8% (1.1) | 5.2% (1.0) | 5.2% (1.0) | 0.98 (0.03) | 0.1% (0.3) | 94.2% (1.0) |
| Rate 0.1, relative lift 0 | 50 | 98.2% (0.6) | 2.2% (0.7) | 3.4% (0.8) | 1.27 (0.04) | -3.1% (1.6) | 98.0% (0.6) |
| Rate 0.1, relative lift 0, independent priors | 50 | 95.4% (0.9) | 5.4% (1.0) | 4.4% (0.9) | 1.06 (0.03) | 11.3% (1.8) | 95.2% (1.0) |
| Rate 0.1, relative lift 0.3 | 50 | 97.4% (0.7) | 2.6% (0.7) | 4.4% (0.9) | 1.16 (0.04) | -5.3% (1.7) | 97.0% (0.8) |
| Rate 0.1, relative lift 0.3, independent priors | 50 | 97.2% (0.7) | 2.8% (0.7) | 4.2% (0.9) | 1.11 (0.04) | 11.3% (1.7) | 97.2% (0.7) |
| Rate 0.1, relative lift 0 | 1,000 | 93.6% (1.1) | 5.0% (1.0) | 6.4% (1.1) | 1.01 (0.03) | 0.2% (0.4) | 94.4% (1.0) |
| Rate 0.1, relative lift 0, independent priors | 1,000 | 95.0% (1.0) | 5.8% (1.0) | 4.0% (0.9) | 1.03 (0.03) | 0.2% (0.4) | 95.0% (1.0) |
| Rate 0.1, relative lift 0.3 | 1,000 | 95.2% (1.0) | 4.6% (0.9) | 4.6% (0.9) | 1.04 (0.03) | 0.2% (0.4) | 95.6% (0.9) |
| Rate 0.1, relative lift 0.3, independent priors | 1,000 | 95.8% (0.9) | 4.0% (0.9) | 5.2% (1.0) | 1.02 (0.03) | 0.1% (0.4) | 95.6% (0.9) |
| Rate 0.1, relative lift 0 | 20,000 | 97.2% (0.7) | 4.6% (0.9) | 3.6% (0.8) | 1.02 (0.03) | -0.1% (0.1) | 97.0% (0.8) |
| Rate 0.1, relative lift 0.3 | 20,000 | 94.0% (1.1) | 5.2% (1.0) | 5.0% (1.0) | 0.96 (0.03) | 0.0% (0.1) | 94.0% (1.1) |
| Rate 0.5, relative lift 0 | 50 | 96.8% (0.8) | 4.8% (1.0) | 4.6% (0.9) | 0.99 (0.03) | -0.1% (0.6) | 97.0% (0.8) |
| Rate 0.5, relative lift 0, independent priors | 50 | 94.0% (1.1) | 4.2% (0.9) | 5.0% (1.0) | 0.98 (0.03) | -0.8% (0.7) | 94.6% (1.0) |
| Rate 0.5, relative lift 0.3 | 50 | 95.8% (0.9) | 3.0% (0.8) | 5.2% (1.0) | 1.05 (0.03) | 1.6% (0.6) | 96.6% (0.8) |
| Rate 0.5, relative lift 0.3, independent priors | 50 | 94.0% (1.1) | 6.0% (1.1) | 6.6% (1.1) | 0.97 (0.03) | 0.2% (0.6) | 94.2% (1.0) |
| Rate 0.5, relative lift 0 | 1,000 | 96.4% (0.8) | 4.0% (0.9) | 4.8% (1.0) | 1.03 (0.03) | 0.2% (0.1) | 96.4% (0.8) |
| Rate 0.5, relative lift 0, independent priors | 1,000 | 94.4% (1.0) | 6.2% (1.1) | 5.4% (1.0) | 0.97 (0.03) | 0.1% (0.1) | 94.2% (1.0) |
| Rate 0.5, relative lift 0.3 | 1,000 | 95.4% (0.9) | 5.4% (1.0) | 4.4% (0.9) | 1.03 (0.03) | 0.0% (0.1) | 95.2% (1.0) |
| Rate 0.5, relative lift 0.3, independent priors | 1,000 | 94.8% (1.0) | 5.8% (1.0) | 5.2% (1.0) | 0.99 (0.03) | -0.1% (0.1) | 95.0% (1.0) |
| Rate 0.5, relative lift 0 | 20,000 | 94.8% (1.0) | 6.8% (1.1) | 5.6% (1.0) | 0.96 (0.03) | -0.0% (0.0) | 95.0% (1.0) |
| Rate 0.5, relative lift 0.3 | 20,000 | 93.2% (1.1) | 7.4% (1.2) | 5.0% (1.0) | 0.94 (0.03) | -0.0% (0.0) | 93.0% (1.1) |
| Rate 0.9, relative lift 0 | 50 | 98.8% (0.5) | 3.4% (0.8) | 2.4% (0.7) | 1.24 (0.04) | 0.3% (0.2) | 98.8% (0.5) |
| Rate 0.9, relative lift 0, independent priors | 50 | 98.0% (0.6) | 3.6% (0.8) | 4.6% (0.9) | 1.13 (0.04) | -1.1% (0.2) | 97.8% (0.7) |
| Rate 0.9, relative lift 0.3 | 50 | 96.8% (0.8) | 1.8% (0.6) | 3.6% (0.8) | 1.25 (0.04) | 0.9% (0.2) | 97.2% (0.7) |
| Rate 0.9, relative lift 0.3, independent priors | 50 | 97.4% (0.7) | 3.6% (0.8) | 3.6% (0.8) | 1.15 (0.04) | -1.0% (0.2) | 97.0% (0.8) |
| Rate 0.9, relative lift 0 | 1,000 | 95.0% (1.0) | 4.8% (1.0) | 5.4% (1.0) | 1.00 (0.03) | 0.0% (0.0) | 95.0% (1.0) |
| Rate 0.9, relative lift 0, independent priors | 1,000 | 93.4% (1.1) | 4.0% (0.9) | 6.6% (1.1) | 0.98 (0.03) | -0.0% (0.0) | 93.8% (1.1) |
| Rate 0.9, relative lift 0.3 | 1,000 | 95.6% (0.9) | 3.4% (0.8) | 2.6% (0.7) | 1.07 (0.03) | 0.1% (0.0) | 95.8% (0.9) |
| Rate 0.9, relative lift 0.3, independent priors | 1,000 | 96.0% (0.9) | 4.2% (0.9) | 4.0% (0.9) | 1.02 (0.03) | -0.1% (0.0) | 96.0% (0.9) |
| Rate 0.9, relative lift 0 | 20,000 | 95.2% (1.0) | 3.4% (0.8) | 5.2% (1.0) | 1.04 (0.03) | 0.0% (0.0) | 95.6% (0.9) |
| Rate 0.9, relative lift 0.3 | 20,000 | 93.8% (1.1) | 5.2% (1.0) | 6.4% (1.1) | 0.97 (0.03) | 0.0% (0.0) | 93.8% (1.1) |
| Rate 0.995, relative lift 0 | 50 | 100.0% (0.0) | 0.0% (0.0) | 0.0% (0.0) | 3.89 (0.16) | -0.0% (0.0) | 100.0% (0.0) |
| Rate 0.995, relative lift 0, independent priors | 50 | 100.0% (0.0) | 0.0% (0.0) | 0.0% (0.0) | 2.48 (0.08) | -1.3% (0.0) | 100.0% (0.0) |
| Rate 0.995, relative lift 0.3 | 50 | 100.0% (0.0) | 0.0% (0.0) | 0.0% (0.0) | 3.96 (0.17) | -0.0% (0.0) | 100.0% (0.0) |
| Rate 0.995, relative lift 0.3, independent priors | 50 | 100.0% (0.0) | 0.0% (0.0) | 0.0% (0.0) | 2.39 (0.08) | -1.4% (0.0) | 100.0% (0.0) |
| Rate 0.995, relative lift 0 | 1,000 | 98.4% (0.6) | 2.6% (0.7) | 2.8% (0.7) | 1.29 (0.04) | 0.0% (0.0) | 98.2% (0.6) |
| Rate 0.995, relative lift 0, independent priors | 1,000 | 96.0% (0.9) | 3.8% (0.9) | 5.6% (1.0) | 1.13 (0.04) | -0.1% (0.0) | 95.4% (0.9) |
| Rate 0.995, relative lift 0.3 | 1,000 | 98.2% (0.6) | 1.6% (0.6) | 4.8% (1.0) | 1.31 (0.04) | 0.0% (0.0) | 98.4% (0.6) |
| Rate 0.995, relative lift 0.3, independent priors | 1,000 | 96.2% (0.9) | 4.2% (0.9) | 4.6% (0.9) | 1.16 (0.04) | -0.1% (0.0) | 96.0% (0.9) |
| Rate 0.995, relative lift 0 | 20,000 | 95.4% (0.9) | 4.6% (0.9) | 5.0% (1.0) | 1.08 (0.03) | 0.0% (0.0) | 95.4% (0.9) |
| Rate 0.995, relative lift 0.3 | 20,000 | 93.6% (1.1) | 6.6% (1.1) | 6.6% (1.1) | 0.95 (0.03) | 0.0% (0.0) | 94.2% (1.0) |

### Counts (`family = "count"`)

The intervals are right for rare and frequent events, and for users that
differ a little or a lot. A small dispersion means that few users have
most of the events. When half of the users can never have an event the
interval is wider than it needs to be, and a message says so.

| Data | Rows per group | Right intervals | Wrong launches | Wrong stops | Spread | Group error |
|:---|---:|---:|---:|---:|---:|---:|
| Mean 0.05, dispersion 0.2 | 1,000 | 96.4% (0.8) | 4.0% (0.9) | 5.8% (1.0) | 1.04 (0.03) | -0.8% (0.7) |
| Mean 0.05, dispersion 2 | 1,000 | 95.2% (1.0) | 3.6% (0.8) | 4.8% (1.0) | 1.03 (0.03) | -0.5% (0.7) |
| Mean 0.05, Poisson | 1,000 | 95.0% (1.0) | 2.6% (0.7) | 6.8% (1.1) | 1.05 (0.03) | 0.5% (0.6) |
| Mean 1, dispersion 0.2 | 50 | 98.4% (0.6) | 2.0% (0.6) | 3.6% (0.8) | 1.45 (0.05) | 2.5% (1.5) |
| Mean 1, dispersion 0.2 | 1,000 | 94.4% (1.0) | 4.0% (0.9) | 4.8% (1.0) | 1.04 (0.03) | 0.1% (0.3) |
| Mean 1, dispersion 2 | 50 | 96.4% (0.8) | 3.6% (0.8) | 2.8% (0.7) | 1.13 (0.04) | -0.8% (0.7) |
| Mean 1, dispersion 2 | 1,000 | 94.8% (1.0) | 5.4% (1.0) | 5.2% (1.0) | 0.98 (0.03) | 0.0% (0.2) |
| Mean 1, Poisson | 50 | 96.0% (0.9) | 2.4% (0.7) | 4.0% (0.9) | 1.16 (0.04) | 1.0% (0.6) |
| Mean 1, Poisson | 1,000 | 94.8% (1.0) | 5.2% (1.0) | 3.0% (0.8) | 1.00 (0.03) | -0.1% (0.1) |
| Mean 30, dispersion 0.2 | 50 | 98.4% (0.6) | 2.4% (0.7) | 2.2% (0.7) | 1.49 (0.05) | 4.8% (1.3) |
| Mean 30, dispersion 0.2 | 1,000 | 97.8% (0.7) | 5.4% (1.0) | 2.4% (0.7) | 1.06 (0.03) | 0.3% (0.3) |
| Mean 30, dispersion 2 | 50 | 97.6% (0.7) | 3.6% (0.8) | 4.8% (1.0) | 1.15 (0.04) | 1.0% (0.5) |
| Mean 30, dispersion 2 | 1,000 | 95.4% (0.9) | 5.2% (1.0) | 3.8% (0.9) | 1.00 (0.03) | -0.1% (0.1) |
| Mean 30, Poisson | 50 | 95.8% (0.9) | 3.8% (0.9) | 3.4% (0.8) | 1.07 (0.03) | -0.0% (0.1) |
| Mean 30, Poisson | 1,000 | 95.6% (0.9) | 6.0% (1.1) | 3.2% (0.8) | 1.03 (0.03) | 0.0% (0.0) |
| Half of the users never have events | 500 | 99.8% (0.2) | 0.4% (0.3) | 1.2% (0.5) | 1.42 (0.05) | 0.5% (0.2) |

### Means of anything (`family = "mean"`)

Right for every shape that we tried, with groups of equal size. With one
group ten times smaller and a long tail, the small one looks worse too
often. You get a warning there.

| Data | Rows per group | Right intervals | Wrong launches | Wrong stops | Spread | Group error |
|:---|---:|---:|---:|---:|---:|---:|
| Values: gamma, shape 0.5 | 100 | 96.2% (0.9) | 4.4% (0.9) | 4.2% (0.9) | 1.04 (0.03) | 0.4% (0.6) |
| Revenue, buyers spend: gamma, shape 0.5 | 1,000 | 92.8% (1.2) | 5.6% (1.0) | 5.8% (1.0) | 0.97 (0.03) | -0.2% (0.7) |
| Values: gamma, shape 0.5 | 2,000 | 93.8% (1.1) | 4.2% (0.9) | 7.6% (1.2) | 0.98 (0.03) | 0.1% (0.1) |
| Revenue, buyers spend: gamma, shape 0.5 | 20,000 | 93.2% (1.1) | 5.2% (1.0) | 5.6% (1.0) | 0.95 (0.03) | 0.1% (0.2) |
| Values: gamma, shape 2 | 100 | 95.8% (0.9) | 4.2% (0.9) | 4.8% (1.0) | 1.01 (0.03) | 0.2% (0.3) |
| Revenue, buyers spend: gamma, shape 2 | 1,000 | 94.8% (1.0) | 4.8% (1.0) | 4.2% (0.9) | 1.02 (0.03) | -0.4% (0.5) |
| Values: gamma, shape 2 | 2,000 | 93.8% (1.1) | 5.0% (1.0) | 5.0% (1.0) | 0.99 (0.03) | 0.0% (0.1) |
| Revenue, buyers spend: gamma, shape 2 | 20,000 | 95.2% (1.0) | 4.8% (1.0) | 5.8% (1.0) | 1.01 (0.03) | -0.1% (0.1) |
| Values: Weibull, shape 0.7 | 100 | 96.6% (0.8) | 3.4% (0.8) | 3.8% (0.9) | 1.08 (0.04) | -0.2% (0.6) |
| Revenue, buyers spend: Weibull, shape 0.7 | 1,000 | 94.4% (1.0) | 4.4% (0.9) | 6.6% (1.1) | 0.96 (0.03) | 0.3% (0.8) |
| Values: Weibull, shape 0.7 | 2,000 | 94.6% (1.0) | 4.4% (0.9) | 5.2% (1.0) | 1.02 (0.03) | -0.0% (0.1) |
| Revenue, buyers spend: Weibull, shape 0.7 | 20,000 | 93.0% (1.1) | 6.8% (1.1) | 5.2% (1.0) | 0.96 (0.03) | -0.1% (0.2) |
| Values: two kinds of buyers | 100 | 96.6% (0.8) | 2.4% (0.7) | 5.6% (1.0) | 1.06 (0.03) | -0.5% (0.5) |
| Revenue, buyers spend: two kinds of buyers | 1,000 | 95.4% (0.9) | 3.6% (0.8) | 5.8% (1.0) | 1.01 (0.03) | 0.6% (0.7) |
| Values: two kinds of buyers | 2,000 | 94.8% (1.0) | 6.2% (1.1) | 6.2% (1.1) | 0.98 (0.03) | 0.0% (0.1) |
| Revenue, buyers spend: two kinds of buyers | 20,000 | 94.0% (1.1) | 5.2% (1.0) | 3.8% (0.9) | 1.00 (0.03) | -0.1% (0.2) |
| Revenue, groups of 2000 and 2000 |  | 95.4% (0.9) | 4.8% (1.0) | 4.0% (0.9) | 1.02 (0.03) | -0.6% (0.7) |
| Revenue, groups of 5000 and 500 |  | 90.0% (1.3) | 1.8% (0.6) | 12.0% (1.5) | 1.03 (0.04) | -0.3% (0.5) |
| Revenue, groups of 45000 and 5000 |  | 94.8% (1.0) | 2.4% (0.7) | 8.0% (1.2) | 1.06 (0.03) | 0.1% (0.2) |

### Lognormal values (`family = "lognormal"`)

Right when the values are lognormal. With other shapes the mean of the
model is not the mean of the data, and more rows make the interval
*more* wrong, because it closes around the wrong number. A warning tells
you.

| Data | Rows per group | Right intervals | Wrong launches | Wrong stops | Spread | Group error |
|:---|---:|---:|---:|---:|---:|---:|
| Log SD 0.5 | 20 | 98.2% (0.6) | 3.6% (0.8) | 3.8% (0.9) | 1.24 (0.04) | 1.7% (0.5) |
| Log SD 0.5 | 200 | 95.0% (1.0) | 3.8% (0.9) | 6.2% (1.1) | 1.03 (0.03) | 0.2% (0.2) |
| Log SD 0.5 | 2,000 | 95.4% (0.9) | 4.0% (0.9) | 5.0% (1.0) | 1.03 (0.03) | 0.1% (0.1) |
| Log SD 1 | 20 | 97.6% (0.7) | 3.4% (0.8) | 5.4% (1.0) | 1.79 (0.07) | 5.9% (1.3) |
| Log SD 1 | 200 | 95.6% (0.9) | 4.4% (0.9) | 5.2% (1.0) | 1.01 (0.03) | 0.2% (0.4) |
| Log SD 1 | 2,000 | 97.0% (0.8) | 4.4% (0.9) | 3.0% (0.8) | 1.06 (0.03) | -0.0% (0.1) |
| Log SD 2 | 20 | 99.4% (0.3) | 4.8% (1.0) | 7.2% (1.2) | 66,420.75 (33157.70) | 38.8% (5.9) |
| Log SD 2 | 200 | 96.8% (0.8) | 6.4% (1.1) | 5.4% (1.0) | 1.16 (0.04) | 2.2% (1.1) |
| Log SD 2 | 2,000 | 96.0% (0.9) | 4.0% (0.9) | 4.6% (0.9) | 1.07 (0.03) | 0.4% (0.3) |
| Values: gamma, shape 0.5 | 100 | 98.2% (0.6) | 8.2% (1.2) | 6.2% (1.1) | 2.41 (0.52) | 293.4% (10.9) |
| Values: gamma, shape 0.5 | 2,000 | 79.8% (1.8) | 27.8% (2.0) | 1.4% (0.5) | 0.84 (0.03) | 235.4% (1.7) |
| Values: gamma, shape 2 | 100 | 99.2% (0.4) | 2.8% (0.7) | 1.2% (0.5) | 1.32 (0.04) | 6.2% (0.3) |
| Values: gamma, shape 2 | 2,000 | 97.8% (0.7) | 4.8% (1.0) | 1.0% (0.4) | 1.23 (0.04) | 5.4% (0.1) |
| Values: Weibull, shape 0.7 | 100 | 98.8% (0.5) | 4.4% (0.9) | 3.0% (0.8) | 1.48 (0.07) | 99.0% (3.1) |
| Values: Weibull, shape 0.7 | 2,000 | 89.0% (1.4) | 20.2% (1.8) | 0.4% (0.3) | 1.05 (0.03) | 86.3% (0.5) |
| Values: two kinds of buyers | 100 | 86.8% (1.5) | 8.4% (1.2) | 12.4% (1.5) | 0.81 (0.03) | -7.0% (0.4) |
| Values: two kinds of buyers | 2,000 | 82.6% (1.7) | 5.6% (1.0) | 21.0% (1.8) | 0.75 (0.02) | -7.8% (0.1) |

### Revenue with zeros (`family = "hurdle"`)

The same: right with lognormal amounts, wrong with others.

| Data | Rows per group | Right intervals | Wrong launches | Wrong stops | Spread | Group error |
|:---|---:|---:|---:|---:|---:|---:|
| Revenue, buyers spend: gamma, shape 0.5 | 1,000 | 98.2% (0.6) | 9.2% (1.3) | 5.2% (1.0) | 2.24 (0.42) | 277.9% (10.1) |
| Revenue, buyers spend: gamma, shape 0.5 | 20,000 | 81.8% (1.7) | 30.4% (2.1) | 1.4% (0.5) | 0.88 (0.03) | 232.1% (1.7) |
| Revenue, buyers spend: gamma, shape 2 | 1,000 | 96.4% (0.8) | 4.0% (0.9) | 2.8% (0.7) | 1.20 (0.04) | 6.3% (0.5) |
| Revenue, buyers spend: gamma, shape 2 | 20,000 | 96.0% (0.9) | 6.0% (1.1) | 2.2% (0.7) | 1.06 (0.03) | 5.4% (0.1) |
| Revenue, buyers spend: Weibull, shape 0.7 | 1,000 | 98.2% (0.6) | 6.2% (1.1) | 3.6% (0.8) | 1.40 (0.09) | 103.3% (3.3) |
| Revenue, buyers spend: Weibull, shape 0.7 | 20,000 | 89.0% (1.4) | 19.4% (1.8) | 0.4% (0.3) | 1.02 (0.03) | 85.6% (0.6) |
| Revenue, buyers spend: two kinds of buyers | 1,000 | 90.8% (1.3) | 6.8% (1.1) | 9.6% (1.3) | 0.88 (0.03) | -7.0% (0.6) |
| Revenue, buyers spend: two kinds of buyers | 20,000 | 89.2% (1.4) | 3.4% (0.8) | 13.8% (1.5) | 0.86 (0.03) | -7.9% (0.1) |
| Share who buy 0.01, log SD of the amounts 0.8 | 5,000 | 96.2% (0.9) | 4.6% (0.9) | 4.0% (0.9) | 1.09 (0.04) | 1.9% (0.9) |
| Share who buy 0.01, log SD of the amounts 1.6 | 5,000 | 98.8% (0.5) | 2.6% (0.7) | 4.4% (0.9) | 1.92 (0.11) | 9.2% (1.9) |
| Share who buy 0.05, log SD of the amounts 0.8 | 500 | 97.6% (0.7) | 2.8% (0.7) | 4.6% (0.9) | 1.25 (0.04) | 1.0% (1.2) |
| Share who buy 0.05, log SD of the amounts 1.6 | 500 | 99.4% (0.3) | 3.2% (0.8) | 5.8% (1.0) | 2,983.04 (1445.17) | 22.9% (3.2) |
| Share who buy 0.05, log SD of the amounts 0.8 | 5,000 | 96.0% (0.9) | 5.0% (1.0) | 4.4% (0.9) | 1.01 (0.03) | 1.1% (0.4) |
| Share who buy 0.05, log SD of the amounts 1.6 | 5,000 | 96.2% (0.9) | 4.2% (0.9) | 5.0% (1.0) | 1.11 (0.04) | 1.4% (0.8) |
| Share who buy 0.5, log SD of the amounts 0.8 | 500 | 94.0% (1.1) | 4.0% (0.9) | 5.4% (1.0) | 1.00 (0.03) | 0.3% (0.3) |
| Share who buy 0.5, log SD of the amounts 1.6 | 500 | 97.2% (0.7) | 5.4% (1.0) | 3.8% (0.9) | 1.13 (0.04) | 0.9% (0.7) |
| Share who buy 0.5, log SD of the amounts 0.8 | 5,000 | 95.6% (0.9) | 3.6% (0.8) | 5.2% (1.0) | 1.01 (0.03) | 0.1% (0.1) |
| Share who buy 0.5, log SD of the amounts 1.6 | 5,000 | 96.2% (0.9) | 5.4% (1.0) | 4.6% (0.9) | 1.05 (0.03) | 0.3% (0.2) |

### Time until something happens (`family = "survival"`)

The shape says how the risk changes with time: below 1 it falls, at 1
it’s constant, above 1 it rises. With users followed to the horizon of
30 days the intervals are right. In the rows “5 to 25 days” nobody
reached the horizon, and the last days are a guess.

| Data | Rows per group | Right intervals | Wrong launches | Wrong stops | Spread |
|:---|---:|---:|---:|---:|---:|
| Weibull, shape 0.5, followed 10 to 60 days | 50 | 92.4% (1.2) | 7.0% (1.1) | 5.2% (1.0) | 0.94 (0.03) |
| Weibull, shape 0.5, followed 5 to 25 days | 50 | 91.8% (1.2) | 6.2% (1.1) | 5.6% (1.0) | 0.94 (0.03) |
| Weibull, shape 0.5, followed 10 to 60 days | 500 | 93.8% (1.1) | 6.0% (1.1) | 4.6% (0.9) | 0.97 (0.03) |
| Weibull, shape 0.5, followed 5 to 25 days | 500 | 94.0% (1.1) | 5.0% (1.0) | 6.2% (1.1) | 1.00 (0.03) |
| Weibull, shape 1, followed 10 to 60 days | 50 | 94.4% (1.0) | 5.6% (1.0) | 5.0% (1.0) | 1.00 (0.03) |
| Weibull, shape 1, followed 5 to 25 days | 50 | 94.0% (1.1) | 5.8% (1.0) | 6.2% (1.1) | 0.97 (0.03) |
| Weibull, shape 1, followed 10 to 60 days | 500 | 92.6% (1.2) | 6.6% (1.1) | 6.4% (1.1) | 0.93 (0.03) |
| Weibull, shape 1, followed 5 to 25 days | 500 | 94.2% (1.0) | 4.8% (1.0) | 5.4% (1.0) | 0.98 (0.03) |
| Weibull, shape 2, followed 10 to 60 days | 50 | 93.2% (1.1) | 6.2% (1.1) | 5.4% (1.0) | 0.98 (0.03) |
| Weibull, shape 2, followed 5 to 25 days | 50 | 91.0% (1.3) | 5.2% (1.0) | 10.8% (1.4) | 0.90 (0.03) |
| Weibull, shape 2, followed 10 to 60 days | 500 | 96.0% (0.9) | 5.2% (1.0) | 5.4% (1.0) | 1.01 (0.03) |
| Weibull, shape 2, followed 5 to 25 days | 500 | 92.6% (1.2) | 5.4% (1.0) | 7.6% (1.2) | 0.96 (0.03) |

### With covariates

Nothing breaks: neither a covariate that explains nearly everything, nor
five that explain nothing, nor two copies of the same one.

| Data | Rows per group | Right intervals | Wrong launches | Wrong stops | Spread |
|:---|---:|---:|---:|---:|---:|
| Covariate with correlation 0.3 | 15 | 96.0% (0.9) | 3.4% (0.8) | 4.2% (0.9) | 1.18 (0.04) |
| Covariate with correlation 0.3 | 100 | 94.6% (1.0) | 4.2% (0.9) | 5.6% (1.0) | 1.04 (0.03) |
| Covariate with correlation 0.3 | 3,000 | 96.4% (0.8) | 4.2% (0.9) | 4.6% (0.9) | 1.02 (0.03) |
| Covariate with correlation 0.9 | 15 | 95.8% (0.9) | 2.2% (0.7) | 4.2% (0.9) | 1.13 (0.04) |
| Covariate with correlation 0.9 | 100 | 95.6% (0.9) | 3.4% (0.8) | 4.0% (0.9) | 1.05 (0.03) |
| Covariate with correlation 0.9 | 3,000 | 95.2% (1.0) | 3.6% (0.8) | 5.0% (1.0) | 1.03 (0.03) |
| Covariate with correlation 0.99 | 15 | 97.4% (0.7) | 3.2% (0.8) | 3.2% (0.8) | 1.20 (0.04) |
| Covariate with correlation 0.99 | 100 | 92.8% (1.2) | 6.2% (1.1) | 4.8% (1.0) | 0.96 (0.03) |
| Covariate with correlation 0.99 | 3,000 | 95.2% (1.0) | 5.4% (1.0) | 5.0% (1.0) | 1.01 (0.03) |
| Five covariates that say nothing | 30 | 97.8% (0.7) | 2.4% (0.7) | 2.8% (0.7) | 1.21 (0.04) |
| Two covariates nearly equal | 100 | 95.6% (0.9) | 4.8% (1.0) | 5.4% (1.0) | 1.02 (0.03) |
| Outcome with heavy tails | 100 | 94.8% (1.0) | 6.8% (1.1) | 3.2% (0.8) | 0.99 (0.03) |
| Conversions, rate 0.01 | 3,000 | 94.4% (1.0) | 4.6% (0.9) | 7.0% (1.1) | 0.99 (0.03) |

## 2. The main study

Nine kinds of data with the defaults of a normal user, 2,000 experiments
in each row. The limits were written before. `wrong model` is there to
fail: it asks the default model for the mean of revenue, and if it
passed, the tests would be useless.

| Scenario | Right intervals | Truth above the interval | Truth below it | Wrong launches | Bias over spread | Spread | Converged |
|:---|---:|---:|---:|---:|---:|---:|---:|
| normal | 94.2% (0.5) | 2.8% (0.4) | 2.6% (0.4) | 5.0% (0.5) | 0.00 (0.02) | 1.01 (0.02) | 100.0% (0.0) |
| unequal | 93.9% (0.5) | 3.0% (0.4) | 2.6% (0.4) | 5.0% (0.5) | -0.00 (0.02) | 0.99 (0.02) | 100.0% (0.0) |
| small | 96.0% (0.4) | 2.5% (0.3) | 1.6% (0.3) | 3.2% (0.4) | -0.07 (0.02) | 1.07 (0.02) | 100.0% (0.0) |
| heavy tails | 94.8% (0.5) | 2.4% (0.3) | 2.5% (0.3) | 4.7% (0.5) | 0.00 (0.02) | 0.99 (0.02) | 100.0% (0.0) |
| outliers | 94.5% (0.5) | 2.7% (0.4) | 2.6% (0.4) | 5.5% (0.5) | -0.03 (0.02) | 0.99 (0.02) | 100.0% (0.0) |
| skewed | 95.5% (0.5) | 2.5% (0.3) | 2.1% (0.3) | 4.9% (0.5) | -0.00 (0.02) | 1.02 (0.02) | 100.0% (0.0) |
| revenue | 94.8% (0.5) | 2.6% (0.4) | 2.5% (0.3) | 4.7% (0.5) | -0.03 (0.02) | 0.99 (0.02) | 100.0% (0.0) |
| revenue mean | 94.2% (0.5) | 3.3% (0.4) | 2.4% (0.3) | 4.7% (0.5) | -0.03 (0.02) | 0.98 (0.02) | 100.0% (0.0) |
| revenue sparse | 95.2% (0.5) | 3.2% (0.4) | 2.4% (0.3) | 5.0% (0.5) | 0.01 (0.02) | 1.09 (0.02) | 100.0% (0.0) |
| revenue sparse mean | 93.8% (0.5) | 5.2% (0.5) | 0.8% (0.2) | 2.9% (0.4) | 0.01 (0.02) | 0.99 (0.03) | 100.0% (0.0) |
| conversion | 94.1% (0.5) | 3.0% (0.4) | 2.5% (0.3) | 5.6% (0.5) | 0.01 (0.02) | 0.99 (0.02) | 100.0% (0.0) |
| orders | 94.8% (0.5) | 2.6% (0.4) | 2.4% (0.3) | 4.6% (0.5) | 0.00 (0.02) | 1.01 (0.02) | 100.0% (0.0) |
| retention | 94.8% (0.5) | 2.2% (0.3) | 2.8% (0.4) | 5.0% (0.5) | -0.01 (0.02) | 1.00 (0.02) | 100.0% (0.0) |
| before after | 94.0% (0.5) | 3.1% (0.4) | 2.5% (0.3) | 4.8% (0.5) | -0.02 (0.02) | 0.98 (0.02) | 100.0% (0.0) |
| four arms | 94.3% (0.3) | 2.8% (0.2) | 2.6% (0.2) | 5.2% (0.3) | -0.00 (0.02) | 0.98 (0.02) | 100.0% (0.0) |
| wrong model | 3.5% (0.4) | 96.2% (0.4) | 0.0% (0.0) | 0.0% (0.0) | -3.81 (0.06) | 0.99 (0.02) | 100.0% (0.0) |

## 3. Every promise of every function

Each function that gives a number promises something about it. There are
63 promises, and 62 are inside their limits. Read them like this:
*coverage* is the share of intervals that hold the truth, *false alarm*
how often a check rings with healthy data, *detected* how often it rings
with a real problem, and *gap* the largest distance between a stated
probability and what happened.

| Function | Promise | Result | Limits | Experiments | Inside? |
|:---|:---|---:|:---|---:|:---|
| uptake | uptake coverage | 0.951 | 0.925 to 0.975 | 4,000 | yes |
| pair | pair coverage | 0.953 | 0.925 to 0.975 | 1,000 | yes |
| ratings | ratings coverage | 0.936 | 0.925 to 0.975 | 4,000 | yes |
| clusters | cluster false alarm | 0.013 | 0 to 0.02 | 4,000 | yes |
| notes | notes false alarm | 0.003 | 0 to 0.01 | 2,000 | yes |
| notes | notes units false alarm | 0.003 | 0 to 0.01 | 2,000 | yes |
| notes | notes units detected | 1.000 | 0.9 to 1 | 2,000 | yes |
| notes | notes sizes detected | 1.000 | 0.9 to 1 | 2,000 | yes |
| notes | notes covariate detected | 0.998 | 0.9 to 1 | 2,000 | yes |
| notes | sample ratio by unit false alarm | 0.002 | 0 to 0.005 | 2,000 | yes |
| drift | drift false alarm | 0.010 | 0 to 0.02 | 4,000 | yes |
| ratio | ratio coverage | 0.950 | 0.925 to 0.975 | 4,000 | yes |
| aggregate | aggregate coverage | 0.947 | 0.925 to 0.975 | 1,000 | yes |
| aggregate | raw rows coverage | 0.612 | 0 to 0.9 | 1,000 | yes |
| surrogate | surrogate coverage | 0.944 | 0.925 to 0.975 | 1,000 | yes |
| quantiles | quantile model coverage | 0.952 | 0.925 to 0.975 | 1,000 | yes |
| quantiles | quantile data coverage | 0.940 | 0.925 to 0.975 | 1,000 | yes |
| quantiles | quantile band coverage | 0.925 | 0.925 to 1 | 1,000 | yes |
| frequentist | welch coverage | 0.954 | 0.925 to 0.975 | 1,000 | yes |
| frequentist | yuen coverage | 0.956 | 0.925 to 0.975 | 1,000 | yes |
| frequentist | tost error | 0.041 | 0 to 0.075 | 1,000 | yes |
| predictive interval | predictive interval coverage | 0.951 | 0.925 to 0.975 | 1,500 | yes |
| rank | rank calibration | 0.005 | 0 to 0.07 | 1,500 | yes |
| rank | rank false share | 0.047 | 0 to 0.3 | 1,500 | yes |
| pairs | pairs band coverage | 0.958 | 0.925 to 1 | 2,000 | yes |
| pairs | pairs pooled coverage | 0.960 | 0.925 to 0.975 | 2,000 | yes |
| pairs | pairs pooled error | 0.679 | 0 to 1 | 2,000 | yes |
| pairs | pairs pooled winner bias | 0.195 | -0.1 to 0.1 | 2,000 | no |
| predictive success | predictive success calibration | 0.027 | 0 to 0.07 | 4,000 | yes |
| power | power gap student | 0.013 | 0 to 0.06 | 1,000 | yes |
| power | power gap binomial | 0.015 | 0 to 0.06 | 1,000 | yes |
| power | power gap count | 0.021 | 0 to 0.06 | 1,000 | yes |
| power arms | power gap arms | 0.026 | 0 to 0.06 | 1,000 | yes |
| power arms | power gap best | 0.008 | 0 to 0.06 | 1,000 | yes |
| plan binomial | plan binomial false ship | 0.021 | 0 to 0.0375 | 2,000 | yes |
| plan arms | plan arms false ship | 0.023 | 0 to 0.0375 | 1,000 | yes |
| metrics | metrics false win | 0.030 | 0 to 0.075 | 1,500 | yes |
| metrics | metrics false guardrail | 0.039 | 0 to 0.075 | 1,500 | yes |
| calibrate | calibrate coverage | 0.959 | 0.925 to 1 | 1,000 | yes |
| launches | false launch gap | 0.026 | 0 to 0.05 | 1,000 | yes |
| launches | launch fdr | 0.094 | 0 to 0.15 | 1,000 | yes |
| design | design gap | 0.022 | 0 to 0.05 | 4,000,000 | yes |
| alarms | interaction false alarm | 0.052 | 0 to 0.075 | 4,000 | yes |
| alarms | overlap false alarm | 0.011 | 0 to 0.015 | 4,000 | yes |
| alarms | stability false alarm | 0.024 | 0 to 0.05 | 4,000 | yes |
| alarms | data false alarm | 0.015 | 0 to 0.05 | 4,000 | yes |
| alarms | interaction detected | 0.978 | 0.9 to 1 | 4,000 | yes |
| alarms | overlap detected | 0.923 | 0.9 to 1 | 4,000 | yes |
| alarms | stability detected | 0.952 | 0.9 to 1 | 4,000 | yes |
| alarms | data detected | 0.997 | 0.9 to 1 | 4,000 | yes |
| exposure | exposure false alarm | 0.051 | 0 to 0.075 | 2,000 | yes |
| exposure | exposure before false alarm | 0.011 | 0 to 0.015 | 2,000 | yes |
| exposure | exposure detected | 1.000 | 0.9 to 1 | 2,000 | yes |
| exposure | exposure settled coverage | 0.932 | 0.925 to 0.975 | 2,000 | yes |
| switchback | switchback coverage | 0.944 | 0.925 to 0.975 | 1,000 | yes |
| switchback | switchback events coverage | 0.365 | 0 to 0.9 | 1,000 | yes |
| switchback | switchback no washout coverage | 0.664 | 0 to 0.9 | 1,000 | yes |
| rare | rare rate error | 0.015 | -0.05 to 0.05 | 2,000 | yes |
| rare | rare coverage | 0.957 | 0.925 to 0.975 | 2,000 | yes |
| interference | interference false alarm | 0.048 | 0 to 0.075 | 1,000 | yes |
| healthy fits | check false alarm | 0.012 | 0 to 0.1 | 600 | yes |
| healthy fits | assumptions false alarm | 0.047 | 0 to 0.1 | 600 | yes |
| aa | aa false positive | 0.049 | 0.025 to 0.075 | 200 | yes |

Some lines deserve a comment:

- **raw rows**: the interval when the rows are sessions and not users.
  It has to fail, and it does. Its neighbour, *aggregate*, is the same
  data with one row per user.
- **switchback events** and **no washout**: the same lesson for tests
  that alternate in time. Counting events, or not waiting between
  blocks, gives intervals that are much too sure.
- **pairs pooled winner bias** is the promise that we don’t keep. After
  pooling, the winner of several groups still keeps 20% of a standard
  error of its luck. Without pooling it keeps much more. We preferred a
  prior that never takes away more than the luck.

## 4. Every size of an effect

The truth of each one was computed from two million raw values, without
the formulas of the package.

| Data | Number | Truth | Right 95% HDIs | Right equal-tailed intervals | Mean error |
|:---|:---|---:|---:|---:|---:|
| normal | lift pct | 10.000 | 94.4% (0.7) | 94.5% (0.7) | 0.010 (0.008) |
| normal | d scale | 0.392 | 94.2% (0.7) | 94.2% (0.7) | 0.039 (0.009) |
| normal | d sd | 0.392 | 93.6% (0.8) | 94.4% (0.7) | 0.004 (0.008) |
| normal | scale ratio | 1.500 | 95.4% (0.7) | 95.8% (0.6) | 0.000 (0.002) |
| normal | superiority | 0.610 | 93.8% (0.8) | 94.4% (0.7) | 0.002 (0.001) |
| normal | overlap | 0.762 | 94.7% (0.7) | 95.1% (0.7) | -0.009 (0.001) |
| heavy tails | lift pct | 10.000 | 95.0% (0.7) | 94.9% (0.7) | -0.010 (0.010) |
| heavy tails | d scale | 0.392 | 94.1% (0.7) | 94.4% (0.7) | -0.032 (0.010) |
| heavy tails | d sd | 0.277 | 94.1% (0.8) | 94.9% (0.7) | -0.016 (0.010) |
| heavy tails | scale ratio | 1.500 | 94.5% (0.7) | 94.6% (0.7) | 0.001 (0.003) |
| heavy tails | superiority | 0.595 | 94.3% (0.7) | 94.5% (0.7) | -0.004 (0.002) |
| heavy tails | overlap | 0.781 | 94.3% (0.7) | 94.7% (0.7) | -0.008 (0.002) |
| conversions | lift pct | 30.000 | 95.6% (0.6) | 96.0% (0.6) | -0.001 (0.012) |
| conversions | odds ratio | 1.345 | 95.6% (0.6) | 96.0% (0.6) | 0.000 (0.003) |
| conversions | superiority | 0.515 | 95.5% (0.7) | 95.4% (0.7) | -0.001 (0.000) |
| conversions | overlap | 0.970 | 93.2% (0.8) | 95.4% (0.7) | 0.001 (0.000) |
| rare conversions | lift pct | 50.000 | 95.0% (0.7) | 95.9% (0.6) | 0.047 (0.027) |
| rare conversions | odds ratio | 1.503 | 95.0% (0.7) | 95.9% (0.6) | 0.016 (0.009) |
| rare conversions | superiority | 0.501 | 95.2% (0.7) | 95.5% (0.7) | -0.000 (0.000) |
| rare conversions | overlap | 0.998 | 98.7% (0.4) | 98.6% (0.4) | 0.000 (0.000) |
| counts | lift pct | 25.000 | 95.7% (0.6) | 95.9% (0.6) | -0.000 (0.010) |
| counts | rate ratio | 1.250 | 95.7% (0.6) | 95.9% (0.6) | -0.000 (0.002) |
| counts | superiority | 0.554 | 96.1% (0.6) | 96.1% (0.6) | -0.001 (0.001) |
| counts | overlap | 0.920 | 95.2% (0.7) | 96.3% (0.6) | -0.006 (0.001) |
| lognormal | lift pct | 20.000 | 95.3% (0.7) | 95.8% (0.6) | 0.020 (0.017) |
| lognormal | superiority | 0.501 | 95.2% (0.7) | 95.2% (0.7) | 0.000 (0.001) |
| lognormal | overlap | 0.893 | 94.8% (0.7) | 95.0% (0.7) | -0.008 (0.001) |
| revenue | lift pct | 32.000 | 95.7% (0.6) | 95.7% (0.6) | 0.022 (0.014) |
| revenue | superiority | 0.510 | 96.2% (0.6) | 96.3% (0.6) | 0.000 (0.000) |
| retention | lift pct | 8.566 | 95.5% (0.7) | 95.7% (0.6) | 0.027 (0.011) |
| retention | survival difference | 0.075 | 95.9% (0.6) | 96.1% (0.6) | 0.013 (0.011) |

## 5. The alarms

For each assumption, data that meet it and data that break it. An alarm
should stay quiet with the first and ring with the second.

| Assumption | How we broke it | Rows per group | Data sets | Rings when all is fine | Rings when broken |
|:---|:---|---:|---:|---:|---:|
| Symmetric arms | lognormal values, log SD 1 | 500 | 1,000 | 0.0% (0.0) | 100.0% (0.0) |
| Tails of similar weight | one arm normal, the other t with 1.5 df | 500 | 1,000 | 0.0% (0.0) | 90.9% (0.9) |
| No value that repeats | 20% of zeros | 500 | 1,000 | 0.0% (0.0) | 100.0% (0.0) |
| A measurement, not a rating | ratings from 1 to 5 | 500 | 1,000 | 0.0% (0.0) | 100.0% (0.0) |
| Independent rows | 5 rows per user, correlation 0.2 | 500 | 1,000 | 0.0% (0.0) | 100.0% (0.0) |
| Assignment in the planned shares | 10% of one arm lost | 5,000 | 1,000 | 0.0% (0.0) | 100.0% (0.0) |
| Covariates from before the test | the treatment moves the covariate by 0.3 SD | 500 | 1,000 | 0.0% (0.0) | 86.1% (1.1) |
| Predictions like the data | two separate groups of values | 500 | 1,000 | 1.7% (0.4) | 100.0% (0.0) |
| No row decides the mean | one value 100 SDs away | 500 | 1,000 | 0.0% (0.0) | 100.0% (0.0) |
| A prior that the data don’t contradict | prior at 2 SDs give or take 0.3, true difference 0 | 100 | 1,000 | 0.0% (0.0) | 100.0% (0.0) |
| Counts like a negative binomial | half of the units always at zero | 2,000 | 1,000 | 0.0% (0.0) | 100.0% (0.0) |
| Censoring unrelated to the arm | one arm loses units twice as fast | 1,000 | 1,000 | 0.1% (0.1) | 100.0% (0.0) |

Rows of the same user, with more or less in common, and two tests that
measure if the units affect each other. `Gap` is the distance between
the effect by unit and the one by cluster, in standard errors:

| Study | Correlation | Rows per user | Users per group | Gap | Right intervals, rows | Right intervals, users | Alarm rings |
|:---|---:|---:|---:|---:|---:|---:|---:|
| rows | 0 | 5 | 100 |  | 94.4% (0.7) | 95.0% (0.7) | 0.0% (0.0) |
| rows | 0.02 | 5 | 100 |  | 95.5% (0.7) | 96.1% (0.6) | 0.9% (0.3) |
| rows | 0.05 | 5 | 100 |  | 92.0% (0.9) | 94.5% (0.7) | 19.0% (1.2) |
| rows | 0.1 | 5 | 100 |  | 90.3% (0.9) | 94.4% (0.7) | 83.4% (1.2) |
| rows | 0.3 | 5 | 100 |  | 77.3% (1.3) | 94.4% (0.7) | 100.0% (0.0) |
| rows | 0 | 20 | 100 |  | 95.6% (0.6) | 95.4% (0.7) | 0.0% (0.0) |
| rows | 0.02 | 20 | 100 |  | 91.1% (0.9) | 95.2% (0.7) | 67.3% (1.5) |
| rows | 0.05 | 20 | 100 |  | 86.1% (1.1) | 95.3% (0.7) | 100.0% (0.0) |
| rows | 0.1 | 20 | 100 |  | 75.5% (1.4) | 95.3% (0.7) | 100.0% (0.0) |
| rows | 0.3 | 20 | 100 |  | 54.2% (1.6) | 94.2% (0.7) | 100.0% (0.0) |
| rows | 0 | 5 | 400 |  | 94.8% (0.7) | 95.0% (0.7) | 0.0% (0.0) |
| rows | 0.02 | 5 | 400 |  | 93.4% (0.8) | 94.4% (0.7) | 11.2% (1.0) |
| rows | 0.05 | 5 | 400 |  | 92.2% (0.8) | 95.1% (0.7) | 87.7% (1.0) |
| rows | 0.1 | 5 | 400 |  | 89.6% (1.0) | 94.2% (0.7) | 100.0% (0.0) |
| rows | 0.3 | 5 | 400 |  | 81.7% (1.2) | 95.6% (0.6) | 100.0% (0.0) |
| rows | 0 | 20 | 400 |  | 94.3% (0.7) | 94.3% (0.7) | 0.3% (0.2) |
| rows | 0.02 | 20 | 400 |  | 91.2% (0.9) | 95.2% (0.7) | 100.0% (0.0) |
| rows | 0.05 | 20 | 400 |  | 82.9% (1.2) | 95.7% (0.6) | 100.0% (0.0) |
| rows | 0.1 | 20 | 400 |  | 75.2% (1.4) | 94.7% (0.7) | 100.0% (0.0) |
| rows | 0.3 | 20 | 400 |  | 59.0% (1.6) | 96.9% (0.5) | 100.0% (0.0) |
| interference |  |  | 400 | 0 |  |  | 4.2% (0.6) |
| interference |  |  | 400 | 1 |  |  | 15.8% (1.2) |
| interference |  |  | 400 | 2 |  |  | 50.5% (1.6) |
| interference |  |  | 400 | 3 |  |  | 84.1% (1.2) |
| interference |  |  | 400 | 4 |  |  | 97.3% (0.5) |

The alarm of the group sizes, when one group loses a part of its users,
read once and at each of 20 looks:

|     Users | Lost in one group | Rings, one look | Rings, 20 looks |
|----------:|------------------:|----------------:|----------------:|
|     1,000 |                0% |    0.08% (0.01) |    0.75% (0.06) |
|     1,000 |                1% |    0.12% (0.01) |    0.85% (0.06) |
|     1,000 |                2% |    0.17% (0.01) |    1.04% (0.07) |
|     1,000 |                5% |    0.66% (0.03) |    2.08% (0.10) |
|     1,000 |               10% |    4.75% (0.07) |    8.61% (0.20) |
|    10,000 |                0% |    0.11% (0.01) |    0.73% (0.06) |
|    10,000 |                1% |    0.29% (0.02) |    1.29% (0.08) |
|    10,000 |                2% |    1.12% (0.03) |    3.10% (0.12) |
|    10,000 |                5% |   22.55% (0.13) |   30.63% (0.33) |
|    10,000 |               10% |   96.70% (0.06) |   97.73% (0.11) |
|   100,000 |                0% |    0.09% (0.01) |    0.74% (0.06) |
|   100,000 |                1% |    4.48% (0.07) |    8.22% (0.19) |
|   100,000 |                2% |   45.49% (0.16) |   53.77% (0.35) |
|   100,000 |                5% |  100.00% (0.00) |  100.00% (0.00) |
|   100,000 |               10% |  100.00% (0.00) |  100.00% (0.00) |
| 1,000,000 |                0% |    0.09% (0.01) |    0.76% (0.06) |
| 1,000,000 |                1% |   95.73% (0.06) |   96.59% (0.13) |
| 1,000,000 |                2% |  100.00% (0.00) |  100.00% (0.00) |
| 1,000,000 |                5% |  100.00% (0.00) |  100.00% (0.00) |
| 1,000,000 |               10% |  100.00% (0.00) |  100.00% (0.00) |

The alarm about the shape of a mean rings before a lognormal mean is
used, and the one about skewness before a small group with a long tail
is trusted:

| Values | Rows per group | Lognormal mean over the true one | Alarm rings |
|:---|---:|---:|---:|
| lognormal, log SD 0.5 | 30 | 1.00 (0.00) | 0.3% (0.1) |
| lognormal, log SD 0.5 | 100 | 1.00 (0.00) | 0.0% (0.0) |
| lognormal, log SD 0.5 | 1,000 | 1.00 (0.00) | 0.0% (0.0) |
| lognormal, log SD 1 | 30 | 1.02 (0.00) | 0.5% (0.2) |
| lognormal, log SD 1 | 100 | 1.01 (0.00) | 0.4% (0.1) |
| lognormal, log SD 1 | 1,000 | 1.00 (0.00) | 0.9% (0.2) |
| lognormal, log SD 2 | 30 | 1.25 (0.01) | 0.6% (0.2) |
| lognormal, log SD 2 | 100 | 1.17 (0.01) | 0.4% (0.1) |
| lognormal, log SD 2 | 1,000 | 1.04 (0.00) | 0.4% (0.1) |
| gamma, shape 0.5 | 30 | 2.65 (0.06) | 40.8% (1.1) |
| gamma, shape 0.5 | 100 | 3.01 (0.03) | 97.8% (0.3) |
| gamma, shape 0.5 | 1,000 | 3.29 (0.01) | 100.0% (0.0) |
| gamma, shape 2 | 30 | 1.04 (0.00) | 9.4% (0.7) |
| gamma, shape 2 | 100 | 1.05 (0.00) | 44.4% (1.1) |
| gamma, shape 2 | 1,000 | 1.05 (0.00) | 100.0% (0.0) |
| Weibull, shape 0.7 | 30 | 1.66 (0.01) | 21.4% (0.9) |
| Weibull, shape 0.7 | 100 | 1.76 (0.01) | 81.4% (0.9) |
| Weibull, shape 0.7 | 1,000 | 1.85 (0.00) | 100.0% (0.0) |
| two kinds of buyers | 30 | 0.94 (0.00) | 29.1% (1.0) |
| two kinds of buyers | 100 | 0.93 (0.00) | 93.1% (0.6) |
| two kinds of buyers | 1,000 | 0.92 (0.00) | 100.0% (0.0) |

| Values | Reference | Treatment | Looks better | Looks worse | Alarm rings |
|:---|---:|---:|---:|---:|---:|
| lognormal, log SD 0.5 | 50 | 50 | 5.0% (0.3) | 5.1% (0.3) | 0.0% (0.0) |
| lognormal, log SD 0.5 | 500 | 500 | 5.7% (0.4) | 4.3% (0.3) | 0.0% (0.0) |
| lognormal, log SD 0.5 | 500 | 50 | 3.2% (0.3) | 7.8% (0.4) | 40.2% (0.8) |
| lognormal, log SD 0.5 | 1,000 | 500 | 4.2% (0.3) | 5.3% (0.4) | 0.0% (0.0) |
| lognormal, log SD 0.5 | 5,000 | 500 | 4.5% (0.3) | 6.2% (0.4) | 0.0% (0.0) |
| lognormal, log SD 0.5 | 45,000 | 5,000 | 4.7% (0.3) | 5.7% (0.4) | 0.0% (0.0) |
| lognormal, log SD 1 | 50 | 50 | 4.7% (0.3) | 4.8% (0.3) | 0.0% (0.0) |
| lognormal, log SD 1 | 500 | 500 | 5.1% (0.3) | 5.1% (0.3) | 0.0% (0.0) |
| lognormal, log SD 1 | 500 | 50 | 2.1% (0.2) | 13.0% (0.5) | 100.0% (0.0) |
| lognormal, log SD 1 | 1,000 | 500 | 4.8% (0.3) | 6.6% (0.4) | 0.9% (0.1) |
| lognormal, log SD 1 | 5,000 | 500 | 3.1% (0.3) | 7.8% (0.4) | 41.9% (0.8) |
| lognormal, log SD 1 | 45,000 | 5,000 | 4.5% (0.3) | 6.1% (0.4) | 0.3% (0.1) |
| gamma, shape 0.5 | 50 | 50 | 5.5% (0.4) | 5.3% (0.4) | 0.0% (0.0) |
| gamma, shape 0.5 | 500 | 500 | 4.6% (0.3) | 4.7% (0.3) | 0.0% (0.0) |
| gamma, shape 0.5 | 500 | 50 | 2.7% (0.3) | 9.3% (0.5) | 100.0% (0.0) |
| gamma, shape 0.5 | 1,000 | 500 | 4.4% (0.3) | 5.6% (0.4) | 0.0% (0.0) |
| gamma, shape 0.5 | 5,000 | 500 | 3.9% (0.3) | 6.1% (0.4) | 0.0% (0.0) |
| gamma, shape 0.5 | 45,000 | 5,000 | 4.1% (0.3) | 5.7% (0.4) | 0.0% (0.0) |
| normal | 50 | 50 | 5.4% (0.4) | 5.3% (0.4) | 0.0% (0.0) |
| normal | 500 | 500 | 5.1% (0.3) | 5.4% (0.4) | 0.0% (0.0) |
| normal | 500 | 50 | 5.5% (0.4) | 5.4% (0.4) | 0.0% (0.0) |
| normal | 1,000 | 500 | 5.2% (0.4) | 5.6% (0.4) | 0.0% (0.0) |
| normal | 5,000 | 500 | 5.3% (0.4) | 4.9% (0.3) | 0.0% (0.0) |
| normal | 45,000 | 5,000 | 5.5% (0.4) | 5.7% (0.4) | 0.0% (0.0) |
| conversions, 2% | 50 | 50 | 0.3% (0.1) | 0.5% (0.2) | 0.0% (0.0) |
| conversions, 2% | 500 | 500 | 4.7% (0.3) | 4.9% (0.3) | 0.0% (0.0) |
| conversions, 2% | 500 | 50 | 1.0% (0.2) | 0.0% (0.0) | 100.0% (0.0) |
| conversions, 2% | 1,000 | 500 | 3.8% (0.3) | 7.0% (0.4) | 0.1% (0.0) |
| conversions, 2% | 5,000 | 500 | 2.9% (0.3) | 8.6% (0.4) | 100.0% (0.0) |
| conversions, 2% | 45,000 | 5,000 | 4.2% (0.3) | 5.3% (0.4) | 0.0% (0.0) |
| revenue, 5% buy, log SD 1 | 50 | 50 | 2.5% (0.3) | 1.8% (0.2) | 0.0% (0.0) |
| revenue, 5% buy, log SD 1 | 500 | 500 | 5.0% (0.3) | 4.6% (0.3) | 0.0% (0.0) |
| revenue, 5% buy, log SD 1 | 500 | 50 | 0.6% (0.1) | 20.5% (0.7) | 100.0% (0.0) |
| revenue, 5% buy, log SD 1 | 1,000 | 500 | 2.7% (0.3) | 8.1% (0.4) | 39.7% (0.8) |
| revenue, 5% buy, log SD 1 | 5,000 | 500 | 1.8% (0.2) | 13.1% (0.5) | 100.0% (0.0) |
| revenue, 5% buy, log SD 1 | 45,000 | 5,000 | 2.9% (0.3) | 8.0% (0.4) | 46.7% (0.8) |
| revenue, 5% buy, log SD 1.5 | 50 | 50 | 1.6% (0.2) | 1.1% (0.2) | 0.0% (0.0) |
| revenue, 5% buy, log SD 1.5 | 500 | 500 | 4.4% (0.3) | 4.1% (0.3) | 0.0% (0.0) |
| revenue, 5% buy, log SD 1.5 | 500 | 50 | 0.2% (0.1) | 25.1% (0.7) | 100.0% (0.0) |
| revenue, 5% buy, log SD 1.5 | 1,000 | 500 | 2.4% (0.2) | 8.2% (0.4) | 90.8% (0.5) |
| revenue, 5% buy, log SD 1.5 | 5,000 | 500 | 0.7% (0.1) | 19.8% (0.6) | 100.0% (0.0) |
| revenue, 5% buy, log SD 1.5 | 45,000 | 5,000 | 1.8% (0.2) | 11.7% (0.5) | 100.0% (0.0) |

In this second table nothing changed between the groups, so “looks
better” and “looks worse” should both be 5%.

When the treatment multiplies values with a long tail, the groups have
the same size and different spreads. The interval of the means then
falls on one side of the truth too often. Each side should miss in 2.5%
of the tests:

| Rows per group | Buyers | Log SD | Times the amount | Interval below | Interval above | Message comes | Misses without message |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 2,000 | 10% | 0.8 | 0.62 | 2.1% (0.1) | 3.1% (0.2) | 27.0% (0.4) | 5.5% (0.3) |
| 50,000 | 10% | 0.8 | 0.62 | 2.4% (0.2) | 2.7% (0.2) | 0.1% (0.0) | 5.1% (0.2) |
| 5,000 | 10% | 1.5 | 0.62 | 1.1% (0.1) | 4.4% (0.2) | 90.9% (0.3) | 11.3% (1.1) |
| 5,000 | 5% | 1.5 | 0.62 | 0.9% (0.1) | 4.8% (0.2) | 96.0% (0.2) | 10.6% (1.5) |
| 20,000 | 1% | 1.5 | 0.62 | 0.8% (0.1) | 4.9% (0.2) | 97.2% (0.2) | 9.7% (1.8) |
| 5,000 | 10% | 2.5 | 0.62 | 0.1% (0.0) | 8.0% (0.3) | 99.9% (0.0) |  |
| 2,000 | 10% | 0.8 | 1.00 | 2.3% (0.1) | 2.3% (0.2) | 27.4% (0.4) | 5.0% (0.3) |
| 50,000 | 10% | 0.8 | 1.00 | 2.4% (0.2) | 2.9% (0.2) | 0.1% (0.0) | 5.3% (0.2) |
| 5,000 | 10% | 1.5 | 1.00 | 2.0% (0.1) | 2.3% (0.1) | 90.3% (0.3) | 7.3% (0.8) |
| 5,000 | 5% | 1.5 | 1.00 | 2.2% (0.1) | 2.1% (0.1) | 96.1% (0.2) | 7.9% (1.4) |
| 20,000 | 1% | 1.5 | 1.00 | 2.2% (0.1) | 2.1% (0.1) | 97.1% (0.2) | 11.5% (1.9) |
| 5,000 | 10% | 2.5 | 1.00 | 1.4% (0.1) | 1.3% (0.1) | 99.9% (0.0) |  |
| 2,000 | 10% | 0.8 | 1.20 | 2.7% (0.2) | 2.0% (0.1) | 26.8% (0.4) | 4.9% (0.3) |
| 50,000 | 10% | 0.8 | 1.20 | 2.9% (0.2) | 2.4% (0.2) | 0.1% (0.0) | 5.3% (0.2) |
| 5,000 | 10% | 1.5 | 1.20 | 2.9% (0.2) | 1.7% (0.1) | 90.8% (0.3) | 8.5% (0.9) |
| 5,000 | 5% | 1.5 | 1.20 | 2.6% (0.2) | 1.3% (0.1) | 96.0% (0.2) | 6.9% (1.3) |
| 20,000 | 1% | 1.5 | 1.20 | 2.9% (0.2) | 1.4% (0.1) | 97.0% (0.2) | 9.3% (1.7) |
| 5,000 | 10% | 2.5 | 1.20 | 3.0% (0.2) | 0.5% (0.1) | 99.9% (0.0) |  |
| 2,000 | 10% | 0.8 | 1.60 | 3.4% (0.2) | 1.8% (0.1) | 28.2% (0.4) | 5.5% (0.3) |
| 50,000 | 10% | 0.8 | 1.60 | 2.4% (0.2) | 2.2% (0.1) | 0.1% (0.0) | 4.7% (0.2) |
| 5,000 | 10% | 1.5 | 1.60 | 4.4% (0.2) | 1.4% (0.1) | 90.9% (0.3) | 7.2% (0.9) |
| 5,000 | 5% | 1.5 | 1.60 | 4.4% (0.2) | 1.0% (0.1) | 95.8% (0.2) | 11.4% (1.5) |
| 20,000 | 1% | 1.5 | 1.60 | 4.9% (0.2) | 1.0% (0.1) | 96.7% (0.2) | 12.2% (1.8) |
| 5,000 | 10% | 2.5 | 1.60 | 8.2% (0.3) | 0.1% (0.0) | 99.9% (0.0) |  |

## 6. Priors and very small samples

Right intervals for each candidate of the default prior, with a true
difference of 0 to 4 SDs. The columns are the rows per group. `sd_2.5`
is our default and `sd_1` the one of the first versions.

| Prior    | True difference, SDs |     5 |    10 |    20 |    50 |   200 |
|:---------|---------------------:|------:|------:|------:|------:|------:|
| cauchy_1 |                  0.0 | 98.4% | 96.9% | 96.9% | 96.0% | 94.9% |
| cauchy_1 |                  0.2 | 98.0% | 97.4% | 96.5% | 96.0% | 94.8% |
| cauchy_1 |                  0.5 | 96.9% | 96.0% | 95.5% | 94.5% | 93.5% |
| cauchy_1 |                  1.0 | 91.5% | 94.0% | 94.8% | 94.5% | 94.8% |
| cauchy_1 |                  2.0 | 88.7% | 93.2% | 93.6% | 93.8% | 95.4% |
| cauchy_1 |                  4.0 | 96.1% | 95.5% | 95.2% | 94.0% | 94.7% |
| sd_1     |                  0.0 | 98.2% | 96.5% | 96.6% | 95.3% | 94.5% |
| sd_1     |                  0.2 | 97.6% | 97.1% | 96.4% | 95.8% | 94.7% |
| sd_1     |                  0.5 | 96.7% | 96.2% | 95.5% | 94.8% | 93.5% |
| sd_1     |                  1.0 | 91.7% | 94.3% | 94.9% | 94.7% | 94.5% |
| sd_1     |                  2.0 | 85.4% | 91.2% | 92.5% | 93.2% | 95.1% |
| sd_1     |                  4.0 | 92.4% | 93.3% | 94.0% | 93.7% | 94.8% |
| sd_1.5   |                  0.0 | 97.2% | 95.5% | 96.0% | 95.2% | 94.8% |
| sd_1.5   |                  0.2 | 96.2% | 96.7% | 95.9% | 95.5% | 94.8% |
| sd_1.5   |                  0.5 | 96.7% | 95.9% | 95.5% | 94.8% | 93.2% |
| sd_1.5   |                  1.0 | 93.5% | 95.5% | 96.0% | 94.9% | 94.8% |
| sd_1.5   |                  2.0 | 91.2% | 94.7% | 94.3% | 93.9% | 95.2% |
| sd_1.5   |                  4.0 | 95.8% | 95.4% | 95.0% | 94.1% | 95.0% |
| sd_10    |                  0.0 | 96.0% | 94.8% | 95.8% | 95.2% | 94.4% |
| sd_10    |                  0.2 | 95.4% | 96.3% | 95.2% | 95.4% | 94.2% |
| sd_10    |                  0.5 | 96.7% | 95.7% | 96.0% | 94.4% | 93.7% |
| sd_10    |                  1.0 | 95.3% | 96.3% | 95.9% | 95.1% | 95.0% |
| sd_10    |                  2.0 | 95.2% | 95.7% | 95.2% | 94.5% | 95.3% |
| sd_10    |                  4.0 | 97.4% | 95.9% | 95.5% | 94.3% | 94.8% |
| sd_2     |                  0.0 | 96.8% | 95.0% | 95.8% | 95.0% | 95.0% |
| sd_2     |                  0.2 | 95.9% | 96.6% | 95.7% | 95.5% | 94.6% |
| sd_2     |                  0.5 | 96.8% | 95.8% | 95.8% | 94.6% | 93.3% |
| sd_2     |                  1.0 | 94.5% | 95.6% | 96.0% | 95.0% | 95.0% |
| sd_2     |                  2.0 | 93.0% | 95.2% | 94.4% | 94.3% | 95.5% |
| sd_2     |                  4.0 | 96.8% | 95.8% | 95.4% | 94.5% | 94.7% |
| sd_2.5   |                  0.0 | 96.5% | 95.1% | 95.6% | 95.2% | 94.7% |
| sd_2.5   |                  0.2 | 95.9% | 96.4% | 95.9% | 95.3% | 94.6% |
| sd_2.5   |                  0.5 | 96.7% | 95.9% | 95.9% | 94.3% | 93.2% |
| sd_2.5   |                  1.0 | 95.0% | 96.1% | 95.9% | 95.2% | 95.0% |
| sd_2.5   |                  2.0 | 93.8% | 95.3% | 95.1% | 94.7% | 95.6% |
| sd_2.5   |                  4.0 | 97.0% | 96.0% | 95.5% | 94.0% | 94.4% |
| t3_1     |                  0.0 | 98.2% | 96.7% | 97.0% | 95.7% | 95.1% |
| t3_1     |                  0.2 | 97.9% | 97.4% | 96.5% | 95.7% | 95.2% |
| t3_1     |                  0.5 | 97.0% | 96.2% | 95.8% | 94.5% | 93.3% |
| t3_1     |                  1.0 | 92.0% | 94.0% | 95.0% | 94.4% | 94.8% |
| t3_1     |                  2.0 | 87.6% | 93.1% | 93.6% | 93.5% | 95.3% |
| t3_1     |                  4.0 | 95.2% | 95.0% | 94.7% | 94.5% | 94.6% |
| t3_2     |                  0.0 | 97.2% | 95.0% | 95.8% | 95.0% | 94.8% |
| t3_2     |                  0.2 | 96.5% | 96.6% | 95.7% | 95.2% | 94.7% |
| t3_2     |                  0.5 | 96.9% | 95.9% | 96.0% | 95.0% | 93.5% |
| t3_2     |                  1.0 | 94.3% | 95.5% | 96.0% | 95.0% | 95.2% |
| t3_2     |                  2.0 | 92.8% | 95.1% | 94.7% | 94.2% | 95.6% |
| t3_2     |                  4.0 | 96.8% | 95.5% | 95.3% | 94.1% | 94.5% |

One group against a fixed value, near it or far from it. Without the
distance in the prior, a far value pulls the center:

| Rows | Distance, SDs | Prior         | Right intervals |    Bias, SDs |
|-----:|--------------:|:--------------|----------------:|-------------:|
|    5 |             0 | with distance |     90.8% (0.6) | -0.00 (0.01) |
|    5 |             0 | without       |     90.9% (0.6) | -0.00 (0.01) |
|    5 |             2 | with distance |     92.6% (0.6) | -0.01 (0.01) |
|    5 |             2 | without       |     93.2% (0.6) | -0.06 (0.01) |
|    5 |            10 | with distance |     92.3% (0.6) | -0.00 (0.01) |
|    5 |            10 | without       |     86.8% (0.8) | -1.01 (0.06) |
|   10 |             0 | with distance |     94.4% (0.5) |  0.00 (0.01) |
|   10 |             0 | without       |     94.5% (0.5) |  0.00 (0.01) |
|   10 |             2 | with distance |     94.8% (0.5) |  0.01 (0.01) |
|   10 |             2 | without       |     95.0% (0.5) | -0.02 (0.01) |
|   10 |            10 | with distance |     94.5% (0.5) | -0.01 (0.01) |
|   10 |            10 | without       |     92.6% (0.6) | -0.19 (0.01) |
|   50 |             0 | with distance |     94.3% (0.5) | -0.00 (0.00) |
|   50 |             0 | without       |     94.7% (0.5) | -0.00 (0.00) |
|   50 |             2 | with distance |     94.8% (0.5) |  0.00 (0.00) |
|   50 |             2 | without       |     94.8% (0.5) | -0.00 (0.00) |
|   50 |            10 | with distance |     94.3% (0.5) | -0.01 (0.00) |
|   50 |            10 | without       |     93.8% (0.5) | -0.04 (0.00) |

One group with few rows, or the differences of a few pairs.
`wide spread` has a prior on the SD 2.5 times as wide as the default
one:

| Design | Rows | Distance, SDs | Method | Right intervals | Width | Bias |
|:---|---:|---:|:---|---:|---:|---:|
| one group | 3 | 0 | default | 87.6% (0.6) | 2.38 (0.02) | 0.01 (0.01) |
| one group | 3 | 0 | wide spread | 92.9% (0.5) | 3.10 (0.03) | 0.01 (0.01) |
| one group | 3 | 0 | classic | 99.6% (0.1) | 17.28 (0.17) | 0.01 (0.01) |
| one group | 3 | 0 | t interval | 95.8% (0.4) | 4.40 (0.04) | 0.01 (0.01) |
| one group | 4 | 0 | default | 90.9% (0.5) | 2.19 (0.02) | -0.01 (0.01) |
| one group | 4 | 0 | wide spread | 95.0% (0.4) | 2.74 (0.02) | -0.00 (0.01) |
| one group | 4 | 0 | classic | 98.5% (0.2) | 4.76 (0.04) | -0.01 (0.01) |
| one group | 4 | 0 | t interval | 95.2% (0.4) | 2.98 (0.02) | -0.01 (0.01) |
| one group | 5 | 0 | default | 93.0% (0.5) | 1.97 (0.01) | -0.01 (0.01) |
| one group | 5 | 0 | wide spread | 95.8% (0.4) | 2.37 (0.02) | -0.01 (0.01) |
| one group | 5 | 0 | classic | 97.6% (0.3) | 2.99 (0.02) | -0.01 (0.01) |
| one group | 5 | 0 | t interval | 95.2% (0.4) | 2.33 (0.02) | -0.01 (0.01) |
| one group | 6 | 0 | default | 93.4% (0.5) | 1.79 (0.01) | -0.01 (0.01) |
| one group | 6 | 0 | wide spread | 95.9% (0.4) | 2.09 (0.01) | -0.01 (0.01) |
| one group | 6 | 0 | classic | 96.9% (0.3) | 2.34 (0.01) | -0.01 (0.01) |
| one group | 6 | 0 | t interval | 94.5% (0.4) | 1.99 (0.01) | -0.01 (0.01) |
| one group | 8 | 0 | default | 94.2% (0.4) | 1.55 (0.01) | 0.01 (0.01) |
| one group | 8 | 0 | wide spread | 95.5% (0.4) | 1.72 (0.01) | 0.01 (0.01) |
| one group | 8 | 0 | classic | 95.7% (0.4) | 1.77 (0.01) | 0.01 (0.01) |
| one group | 8 | 0 | t interval | 94.7% (0.4) | 1.62 (0.01) | 0.00 (0.01) |
| one group | 10 | 0 | default | 95.1% (0.4) | 1.37 (0.01) | 0.00 (0.01) |
| one group | 10 | 0 | wide spread | 96.0% (0.4) | 1.47 (0.01) | 0.00 (0.01) |
| one group | 10 | 0 | classic | 95.7% (0.4) | 1.48 (0.01) | 0.00 (0.01) |
| one group | 10 | 0 | t interval | 95.1% (0.4) | 1.39 (0.01) | 0.00 (0.01) |
| one group | 15 | 0 | default | 95.0% (0.4) | 1.10 (0.00) | 0.00 (0.00) |
| one group | 15 | 0 | wide spread | 95.8% (0.4) | 1.14 (0.00) | 0.00 (0.00) |
| one group | 15 | 0 | classic | 95.6% (0.4) | 1.13 (0.00) | 0.00 (0.00) |
| one group | 15 | 0 | t interval | 95.2% (0.4) | 1.09 (0.00) | 0.00 (0.00) |
| one group | 20 | 0 | default | 94.9% (0.4) | 0.93 (0.00) | -0.00 (0.00) |
| one group | 20 | 0 | wide spread | 95.2% (0.4) | 0.95 (0.00) | -0.00 (0.00) |
| one group | 20 | 0 | classic | 95.3% (0.4) | 0.94 (0.00) | -0.00 (0.00) |
| one group | 20 | 0 | t interval | 94.8% (0.4) | 0.92 (0.00) | -0.00 (0.00) |
| one group | 3 | 2 | default | 85.7% (0.6) | 2.47 (0.02) | -0.00 (0.01) |
| one group | 3 | 2 | wide spread | 91.2% (0.5) | 3.34 (0.03) | -0.01 (0.01) |
| one group | 3 | 2 | classic | 99.7% (0.1) | 17.17 (0.17) | 0.02 (0.01) |
| one group | 3 | 2 | t interval | 95.3% (0.4) | 4.36 (0.04) | 0.02 (0.01) |
| one group | 4 | 2 | default | 91.3% (0.5) | 2.25 (0.02) | -0.01 (0.01) |
| one group | 4 | 2 | wide spread | 94.5% (0.4) | 2.90 (0.02) | -0.01 (0.01) |
| one group | 4 | 2 | classic | 98.5% (0.2) | 4.68 (0.04) | 0.01 (0.01) |
| one group | 4 | 2 | t interval | 94.4% (0.4) | 2.93 (0.02) | 0.01 (0.01) |
| one group | 5 | 2 | default | 92.9% (0.5) | 2.04 (0.01) | -0.02 (0.01) |
| one group | 5 | 2 | wide spread | 95.5% (0.4) | 2.49 (0.02) | -0.03 (0.01) |
| one group | 5 | 2 | classic | 97.7% (0.3) | 2.99 (0.02) | -0.01 (0.01) |
| one group | 5 | 2 | t interval | 94.9% (0.4) | 2.33 (0.02) | -0.01 (0.01) |
| one group | 6 | 2 | default | 93.2% (0.5) | 1.86 (0.01) | -0.02 (0.01) |
| one group | 6 | 2 | wide spread | 95.4% (0.4) | 2.19 (0.01) | -0.02 (0.01) |
| one group | 6 | 2 | classic | 96.7% (0.3) | 2.34 (0.01) | -0.01 (0.01) |
| one group | 6 | 2 | t interval | 94.5% (0.4) | 1.99 (0.01) | -0.01 (0.01) |
| one group | 8 | 2 | default | 95.1% (0.4) | 1.60 (0.01) | -0.01 (0.01) |
| one group | 8 | 2 | wide spread | 96.4% (0.3) | 1.78 (0.01) | -0.01 (0.01) |
| one group | 8 | 2 | classic | 96.6% (0.3) | 1.79 (0.01) | 0.00 (0.01) |
| one group | 8 | 2 | t interval | 95.5% (0.4) | 1.63 (0.01) | 0.00 (0.01) |
| one group | 10 | 2 | default | 94.3% (0.4) | 1.40 (0.01) | -0.01 (0.01) |
| one group | 10 | 2 | wide spread | 95.4% (0.4) | 1.50 (0.01) | -0.01 (0.01) |
| one group | 10 | 2 | classic | 95.4% (0.4) | 1.48 (0.01) | -0.00 (0.01) |
| one group | 10 | 2 | t interval | 94.5% (0.4) | 1.39 (0.01) | -0.00 (0.01) |
| one group | 15 | 2 | default | 95.6% (0.4) | 1.11 (0.00) | -0.01 (0.00) |
| one group | 15 | 2 | wide spread | 96.1% (0.4) | 1.15 (0.00) | -0.01 (0.00) |
| one group | 15 | 2 | classic | 95.9% (0.4) | 1.12 (0.00) | -0.00 (0.00) |
| one group | 15 | 2 | t interval | 95.4% (0.4) | 1.09 (0.00) | -0.00 (0.00) |
| one group | 20 | 2 | default | 94.2% (0.4) | 0.94 (0.00) | -0.01 (0.00) |
| one group | 20 | 2 | wide spread | 94.8% (0.4) | 0.96 (0.00) | -0.01 (0.00) |
| one group | 20 | 2 | classic | 94.3% (0.4) | 0.94 (0.00) | -0.01 (0.00) |
| one group | 20 | 2 | t interval | 94.2% (0.4) | 0.92 (0.00) | -0.01 (0.00) |
| pairs | 3 | 0 | default | 85.4% (0.6) | 3.31 (0.03) | -0.01 (0.01) |
| pairs | 3 | 0 | wide spread | 91.1% (0.5) | 4.31 (0.04) | -0.01 (0.01) |
| pairs | 3 | 0 | classic | 99.7% (0.1) | 24.15 (0.25) | -0.01 (0.02) |
| pairs | 3 | 0 | t interval | 94.3% (0.4) | 6.13 (0.06) | -0.01 (0.02) |
| pairs | 5 | 0 | default | 92.8% (0.5) | 2.82 (0.02) | -0.00 (0.01) |
| pairs | 5 | 0 | wide spread | 95.9% (0.4) | 3.40 (0.02) | 0.00 (0.01) |
| pairs | 5 | 0 | classic | 97.5% (0.3) | 4.28 (0.03) | -0.00 (0.01) |
| pairs | 5 | 0 | t interval | 95.1% (0.4) | 3.34 (0.02) | -0.00 (0.01) |
| pairs | 6 | 0 | default | 94.1% (0.4) | 2.58 (0.02) | 0.01 (0.01) |
| pairs | 6 | 0 | wide spread | 96.2% (0.4) | 3.00 (0.02) | 0.01 (0.01) |
| pairs | 6 | 0 | classic | 96.7% (0.3) | 3.36 (0.02) | 0.01 (0.01) |
| pairs | 6 | 0 | t interval | 95.0% (0.4) | 2.86 (0.02) | 0.01 (0.01) |
| pairs | 10 | 0 | default | 94.8% (0.4) | 1.94 (0.01) | 0.02 (0.01) |
| pairs | 10 | 0 | wide spread | 96.2% (0.4) | 2.09 (0.01) | 0.01 (0.01) |
| pairs | 10 | 0 | classic | 95.7% (0.4) | 2.10 (0.01) | 0.02 (0.01) |
| pairs | 10 | 0 | t interval | 94.8% (0.4) | 1.98 (0.01) | 0.02 (0.01) |
| pairs | 20 | 0 | default | 95.3% (0.4) | 1.32 (0.00) | 0.01 (0.01) |
| pairs | 20 | 0 | wide spread | 95.7% (0.4) | 1.35 (0.00) | 0.01 (0.01) |
| pairs | 20 | 0 | classic | 95.5% (0.4) | 1.34 (0.00) | 0.01 (0.01) |
| pairs | 20 | 0 | t interval | 95.4% (0.4) | 1.31 (0.00) | 0.01 (0.01) |

Very small groups, with the default prior, the classic priors of `BEST`,
Welch’s interval and Yuen’s trimmed means on the same data.
`Sees a difference` is the share of 95% intervals that leave out zero.
Among those, `Wrong sign` is the share that points to the wrong side
(type S error) and `Too large by` the mean size of the estimate over the
true one (type M error; Gelman & Carlin, 2014):

| Rows per group | True difference, SDs | Method | Bias | Right intervals | Width | Sees a difference | Wrong sign | Too large by |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|
| 3 | 0.0 | default | -0.02 (0.02) | 96.2% (0.4) | 3.02 (0.02) | 3.8% (0.4) |  |  |
| 3 | 0.0 | classic | -0.03 (0.02) | 100.0% (0.0) | 33.64 (0.29) | 0.0% (0.0) |  |  |
| 3 | 0.0 | Welch | -0.03 (0.02) | 96.3% (0.4) | 4.98 (0.04) | 3.7% (0.4) |  |  |
| 3 | 0.0 | Yuen | -0.03 (0.02) | 96.3% (0.4) | 4.98 (0.04) | 3.7% (0.4) |  |  |
| 3 | 0.5 | default | -0.09 (0.02) | 95.8% (0.5) | 3.09 (0.02) | 5.3% (0.5) | 10.3% (2.9) | 3.08 (0.10) |
| 3 | 0.5 | classic | -0.01 (0.02) | 100.0% (0.0) | 34.22 (0.30) | 0.0% (0.0) |  |  |
| 3 | 0.5 | Welch | -0.01 (0.02) | 96.4% (0.4) | 4.99 (0.04) | 5.5% (0.5) | 9.2% (2.8) | 3.47 (0.10) |
| 3 | 0.5 | Yuen | -0.01 (0.02) | 96.4% (0.4) | 4.99 (0.04) | 5.5% (0.5) | 9.2% (2.8) | 3.47 (0.10) |
| 3 | 1.0 | default | -0.16 (0.02) | 93.0% (0.6) | 3.22 (0.02) | 12.1% (0.7) | 0.8% (0.6) | 1.80 (0.03) |
| 3 | 1.0 | classic | -0.00 (0.02) | 100.0% (0.0) | 33.72 (0.30) | 0.0% (0.0) |  |  |
| 3 | 1.0 | Welch | -0.00 (0.02) | 96.4% (0.4) | 4.95 (0.04) | 11.0% (0.7) | 1.4% (0.8) | 2.03 (0.04) |
| 3 | 1.0 | Yuen | -0.00 (0.02) | 96.4% (0.4) | 4.95 (0.04) | 11.0% (0.7) | 1.4% (0.8) | 2.03 (0.04) |
| 3 | 2.0 | default | -0.27 (0.02) | 91.9% (0.6) | 3.75 (0.02) | 37.5% (1.1) | 0.0% (0.0) | 1.15 (0.01) |
| 3 | 2.0 | classic | -0.02 (0.02) | 100.0% (0.0) | 34.16 (0.30) | 0.0% (0.0) |  |  |
| 3 | 2.0 | Welch | -0.02 (0.02) | 96.7% (0.4) | 4.99 (0.04) | 35.0% (1.1) | 0.0% (0.0) | 1.27 (0.01) |
| 3 | 2.0 | Yuen | -0.02 (0.02) | 96.7% (0.4) | 4.99 (0.04) | 35.0% (1.1) | 0.0% (0.0) | 1.27 (0.01) |
| 3 | 4.0 | default | -0.32 (0.02) | 96.5% (0.4) | 5.02 (0.02) | 89.2% (0.7) | 0.0% (0.0) | 0.95 (0.00) |
| 3 | 4.0 | classic | -0.00 (0.02) | 100.0% (0.0) | 34.44 (0.30) | 0.9% (0.2) | 0.0% (0.0) | 1.14 (0.05) |
| 3 | 4.0 | Welch | -0.00 (0.02) | 96.1% (0.4) | 4.94 (0.04) | 87.5% (0.7) | 0.0% (0.0) | 1.03 (0.00) |
| 3 | 4.0 | Yuen | -0.00 (0.02) | 96.1% (0.4) | 4.94 (0.04) | 87.5% (0.7) | 0.0% (0.0) | 1.03 (0.00) |
| 5 | 0.0 | default | 0.01 (0.01) | 96.8% (0.4) | 2.51 (0.01) | 3.2% (0.4) |  |  |
| 5 | 0.0 | classic | 0.02 (0.01) | 99.2% (0.2) | 4.42 (0.03) | 0.8% (0.2) |  |  |
| 5 | 0.0 | Welch | 0.02 (0.01) | 95.8% (0.4) | 2.92 (0.02) | 4.2% (0.4) |  |  |
| 5 | 0.0 | Yuen | 0.02 (0.02) | 95.7% (0.5) | 4.09 (0.04) | 4.3% (0.5) |  |  |
| 5 | 0.5 | default | -0.07 (0.01) | 96.7% (0.4) | 2.53 (0.01) | 7.4% (0.6) | 2.0% (1.2) | 2.71 (0.06) |
| 5 | 0.5 | classic | -0.01 (0.01) | 99.5% (0.2) | 4.39 (0.03) | 1.6% (0.3) | 3.2% (3.2) | 3.39 (0.13) |
| 5 | 0.5 | Welch | -0.01 (0.01) | 96.2% (0.4) | 2.91 (0.02) | 9.2% (0.6) | 3.8% (1.4) | 2.91 (0.05) |
| 5 | 0.5 | Yuen | -0.01 (0.01) | 96.1% (0.4) | 4.07 (0.04) | 6.9% (0.6) | 5.8% (2.0) | 2.96 (0.08) |
| 5 | 1.0 | default | -0.12 (0.01) | 95.0% (0.5) | 2.64 (0.01) | 22.1% (0.9) | 0.2% (0.2) | 1.56 (0.02) |
| 5 | 1.0 | classic | -0.00 (0.01) | 99.1% (0.2) | 4.44 (0.03) | 6.8% (0.6) | 0.0% (0.0) | 1.94 (0.04) |
| 5 | 1.0 | Welch | -0.00 (0.01) | 94.9% (0.5) | 2.94 (0.02) | 26.4% (1.0) | 0.4% (0.3) | 1.67 (0.02) |
| 5 | 1.0 | Yuen | -0.00 (0.02) | 96.0% (0.4) | 4.15 (0.04) | 15.7% (0.8) | 0.3% (0.3) | 1.69 (0.03) |
| 5 | 2.0 | default | -0.14 (0.01) | 95.3% (0.5) | 2.91 (0.01) | 72.7% (1.0) | 0.0% (0.0) | 1.05 (0.01) |
| 5 | 2.0 | classic | 0.03 (0.01) | 99.4% (0.2) | 4.44 (0.03) | 41.5% (1.1) | 0.0% (0.0) | 1.23 (0.01) |
| 5 | 2.0 | Welch | 0.03 (0.01) | 96.2% (0.4) | 2.94 (0.02) | 78.8% (0.9) | 0.0% (0.0) | 1.11 (0.01) |
| 5 | 2.0 | Yuen | 0.04 (0.02) | 95.7% (0.5) | 4.12 (0.04) | 51.6% (1.1) | 0.0% (0.0) | 1.18 (0.01) |
| 5 | 4.0 | default | -0.16 (0.01) | 97.1% (0.4) | 3.41 (0.02) | 100.0% (0.0) | 0.0% (0.0) | 0.96 (0.00) |
| 5 | 4.0 | classic | 0.02 (0.01) | 99.0% (0.2) | 4.46 (0.03) | 98.0% (0.3) | 0.0% (0.0) | 1.01 (0.00) |
| 5 | 4.0 | Welch | 0.02 (0.01) | 96.1% (0.4) | 2.95 (0.02) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 5 | 4.0 | Yuen | 0.01 (0.01) | 95.9% (0.4) | 4.16 (0.04) | 95.5% (0.5) | 0.0% (0.0) | 1.01 (0.00) |
| 8 | 0.0 | default | 0.01 (0.01) | 96.8% (0.4) | 2.04 (0.01) | 3.2% (0.4) |  |  |
| 8 | 0.0 | classic | 0.01 (0.01) | 97.6% (0.3) | 2.53 (0.01) | 2.4% (0.3) |  |  |
| 8 | 0.0 | Welch | 0.01 (0.01) | 95.0% (0.5) | 2.13 (0.01) | 5.0% (0.5) |  |  |
| 8 | 0.0 | Yuen | 0.01 (0.01) | 95.2% (0.5) | 2.31 (0.01) | 4.8% (0.5) |  |  |
| 8 | 0.5 | default | -0.04 (0.01) | 96.7% (0.4) | 2.06 (0.01) | 11.6% (0.7) | 1.3% (0.7) | 2.32 (0.04) |
| 8 | 0.5 | classic | 0.01 (0.01) | 98.0% (0.3) | 2.53 (0.01) | 8.2% (0.6) | 1.2% (0.9) | 2.62 (0.04) |
| 8 | 0.5 | Welch | 0.01 (0.01) | 96.0% (0.4) | 2.13 (0.01) | 15.2% (0.8) | 1.3% (0.7) | 2.41 (0.03) |
| 8 | 0.5 | Yuen | 0.01 (0.01) | 95.2% (0.5) | 2.31 (0.01) | 14.1% (0.8) | 1.8% (0.8) | 2.43 (0.04) |
| 8 | 1.0 | default | -0.09 (0.01) | 95.2% (0.5) | 2.10 (0.01) | 38.5% (1.1) | 0.0% (0.0) | 1.35 (0.01) |
| 8 | 1.0 | classic | -0.01 (0.01) | 97.7% (0.3) | 2.53 (0.01) | 30.8% (1.0) | 0.0% (0.0) | 1.52 (0.01) |
| 8 | 1.0 | Welch | -0.01 (0.01) | 94.6% (0.5) | 2.13 (0.01) | 45.0% (1.1) | 0.0% (0.0) | 1.41 (0.01) |
| 8 | 1.0 | Yuen | -0.01 (0.01) | 95.0% (0.5) | 2.32 (0.01) | 38.1% (1.1) | 0.0% (0.0) | 1.45 (0.01) |
| 8 | 2.0 | default | -0.10 (0.01) | 95.5% (0.5) | 2.21 (0.01) | 93.6% (0.5) | 0.0% (0.0) | 0.98 (0.01) |
| 8 | 2.0 | classic | 0.01 (0.01) | 97.9% (0.3) | 2.53 (0.01) | 90.7% (0.6) | 0.0% (0.0) | 1.05 (0.01) |
| 8 | 2.0 | Welch | 0.01 (0.01) | 95.4% (0.5) | 2.12 (0.01) | 95.8% (0.4) | 0.0% (0.0) | 1.03 (0.01) |
| 8 | 2.0 | Yuen | 0.01 (0.01) | 95.9% (0.4) | 2.31 (0.01) | 92.7% (0.6) | 0.0% (0.0) | 1.04 (0.01) |
| 8 | 4.0 | default | -0.11 (0.01) | 96.4% (0.4) | 2.39 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 0.97 (0.00) |
| 8 | 4.0 | classic | -0.00 (0.01) | 97.6% (0.3) | 2.54 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 8 | 4.0 | Welch | -0.00 (0.01) | 95.0% (0.5) | 2.13 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 8 | 4.0 | Yuen | -0.00 (0.01) | 95.2% (0.5) | 2.32 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 10 | 0.0 | default | 0.01 (0.01) | 97.1% (0.4) | 1.84 (0.01) | 2.9% (0.4) |  |  |
| 10 | 0.0 | classic | 0.01 (0.01) | 97.7% (0.3) | 2.13 (0.01) | 2.3% (0.3) |  |  |
| 10 | 0.0 | Welch | 0.01 (0.01) | 95.3% (0.5) | 1.88 (0.01) | 4.7% (0.5) |  |  |
| 10 | 0.0 | Yuen | 0.01 (0.01) | 95.7% (0.5) | 2.14 (0.01) | 4.3% (0.5) |  |  |
| 10 | 0.5 | default | -0.01 (0.01) | 96.2% (0.4) | 1.85 (0.01) | 16.1% (0.8) | 0.3% (0.3) | 2.18 (0.03) |
| 10 | 0.5 | classic | 0.02 (0.01) | 97.3% (0.4) | 2.12 (0.01) | 14.0% (0.8) | 0.0% (0.0) | 2.40 (0.03) |
| 10 | 0.5 | Welch | 0.02 (0.01) | 95.2% (0.5) | 1.88 (0.01) | 19.6% (0.9) | 0.5% (0.4) | 2.25 (0.02) |
| 10 | 0.5 | Yuen | 0.02 (0.01) | 95.0% (0.5) | 2.15 (0.01) | 16.7% (0.8) | 0.9% (0.5) | 2.33 (0.03) |
| 10 | 1.0 | default | -0.06 (0.01) | 95.5% (0.5) | 1.87 (0.01) | 49.0% (1.1) | 0.0% (0.0) | 1.26 (0.01) |
| 10 | 1.0 | classic | 0.00 (0.01) | 97.2% (0.4) | 2.11 (0.01) | 45.0% (1.1) | 0.0% (0.0) | 1.37 (0.01) |
| 10 | 1.0 | Welch | -0.00 (0.01) | 94.7% (0.5) | 1.87 (0.01) | 55.1% (1.1) | 0.0% (0.0) | 1.30 (0.01) |
| 10 | 1.0 | Yuen | 0.00 (0.01) | 95.2% (0.5) | 2.13 (0.01) | 45.6% (1.1) | 0.0% (0.0) | 1.36 (0.01) |
| 10 | 2.0 | default | -0.08 (0.01) | 95.1% (0.5) | 1.94 (0.01) | 98.2% (0.3) | 0.0% (0.0) | 0.97 (0.00) |
| 10 | 2.0 | classic | 0.01 (0.01) | 96.9% (0.4) | 2.11 (0.01) | 97.7% (0.3) | 0.0% (0.0) | 1.01 (0.00) |
| 10 | 2.0 | Welch | 0.00 (0.01) | 95.0% (0.5) | 1.86 (0.01) | 98.8% (0.2) | 0.0% (0.0) | 1.01 (0.00) |
| 10 | 2.0 | Yuen | 0.00 (0.01) | 95.2% (0.5) | 2.12 (0.01) | 95.8% (0.5) | 0.0% (0.0) | 1.02 (0.01) |
| 10 | 4.0 | default | -0.08 (0.01) | 96.5% (0.4) | 2.05 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 0.98 (0.00) |
| 10 | 4.0 | classic | 0.00 (0.01) | 97.4% (0.4) | 2.11 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 10 | 4.0 | Welch | 0.00 (0.01) | 95.7% (0.5) | 1.87 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 10 | 4.0 | Yuen | -0.00 (0.01) | 94.7% (0.5) | 2.14 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 15 | 0.0 | default | 0.01 (0.01) | 95.7% (0.5) | 1.49 (0.00) | 4.3% (0.5) |  |  |
| 15 | 0.0 | classic | 0.01 (0.01) | 95.9% (0.4) | 1.60 (0.01) | 4.1% (0.4) |  |  |
| 15 | 0.0 | Welch | 0.01 (0.01) | 95.0% (0.5) | 1.49 (0.00) | 5.0% (0.5) |  |  |
| 15 | 0.0 | Yuen | 0.00 (0.01) | 94.6% (0.5) | 1.64 (0.01) | 5.4% (0.5) |  |  |
| 15 | 0.5 | default | -0.02 (0.01) | 95.2% (0.5) | 1.50 (0.00) | 22.6% (0.9) | 0.2% (0.2) | 1.89 (0.02) |
| 15 | 0.5 | classic | 0.01 (0.01) | 95.3% (0.5) | 1.60 (0.01) | 21.8% (0.9) | 0.2% (0.2) | 1.99 (0.02) |
| 15 | 0.5 | Welch | 0.00 (0.01) | 94.2% (0.5) | 1.49 (0.00) | 25.9% (1.0) | 0.2% (0.2) | 1.92 (0.02) |
| 15 | 0.5 | Yuen | 0.01 (0.01) | 94.4% (0.5) | 1.65 (0.01) | 23.2% (0.9) | 0.6% (0.4) | 1.97 (0.02) |
| 15 | 1.0 | default | -0.05 (0.01) | 95.7% (0.5) | 1.50 (0.00) | 71.0% (1.0) | 0.0% (0.0) | 1.11 (0.01) |
| 15 | 1.0 | classic | -0.00 (0.01) | 96.4% (0.4) | 1.60 (0.00) | 70.5% (1.0) | 0.0% (0.0) | 1.16 (0.01) |
| 15 | 1.0 | Welch | -0.00 (0.01) | 95.5% (0.5) | 1.49 (0.00) | 75.2% (1.0) | 0.0% (0.0) | 1.14 (0.01) |
| 15 | 1.0 | Yuen | -0.01 (0.01) | 95.5% (0.5) | 1.65 (0.01) | 67.5% (1.0) | 0.0% (0.0) | 1.18 (0.01) |
| 15 | 2.0 | default | -0.06 (0.01) | 94.1% (0.5) | 1.54 (0.00) | 99.9% (0.1) | 0.0% (0.0) | 0.97 (0.00) |
| 15 | 2.0 | classic | 0.00 (0.01) | 94.5% (0.5) | 1.60 (0.00) | 99.9% (0.1) | 0.0% (0.0) | 1.00 (0.00) |
| 15 | 2.0 | Welch | 0.00 (0.01) | 93.3% (0.6) | 1.49 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 15 | 2.0 | Yuen | 0.00 (0.01) | 93.9% (0.5) | 1.64 (0.01) | 99.7% (0.1) | 0.0% (0.0) | 1.00 (0.00) |
| 15 | 4.0 | default | -0.05 (0.01) | 94.8% (0.5) | 1.58 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 0.99 (0.00) |
| 15 | 4.0 | classic | -0.01 (0.01) | 95.0% (0.5) | 1.60 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 15 | 4.0 | Welch | -0.01 (0.01) | 94.0% (0.5) | 1.49 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 15 | 4.0 | Yuen | -0.00 (0.01) | 93.8% (0.5) | 1.64 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 20 | 0.0 | default | 0.00 (0.01) | 94.8% (0.5) | 1.27 (0.00) | 5.2% (0.5) |  |  |
| 20 | 0.0 | classic | 0.00 (0.01) | 95.2% (0.5) | 1.33 (0.00) | 4.8% (0.5) |  |  |
| 20 | 0.0 | Welch | 0.00 (0.01) | 94.2% (0.5) | 1.27 (0.00) | 5.8% (0.5) |  |  |
| 20 | 0.0 | Yuen | 0.00 (0.01) | 94.3% (0.5) | 1.39 (0.01) | 5.7% (0.5) |  |  |
| 20 | 0.5 | default | -0.02 (0.01) | 95.7% (0.5) | 1.28 (0.00) | 29.6% (1.0) | 0.0% (0.0) | 1.63 (0.01) |
| 20 | 0.5 | classic | -0.01 (0.01) | 95.8% (0.4) | 1.34 (0.00) | 29.2% (1.0) | 0.2% (0.2) | 1.70 (0.01) |
| 20 | 0.5 | Welch | -0.01 (0.01) | 94.8% (0.5) | 1.28 (0.00) | 32.2% (1.0) | 0.2% (0.2) | 1.66 (0.01) |
| 20 | 0.5 | Yuen | -0.00 (0.01) | 95.0% (0.5) | 1.40 (0.01) | 27.8% (1.0) | 0.4% (0.3) | 1.75 (0.02) |
| 20 | 1.0 | default | -0.02 (0.01) | 95.2% (0.5) | 1.29 (0.00) | 86.0% (0.8) | 0.0% (0.0) | 1.06 (0.01) |
| 20 | 1.0 | classic | 0.01 (0.01) | 95.9% (0.4) | 1.34 (0.00) | 86.0% (0.8) | 0.0% (0.0) | 1.09 (0.01) |
| 20 | 1.0 | Welch | 0.01 (0.01) | 95.0% (0.5) | 1.27 (0.00) | 87.8% (0.7) | 0.0% (0.0) | 1.08 (0.01) |
| 20 | 1.0 | Yuen | 0.01 (0.01) | 94.7% (0.5) | 1.40 (0.01) | 80.9% (0.9) | 0.0% (0.0) | 1.12 (0.01) |
| 20 | 2.0 | default | -0.04 (0.01) | 94.8% (0.5) | 1.31 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 0.98 (0.00) |
| 20 | 2.0 | classic | -0.00 (0.01) | 95.2% (0.5) | 1.34 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 20 | 2.0 | Welch | -0.00 (0.01) | 94.5% (0.5) | 1.27 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 20 | 2.0 | Yuen | -0.00 (0.01) | 94.7% (0.5) | 1.39 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 20 | 4.0 | default | -0.03 (0.01) | 95.7% (0.5) | 1.33 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 0.99 (0.00) |
| 20 | 4.0 | classic | 0.00 (0.01) | 95.6% (0.5) | 1.34 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 20 | 4.0 | Welch | 0.01 (0.01) | 94.7% (0.5) | 1.28 (0.00) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 20 | 4.0 | Yuen | 0.00 (0.01) | 94.8% (0.5) | 1.39 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |

Both groups with the same SD {.table .caption-top}

| Rows per group | True difference, SDs | Method | Bias | Right intervals | Width | Sees a difference | Wrong sign | Too large by |
|---:|---:|:---|---:|---:|---:|---:|---:|---:|
| 3 | 0.0 | default | 0.02 (0.04) | 93.7% (0.5) | 7.05 (0.07) | 6.3% (0.5) |  |  |
| 3 | 0.0 | classic | 0.03 (0.04) | 100.0% (0.0) | 67.43 (0.67) | 0.0% (0.0) |  |  |
| 3 | 0.0 | Welch | 0.03 (0.04) | 95.0% (0.5) | 12.37 (0.15) | 5.1% (0.5) |  |  |
| 3 | 0.0 | Yuen | 0.03 (0.04) | 95.0% (0.5) | 12.37 (0.15) | 5.1% (0.5) |  |  |
| 3 | 0.5 | default | -0.02 (0.04) | 94.3% (0.5) | 7.11 (0.07) | 6.6% (0.6) | 29.0% (4.0) | 6.20 (0.19) |
| 3 | 0.5 | classic | 0.05 (0.04) | 100.0% (0.0) | 67.32 (0.64) | 0.0% (0.0) |  |  |
| 3 | 0.5 | Welch | 0.04 (0.04) | 94.8% (0.5) | 12.42 (0.15) | 5.3% (0.5) | 27.1% (4.3) | 6.62 (0.21) |
| 3 | 0.5 | Yuen | 0.04 (0.04) | 94.8% (0.5) | 12.42 (0.15) | 5.3% (0.5) | 27.1% (4.3) | 6.62 (0.21) |
| 3 | 1.0 | default | -0.09 (0.04) | 93.8% (0.5) | 7.09 (0.07) | 7.0% (0.6) | 12.9% (2.8) | 3.02 (0.10) |
| 3 | 1.0 | classic | 0.04 (0.04) | 100.0% (0.0) | 67.29 (0.64) | 0.1% (0.0) |  |  |
| 3 | 1.0 | Welch | 0.04 (0.04) | 96.4% (0.4) | 12.29 (0.15) | 5.5% (0.5) | 12.6% (3.2) | 3.31 (0.11) |
| 3 | 1.0 | Yuen | 0.04 (0.04) | 96.4% (0.4) | 12.29 (0.15) | 5.5% (0.5) | 12.6% (3.2) | 3.31 (0.11) |
| 3 | 2.0 | default | -0.25 (0.04) | 92.0% (0.6) | 7.49 (0.07) | 14.2% (0.8) | 2.8% (1.0) | 1.91 (0.03) |
| 3 | 2.0 | classic | -0.02 (0.04) | 100.0% (0.0) | 69.02 (0.68) | 0.1% (0.0) |  |  |
| 3 | 2.0 | Welch | -0.02 (0.04) | 94.7% (0.5) | 12.63 (0.15) | 12.3% (0.7) | 3.3% (1.1) | 2.06 (0.04) |
| 3 | 2.0 | Yuen | -0.02 (0.04) | 94.7% (0.5) | 12.63 (0.15) | 12.3% (0.7) | 3.3% (1.1) | 2.06 (0.04) |
| 3 | 4.0 | default | -0.36 (0.04) | 92.1% (0.6) | 8.27 (0.06) | 38.2% (1.1) | 0.0% (0.0) | 1.23 (0.01) |
| 3 | 4.0 | classic | 0.01 (0.04) | 100.0% (0.0) | 68.17 (0.66) | 0.2% (0.1) | 0.0% (0.0) | 1.72 (0.09) |
| 3 | 4.0 | Welch | 0.01 (0.04) | 94.5% (0.5) | 12.45 (0.15) | 31.4% (1.0) | 0.2% (0.2) | 1.29 (0.01) |
| 3 | 4.0 | Yuen | 0.01 (0.04) | 94.5% (0.5) | 12.45 (0.15) | 31.4% (1.0) | 0.2% (0.2) | 1.29 (0.01) |
| 5 | 0.0 | default | -0.02 (0.03) | 95.1% (0.5) | 5.91 (0.04) | 4.9% (0.5) |  |  |
| 5 | 0.0 | classic | -0.02 (0.03) | 98.6% (0.3) | 9.64 (0.07) | 1.5% (0.3) |  |  |
| 5 | 0.0 | Welch | -0.02 (0.03) | 94.2% (0.5) | 6.97 (0.06) | 5.8% (0.5) |  |  |
| 5 | 0.0 | Yuen | -0.02 (0.03) | 94.0% (0.5) | 10.03 (0.13) | 5.9% (0.5) |  |  |
| 5 | 0.5 | default | -0.04 (0.03) | 95.0% (0.5) | 5.93 (0.04) | 5.5% (0.5) | 18.3% (3.7) | 5.34 (0.17) |
| 5 | 0.5 | classic | 0.00 (0.03) | 98.6% (0.3) | 9.65 (0.07) | 1.9% (0.3) | 10.3% (4.9) | 6.32 (0.34) |
| 5 | 0.5 | Welch | 0.00 (0.03) | 95.2% (0.5) | 6.99 (0.06) | 6.2% (0.5) | 16.0% (3.3) | 5.46 (0.16) |
| 5 | 0.5 | Yuen | 0.01 (0.03) | 93.8% (0.5) | 10.29 (0.13) | 6.9% (0.6) | 26.8% (3.8) | 5.18 (0.16) |
| 5 | 1.0 | default | -0.07 (0.03) | 94.6% (0.5) | 5.94 (0.04) | 9.8% (0.7) | 5.6% (1.7) | 2.98 (0.06) |
| 5 | 1.0 | classic | 0.01 (0.03) | 98.4% (0.3) | 9.63 (0.07) | 3.5% (0.4) | 0.0% (0.0) | 3.51 (0.10) |
| 5 | 1.0 | Welch | 0.01 (0.03) | 94.2% (0.5) | 6.98 (0.06) | 9.9% (0.7) | 6.1% (1.7) | 3.04 (0.06) |
| 5 | 1.0 | Yuen | 0.02 (0.03) | 94.2% (0.5) | 10.24 (0.13) | 9.8% (0.7) | 8.2% (2.0) | 2.93 (0.07) |
| 5 | 2.0 | default | -0.13 (0.03) | 94.8% (0.5) | 6.03 (0.04) | 22.8% (0.9) | 0.0% (0.0) | 1.71 (0.02) |
| 5 | 2.0 | classic | 0.02 (0.03) | 99.1% (0.2) | 9.59 (0.07) | 9.2% (0.6) | 0.0% (0.0) | 2.02 (0.04) |
| 5 | 2.0 | Welch | 0.02 (0.03) | 95.0% (0.5) | 6.95 (0.05) | 22.4% (0.9) | 0.2% (0.2) | 1.80 (0.02) |
| 5 | 2.0 | Yuen | 0.00 (0.03) | 93.5% (0.6) | 10.17 (0.13) | 16.9% (0.8) | 1.2% (0.6) | 1.69 (0.03) |
| 5 | 4.0 | default | -0.19 (0.03) | 94.7% (0.5) | 6.34 (0.04) | 67.0% (1.1) | 0.0% (0.0) | 1.10 (0.01) |
| 5 | 4.0 | classic | 0.03 (0.03) | 98.7% (0.3) | 9.56 (0.07) | 38.0% (1.1) | 0.0% (0.0) | 1.25 (0.01) |
| 5 | 4.0 | Welch | 0.03 (0.03) | 95.2% (0.5) | 6.91 (0.05) | 63.0% (1.1) | 0.0% (0.0) | 1.17 (0.01) |
| 5 | 4.0 | Yuen | 0.04 (0.03) | 94.4% (0.5) | 9.86 (0.12) | 44.1% (1.1) | 0.0% (0.0) | 1.18 (0.01) |
| 8 | 0.0 | default | -0.04 (0.02) | 95.0% (0.5) | 4.70 (0.03) | 5.0% (0.5) |  |  |
| 8 | 0.0 | classic | -0.04 (0.03) | 96.4% (0.4) | 5.58 (0.03) | 3.6% (0.4) |  |  |
| 8 | 0.0 | Welch | -0.04 (0.03) | 95.0% (0.5) | 4.92 (0.03) | 5.1% (0.5) |  |  |
| 8 | 0.0 | Yuen | -0.04 (0.03) | 94.3% (0.5) | 5.39 (0.04) | 5.7% (0.5) |  |  |
| 8 | 0.5 | default | -0.03 (0.02) | 96.0% (0.4) | 4.79 (0.03) | 5.8% (0.5) | 10.4% (2.9) | 4.85 (0.11) |
| 8 | 0.5 | classic | -0.01 (0.03) | 97.3% (0.4) | 5.68 (0.03) | 4.0% (0.4) | 8.9% (3.2) | 5.30 (0.14) |
| 8 | 0.5 | Welch | -0.01 (0.02) | 95.5% (0.5) | 5.02 (0.03) | 6.1% (0.5) | 10.7% (2.8) | 4.97 (0.11) |
| 8 | 0.5 | Yuen | -0.01 (0.03) | 95.0% (0.5) | 5.48 (0.04) | 6.5% (0.6) | 16.2% (3.2) | 4.95 (0.12) |
| 8 | 1.0 | default | -0.05 (0.02) | 95.0% (0.5) | 4.76 (0.03) | 10.8% (0.7) | 1.9% (0.9) | 2.58 (0.04) |
| 8 | 1.0 | classic | 0.00 (0.02) | 97.0% (0.4) | 5.63 (0.03) | 7.6% (0.6) | 1.3% (0.9) | 2.79 (0.05) |
| 8 | 1.0 | Welch | 0.00 (0.02) | 94.7% (0.5) | 4.97 (0.03) | 12.0% (0.7) | 1.2% (0.7) | 2.65 (0.04) |
| 8 | 1.0 | Yuen | 0.01 (0.03) | 94.0% (0.5) | 5.43 (0.04) | 12.3% (0.7) | 2.0% (0.9) | 2.60 (0.05) |
| 8 | 2.0 | default | -0.12 (0.02) | 94.7% (0.5) | 4.76 (0.03) | 33.7% (1.1) | 0.0% (0.0) | 1.47 (0.01) |
| 8 | 2.0 | classic | -0.03 (0.03) | 96.6% (0.4) | 5.59 (0.03) | 26.7% (1.0) | 0.0% (0.0) | 1.59 (0.02) |
| 8 | 2.0 | Welch | -0.03 (0.03) | 94.5% (0.5) | 4.94 (0.03) | 35.6% (1.1) | 0.0% (0.0) | 1.51 (0.01) |
| 8 | 2.0 | Yuen | -0.03 (0.03) | 94.3% (0.5) | 5.42 (0.04) | 31.6% (1.0) | 0.0% (0.0) | 1.52 (0.02) |
| 8 | 4.0 | default | -0.11 (0.02) | 94.8% (0.5) | 4.90 (0.03) | 88.0% (0.7) | 0.0% (0.0) | 1.03 (0.01) |
| 8 | 4.0 | classic | 0.02 (0.02) | 96.6% (0.4) | 5.57 (0.03) | 84.0% (0.8) | 0.0% (0.0) | 1.07 (0.01) |
| 8 | 4.0 | Welch | 0.02 (0.02) | 94.6% (0.5) | 4.92 (0.03) | 88.8% (0.7) | 0.0% (0.0) | 1.06 (0.01) |
| 8 | 4.0 | Yuen | 0.03 (0.03) | 94.7% (0.5) | 5.36 (0.04) | 83.3% (0.8) | 0.0% (0.0) | 1.07 (0.01) |
| 10 | 0.0 | default | 0.02 (0.02) | 95.8% (0.5) | 4.18 (0.02) | 4.2% (0.5) |  |  |
| 10 | 0.0 | classic | 0.03 (0.02) | 96.8% (0.4) | 4.67 (0.02) | 3.2% (0.4) |  |  |
| 10 | 0.0 | Welch | 0.03 (0.02) | 94.9% (0.5) | 4.29 (0.02) | 5.1% (0.5) |  |  |
| 10 | 0.0 | Yuen | 0.03 (0.02) | 94.8% (0.5) | 5.01 (0.04) | 5.2% (0.5) |  |  |
| 10 | 0.5 | default | -0.00 (0.02) | 96.5% (0.4) | 4.22 (0.02) | 5.9% (0.5) | 6.8% (2.3) | 4.42 (0.10) |
| 10 | 0.5 | classic | 0.02 (0.02) | 97.3% (0.4) | 4.71 (0.02) | 5.1% (0.5) | 7.8% (2.7) | 4.65 (0.11) |
| 10 | 0.5 | Welch | 0.02 (0.02) | 95.9% (0.4) | 4.32 (0.02) | 7.0% (0.6) | 7.9% (2.3) | 4.45 (0.09) |
| 10 | 0.5 | Yuen | 0.02 (0.02) | 94.3% (0.5) | 4.97 (0.04) | 8.3% (0.6) | 13.3% (2.6) | 4.23 (0.10) |
| 10 | 1.0 | default | -0.04 (0.02) | 95.2% (0.5) | 4.20 (0.02) | 14.8% (0.8) | 1.4% (0.7) | 2.36 (0.03) |
| 10 | 1.0 | classic | 0.00 (0.02) | 96.2% (0.4) | 4.66 (0.02) | 12.3% (0.7) | 0.8% (0.6) | 2.54 (0.04) |
| 10 | 1.0 | Welch | 0.00 (0.02) | 94.5% (0.5) | 4.28 (0.02) | 15.7% (0.8) | 1.9% (0.8) | 2.42 (0.03) |
| 10 | 1.0 | Yuen | -0.01 (0.02) | 94.0% (0.5) | 4.93 (0.04) | 14.1% (0.8) | 1.8% (0.8) | 2.37 (0.04) |
| 10 | 2.0 | default | -0.08 (0.02) | 95.0% (0.5) | 4.26 (0.02) | 42.5% (1.1) | 0.0% (0.0) | 1.39 (0.01) |
| 10 | 2.0 | classic | -0.01 (0.02) | 96.4% (0.4) | 4.70 (0.02) | 38.4% (1.1) | 0.0% (0.0) | 1.45 (0.01) |
| 10 | 2.0 | Welch | -0.01 (0.02) | 94.5% (0.5) | 4.31 (0.02) | 45.1% (1.1) | 0.0% (0.0) | 1.41 (0.01) |
| 10 | 2.0 | Yuen | -0.01 (0.02) | 93.5% (0.6) | 5.03 (0.04) | 36.4% (1.1) | 0.1% (0.1) | 1.45 (0.01) |
| 10 | 4.0 | default | -0.12 (0.02) | 95.3% (0.5) | 4.31 (0.02) | 95.2% (0.5) | 0.0% (0.0) | 0.99 (0.01) |
| 10 | 4.0 | classic | -0.02 (0.02) | 96.8% (0.4) | 4.67 (0.02) | 93.4% (0.6) | 0.0% (0.0) | 1.02 (0.01) |
| 10 | 4.0 | Welch | -0.02 (0.02) | 95.2% (0.5) | 4.28 (0.02) | 95.8% (0.4) | 0.0% (0.0) | 1.01 (0.01) |
| 10 | 4.0 | Yuen | -0.02 (0.02) | 94.0% (0.5) | 4.94 (0.04) | 86.5% (0.8) | 0.0% (0.0) | 1.05 (0.01) |
| 15 | 0.0 | default | -0.01 (0.02) | 95.5% (0.5) | 3.37 (0.01) | 4.5% (0.5) |  |  |
| 15 | 0.0 | classic | -0.01 (0.02) | 95.9% (0.4) | 3.54 (0.01) | 4.2% (0.4) |  |  |
| 15 | 0.0 | Welch | -0.01 (0.02) | 94.8% (0.5) | 3.38 (0.01) | 5.2% (0.5) |  |  |
| 15 | 0.0 | Yuen | -0.02 (0.02) | 95.4% (0.5) | 3.74 (0.02) | 4.6% (0.5) |  |  |
| 15 | 0.5 | default | -0.01 (0.02) | 95.2% (0.5) | 3.41 (0.01) | 7.3% (0.6) | 9.5% (2.4) | 3.88 (0.07) |
| 15 | 0.5 | classic | 0.00 (0.02) | 95.7% (0.5) | 3.58 (0.01) | 7.5% (0.6) | 9.3% (2.4) | 3.93 (0.07) |
| 15 | 0.5 | Welch | -0.00 (0.02) | 94.9% (0.5) | 3.42 (0.01) | 8.4% (0.6) | 9.5% (2.3) | 3.86 (0.07) |
| 15 | 0.5 | Yuen | 0.01 (0.02) | 94.3% (0.5) | 3.84 (0.02) | 8.3% (0.6) | 11.4% (2.5) | 3.84 (0.08) |
| 15 | 1.0 | default | -0.06 (0.02) | 95.9% (0.4) | 3.41 (0.01) | 17.8% (0.9) | 0.8% (0.5) | 2.02 (0.02) |
| 15 | 1.0 | classic | -0.04 (0.02) | 96.1% (0.4) | 3.57 (0.01) | 17.3% (0.8) | 0.6% (0.4) | 2.08 (0.02) |
| 15 | 1.0 | Welch | -0.04 (0.02) | 95.5% (0.5) | 3.41 (0.01) | 18.9% (0.9) | 0.8% (0.5) | 2.04 (0.02) |
| 15 | 1.0 | Yuen | -0.03 (0.02) | 94.8% (0.5) | 3.80 (0.02) | 18.1% (0.9) | 1.1% (0.5) | 2.06 (0.03) |
| 15 | 2.0 | default | -0.05 (0.02) | 95.0% (0.5) | 3.40 (0.01) | 62.5% (1.1) | 0.0% (0.0) | 1.21 (0.01) |
| 15 | 2.0 | classic | 0.00 (0.02) | 96.3% (0.4) | 3.56 (0.01) | 61.0% (1.1) | 0.0% (0.0) | 1.24 (0.01) |
| 15 | 2.0 | Welch | 0.00 (0.02) | 95.2% (0.5) | 3.39 (0.01) | 64.8% (1.1) | 0.0% (0.0) | 1.22 (0.01) |
| 15 | 2.0 | Yuen | 0.00 (0.02) | 94.2% (0.5) | 3.78 (0.02) | 55.0% (1.1) | 0.0% (0.0) | 1.27 (0.01) |
| 15 | 4.0 | default | -0.05 (0.02) | 95.7% (0.5) | 3.47 (0.01) | 99.6% (0.1) | 0.0% (0.0) | 0.99 (0.00) |
| 15 | 4.0 | classic | 0.01 (0.02) | 96.5% (0.4) | 3.58 (0.01) | 99.4% (0.2) | 0.0% (0.0) | 1.01 (0.00) |
| 15 | 4.0 | Welch | 0.01 (0.02) | 95.4% (0.5) | 3.42 (0.01) | 99.7% (0.1) | 0.0% (0.0) | 1.01 (0.00) |
| 15 | 4.0 | Yuen | 0.02 (0.02) | 94.8% (0.5) | 3.82 (0.02) | 97.9% (0.3) | 0.0% (0.0) | 1.01 (0.00) |
| 20 | 0.0 | default | -0.01 (0.02) | 94.8% (0.5) | 2.89 (0.01) | 5.1% (0.5) |  |  |
| 20 | 0.0 | classic | -0.01 (0.02) | 95.3% (0.5) | 2.99 (0.01) | 4.7% (0.5) |  |  |
| 20 | 0.0 | Welch | -0.02 (0.02) | 94.7% (0.5) | 2.90 (0.01) | 5.3% (0.5) |  |  |
| 20 | 0.0 | Yuen | -0.01 (0.02) | 94.3% (0.5) | 3.20 (0.02) | 5.7% (0.5) |  |  |
| 20 | 0.5 | default | -0.03 (0.02) | 94.8% (0.5) | 2.89 (0.01) | 9.6% (0.7) | 6.2% (1.7) | 3.37 (0.06) |
| 20 | 0.5 | classic | -0.02 (0.02) | 95.2% (0.5) | 2.99 (0.01) | 9.2% (0.6) | 4.9% (1.6) | 3.48 (0.06) |
| 20 | 0.5 | Welch | -0.02 (0.02) | 94.3% (0.5) | 2.90 (0.01) | 10.4% (0.7) | 6.2% (1.7) | 3.40 (0.05) |
| 20 | 0.5 | Yuen | -0.01 (0.02) | 94.5% (0.5) | 3.18 (0.02) | 9.7% (0.7) | 6.7% (1.8) | 3.51 (0.06) |
| 20 | 1.0 | default | -0.02 (0.02) | 95.0% (0.5) | 2.89 (0.01) | 26.9% (1.0) | 0.4% (0.3) | 1.78 (0.02) |
| 20 | 1.0 | classic | 0.00 (0.02) | 95.5% (0.5) | 2.98 (0.01) | 26.7% (1.0) | 0.6% (0.3) | 1.82 (0.02) |
| 20 | 1.0 | Welch | 0.00 (0.02) | 94.8% (0.5) | 2.89 (0.01) | 28.7% (1.0) | 0.5% (0.3) | 1.79 (0.02) |
| 20 | 1.0 | Yuen | 0.01 (0.02) | 94.5% (0.5) | 3.17 (0.02) | 24.2% (1.0) | 0.2% (0.2) | 1.88 (0.02) |
| 20 | 2.0 | default | -0.04 (0.02) | 95.3% (0.5) | 2.92 (0.01) | 74.2% (1.0) | 0.0% (0.0) | 1.12 (0.01) |
| 20 | 2.0 | classic | -0.00 (0.02) | 95.7% (0.5) | 3.01 (0.01) | 74.7% (1.0) | 0.0% (0.0) | 1.14 (0.01) |
| 20 | 2.0 | Welch | 0.00 (0.02) | 95.2% (0.5) | 2.91 (0.01) | 77.1% (0.9) | 0.0% (0.0) | 1.13 (0.01) |
| 20 | 2.0 | Yuen | -0.01 (0.02) | 94.7% (0.5) | 3.21 (0.02) | 67.7% (1.0) | 0.0% (0.0) | 1.18 (0.01) |
| 20 | 4.0 | default | -0.07 (0.02) | 95.2% (0.5) | 2.92 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 0.98 (0.00) |
| 20 | 4.0 | classic | -0.02 (0.02) | 95.9% (0.4) | 2.98 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 20 | 4.0 | Welch | -0.02 (0.02) | 95.2% (0.5) | 2.89 (0.01) | 100.0% (0.0) | 0.0% (0.0) | 1.00 (0.00) |
| 20 | 4.0 | Yuen | -0.02 (0.02) | 94.7% (0.5) | 3.19 (0.02) | 99.8% (0.1) | 0.0% (0.0) | 1.00 (0.00) |

The treatment group with 3 times the SD {.table .caption-top}

The same question over a population of experiments: the true parameters
of each one are drawn at random, and the share of right intervals is an
average over them. `population` is the fit whose prior on the difference
is the true distribution of the effects:

| Rows per group | SD of the effects | Prior | Right 50% intervals | Right 80% | Right 95% | Width |
|---:|---:|:---|---:|---:|---:|---:|
| 3 | 0.2 | default | 52.3% (1.1) | 81.6% (0.9) | 96.8% (0.4) | 54.8 (1.0) |
| 3 | 0.2 | population | 46.9% (1.1) | 78.5% (0.9) | 94.0% (0.5) | 11.3 (0.0) |
| 3 | 0.2 | classic | 84.9% (0.8) | 99.4% (0.2) | 100.0% (0.0) | 612.2 (10.6) |
| 5 | 0.2 | default | 53.6% (1.1) | 83.7% (0.8) | 96.7% (0.4) | 46.4 (0.9) |
| 5 | 0.2 | population | 50.2% (1.1) | 79.3% (0.9) | 94.5% (0.5) | 11.2 (0.0) |
| 5 | 0.2 | classic | 62.3% (1.1) | 91.6% (0.6) | 99.0% (0.2) | 80.7 (1.3) |
| 10 | 0.2 | default | 53.4% (1.1) | 84.0% (0.8) | 97.2% (0.4) | 32.5 (0.3) |
| 10 | 0.2 | population | 49.1% (1.1) | 80.8% (0.9) | 95.2% (0.5) | 10.8 (0.0) |
| 10 | 0.2 | classic | 54.9% (1.1) | 85.4% (0.8) | 98.0% (0.3) | 37.5 (0.3) |
| 20 | 0.2 | default | 53.1% (1.1) | 81.8% (0.9) | 96.2% (0.4) | 22.2 (0.1) |
| 20 | 0.2 | population | 48.6% (1.1) | 79.0% (0.9) | 94.7% (0.5) | 10.2 (0.0) |
| 20 | 0.2 | classic | 52.1% (1.1) | 80.9% (0.9) | 96.5% (0.4) | 23.2 (0.1) |
| 200 | 0.2 | default | 49.2% (1.1) | 79.6% (0.9) | 95.0% (0.5) | 6.7 (0.0) |
| 200 | 0.2 | population | 48.9% (1.1) | 79.2% (0.9) | 94.9% (0.5) | 5.7 (0.0) |
| 200 | 0.2 | classic | 49.1% (1.1) | 79.2% (0.9) | 94.9% (0.5) | 6.7 (0.0) |
| 3 | 0.5 | default | 51.3% (1.1) | 82.4% (0.9) | 96.0% (0.4) | 57.0 (2.1) |
| 3 | 0.5 | population | 46.1% (1.1) | 77.0% (0.9) | 92.7% (0.6) | 24.6 (0.1) |
| 3 | 0.5 | classic | 86.5% (0.8) | 99.7% (0.1) | 100.0% (0.0) | 629.1 (20.1) |
| 5 | 0.5 | default | 54.3% (1.1) | 83.8% (0.8) | 96.5% (0.4) | 51.4 (2.7) |
| 5 | 0.5 | population | 49.1% (1.1) | 78.2% (0.9) | 94.3% (0.5) | 23.7 (0.1) |
| 5 | 0.5 | classic | 63.9% (1.1) | 92.1% (0.6) | 99.4% (0.2) | 85.3 (2.8) |
| 10 | 0.5 | default | 52.7% (1.1) | 82.5% (0.8) | 96.7% (0.4) | 32.9 (0.3) |
| 10 | 0.5 | population | 49.3% (1.1) | 78.8% (0.9) | 94.6% (0.5) | 21.0 (0.1) |
| 10 | 0.5 | classic | 54.9% (1.1) | 84.8% (0.8) | 97.2% (0.4) | 37.7 (0.3) |
| 20 | 0.5 | default | 55.0% (1.1) | 82.1% (0.9) | 96.0% (0.4) | 22.5 (0.1) |
| 20 | 0.5 | population | 49.5% (1.1) | 80.5% (0.9) | 94.6% (0.5) | 17.3 (0.1) |
| 20 | 0.5 | classic | 54.8% (1.1) | 83.0% (0.8) | 96.1% (0.4) | 23.4 (0.1) |
| 200 | 0.5 | default | 49.5% (1.1) | 79.5% (0.9) | 94.5% (0.5) | 6.6 (0.0) |
| 200 | 0.5 | population | 49.2% (1.1) | 80.2% (0.9) | 94.1% (0.5) | 6.4 (0.0) |
| 200 | 0.5 | classic | 49.4% (1.1) | 79.4% (0.9) | 94.8% (0.5) | 6.7 (0.0) |
| 3 | 1.0 | default | 47.3% (1.1) | 79.7% (0.9) | 94.8% (0.5) | 58.5 (1.3) |
| 3 | 1.0 | population | 44.3% (1.1) | 75.1% (1.0) | 92.5% (0.6) | 39.1 (0.2) |
| 3 | 1.0 | classic | 84.3% (0.8) | 99.4% (0.2) | 100.0% (0.0) | 622.7 (13.4) |
| 5 | 1.0 | default | 53.8% (1.1) | 81.2% (0.9) | 96.0% (0.4) | 241.9 (172.5) |
| 5 | 1.0 | population | 48.3% (1.1) | 76.9% (0.9) | 93.8% (0.5) | 35.0 (0.2) |
| 5 | 1.0 | classic | 62.4% (1.1) | 91.9% (0.6) | 99.5% (0.2) | 103.2 (13.2) |
| 10 | 1.0 | default | 51.8% (1.1) | 82.2% (0.9) | 96.9% (0.4) | 33.0 (0.3) |
| 10 | 1.0 | population | 49.0% (1.1) | 79.9% (0.9) | 94.8% (0.5) | 27.9 (0.1) |
| 10 | 1.0 | classic | 54.5% (1.1) | 84.7% (0.8) | 98.1% (0.3) | 37.5 (0.3) |
| 20 | 1.0 | default | 53.0% (1.1) | 83.0% (0.8) | 96.5% (0.4) | 22.4 (0.1) |
| 20 | 1.0 | population | 51.4% (1.1) | 81.8% (0.9) | 95.3% (0.5) | 20.6 (0.1) |
| 20 | 1.0 | classic | 53.2% (1.1) | 83.0% (0.8) | 96.8% (0.4) | 23.3 (0.1) |
| 200 | 1.0 | default | 50.3% (1.1) | 79.7% (0.9) | 95.3% (0.5) | 6.6 (0.0) |
| 200 | 1.0 | population | 49.5% (1.1) | 79.8% (0.9) | 95.2% (0.5) | 6.6 (0.0) |
| 200 | 1.0 | classic | 50.2% (1.1) | 79.8% (0.9) | 95.3% (0.5) | 6.7 (0.0) |
| 3 | 2.5 | default | 53.5% (1.1) | 82.3% (0.9) | 95.0% (0.5) | 68.6 (1.6) |
| 3 | 2.5 | population | 49.5% (1.1) | 78.0% (0.9) | 93.7% (0.5) | 61.8 (0.5) |
| 3 | 2.5 | classic | 86.2% (0.8) | 99.6% (0.1) | 100.0% (0.0) | 647.0 (17.4) |
| 5 | 2.5 | default | 52.6% (1.1) | 82.5% (0.8) | 96.4% (0.4) | 53.7 (1.6) |
| 5 | 2.5 | population | 49.5% (1.1) | 80.5% (0.9) | 95.7% (0.5) | 49.5 (0.4) |
| 5 | 2.5 | classic | 62.1% (1.1) | 91.2% (0.6) | 99.4% (0.2) | 83.5 (1.7) |
| 10 | 2.5 | default | 52.8% (1.1) | 82.9% (0.8) | 97.2% (0.4) | 34.8 (0.3) |
| 10 | 2.5 | population | 50.5% (1.1) | 82.1% (0.9) | 96.7% (0.4) | 33.8 (0.2) |
| 10 | 2.5 | classic | 56.0% (1.1) | 85.9% (0.8) | 98.0% (0.3) | 38.3 (0.3) |
| 20 | 2.5 | default | 50.9% (1.1) | 82.2% (0.9) | 96.1% (0.4) | 22.6 (0.1) |
| 20 | 2.5 | population | 50.7% (1.1) | 81.9% (0.9) | 95.7% (0.5) | 22.4 (0.1) |
| 20 | 2.5 | classic | 52.2% (1.1) | 83.4% (0.8) | 96.7% (0.4) | 23.2 (0.1) |
| 200 | 2.5 | default | 49.7% (1.1) | 81.3% (0.9) | 95.0% (0.5) | 6.6 (0.0) |
| 200 | 2.5 | population | 49.7% (1.1) | 81.3% (0.9) | 95.2% (0.5) | 6.7 (0.0) |
| 200 | 2.5 | classic | 50.0% (1.1) | 81.2% (0.9) | 95.0% (0.5) | 6.7 (0.0) |

## 7. Large samples

[`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md)
tells this story. Here are all its numbers. First the error of the bins
that stand for the rows, in standard errors; it would have to be near 1
to be noticed:

| Values           | Rows per group | Bins | Error, standard errors |
|:-----------------|---------------:|-----:|-----------------------:|
| t, 2 df          |         10,000 |   87 |              -0.000001 |
| t, 2 df          |        100,000 |   86 |               0.000101 |
| t, 2 df          |      1,000,000 |   93 |               0.000015 |
| t, 2 df          |     10,000,000 |   91 |              -0.000059 |
| t, 4 df          |         10,000 |   92 |               0.000004 |
| t, 4 df          |        100,000 |   89 |               0.000017 |
| t, 4 df          |      1,000,000 |   94 |               0.000001 |
| t, 4 df          |     10,000,000 |   97 |               0.000011 |
| t, 30 df         |         10,000 |   98 |               0.000000 |
| t, 30 df         |        100,000 |   97 |               0.000000 |
| t, 30 df         |      1,000,000 |   99 |              -0.000001 |
| t, 30 df         |     10,000,000 |  100 |              -0.000001 |
| lognormal        |         10,000 |   95 |               0.000001 |
| lognormal        |        100,000 |   97 |               0.000001 |
| lognormal        |      1,000,000 |  100 |               0.000012 |
| lognormal        |     10,000,000 |   99 |               0.000048 |
| gamma, shape 0.5 |         10,000 |   97 |              -0.000001 |
| gamma, shape 0.5 |        100,000 |   97 |              -0.000001 |
| gamma, shape 0.5 |      1,000,000 |  100 |              -0.000002 |
| gamma, shape 0.5 |     10,000,000 |   99 |              -0.000003 |
| uniform          |         10,000 |  100 |              -0.000000 |
| uniform          |        100,000 |  100 |              -0.000000 |
| uniform          |      1,000,000 |  100 |              -0.000000 |
| uniform          |     10,000,000 |  100 |              -0.000000 |

One fit for each size. The width times the square root of the rows must
stay the same from top to bottom, and the width over that of theory must
be 1:

| Analysis | Rows per group | Width of the 95% HDI | Over theory | Width by root of rows | Seconds |
|:---|---:|---:|---:|---:|---:|
| t model, t data | 100 | 0.619 | 0.94 | 6.19 | 0.4 |
| t model, t data | 1,000 | 0.206 | 0.99 | 6.52 | 1.8 |
| t model, t data | 10,000 | 0.0659 | 1.00 | 6.59 | 1.5 |
| t model, t data | 100,000 | 0.0208 | 1.00 | 6.57 | 2.3 |
| t model, t data | 1,000,000 | 0.00646 | 0.99 | 6.46 | 2.1 |
| t model, t data | 10,000,000 | 0.00203 | 0.98 | 6.41 | 7.1 |
| t model, normal data | 100 | 0.514 | 0.93 | 5.14 | 0.3 |
| t model, normal data | 1,000 | 0.181 | 1.03 | 5.72 | 1.1 |
| t model, normal data | 10,000 | 0.0532 | 0.96 | 5.32 | 0.8 |
| t model, normal data | 100,000 | 0.0172 | 0.98 | 5.45 | 0.9 |
| t model, normal data | 1,000,000 | 0.00554 | 1.00 | 5.54 | 1.1 |
| t model, normal data | 10,000,000 | 0.00175 | 1.00 | 5.52 | 3.9 |
| t model, skewed data | 100 | 0.254 |  | 2.54 | 0.4 |
| t model, skewed data | 1,000 | 0.0737 |  | 2.33 | 2.0 |
| t model, skewed data | 10,000 | 0.0235 |  | 2.35 | 1.4 |
| t model, skewed data | 100,000 | 0.00788 |  | 2.49 | 1.5 |
| t model, skewed data | 1,000,000 | 0.00238 |  | 2.38 | 1.5 |
| t model, skewed data | 10,000,000 | 0.000806 |  | 2.55 | 4.5 |
| BEST’s model, skewed data | 100 | 0.201 |  | 2.01 | 0.5 |
| BEST’s model, skewed data | 1,000 | 0.0558 |  | 1.76 | 3.0 |
| BEST’s model, skewed data | 10,000 | 0.0169 |  | 1.69 | 2.6 |
| BEST’s model, skewed data | 100,000 | 0.00554 |  | 1.75 | 1.8 |
| BEST’s model, skewed data | 1,000,000 | 0.00171 |  | 1.71 | 3.2 |
| BEST’s model, skewed data | 10,000,000 | 0.000547 |  | 1.73 | 7.5 |
| mean, skewed data | 100 | 0.355 | 0.91 | 3.55 | 0.2 |
| mean, skewed data | 1,000 | 0.123 | 0.99 | 3.88 | 0.2 |
| mean, skewed data | 10,000 | 0.0401 | 1.02 | 4.01 | 0.2 |
| mean, skewed data | 100,000 | 0.0128 | 1.03 | 4.05 | 0.2 |
| mean, skewed data | 1,000,000 | 0.00384 | 0.98 | 3.84 | 0.9 |
| mean, skewed data | 10,000,000 | 0.00123 | 0.99 | 3.89 | 8.0 |
| covariate of correlation 0.8 | 100 | 0.331 | 0.99 | 3.31 | 0.6 |
| covariate of correlation 0.8 | 1,000 | 0.107 | 1.02 | 3.38 | 3.9 |
| covariate of correlation 0.8 | 10,000 | 0.0326 | 0.98 | 3.26 | 1.4 |
| covariate of correlation 0.8 | 100,000 | 0.0105 | 1.00 | 3.32 | 1.6 |
| covariate of correlation 0.8 | 1,000,000 | 0.00342 | 1.03 | 3.42 | 2.7 |
| covariate of correlation 0.8 | 10,000,000 | 0.00101 | 0.96 | 3.20 | 14.9 |
| lognormal | 100 | 0.323 | 0.92 | 3.23 | 0.3 |
| lognormal | 1,000 | 0.116 | 1.05 | 3.68 | 0.3 |
| lognormal | 10,000 | 0.0351 | 1.00 | 3.51 | 0.4 |
| lognormal | 100,000 | 0.0108 | 0.97 | 3.41 | 0.8 |
| lognormal | 1,000,000 | 0.00352 | 1.00 | 3.52 | 0.6 |
| lognormal | 10,000,000 | 0.00109 | 0.98 | 3.44 | 3.4 |
| conversions | 100 | 0.0882 | 0.73 | 0.88 | 0.1 |
| conversions | 1,000 | 0.0375 | 0.98 | 1.19 | 0.1 |
| conversions | 10,000 | 0.0119 | 0.98 | 1.19 | 0.1 |
| conversions | 100,000 | 0.00381 | 0.99 | 1.21 | 0.1 |
| conversions | 1,000,000 | 0.0012 | 0.99 | 1.20 | 0.1 |
| conversions | 10,000,000 | 0.000385 | 1.00 | 1.22 | 0.1 |
| conversions | 100,000,000 | 0.000118 | 0.98 | 1.18 | 0.1 |
| conversions | 1,000,000,000 | 0.0000384 | 1.00 | 1.21 | 0.1 |
| counts | 100 | 1.39 | 1.00 | 13.87 | 0.3 |
| counts | 1,000 | 0.428 | 0.98 | 13.55 | 0.3 |
| counts | 10,000 | 0.138 | 1.00 | 13.82 | 0.5 |
| counts | 100,000 | 0.0429 | 0.98 | 13.55 | 0.6 |
| counts | 1,000,000 | 0.0141 | 1.02 | 14.12 | 0.8 |
| counts | 10,000,000 | 0.00444 | 1.01 | 14.05 | 2.7 |
| survival | 100 | 4.29 | 0.95 | 42.88 | 0.1 |
| survival | 1,000 | 1.4 | 0.98 | 44.26 | 0.1 |
| survival | 10,000 | 0.445 | 0.99 | 44.50 | 0.1 |
| survival | 100,000 | 0.142 | 0.99 | 44.88 | 0.3 |
| survival | 1,000,000 | 0.0443 | 0.98 | 44.35 | 2.5 |
| survival | 10,000,000 | 0.0143 | 1.00 | 45.15 | 23.6 |

| Analysis | Rows per group | Experiments | Right intervals | Spread | Bias over spread | Converged |
|:---|---:|---:|---:|---:|---:|---:|
| t model, t data | 100,000 | 1,000 | 94.9% (0.7) | 0.97 (0.02) | -0.02 (0.03) | 100.0% (0.0) |
| t model, t data | 1,000,000 | 400 | 94.8% (1.1) | 0.99 (0.04) | -0.03 (0.05) | 100.0% (0.0) |
| t model, normal data | 100,000 | 1,000 | 94.2% (0.7) | 0.99 (0.02) | 0.03 (0.03) | 100.0% (0.0) |
| t model, normal data | 1,000,000 | 400 | 94.8% (1.1) | 1.00 (0.04) | -0.00 (0.05) | 100.0% (0.0) |
| t model, skewed data | 100,000 | 1,000 | 94.2% (0.7) | 1.00 (0.02) | 0.05 (0.03) | 99.8% (0.1) |
| t model, skewed data | 1,000,000 | 400 | 94.8% (1.1) | 0.98 (0.03) | 0.05 (0.05) | 100.0% (0.0) |
| BEST’s model, skewed data | 100,000 | 1,000 | 83.0% (1.2) | 0.69 (0.02) | -0.04 (0.03) | 100.0% (0.0) |
| BEST’s model, skewed data | 1,000,000 | 400 | 82.0% (1.9) | 0.70 (0.02) | 0.01 (0.05) | 100.0% (0.0) |
| mean, skewed data | 100,000 | 1,000 | 94.6% (0.7) | 0.98 (0.02) | 0.06 (0.03) | 100.0% (0.0) |
| mean, skewed data | 1,000,000 | 400 | 94.5% (1.1) | 1.02 (0.04) | -0.09 (0.05) | 100.0% (0.0) |
| covariate of correlation 0.8 | 100,000 | 1,000 | 96.4% (0.6) | 1.02 (0.02) | -0.02 (0.03) | 100.0% (0.0) |
| covariate of correlation 0.8 | 1,000,000 | 400 | 93.5% (1.2) | 0.95 (0.03) | -0.06 (0.05) | 100.0% (0.0) |
| lognormal | 100,000 | 1,000 | 93.4% (0.8) | 0.98 (0.02) | -0.02 (0.03) | 100.0% (0.0) |
| lognormal | 1,000,000 | 400 | 91.8% (1.4) | 0.96 (0.03) | -0.01 (0.05) | 100.0% (0.0) |
| conversions | 100,000 | 1,000 | 95.2% (0.7) | 1.02 (0.02) | 0.04 (0.03) | 100.0% (0.0) |
| conversions | 1,000,000 | 1,000 | 95.4% (0.7) | 1.03 (0.02) | 0.01 (0.03) | 100.0% (0.0) |
| counts | 100,000 | 1,000 | 93.7% (0.8) | 1.00 (0.02) | -0.06 (0.03) | 100.0% (0.0) |
| counts | 1,000,000 | 400 | 94.5% (1.1) | 1.00 (0.04) | -0.07 (0.05) | 100.0% (0.0) |
| survival | 100,000 | 1,000 | 94.4% (0.7) | 1.01 (0.02) | -0.04 (0.03) | 100.0% (0.0) |
| survival | 1,000,000 | 400 | 94.0% (1.2) | 0.98 (0.03) | -0.01 (0.05) | 100.0% (0.0) |

The same data in the original `BEST` and in best2 with the same priors.
Where best2 is empty, it refused the data:

| Data | Rows per group | Width in BEST | Width in best2 | BEST over best2 | R-hat of BEST | Minutes of BEST |
|:---|---:|---:|---:|---:|---:|---:|
| long tail | 100 | 0.721 | 0.717 | 1.01 | 1.001 | 0.1 |
| long tail | 100 | 0.89 | 0.88 | 1.01 | 1.008 | 0.1 |
| long tail | 100 | 0.829 | 0.83 | 1.00 | 1.004 | 0.0 |
| long tail | 100 | 0.629 | 0.617 | 1.02 | 1.006 | 0.1 |
| long tail | 100 | 0.619 | 0.607 | 1.02 | 1.003 | 0.1 |
| normal | 100 | 0.513 | 0.527 | 0.97 | 1.000 | 0.0 |
| normal | 100 | 0.601 | 0.608 | 0.99 | 1.003 | 0.0 |
| normal | 100 | 0.548 | 0.554 | 0.99 | 1.001 | 0.0 |
| normal | 100 | 0.545 | 0.544 | 1.00 | 1.003 | 0.0 |
| normal | 100 | 0.566 | 0.564 | 1.00 | 1.004 | 0.0 |
| outliers | 100 | 0.545 | 0.553 | 0.99 | 1.001 | 0.1 |
| outliers | 100 | 0.645 | 0.642 | 1.00 | 1.002 | 0.1 |
| outliers | 100 | 0.616 | 0.619 | 1.00 | 1.001 | 0.1 |
| outliers | 100 | 0.579 | 0.569 | 1.02 | 1.001 | 0.1 |
| outliers | 100 | 0.537 | 0.537 | 1.00 | 1.001 | 0.1 |
| rounded | 100 | 0.21 | 0.209 | 1.00 | 1.005 | 0.1 |
| rounded | 100 | 0.233 | 0.235 | 0.99 | 1.002 | 0.1 |
| rounded | 100 | 0.15 | 0.148 | 1.02 | 1.019 | 0.0 |
| rounded | 100 | 0.248 | 0.247 | 1.00 | 1.001 | 0.0 |
| rounded | 100 | 0.146 | 0.146 | 1.00 | 1.001 | 0.1 |
| skewed | 100 | 0.201 | 0.199 | 1.01 | 1.001 | 0.1 |
| skewed | 100 | 0.227 | 0.227 | 1.00 | 1.001 | 0.0 |
| skewed | 100 | 0.141 | 0.142 | 1.00 | 1.001 | 0.1 |
| skewed | 100 | 0.244 | 0.243 | 1.00 | 1.006 | 0.1 |
| skewed | 100 | 0.145 | 0.139 | 1.04 | 1.003 | 0.1 |
| t4 | 100 | 0.638 | 0.631 | 1.01 | 1.003 | 0.1 |
| t4 | 100 | 0.708 | 0.687 | 1.03 | 1.002 | 0.1 |
| t4 | 100 | 0.673 | 0.691 | 0.97 | 1.047 | 0.1 |
| t4 | 100 | 0.639 | 0.635 | 1.01 | 1.001 | 0.1 |
| t4 | 100 | 0.625 | 0.626 | 1.00 | 1.008 | 0.1 |
| zeros 30 | 100 | 0.54 | 0.546 | 0.99 | 1.005 | 0.0 |
| zeros 30 | 100 | 0.433 | 0.441 | 0.98 | 1.001 | 0.0 |
| zeros 30 | 100 | 0.567 | 0.559 | 1.01 | 1.003 | 0.1 |
| zeros 30 | 100 | 0.463 | 0.467 | 0.99 | 1.001 | 0.1 |
| zeros 30 | 100 | 0.505 | 0.516 | 0.98 | 1.004 | 0.1 |
| zeros 45 | 100 | 0.283 |  |  | 1.017 | 0.0 |
| zeros 45 | 100 | 0.0316 |  |  | 1.098 | 0.0 |
| zeros 45 | 100 | 0.243 |  |  | 1.013 | 0.0 |
| zeros 45 | 100 | 0.241 |  |  | 1.013 | 0.1 |
| zeros 45 | 100 | 0.344 |  |  | 1.004 | 0.0 |
| zeros 60 | 100 | 0.000905 |  |  | 1.001 | 0.0 |
| zeros 60 | 100 | 0.00118 |  |  | 1.005 | 0.0 |
| zeros 60 | 100 | 0.000895 |  |  | 1.007 | 0.0 |
| zeros 60 | 100 | 0.000897 |  |  | 1.033 | 0.1 |
| zeros 60 | 100 | 0.000894 |  |  | 1.006 | 0.0 |
| long tail | 1,000 | 0.19 | 0.193 | 0.99 | 1.001 | 0.4 |
| long tail | 1,000 | 0.227 | 0.226 | 1.00 | 1.003 | 0.4 |
| long tail | 1,000 | 0.212 | 0.213 | 1.00 | 1.001 | 0.4 |
| long tail | 1,000 | 0.196 | 0.197 | 0.99 | 1.002 | 0.4 |
| long tail | 1,000 | 0.229 | 0.231 | 0.99 | 1.005 | 0.4 |
| normal | 1,000 | 0.183 | 0.183 | 1.00 | 1.004 | 0.2 |
| normal | 1,000 | 0.179 | 0.175 | 1.03 | 1.003 | 0.2 |
| normal | 1,000 | 0.171 | 0.174 | 0.99 | 1.005 | 0.2 |
| normal | 1,000 | 0.171 | 0.173 | 0.99 | 1.002 | 0.2 |
| normal | 1,000 | 0.172 | 0.174 | 0.99 | 1.001 | 0.2 |
| outliers | 1,000 | 0.188 | 0.185 | 1.01 | 1.001 | 0.5 |
| outliers | 1,000 | 0.181 | 0.181 | 1.00 | 1.002 | 0.5 |
| outliers | 1,000 | 0.18 | 0.179 | 1.00 | 1.003 | 0.5 |
| outliers | 1,000 | 0.176 | 0.177 | 1.00 | 1.002 | 0.5 |
| outliers | 1,000 | 0.175 | 0.179 | 0.97 | 1.001 | 0.5 |
| rounded | 1,000 | 0.0573 | 0.0583 | 0.98 | 1.000 | 0.4 |
| rounded | 1,000 | 0.0542 | 0.0548 | 0.99 | 1.002 | 0.4 |
| rounded | 1,000 | 0.0528 | 0.0531 | 0.99 | 1.002 | 0.4 |
| rounded | 1,000 | 0.061 | 0.0611 | 1.00 | 1.001 | 0.5 |
| rounded | 1,000 | 0.0546 | 0.0552 | 0.99 | 1.003 | 0.5 |
| skewed | 1,000 | 0.0545 | 0.0551 | 0.99 | 1.004 | 0.5 |
| skewed | 1,000 | 0.0529 | 0.0529 | 1.00 | 1.002 | 0.5 |
| skewed | 1,000 | 0.0506 | 0.0504 | 1.01 | 1.001 | 0.5 |
| skewed | 1,000 | 0.0599 | 0.0581 | 1.03 | 1.001 | 0.5 |
| skewed | 1,000 | 0.0524 | 0.0512 | 1.02 | 1.003 | 0.5 |
| t4 | 1,000 | 0.2 | 0.202 | 0.99 | 1.002 | 0.5 |
| t4 | 1,000 | 0.21 | 0.209 | 1.01 | 1.003 | 0.5 |
| t4 | 1,000 | 0.206 | 0.21 | 0.98 | 1.005 | 0.5 |
| t4 | 1,000 | 0.203 | 0.204 | 1.00 | 1.003 | 0.5 |
| t4 | 1,000 | 0.204 | 0.204 | 1.00 | 1.002 | 0.5 |
| zeros 30 | 1,000 | 0.159 | 0.164 | 0.97 | 1.001 | 0.4 |
| zeros 30 | 1,000 | 0.173 | 0.175 | 0.99 | 1.001 | 0.4 |
| zeros 30 | 1,000 | 0.168 | 0.167 | 1.01 | 1.003 | 0.4 |
| zeros 30 | 1,000 | 0.159 | 0.159 | 1.00 | 1.002 | 0.5 |
| zeros 30 | 1,000 | 0.165 | 0.164 | 1.00 | 1.002 | 0.5 |
| zeros 45 | 1,000 | 0.0689 |  |  | 1.004 | 0.4 |
| zeros 45 | 1,000 | 0.0941 |  |  | 1.004 | 0.4 |
| zeros 45 | 1,000 | 0.0768 |  |  | 1.002 | 0.4 |
| zeros 45 | 1,000 | 0.0736 |  |  | 1.009 | 0.4 |
| zeros 45 | 1,000 | 0.0965 |  |  | 1.001 | 0.5 |
| zeros 60 | 1,000 | 0.000265 |  |  | 1.006 | 0.4 |
| zeros 60 | 1,000 | 0.000315 |  |  | 1.005 | 0.4 |
| zeros 60 | 1,000 | 0.000279 |  |  | 1.004 | 0.4 |
| zeros 60 | 1,000 | 0.000287 |  |  | 1.005 | 0.4 |
| zeros 60 | 1,000 | 0.000314 |  |  | 1.006 | 0.4 |
| long tail | 10,000 | 0.0622 | 0.0627 | 0.99 | 1.007 | 4.4 |
| long tail | 10,000 | 0.0656 | 0.0666 | 0.98 | 1.001 | 4.0 |
| long tail | 10,000 | 0.0627 | 0.0641 | 0.98 | 1.001 | 4.0 |
| normal | 10,000 | 0.0553 | 0.0556 | 1.00 | 1.001 | 1.9 |
| normal | 10,000 | 0.0555 | 0.0558 | 0.99 | 1.005 | 2.1 |
| normal | 10,000 | 0.0557 | 0.0557 | 1.00 | 1.003 | 1.9 |
| outliers | 10,000 | 0.0563 | 0.057 | 0.99 | 1.001 | 5.3 |
| outliers | 10,000 | 0.056 | 0.0569 | 0.98 | 1.001 | 4.9 |
| outliers | 10,000 | 0.0572 | 0.0571 | 1.00 | 1.002 | 5.3 |
| rounded | 10,000 | 0.0179 | 0.0181 | 0.99 | 1.002 | 4.8 |
| rounded | 10,000 | 0.0184 | 0.0183 | 1.00 | 1.005 | 4.2 |
| rounded | 10,000 | 0.0183 | 0.0182 | 1.01 | 1.002 | 4.5 |
| skewed | 10,000 | 0.0175 | 0.0171 | 1.02 | 1.009 | 5.3 |
| skewed | 10,000 | 0.0173 | 0.0174 | 0.99 | 1.004 | 5.1 |
| skewed | 10,000 | 0.0176 | 0.0173 | 1.01 | 1.004 | 6.1 |
| t4 | 10,000 | 0.0652 | 0.0657 | 0.99 | 1.002 | 5.4 |
| t4 | 10,000 | 0.0651 | 0.0651 | 1.00 | 1.001 | 5.4 |
| t4 | 10,000 | 0.0662 | 0.0661 | 1.00 | 1.003 | 6.0 |
| zeros 30 | 10,000 | 0.0509 | 0.0523 | 0.97 | 1.002 | 4.6 |
| zeros 30 | 10,000 | 0.0509 | 0.0514 | 0.99 | 1.002 | 4.3 |
| zeros 30 | 10,000 | 0.0511 | 0.0513 | 1.00 | 1.001 | 4.8 |
| zeros 45 | 10,000 | 0.0259 |  |  | 1.001 | 4.4 |
| zeros 45 | 10,000 | 0.0266 | 0.0269 | 0.99 | 1.003 | 4.1 |
| zeros 45 | 10,000 | 0.0247 |  |  | 1.011 | 4.7 |
| zeros 60 | 10,000 | 0.0000857 |  |  | 1.006 | 3.7 |
| zeros 60 | 10,000 | 0.0000883 |  |  | 1.004 | 3.4 |
| zeros 60 | 10,000 | 0.0000909 |  |  | 1.008 | 3.6 |
| long tail | 100,000 | 0.0207 | 0.0208 | 1.00 | 1.002 | 20.8 |
| normal | 100,000 | 0.0176 | 0.0176 | 1.00 | 1.007 | 10.6 |
| outliers | 100,000 | 0.0177 | 0.0178 | 0.99 | 1.002 | 22.0 |
| rounded | 100,000 | 0.00555 | 0.0058 | 0.96 | 1.008 | 24.2 |
| skewed | 100,000 | 0.0055 | 0.00553 | 1.00 | 1.011 | 23.2 |
| t4 | 100,000 | 0.0207 | 0.0205 | 1.01 | 1.003 | 25.8 |
| zeros 30 | 100,000 | 0.0157 | 0.0164 | 0.96 | 1.005 | 24.1 |
| zeros 45 | 100,000 | 0.00803 |  |  | 1.014 | 21.6 |
| zeros 60 | 100,000 | 0.0000289 |  |  | 1.018 | 19.8 |

## 8. Looks, plans and decisions

How often a plan launches a change that is exactly at the limit of what
matters. The target is the error that the plan promises:

| Plan | Prior | Target | Wrong launches | Interval of the simulation | Rows used |
|:---|:---|---:|---:|:---|---:|
| one look | default | 5.0% | 4.1% (0.4) | 3.3% to 5.0% | 400 |
| one look | skeptical | 5.0% | 0.0% (0.0) | 0.0% to 0.1% | 400 |
| one look | optimistic | 5.0% | 29.8% (1.0) | 27.9% to 31.9% | 400 |
| O’Brien-Fleming, 4 looks | default | 2.5% | 2.2% (0.3) | 1.6% to 2.9% | 399 |
| O’Brien-Fleming, 4 looks | skeptical | 2.5% | 0.0% (0.0) | 0.0% to 0.1% | 393 |
| O’Brien-Fleming, 4 looks | optimistic | 2.5% | 17.6% (0.9) | 16.0% to 19.4% | 391 |
| Pocock spending, 4 looks | default | 2.5% | 2.0% (0.3) | 1.4% to 2.7% | 396 |
| Pocock spending, 4 looks | skeptical | 2.5% | 0.0% (0.0) | 0.0% to 0.1% | 382 |
| Pocock spending, 4 looks | optimistic | 2.5% | 17.7% (0.9) | 16.1% to 19.4% | 362 |
| Pocock constant, 4 looks | default | 2.5% | 2.0% (0.3) | 1.4% to 2.7% | 396 |
| Pocock constant, 4 looks | skeptical | 2.5% | 0.0% (0.0) | 0.0% to 0.1% | 381 |
| Pocock constant, 4 looks | optimistic | 2.5% | 17.7% (0.9) | 16.1% to 19.4% | 362 |

The boundaries of a plan are made for a prior that doesn’t take sides.
An optimistic prior breaks the promise, and a sceptical one almost never
launches. The default is the one to use with them.

A test that is read every day, with the true difference on the limit of
the ROPE (shipping is an error) and at three times that limit.
`every day` uses the rule for one analysis each day until it decides:

| Strategy | Days | True difference, SDs | Ships | Stops early | Rows per group |
|:---|---:|---:|---:|---:|---:|
| one look | 20 | 0.1 | 4.9% (0.2) | 0.0% (0.0) | 1,000 |
| every day | 20 | 0.1 | 21.3% (0.3) | 27.1% (0.3) | 838 |
| plan, 4 looks | 20 | 0.1 | 2.3% (0.1) | 0.9% (0.1) | 997 |
| plan, every day | 20 | 0.1 | 2.2% (0.1) | 1.9% (0.1) | 995 |
| plan and peeks | 20 | 0.1 | 20.5% (0.3) | 29.6% (0.3) | 828 |
| plan, futility | 20 | 0.1 | 2.2% (0.1) | 85.0% (0.3) | 544 |
| Bayes factor | 20 | 0.1 | 0.8% (0.1) | 0.8% (0.1) | 995 |
| mSPRT | 20 | 0.1 | 0.8% (0.1) | 1.5% (0.1) | 990 |
| every day, fits | 20 | 0.1 | 21.8% (1.8) | 28.0% (2.0) | 830 |
| one look | 20 | 0.3 | 99.7% (0.0) | 0.0% (0.0) | 1,000 |
| every day | 20 | 0.3 | 99.9% (0.0) | 99.8% (0.0) | 182 |
| plan, 4 looks | 20 | 0.3 | 99.4% (0.1) | 93.8% (0.2) | 616 |
| plan, every day | 20 | 0.3 | 99.3% (0.1) | 98.9% (0.1) | 522 |
| plan and peeks | 20 | 0.3 | 99.8% (0.0) | 99.8% (0.0) | 188 |
| plan, futility | 20 | 0.3 | 98.9% (0.1) | 94.2% (0.2) | 613 |
| Bayes factor | 20 | 0.3 | 93.3% (0.2) | 91.6% (0.2) | 488 |
| mSPRT | 20 | 0.3 | 93.3% (0.2) | 91.6% (0.2) | 488 |
| every day, fits | 20 | 0.3 | 100.0% (0.0) | 100.0% (0.0) | 184 |
| one look | 30 | 0.1 | 4.9% (0.2) | 0.0% (0.0) | 1,000 |
| every day | 30 | 0.1 | 23.5% (0.3) | 30.8% (0.3) | 807 |
| plan, 4 looks | 30 | 0.1 | 2.5% (0.1) | 0.9% (0.1) | 997 |
| plan, every day | 30 | 0.1 | 2.6% (0.1) | 2.5% (0.1) | 995 |
| plan and peeks | 30 | 0.1 | 23.0% (0.3) | 34.1% (0.3) | 791 |
| plan, futility | 30 | 0.1 | 2.4% (0.1) | 84.6% (0.3) | 543 |
| Bayes factor | 30 | 0.1 | 0.8% (0.1) | 0.8% (0.1) | 995 |
| mSPRT | 30 | 0.1 | 0.8% (0.1) | 1.7% (0.1) | 989 |
| one look | 30 | 0.3 | 99.8% (0.0) | 0.0% (0.0) | 1,000 |
| every day | 30 | 0.3 | 99.8% (0.0) | 99.8% (0.0) | 166 |
| plan, 4 looks | 30 | 0.3 | 99.3% (0.1) | 92.4% (0.2) | 611 |
| plan, every day | 30 | 0.3 | 99.2% (0.1) | 99.0% (0.1) | 514 |
| plan and peeks | 30 | 0.3 | 99.8% (0.0) | 99.8% (0.0) | 168 |
| plan, futility | 30 | 0.3 | 98.9% (0.1) | 92.9% (0.2) | 608 |
| Bayes factor | 30 | 0.3 | 93.4% (0.2) | 92.5% (0.2) | 471 |
| mSPRT | 30 | 0.3 | 93.4% (0.2) | 92.5% (0.2) | 471 |

The part of the prior in the decision, with exact values. The ROPE is
0.2 SDs; a wrong launch is one with a true difference of 0.2, and the
power is for 0.4:

| Rows per group | Center of the prior | SD of the prior | Wrong launches | Power | A skeptic disagrees |
|---:|---:|---:|---:|---:|---:|
| 50 | 0.0 | 0.1 | 0.0% | 0.0% | 0.0% |
| 50 | 0.0 | 0.2 | 0.0% | 1.0% | 0.0% |
| 50 | 0.0 | 0.5 | 2.7% | 17.6% | 94.3% |
| 50 | 0.0 | 1.0 | 4.3% | 23.7% | 95.8% |
| 50 | 0.0 | 2.5 | 4.9% | 25.6% | 96.1% |
| 50 | 0.2 | 0.1 | 0.0% | 0.4% | 0.0% |
| 50 | 0.2 | 0.2 | 1.0% | 9.2% | 89.2% |
| 50 | 0.2 | 0.5 | 3.8% | 22.0% | 95.5% |
| 50 | 0.2 | 1.0 | 4.7% | 24.9% | 96.0% |
| 50 | 0.2 | 2.5 | 4.9% | 25.8% | 96.1% |
| 50 | 0.4 | 0.1 | 62.6% | 90.7% | 98.9% |
| 50 | 0.4 | 0.2 | 9.2% | 37.2% | 97.3% |
| 50 | 0.4 | 0.5 | 5.4% | 27.0% | 96.3% |
| 50 | 0.4 | 1.0 | 5.1% | 26.2% | 96.2% |
| 50 | 0.4 | 2.5 | 5.0% | 26.0% | 96.2% |
| 400 | 0.0 | 0.1 | 0.0% | 27.4% | 0.0% |
| 400 | 0.0 | 0.2 | 1.8% | 76.7% | 0.0% |
| 400 | 0.0 | 0.5 | 4.3% | 86.7% | 11.5% |
| 400 | 0.0 | 1.0 | 4.8% | 87.8% | 12.6% |
| 400 | 0.0 | 2.5 | 5.0% | 88.1% | 12.9% |
| 400 | 0.2 | 0.1 | 2.2% | 79.2% | 3.1% |
| 400 | 0.2 | 0.2 | 4.1% | 86.1% | 10.8% |
| 400 | 0.2 | 0.5 | 4.8% | 87.8% | 12.6% |
| 400 | 0.2 | 1.0 | 5.0% | 88.1% | 12.9% |
| 400 | 0.2 | 2.5 | 5.0% | 88.2% | 13.0% |
| 400 | 0.4 | 0.1 | 27.4% | 98.7% | 22.3% |
| 400 | 0.4 | 0.2 | 8.2% | 92.5% | 17.0% |
| 400 | 0.4 | 0.5 | 5.4% | 88.9% | 13.7% |
| 400 | 0.4 | 1.0 | 5.1% | 88.4% | 13.2% |
| 400 | 0.4 | 2.5 | 5.0% | 88.2% | 13.0% |
| 2,000 | 0.0 | 0.1 | 0.9% | 100.0% | 0.0% |
| 2,000 | 0.0 | 0.2 | 3.4% | 100.0% | 0.0% |
| 2,000 | 0.0 | 0.5 | 4.7% | 100.0% | 0.0% |
| 2,000 | 0.0 | 1.0 | 4.9% | 100.0% | 0.0% |
| 2,000 | 0.0 | 2.5 | 5.0% | 100.0% | 0.0% |
| 2,000 | 0.2 | 0.1 | 4.2% | 100.0% | 0.0% |
| 2,000 | 0.2 | 0.2 | 4.8% | 100.0% | 0.0% |
| 2,000 | 0.2 | 0.5 | 5.0% | 100.0% | 0.0% |
| 2,000 | 0.2 | 1.0 | 5.0% | 100.0% | 0.0% |
| 2,000 | 0.2 | 2.5 | 5.0% | 100.0% | 0.0% |
| 2,000 | 0.4 | 0.1 | 13.7% | 100.0% | 0.0% |
| 2,000 | 0.4 | 0.2 | 6.6% | 100.0% | 0.0% |
| 2,000 | 0.4 | 0.5 | 5.2% | 100.0% | 0.0% |
| 2,000 | 0.4 | 1.0 | 5.1% | 100.0% | 0.0% |
| 2,000 | 0.4 | 2.5 | 5.0% | 100.0% | 0.0% |

The two rules of
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md).
`better` with a difference on the limit is an error, and `equivalent`
without a difference is right:

| Rule | ROPE, SDs | True difference | Better | Equivalent | Changes with the scale |
|:---|---:|---:|---:|---:|---:|
| rope | 0.10 | 0.100 | 4.5% (0.5) | 0.0% (0.0) |  |
| hdi_rope | 0.10 | 0.100 | 2.5% (0.4) | 0.0% (0.0) |  |
| rope | 0.20 | 0.200 | 4.2% (0.5) | 4.5% (0.5) |  |
| hdi_rope | 0.20 | 0.200 | 2.1% (0.3) | 2.6% (0.4) |  |
| rope | 0.30 | 0.300 | 4.5% (0.5) | 5.2% (0.5) |  |
| hdi_rope | 0.30 | 0.300 | 2.8% (0.4) | 3.1% (0.4) |  |
| rope | 0.10 | 0.000 | 0.1% (0.0) | 0.0% (0.0) |  |
| hdi_rope | 0.10 | 0.000 | 0.0% (0.0) | 0.0% (0.0) |  |
| rope | 0.20 | 0.000 | 0.0% (0.0) | 75.8% (1.0) |  |
| hdi_rope | 0.20 | 0.000 | 0.0% (0.0) | 60.7% (1.1) |  |
| rope | 0.30 | 0.000 | 0.0% (0.0) | 99.1% (0.2) |  |
| hdi_rope | 0.30 | 0.000 | 0.0% (0.0) | 97.6% (0.3) |  |
| hdi_rope | 0.05 | 0.015 | 15.3% (0.8) | 0.0% (0.0) | 5.7% (0.5) |

Decisions close to the limit, with 100 seeds for each data set. The
message should come when another seed could change the decision:

| Probability of the zone | Fits with the message | Pairs of seeds that disagree | Disagree without a message |
|---:|---:|---:|---:|
| 0.930 | 0.7% (0.2) | 0.0% (0.0) | 0.0% (0.0) |
| 0.940 | 35.1% (1.9) | 1.2% (0.4) | 0.0% (0.0) |
| 0.945 | 78.3% (1.6) | 19.5% (1.3) | 0.0% (0.0) |
| 0.950 | 93.0% (0.7) | 48.5% (0.8) | 0.2% (0.0) |
| 0.955 | 70.5% (1.7) | 21.1% (1.7) | 0.6% (0.2) |
| 0.960 | 22.9% (1.6) | 4.1% (0.8) | 0.2% (0.1) |
| 0.970 | 0.8% (0.2) | 0.2% (0.1) | 0.0% (0.0) |

Tests without any effect, with many metrics or many groups.
`winner bias` is how much the lead of the best group is too large, in
posterior SDs; `together` pools the groups:

| Study   | Size | Correlation | Method     | Something ships | Winner bias |
|:--------|-----:|------------:|:-----------|----------------:|------------:|
| metrics |    1 |           0 | each alone |      5.3% (0.5) |             |
| metrics |    1 |           0 | together   |      4.5% (0.5) |             |
| metrics |    2 |           0 | each alone |     10.1% (0.7) |             |
| metrics |    2 |           0 | together   |      3.6% (0.4) |             |
| metrics |    5 |           0 | each alone |     22.1% (0.9) |             |
| metrics |    5 |           0 | together   |      3.5% (0.4) |             |
| metrics |   10 |           0 | each alone |     41.4% (1.1) |             |
| metrics |   10 |           0 | together   |      4.9% (0.5) |             |
| metrics |    1 |         0.5 | each alone |      5.2% (0.5) |             |
| metrics |    1 |         0.5 | together   |      5.2% (0.5) |             |
| metrics |    2 |         0.5 | each alone |      8.9% (0.6) |             |
| metrics |    2 |         0.5 | together   |      4.5% (0.5) |             |
| metrics |    5 |         0.5 | each alone |     15.3% (0.8) |             |
| metrics |    5 |         0.5 | together   |      3.8% (0.4) |             |
| metrics |   10 |         0.5 | each alone |     25.2% (1.0) |             |
| metrics |   10 |         0.5 | together   |      4.0% (0.4) |             |
| arms    |    1 |             | each alone |      4.5% (0.5) |             |
| arms    |    1 |             | together   |      2.3% (0.3) |             |
| arms    |    3 |             | each alone |     13.1% (0.8) | 0.85 (0.02) |
| arms    |    3 |             | together   |      1.9% (0.3) | 0.26 (0.02) |
| arms    |    7 |             | each alone |     22.1% (0.9) | 1.08 (0.02) |
| arms    |    7 |             | together   |      1.5% (0.3) | 0.00 (0.02) |

The guards that come from the research of large companies, with the
published number next to ours:

| Check | Setting | Value | Reference |
|:---|:---|---:|:---|
| optional stopping | flat prior, P(B \> A) \> 0.95, every pair to 1,000 | 0.386 | 0.453 to 5,000 pairs (table 2) |
| optional stopping | Bayes factor \> 10, normal prior SD 0.2 | 0.034 | 0.039 (table 2); bound 0.05 |
| false positive risk | success rate 0.33 | 0.060 | 0.059 |
| false positive risk | success rate 0.2 | 0.111 | 0.111 |
| false positive risk | success rate 0.15 | 0.150 | 0.15 |
| false positive risk | success rate 0.1 | 0.220 | 0.22 |
| false positive risk | success rate 0.08 | 0.264 | 0.264 |
| three-arm CUPED | false positives, centre of the two arms | 0.244 | inflated (theorem 6.2) |
| three-arm CUPED | false positives, centre of all arms | 0.024 | at most 0.05 |
| three-arm CUPED | SD of estimate, centre of the two arms | 0.053 |  |
| three-arm CUPED | SD of estimate, centre of all arms | 0.027 |  |

The same study compares the Bayes factor of 100 fits, read from their
draws by
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
with the one of the formula for normal data. Half of them differ by a
factor below 1.04, and the worst by 1.63. The error comes from the draws
and grows with the evidence, so the large gaps appear where the Bayes
factor is already far above any threshold. Read its size, and leave the
decimals out.

What
[`best_more_data()`](https://jospablo777.github.io/best2/reference/best_more_data.md)
promises and what more data really brought, as loss avoided:

| World | Loss now | Promised | Real | Chance to change the decision | It changed |
|:---|---:|---:|---:|---:|---:|
| matching prior | 0.0208 (0.0003) | 0.0116 (0.0002) | 0.0122 (0.0005) | 18.4% (0.2) | 18.6% (0.6) |
| default prior | 0.0228 (0.0003) | 0.0156 (0.0003) | 0.0126 (0.0006) | 16.1% (0.2) | 19.5% (0.6) |
| heavy tails | 0.0268 (0.0003) | 0.0140 (0.0002) | 0.0151 (0.0010) | 21.1% (0.2) | 22.0% (0.7) |
| prior too wide | 0.0253 (0.0002) | 0.0145 (0.0002) | 0.0082 (0.0003) | 22.8% (0.2) | 26.6% (0.7) |

When the prior matches the world the promise is kept. The vague default
promises too much, about 1.2 times the real gain, because it takes large
effects for likely.

## 9. First impressions

Tests where part of the effect is novelty, and fades. `settled` waits
until the days look stable and `lasting` models the fading, which is
what
[`best_exposure()`](https://jospablo777.github.io/best2/reference/best_exposure.md)
does:

| First impression, SDs | Days to lose half | Right intervals, settled | Right intervals, lasting | Error, settled | Error, lasting | No answer given |
|---:|---:|---:|---:|---:|---:|---:|
| 0.0 |  | 95.2% (0.5) | 95.8% (0.5) | -0.001 (0.001) | -0.001 (0.001) | 1.4% (0.3) |
| 0.3 | 1 | 94.3% (0.5) | 95.3% (0.5) | 0.007 (0.001) | -0.001 (0.001) | 0.6% (0.2) |
| 0.9 | 1 | 93.7% (0.5) | 94.1% (0.5) | 0.005 (0.001) | -0.001 (0.001) | 1.3% (0.3) |
| -0.5 | 1 | 94.7% (0.5) | 95.9% (0.4) | -0.007 (0.001) | -0.001 (0.001) | 1.1% (0.2) |
| 0.3 | 2 | 92.7% (0.6) | 95.7% (0.5) | 0.015 (0.001) | -0.006 (0.001) | 0.9% (0.2) |
| 0.9 | 2 | 91.2% (0.6) | 94.4% (0.5) | 0.021 (0.001) | -0.003 (0.001) | 1.4% (0.3) |
| -0.5 | 2 | 92.6% (0.6) | 95.6% (0.5) | -0.016 (0.001) | 0.005 (0.001) | 0.7% (0.2) |
| 0.3 | 3 | 89.7% (0.7) | 95.9% (0.4) | 0.027 (0.001) | -0.010 (0.001) | 1.0% (0.2) |
| 0.9 | 3 | 77.6% (1.0) | 94.9% (0.5) | 0.055 (0.001) | -0.010 (0.001) | 1.1% (0.2) |
| -0.5 | 3 | 86.1% (0.8) | 95.8% (0.4) | -0.036 (0.001) | 0.013 (0.001) | 0.9% (0.2) |
| 0.3 | 5 | 74.0% (1.0) | 96.0% (0.4) | 0.061 (0.001) | 0.015 (0.001) | 1.1% (0.2) |
| 0.9 | 5 | 12.7% (0.8) | 95.8% (0.5) | 0.158 (0.001) | -0.011 (0.002) | 1.2% (0.2) |
| -0.5 | 5 | 50.9% (1.2) | 95.8% (0.5) | -0.094 (0.001) | -0.005 (0.001) | 0.8% (0.2) |

## 10. Many tests

We asked for lists of launches with at most 10% of useless changes.
`points` trusts the fitted distribution, and `smaller` takes the more
careful of two probabilities, which is what the package does now; `t` is
the default model:

| True effects | Tests | Rule    | Useless launches | Launches per program |
|:-------------|------:|:--------|-----------------:|---------------------:|
| normal       |    60 | points  |      20.0% (0.9) |           13.2 (0.7) |
| normal       |    60 | smooth  |      11.9% (0.8) |            4.3 (0.2) |
| normal       |    60 | smaller |       8.9% (0.8) |            3.3 (0.2) |
| normal       |    60 | t       |       3.9% (0.5) |            1.9 (0.1) |
| tails        |    60 | points  |      18.7% (0.8) |           15.9 (0.7) |
| tails        |    60 | smooth  |      12.5% (0.6) |            8.5 (0.2) |
| tails        |    60 | smaller |       9.6% (0.6) |            6.7 (0.2) |
| tails        |    60 | t       |       7.3% (0.6) |            5.8 (0.2) |
| exponential  |    60 | points  |      21.3% (1.0) |           21.4 (1.0) |
| exponential  |    60 | smooth  |      17.8% (0.6) |           11.9 (0.3) |
| exponential  |    60 | smaller |      11.9% (0.6) |            8.5 (0.3) |
| exponential  |    60 | t       |      10.1% (0.6) |            7.5 (0.3) |
| sparse       |    60 | points  |      27.5% (1.5) |           14.1 (1.0) |
| sparse       |    60 | smooth  |      32.6% (1.1) |            6.0 (0.2) |
| sparse       |    60 | smaller |      17.3% (1.1) |            3.5 (0.2) |
| sparse       |    60 | t       |      10.5% (0.9) |            2.5 (0.2) |
| two values   |    60 | points  |      27.5% (1.4) |           16.3 (0.9) |
| two values   |    60 | smooth  |      33.8% (0.7) |           12.5 (0.3) |
| two values   |    60 | smaller |      18.6% (0.9) |            7.6 (0.3) |
| two values   |    60 | t       |      16.1% (0.8) |            6.9 (0.3) |
| normal       |   200 | points  |      19.7% (0.7) |           36.3 (1.8) |
| normal       |   200 | smooth  |       9.5% (0.5) |            9.8 (0.3) |
| normal       |   200 | smaller |       7.7% (0.5) |            8.0 (0.3) |
| normal       |   200 | t       |       6.6% (0.5) |            6.8 (0.2) |
| tails        |   200 | points  |      18.7% (0.7) |           47.5 (1.9) |
| tails        |   200 | smooth  |      12.5% (0.3) |           26.4 (0.4) |
| tails        |   200 | smaller |       9.6% (0.3) |           21.3 (0.5) |
| tails        |   200 | t       |       8.6% (0.3) |           19.4 (0.4) |
| exponential  |   200 | points  |      16.6% (0.8) |           46.3 (2.6) |
| exponential  |   200 | smooth  |      16.2% (0.3) |           33.8 (0.6) |
| exponential  |   200 | smaller |      10.5% (0.4) |           21.3 (0.6) |
| exponential  |   200 | t       |      10.1% (0.4) |           20.6 (0.6) |
| sparse       |   200 | points  |      20.7% (1.2) |           23.6 (2.2) |
| sparse       |   200 | smooth  |      30.3% (0.6) |           14.6 (0.3) |
| sparse       |   200 | smaller |      14.5% (0.8) |            7.0 (0.3) |
| sparse       |   200 | t       |      11.6% (0.7) |            6.1 (0.3) |
| two values   |   200 | points  |      19.8% (1.0) |           32.8 (2.1) |
| two values   |   200 | smooth  |      32.1% (0.4) |           36.7 (0.6) |
| two values   |   200 | smaller |      15.4% (0.6) |           19.8 (0.6) |
| two values   |   200 | t       |      15.1% (0.5) |           19.4 (0.5) |

The total that a program of launches brings, from
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md):

| True effects | Model | True total | Estimated | Sum of the raw estimates | Right intervals |
|:---|:---|---:|---:|---:|---:|
| normal | t | 2.54 | 2.81 | 8.09 | 95.3% (0.7) |
| tails | t | 4.56 | 5.03 | 9.89 | 93.5% (0.8) |
| sparse | t | 3.47 | 4.09 | 7.41 | 94.8% (0.7) |
| normal | nonparametric | 2.46 | 2.67 | 7.83 | 93.3% (0.8) |
| tails | nonparametric | 4.49 | 4.71 | 9.54 | 92.3% (0.8) |
| sparse | nonparametric | 3.49 | 3.86 | 6.99 | 95.4% (0.7) |

Intervals of the shrunken effects, for each shape of the true effects:

| True effects | Tests | Model         | Right intervals | Width over the raw one |
|:-------------|------:|:--------------|----------------:|-----------------------:|
| normal       |    60 | nonparametric |     95.8% (0.1) |            0.71 (0.00) |
| t3           |    60 | nonparametric |     95.3% (0.1) |            0.73 (0.00) |
| gamma        |    60 | nonparametric |     96.5% (0.1) |            0.69 (0.00) |
| two points   |    60 | nonparametric |     97.3% (0.1) |            0.77 (0.00) |
| spike        |    60 | nonparametric |     97.2% (0.1) |            0.66 (0.00) |
| zero         |    60 | nonparametric |     99.5% (0.1) |            0.56 (0.00) |
| normal       |   400 | nonparametric |     94.7% (0.1) |            0.64 (0.00) |
| t3           |   400 | nonparametric |     95.1% (0.1) |            0.69 (0.00) |
| gamma        |   400 | nonparametric |     95.9% (0.1) |            0.62 (0.00) |
| two points   |   400 | nonparametric |     98.2% (0.1) |            0.68 (0.00) |
| spike        |   400 | nonparametric |     97.0% (0.0) |            0.63 (0.00) |
| zero         |   400 | nonparametric |    100.0% (0.0) |            0.40 (0.00) |
| normal       |    60 | t             |     93.1% (0.5) |            0.61 (0.01) |
| t3           |    60 | t             |     94.8% (0.4) |            0.69 (0.01) |
| gamma        |    60 | t             |     93.8% (0.6) |            0.59 (0.01) |
| two points   |    60 | t             |     94.9% (0.3) |            0.78 (0.00) |
| spike        |    60 | t             |     97.4% (0.2) |            0.57 (0.01) |
| zero         |    60 | t             |    100.0% (0.0) |            0.31 (0.01) |

Small tests, whose standard errors are guesses too. An error of 1 is as
good as knowing the true ones:

| Rows per group | Standard errors | Error over the best possible | Right intervals |
|---------------:|:----------------|-----------------------------:|----------------:|
|              3 | known           |                  1.35 (0.01) |     90.9% (0.1) |
|              3 | t               |                  1.10 (0.01) |     95.3% (0.1) |
|              3 | pooled          |                  1.00 (0.00) |     94.8% (0.1) |
|              3 | truth           |                  1.00 (0.00) |     94.8% (0.1) |
|              5 | known           |                  1.10 (0.00) |     93.0% (0.1) |
|              5 | t               |                  1.05 (0.00) |     94.3% (0.1) |
|              5 | pooled          |                  1.00 (0.00) |     94.3% (0.1) |
|              5 | truth           |                  1.00 (0.00) |     94.3% (0.1) |
|             10 | known           |                  1.03 (0.00) |     93.6% (0.1) |
|             10 | t               |                  1.02 (0.00) |     94.3% (0.1) |
|             10 | pooled          |                  1.00 (0.00) |     94.5% (0.1) |
|             10 | truth           |                  1.00 (0.00) |     94.6% (0.1) |
|             30 | known           |                  1.00 (0.00) |     94.3% (0.1) |
|             30 | t               |                  1.00 (0.00) |     94.6% (0.1) |
|             30 | pooled          |                  1.00 (0.00) |     94.7% (0.1) |
|             30 | truth           |                  1.00 (0.00) |     94.7% (0.1) |

The prior for pooling several groups. Coverage is that of the winner,
the hardest one; the error is over that of no pooling; and the luck is
the part of the winner’s luck that stays. Negative means that too much
was taken away. We use `flat`:

| Groups | True spread, SEs | Prior | Right intervals | Error | Luck left |
|---:|---:|:---|---:|---:|---:|
| 3 | 0.0 | flat | 98.0% (0.1) | 0.66 (0.00) | 66% (0) |
| 3 | 0.0 | shrinkage | 99.7% (0.1) | 0.47 (0.00) | 43% (0) |
| 3 | 0.0 | half cauchy | 99.8% (0.0) | 0.45 (0.00) | 37% (0) |
| 3 | 0.0 | half cauchy wide | 99.4% (0.1) | 0.53 (0.00) | 50% (0) |
| 3 | 0.0 | half normal | 99.5% (0.1) | 0.50 (0.00) | 46% (0) |
| 3 | 0.5 | flat | 97.7% (0.2) | 0.71 (0.00) | 61% (0) |
| 3 | 0.5 | shrinkage | 99.0% (0.1) | 0.54 (0.00) | 31% (0) |
| 3 | 0.5 | half cauchy | 98.7% (0.1) | 0.53 (0.00) | 25% (0) |
| 3 | 0.5 | half cauchy wide | 98.9% (0.1) | 0.59 (0.00) | 41% (0) |
| 3 | 0.5 | half normal | 98.9% (0.1) | 0.57 (0.00) | 37% (0) |
| 3 | 1.0 | flat | 96.3% (0.2) | 0.80 (0.00) | 49% (1) |
| 3 | 1.0 | shrinkage | 94.7% (0.2) | 0.69 (0.00) | 1% (1) |
| 3 | 1.0 | half cauchy | 92.9% (0.3) | 0.70 (0.00) | -5% (1) |
| 3 | 1.0 | half cauchy wide | 95.8% (0.2) | 0.72 (0.00) | 19% (1) |
| 3 | 1.0 | half normal | 95.5% (0.2) | 0.71 (0.00) | 12% (1) |
| 3 | 2.0 | flat | 94.8% (0.2) | 0.93 (0.00) | 29% (1) |
| 3 | 2.0 | shrinkage | 89.8% (0.3) | 0.96 (0.01) | -69% (3) |
| 3 | 2.0 | half cauchy | 88.6% (0.3) | 0.98 (0.01) | -68% (3) |
| 3 | 2.0 | half cauchy wide | 92.9% (0.3) | 0.93 (0.00) | -26% (3) |
| 3 | 2.0 | half normal | 91.8% (0.3) | 0.93 (0.01) | -47% (3) |
| 3 | 4.0 | flat | 94.9% (0.2) | 0.99 (0.00) | 16% (3) |
| 3 | 4.0 | shrinkage | 90.5% (0.3) | 1.09 (0.01) | -149% (9) |
| 3 | 4.0 | half cauchy | 90.6% (0.3) | 1.08 (0.01) | -122% (8) |
| 3 | 4.0 | half cauchy wide | 93.2% (0.3) | 1.02 (0.00) | -73% (7) |
| 3 | 4.0 | half normal | 91.8% (0.3) | 1.05 (0.01) | -138% (9) |
| 4 | 0.0 | flat | 98.9% (0.1) | 0.50 (0.00) | 52% (0) |
| 4 | 0.0 | shrinkage | 99.8% (0.0) | 0.39 (0.00) | 39% (0) |
| 4 | 0.0 | half cauchy | 99.8% (0.0) | 0.35 (0.00) | 32% (0) |
| 4 | 0.0 | half cauchy wide | 99.4% (0.1) | 0.42 (0.00) | 43% (0) |
| 4 | 0.0 | half normal | 99.5% (0.1) | 0.41 (0.00) | 41% (0) |
| 4 | 0.5 | flat | 98.1% (0.1) | 0.58 (0.00) | 45% (0) |
| 4 | 0.5 | shrinkage | 98.9% (0.1) | 0.47 (0.00) | 27% (0) |
| 4 | 0.5 | half cauchy | 98.3% (0.1) | 0.46 (0.00) | 19% (0) |
| 4 | 0.5 | half cauchy wide | 98.7% (0.1) | 0.51 (0.00) | 33% (0) |
| 4 | 0.5 | half normal | 98.7% (0.1) | 0.50 (0.00) | 31% (0) |
| 4 | 1.0 | flat | 96.0% (0.2) | 0.72 (0.00) | 30% (1) |
| 4 | 1.0 | shrinkage | 94.7% (0.2) | 0.65 (0.00) | -1% (1) |
| 4 | 1.0 | half cauchy | 92.2% (0.3) | 0.67 (0.00) | -9% (1) |
| 4 | 1.0 | half cauchy wide | 95.4% (0.2) | 0.68 (0.00) | 12% (1) |
| 4 | 1.0 | half normal | 95.2% (0.2) | 0.67 (0.00) | 7% (1) |
| 4 | 2.0 | flat | 94.5% (0.2) | 0.91 (0.00) | 9% (2) |
| 4 | 2.0 | shrinkage | 90.5% (0.3) | 0.95 (0.01) | -63% (3) |
| 4 | 2.0 | half cauchy | 89.3% (0.3) | 0.97 (0.01) | -62% (3) |
| 4 | 2.0 | half cauchy wide | 93.1% (0.3) | 0.92 (0.00) | -28% (2) |
| 4 | 2.0 | half normal | 92.5% (0.3) | 0.92 (0.00) | -43% (3) |
| 4 | 4.0 | flat | 94.3% (0.2) | 0.99 (0.00) | 4% (3) |
| 4 | 4.0 | shrinkage | 91.8% (0.3) | 1.06 (0.00) | -107% (7) |
| 4 | 4.0 | half cauchy | 92.3% (0.3) | 1.05 (0.00) | -84% (6) |
| 4 | 4.0 | half cauchy wide | 93.5% (0.2) | 1.01 (0.00) | -52% (5) |
| 4 | 4.0 | half normal | 92.6% (0.3) | 1.03 (0.00) | -101% (7) |
| 8 | 0.0 | flat | 99.5% (0.1) | 0.25 (0.00) | 33% (0) |
| 8 | 0.0 | shrinkage | 99.9% (0.0) | 0.23 (0.00) | 31% (0) |
| 8 | 0.0 | half cauchy | 99.9% (0.0) | 0.20 (0.00) | 24% (0) |
| 8 | 0.0 | half cauchy wide | 99.7% (0.1) | 0.23 (0.00) | 30% (0) |
| 8 | 0.0 | half normal | 99.7% (0.1) | 0.23 (0.00) | 30% (0) |
| 8 | 0.5 | flat | 98.4% (0.1) | 0.38 (0.00) | 23% (0) |
| 8 | 0.5 | shrinkage | 98.5% (0.1) | 0.35 (0.00) | 19% (0) |
| 8 | 0.5 | half cauchy | 97.6% (0.2) | 0.34 (0.00) | 11% (0) |
| 8 | 0.5 | half cauchy wide | 98.4% (0.1) | 0.36 (0.00) | 19% (0) |
| 8 | 0.5 | half normal | 98.4% (0.1) | 0.36 (0.00) | 18% (0) |
| 8 | 1.0 | flat | 94.4% (0.2) | 0.62 (0.00) | 6% (1) |
| 8 | 1.0 | shrinkage | 93.6% (0.2) | 0.60 (0.00) | -7% (1) |
| 8 | 1.0 | half cauchy | 90.6% (0.3) | 0.61 (0.00) | -15% (1) |
| 8 | 1.0 | half cauchy wide | 93.4% (0.2) | 0.61 (0.00) | -2% (1) |
| 8 | 1.0 | half normal | 93.4% (0.2) | 0.61 (0.00) | -3% (1) |
| 8 | 2.0 | flat | 94.4% (0.2) | 0.88 (0.00) | -5% (2) |
| 8 | 2.0 | shrinkage | 92.1% (0.3) | 0.90 (0.00) | -41% (2) |
| 8 | 2.0 | half cauchy | 91.8% (0.3) | 0.92 (0.00) | -38% (2) |
| 8 | 2.0 | half cauchy wide | 93.8% (0.2) | 0.89 (0.00) | -20% (2) |
| 8 | 2.0 | half normal | 93.6% (0.2) | 0.88 (0.00) | -26% (2) |
| 8 | 4.0 | flat | 94.9% (0.2) | 0.97 (0.00) | -3% (3) |
| 8 | 4.0 | shrinkage | 94.1% (0.2) | 0.99 (0.00) | -51% (4) |
| 8 | 4.0 | half cauchy | 94.4% (0.2) | 0.98 (0.00) | -37% (4) |
| 8 | 4.0 | half cauchy wide | 94.6% (0.2) | 0.97 (0.00) | -26% (3) |
| 8 | 4.0 | half normal | 94.2% (0.2) | 0.98 (0.00) | -55% (4) |

## 11. Covariates

Each family with a covariate, next to the same data without it. The
covariate has a correlation of 0.6 with the outcome (`correlated`), or
says nothing (`useless`). `Width` is that of the interval with the
covariate over the one without it:

| Study | Family | Covariate | Share treated | Units | Experiments | Right intervals | Without covariate | Bias over spread | Width |
|:---|:---|:---|---:|---:|---:|---:|---:|---:|---:|
| families | student | useless | 50% | 1,000 | 500 | 95.2% (1.0) | 95.0% (1.0) | -0.03 (0.04) | 0.99 (0.00) |
| families | student | useless | 80% | 1,000 | 500 | 96.2% (0.9) | 96.2% (0.9) | 0.06 (0.04) | 1.00 (0.00) |
| families | student | correlated | 50% | 1,000 | 500 | 94.2% (1.0) | 94.8% (1.0) | 0.02 (0.04) | 0.79 (0.00) |
| families | student | correlated | 80% | 1,000 | 500 | 94.8% (1.0) | 93.8% (1.1) | 0.03 (0.04) | 0.80 (0.00) |
| families | mean | useless | 50% | 1,000 | 500 | 95.0% (1.0) | 94.4% (1.0) | -0.06 (0.04) | 1.00 (0.00) |
| families | mean | useless | 80% | 1,000 | 500 | 95.0% (1.0) | 95.2% (1.0) | 0.01 (0.04) | 1.00 (0.00) |
| families | mean | correlated | 50% | 1,000 | 500 | 95.8% (0.9) | 95.8% (0.9) | 0.06 (0.04) | 0.83 (0.00) |
| families | mean | correlated | 80% | 1,000 | 500 | 94.8% (1.0) | 95.0% (1.0) | -0.03 (0.04) | 0.83 (0.01) |
| families | lognormal | useless | 50% | 1,000 | 500 | 95.6% (0.9) | 95.8% (0.9) | -0.04 (0.04) | 1.00 (0.00) |
| families | lognormal | useless | 80% | 1,000 | 500 | 95.0% (1.0) | 94.8% (1.0) | -0.10 (0.04) | 1.01 (0.00) |
| families | lognormal | correlated | 50% | 1,000 | 500 | 95.6% (0.9) | 96.2% (0.9) | -0.06 (0.04) | 0.80 (0.00) |
| families | lognormal | correlated | 80% | 1,000 | 500 | 95.4% (0.9) | 95.8% (0.9) | -0.13 (0.04) | 0.81 (0.00) |
| families | binomial | useless | 50% | 8,000 | 500 | 96.8% (0.8) | 96.2% (0.9) | -0.02 (0.04) | 1.00 (0.00) |
| families | binomial | useless | 80% | 8,000 | 500 | 94.8% (1.0) | 95.2% (1.0) | 0.03 (0.04) | 1.00 (0.00) |
| families | binomial | correlated | 50% | 8,000 | 500 | 94.0% (1.1) | 93.6% (1.1) | -0.04 (0.04) | 0.83 (0.00) |
| families | binomial | correlated | 80% | 8,000 | 500 | 95.2% (1.0) | 96.2% (0.9) | -0.01 (0.04) | 0.82 (0.00) |
| families | count | useless | 50% | 1,000 | 500 | 95.6% (0.9) | 96.0% (0.9) | -0.09 (0.04) | 1.00 (0.00) |
| families | count | useless | 80% | 1,000 | 500 | 93.8% (1.1) | 93.4% (1.1) | 0.10 (0.04) | 1.00 (0.00) |
| families | count | correlated | 50% | 1,000 | 500 | 95.0% (1.0) | 95.6% (0.9) | 0.11 (0.04) | 0.88 (0.00) |
| families | count | correlated | 80% | 1,000 | 500 | 95.0% (1.0) | 94.4% (1.0) | -0.03 (0.04) | 0.88 (0.00) |
| families | hurdle | useless | 50% | 8,000 | 500 | 95.6% (0.9) | 95.4% (0.9) | -0.06 (0.04) | 1.00 (0.00) |
| families | hurdle | useless | 80% | 8,000 | 500 | 95.0% (1.0) | 95.4% (0.9) | -0.01 (0.04) | 0.99 (0.00) |
| families | hurdle | correlated | 50% | 8,000 | 500 | 95.4% (0.9) | 95.6% (0.9) | -0.02 (0.04) | 0.90 (0.00) |
| families | hurdle | correlated | 80% | 8,000 | 500 | 96.0% (0.9) | 96.6% (0.8) | 0.03 (0.04) | 0.90 (0.00) |
| slopes | student | slopes 0 and 2 | 50% | 100 | 1,000 | 93.7% (0.8) | 95.1% (0.7) | -0.01 (0.03) | 0.81 (0.00) |
| slopes | mean | slopes 0 and 2 | 50% | 100 | 1,000 | 94.9% (0.7) | 93.4% (0.8) | 0.00 (0.03) | 0.82 (0.00) |
| slopes | student | slopes 0 and 2 | 50% | 400 | 1,000 | 95.2% (0.7) | 95.3% (0.7) | -0.03 (0.03) | 0.81 (0.00) |
| slopes | mean | slopes 0 and 2 | 50% | 400 | 1,000 | 94.1% (0.7) | 95.2% (0.7) | 0.02 (0.03) | 0.82 (0.00) |
| slopes | student | slopes 0 and 2 | 50% | 4,000 | 1,000 | 95.1% (0.7) | 94.5% (0.7) | 0.05 (0.03) | 0.82 (0.00) |
| slopes | mean | slopes 0 and 2 | 50% | 4,000 | 1,000 | 94.2% (0.7) | 94.9% (0.7) | 0.01 (0.03) | 0.82 (0.00) |
| lin | mean | opposite slopes, curved | 25% | 1,000 | 1,000 | 94.8% (0.7) | 94.1% (0.7) | -0.03 (0.03) | 0.90 (0.00) |
| lin | mean | opposite slopes, curved | 50% | 1,000 | 1,000 | 94.9% (0.7) | 95.2% (0.7) | -0.04 (0.03) | 1.00 (0.00) |
| lin | mean | opposite slopes, curved | 75% | 1,000 | 1,000 | 93.4% (0.8) | 93.2% (0.8) | -0.06 (0.03) | 0.97 (0.00) |
| many | student | 2 rows per covariate | 50% | 20 | 1,000 | 98.6% (0.4) | 97.1% (0.5) | 0.03 (0.03) | 1.34 (0.01) |
| many | student | 3 rows per covariate | 50% | 30 | 1,000 | 98.2% (0.4) | 96.2% (0.6) | 0.02 (0.03) | 1.26 (0.01) |
| many | student | 5 rows per covariate | 50% | 50 | 1,000 | 97.1% (0.5) | 95.9% (0.6) | -0.01 (0.03) | 1.15 (0.00) |
| many | student | 10 rows per covariate | 50% | 100 | 1,000 | 96.0% (0.6) | 94.6% (0.7) | -0.03 (0.03) | 1.07 (0.00) |
| many | student | 20 rows per covariate | 50% | 200 | 1,000 | 95.1% (0.7) | 94.5% (0.7) | -0.03 (0.03) | 1.03 (0.00) |

A regression of counts, averaged over a covariate with which the mean
grows linearly. This is why
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
adjusts counts with the linear model:

| Analysis | Control | Treatment | Difference | Error of the means |
|:---|---:|---:|---:|---:|
| averaged negative binomial regression | 1.36 | 1.50 | 0.140 | 13.0% |
| averaged Poisson regression | 1.20 | 1.32 | 0.119 | -0.0% |
| arm means | 1.20 | 1.32 | 0.119 | 0.0% |

With groups of different size, one slope for all the groups loses
precision and one slope per group doesn’t (Lin, 2013). The SDs are of
the estimates over many random assignments:

| Share treated | SD, no covariate | SD, best2 | SD, one common slope | SD, one slope per group |
|---:|---:|---:|---:|---:|
| 50% | 55.9 (1.3) | 49.5 (1.1) | 49.7 (1.1) | 49.3 (1.1) |
| 75% | 94.6 (2.1) | 79.4 (1.8) | 181.9 (4.1) | 79.8 (1.8) |

If the spread of lognormal values depends on the covariate, their mean
drifts a little:

| Group | True mean | Mean of the fit |       Error |
|:------|----------:|----------------:|------------:|
| old   |      2.60 |            2.52 | -3.3% (0.4) |
| new   |      2.86 |            2.76 | -3.7% (0.4) |

## 12. Counts, survival and prices in detail

| Counts | Tests | Right intervals | Welch’s interval | Width over Welch’s | Shape alarm |
|:---|---:|---:|---:|---:|---:|
| nb small | 1,000 | 95.6% (0.6) | 95.2% (0.7) | 1.07 (0.00) | 0.0% (0.0) |
| nb large | 1,000 | 95.5% (0.7) | 95.4% (0.7) | 1.00 (0.00) | 0.0% (0.0) |
| poisson | 1,000 | 94.9% (0.7) | 94.4% (0.7) | 1.02 (0.00) | 1.7% (0.4) |
| extra zeros | 1,000 | 98.1% (0.4) | 94.7% (0.7) | 1.21 (0.00) | 5.3% (0.7) |
| heavy mixture | 1,000 | 94.4% (0.7) | 94.6% (0.7) | 1.00 (0.00) | 100.0% (0.0) |
| exposure | 1,000 | 95.8% (0.6) | 95.7% (0.6) | 1.00 (0.00) | 0.0% (0.0) |

| Risk over time | Tests | Right intervals, mean time | Right intervals, share at the horizon | Kaplan-Meier | False alarm of censoring |
|:---|---:|---:|---:|---:|---:|
| exponential | 1,000 | 94.9% (0.7) | 94.4% (0.7) | 94.5% (0.7) | 0.2% (0.1) |
| no difference | 1,000 | 95.1% (0.7) | 95.1% (0.7) | 94.6% (0.7) | 0.2% (0.1) |
| rising hazard | 1,000 | 94.4% (0.7) | 94.2% (0.7) | 94.3% (0.7) | 0.1% (0.1) |
| steep hazard | 1,000 | 94.1% (0.7) | 94.2% (0.7) | 94.5% (0.7) | 0.1% (0.1) |
| frailty | 1,000 | 93.7% (0.8) | 94.7% (0.7) | 94.5% (0.7) | 0.1% (0.1) |
| small | 1,000 | 94.8% (0.7) | 95.6% (0.6) | 95.1% (0.7) | 0.0% (0.0) |
| heavy censoring | 1,000 | 95.0% (0.7) | 96.0% (0.6) | 94.8% (0.7) | 0.0% (0.0) |

A price test that knows that fewer people buy at a higher price, against
one estimate per price:

| Visitors per price | Estimate | Right intervals | Error over the separate one | Profit given up |
|---:|:---|---:|---:|---:|
| 300 | falling | 94.8% (0.2) | 0.73 (0.01) | 5.0% (0.1) |
| 300 | separate | 94.2% (0.2) | 1.00 (0.00) | 6.3% (0.2) |
| 1,000 | falling | 95.0% (0.2) | 0.90 (0.00) | 3.2% (0.1) |
| 1,000 | separate | 95.0% (0.2) | 1.00 (0.00) | 3.9% (0.1) |
| 5,000 | falling | 94.5% (0.2) | 1.00 (0.00) | 1.2% (0.1) |
| 5,000 | separate | 94.4% (0.2) | 1.00 (0.00) | 1.2% (0.1) |

## 13. Revenue with zeros, and A/A tests

Revenue of 5,000 visitors per group: a share of zeros, and lognormal
amounts for the rest. Without a lift every “sees a difference” is a
false positive and should be 5%. `default` is
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
without a family, or the family it recommends when it refuses the data;
`shape` is the lognormal or the hurdle family; `capped` is Welch’s test
after capping at the 99.9th percentile:

| Share of zeros | Log SD | Lift | default | shape | mean | Welch | capped |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 0% | 0.5 | 0% | 4.0% (0.4) | 4.2% (0.5) | 4.2% (0.5) | 4.4% (0.5) | 4.4% (0.5) |
| 0% | 0.5 | 2% | 45.2% (2.2) | 45.4% (2.2) | 45.2% (2.2) | 46.0% (2.2) | 46.2% (2.2) |
| 0% | 0.5 | 5% | 99.4% (0.3) | 100.0% (0.0) | 100.0% (0.0) | 99.8% (0.2) | 100.0% (0.0) |
| 0% | 0.5 | 10% | 100.0% (0.0) | 100.0% (0.0) | 100.0% (0.0) | 100.0% (0.0) | 100.0% (0.0) |
| 50% | 0.5 | 0% | 4.4% (0.5) | 4.5% (0.5) | 4.4% (0.5) | 4.4% (0.5) | 4.4% (0.5) |
| 50% | 0.5 | 2% | 13.0% (1.5) | 13.8% (1.5) | 13.0% (1.5) | 13.2% (1.5) | 13.6% (1.5) |
| 50% | 0.5 | 5% | 47.8% (2.2) | 49.0% (2.2) | 47.8% (2.2) | 47.6% (2.2) | 47.2% (2.2) |
| 50% | 0.5 | 10% | 98.0% (0.6) | 98.2% (0.6) | 98.0% (0.6) | 98.2% (0.6) | 98.2% (0.6) |
| 90% | 0.5 | 0% | 4.6% (0.5) | 4.8% (0.5) | 4.6% (0.5) | 4.6% (0.5) | 4.7% (0.5) |
| 90% | 0.5 | 2% | 6.8% (1.1) | 6.4% (1.1) | 6.8% (1.1) | 7.4% (1.2) | 6.6% (1.1) |
| 90% | 0.5 | 5% | 11.4% (1.4) | 10.4% (1.4) | 11.4% (1.4) | 11.4% (1.4) | 10.2% (1.4) |
| 90% | 0.5 | 10% | 28.0% (2.0) | 27.8% (2.0) | 28.0% (2.0) | 28.0% (2.0) | 27.4% (2.0) |
| 99% | 0.5 | 0% | 5.0% (0.5) | 4.7% (0.5) | 5.0% (0.5) | 4.9% (0.5) | 5.0% (0.5) |
| 99% | 0.5 | 2% | 4.0% (0.9) | 3.6% (0.8) | 4.0% (0.9) | 4.2% (0.9) | 4.2% (0.9) |
| 99% | 0.5 | 5% | 6.8% (1.1) | 5.6% (1.0) | 6.8% (1.1) | 6.4% (1.1) | 6.2% (1.1) |
| 99% | 0.5 | 10% | 7.2% (1.2) | 6.2% (1.1) | 7.2% (1.2) | 7.0% (1.1) | 6.0% (1.1) |
| 0% | 1.5 | 0% | 5.1% (0.5) | 4.7% (0.5) | 4.9% (0.5) | 4.8% (0.5) | 4.9% (0.5) |
| 0% | 1.5 | 2% | 10.4% (1.4) | 8.2% (1.2) | 6.2% (1.1) | 6.4% (1.1) | 7.8% (1.2) |
| 0% | 1.5 | 5% | 23.0% (1.9) | 18.2% (1.7) | 14.8% (1.6) | 15.0% (1.6) | 17.4% (1.7) |
| 0% | 1.5 | 10% | 69.2% (2.1) | 54.8% (2.2) | 39.8% (2.2) | 40.0% (2.2) | 46.8% (2.2) |
| 50% | 1.5 | 0% | 5.8% (0.5) | 5.5% (0.5) | 4.8% (0.5) | 4.9% (0.5) | 4.8% (0.5) |
| 50% | 1.5 | 2% | 6.6% (1.1) | 6.2% (1.1) | 4.2% (0.9) | 4.0% (0.9) | 4.4% (0.9) |
| 50% | 1.5 | 5% | 10.8% (1.4) | 11.2% (1.4) | 8.8% (1.3) | 8.4% (1.2) | 9.2% (1.3) |
| 50% | 1.5 | 10% | 29.4% (2.0) | 30.0% (2.0) | 19.4% (1.8) | 19.2% (1.8) | 27.4% (2.0) |
| 90% | 1.5 | 0% | 5.4% (0.5) | 5.7% (0.5) | 4.7% (0.5) | 4.7% (0.5) | 5.5% (0.5) |
| 90% | 1.5 | 2% | 4.4% (0.9) | 4.4% (0.9) | 5.2% (1.0) | 5.8% (1.0) | 4.4% (0.9) |
| 90% | 1.5 | 5% | 6.4% (1.1) | 6.2% (1.1) | 5.4% (1.0) | 5.6% (1.0) | 7.0% (1.1) |
| 90% | 1.5 | 10% | 10.6% (1.4) | 10.0% (1.3) | 8.8% (1.3) | 9.0% (1.3) | 9.6% (1.3) |
| 99% | 1.5 | 0% | 4.9% (0.5) | 5.1% (0.5) | 4.9% (0.5) | 4.7% (0.5) | 5.3% (0.5) |
| 99% | 1.5 | 2% | 3.6% (0.8) | 4.4% (0.9) | 3.6% (0.8) | 3.6% (0.8) | 4.6% (0.9) |
| 99% | 1.5 | 5% | 3.2% (0.8) | 4.2% (0.9) | 3.2% (0.8) | 3.4% (0.8) | 4.0% (0.9) |
| 99% | 1.5 | 10% | 4.4% (0.9) | 4.6% (0.9) | 4.4% (0.9) | 3.8% (0.9) | 6.0% (1.1) |
| 0% | 2.5 | 0% | 5.2% (0.5) | 5.1% (0.5) | 3.9% (0.4) | 4.0% (0.4) | 4.4% (0.5) |
| 0% | 2.5 | 2% | 5.4% (1.0) | 5.2% (1.0) | 4.0% (0.9) | 3.2% (0.8) | 3.8% (0.9) |
| 0% | 2.5 | 5% | 11.4% (1.4) | 6.8% (1.1) | 5.4% (1.0) | 5.4% (1.0) | 8.8% (1.3) |
| 0% | 2.5 | 10% | 30.8% (2.1) | 14.0% (1.6) | 5.2% (1.0) | 5.2% (1.0) | 11.6% (1.4) |
| 50% | 2.5 | 0% | 5.2% (0.5) | 4.3% (0.5) | 3.1% (0.4) | 3.0% (0.4) | 6.0% (0.5) |
| 50% | 2.5 | 2% | 5.8% (1.0) | 5.4% (1.0) | 4.6% (0.9) | 4.8% (1.0) | 5.2% (1.0) |
| 50% | 2.5 | 5% | 5.8% (1.0) | 4.4% (0.9) | 4.6% (0.9) | 4.8% (1.0) | 7.0% (1.1) |
| 50% | 2.5 | 10% | 11.4% (1.4) | 10.4% (1.4) | 5.4% (1.0) | 5.8% (1.0) | 9.8% (1.3) |
| 90% | 2.5 | 0% | 4.6% (0.5) | 4.2% (0.4) | 2.5% (0.3) | 2.4% (0.3) | 4.2% (0.5) |
| 90% | 2.5 | 2% | 6.2% (1.1) | 6.0% (1.1) | 1.8% (0.6) | 1.4% (0.5) | 3.8% (0.9) |
| 90% | 2.5 | 5% | 5.0% (1.0) | 5.0% (1.0) | 2.2% (0.7) | 1.8% (0.6) | 5.4% (1.0) |
| 90% | 2.5 | 10% | 6.8% (1.1) | 7.2% (1.2) | 3.2% (0.8) | 3.0% (0.8) | 6.6% (1.1) |
| 99% | 2.5 | 0% | 1.5% (0.3) | 4.7% (0.5) | 1.5% (0.3) | 1.5% (0.3) | 4.8% (0.5) |
| 99% | 2.5 | 2% | 1.4% (0.5) | 5.0% (1.0) | 1.4% (0.5) | 1.4% (0.5) | 5.0% (1.0) |
| 99% | 2.5 | 5% | 2.4% (0.7) | 6.6% (1.1) | 2.4% (0.7) | 3.2% (0.8) | 6.0% (1.1) |
| 99% | 2.5 | 10% | 2.4% (0.7) | 5.6% (1.0) | 2.4% (0.7) | 2.6% (0.7) | 4.6% (0.9) |

[`best_aa()`](https://jospablo777.github.io/best2/reference/best_aa.md)
splits one data set many times. For each kind of data, 400 data sets
with 1,000 splits each. `Spread` is the SD of the false-positive rate
between data sets over the one that 1,000 independent tests would give:

| Share of zeros | Log SD | False positives | Lowest | Highest | Spread | The metric fails |
|---:|---:|---:|---:|---:|---:|---:|
| 0% | 0.5 | 5.1% (0.0) | 3.1% | 6.9% | 0.95 (0.03) | 1.8% (0.7) |
| 50% | 0.5 | 4.9% (0.0) | 3.2% | 7.4% | 0.94 (0.03) | 1.0% (0.5) |
| 90% | 0.5 | 5.0% (0.0) | 3.1% | 7.0% | 1.01 (0.04) | 1.5% (0.6) |
| 99% | 0.5 | 5.0% (0.0) | 3.1% | 7.3% | 0.97 (0.03) | 2.2% (0.7) |
| 0% | 1.5 | 4.8% (0.0) | 1.6% | 7.1% | 1.15 (0.04) | 6.5% (1.2) |
| 50% | 1.5 | 4.7% (0.0) | 0.0% | 7.1% | 1.38 (0.05) | 10.0% (1.5) |
| 90% | 1.5 | 4.5% (0.1) | 0.0% | 6.9% | 1.67 (0.06) | 16.5% (1.9) |
| 99% | 1.5 | 3.7% (0.1) | 0.0% | 6.2% | 2.56 (0.09) | 41.2% (2.5) |
| 0% | 2.5 | 3.6% (0.1) | 0.0% | 6.7% | 2.92 (0.10) | 47.2% (2.5) |
| 50% | 2.5 | 3.3% (0.1) | 0.0% | 7.2% | 3.21 (0.11) | 47.0% (2.5) |
| 90% | 2.5 | 2.9% (0.1) | 0.0% | 6.2% | 3.54 (0.13) | 62.0% (2.4) |
| 99% | 2.5 | 1.7% (0.1) | 0.0% | 7.3% | 4.68 (0.17) | 83.8% (1.8) |

Four examples, one data set each:

| Metric                                   |   Rows | False positives | Cause found |
|:-----------------------------------------|-------:|----------------:|:------------|
| checkout, minutes_before                 |  1,600 |      4.8% (0.7) |             |
| smart_drug, iq                           |     89 |      5.9% (0.7) | two values  |
| revenue, 90% zeros, lognormal tail       | 10,000 |      1.7% (0.4) | one value   |
| same revenue capped at 99.9th percentile | 10,000 |      4.8% (0.7) |             |

The distance between our estimate and Yuen’s classical one, when both
are right, in standard errors.
[`best_check()`](https://jospablo777.github.io/best2/reference/best_check.md)
warns above what we see here:

| Data       | Rows per group | Typical gap | Largest in 99 of 100 |
|:-----------|---------------:|------------:|---------------------:|
| binomial   |            200 |        0.08 |                 0.29 |
| binomial   |          2,000 |        0.03 |                 0.07 |
| covariates |            200 |        0.21 |                 0.65 |
| covariates |          2,000 |        0.21 |                 0.88 |
| lognormal  |            200 |        0.16 |                 0.60 |
| lognormal  |          2,000 |        0.16 |                 0.52 |
| normal     |             20 |        0.20 |                 0.74 |
| normal     |             50 |        0.18 |                 0.67 |
| normal     |            200 |        0.21 |                 0.71 |
| normal     |          1,000 |        0.22 |                 0.79 |
| t3         |             20 |        0.14 |                 0.64 |
| t3         |             50 |        0.10 |                 0.54 |
| t3         |            200 |        0.07 |                 0.30 |
| t3         |          1,000 |        0.08 |                 0.31 |

## 14. The engine

Simulation-based calibration (Talts et al., 2018): the parameters are
drawn from the prior, the data from the model, and the rank of each true
value among the draws must be uniform. The p-value is that of the gamma
statistic of Säilynoja et al. (2022), and the next column corrects it
for all the quantities of the design (Holm, 1979). The two controls are
wrong on purpose and must fail.
[`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md)
has the charts.

| Design | Quantity | p-value | After Holm | Largest gap | Chi-square p-value | Smallest effective sample |
|:---|:---|---:|---:|---:|---:|---:|
| Student-t, 5 rows | mu reference | 0.5769 | 1.000 | 0.025 | 0.885 | 458 |
| Student-t, 5 rows | difference | 0.5956 | 1.000 | 0.027 | 0.095 | 458 |
| Student-t, 5 rows | sigma reference | 0.3943 | 1.000 | 0.015 | 0.982 | 458 |
| Student-t, 5 rows | sigma treatment | 0.0961 | 0.865 | 0.029 | 0.539 | 458 |
| Student-t, 5 rows | nu | 0.0057 | 0.058 | 0.036 | 0.024 | 458 |
| Student-t, 5 rows | effect size | 0.1633 | 1.000 | 0.038 | 0.838 | 458 |
| Student-t, 5 rows | log scale ratio | 0.4520 | 1.000 | 0.021 | 0.779 | 458 |
| Student-t, 5 rows | log likelihood | 0.7524 | 1.000 | 0.025 | 0.568 | 458 |
| Student-t, 5 rows | log prior | 0.5874 | 1.000 | 0.029 | 0.932 | 458 |
| Student-t, 5 rows | log likelihood treatment | 0.0978 | 0.865 | 0.032 | 0.143 | 458 |
| Student-t, 5 rows | reported | 0.5125 |  | 0.025 | 0.105 | 458 |
| Student-t, 20 rows | mu reference | 0.7605 | 1.000 | 0.026 | 0.727 | 925 |
| Student-t, 20 rows | difference | 0.1162 | 0.813 | 0.035 | 0.249 | 925 |
| Student-t, 20 rows | sigma reference | 0.8952 | 1.000 | 0.016 | 0.239 | 925 |
| Student-t, 20 rows | sigma treatment | 0.0036 | 0.036 | 0.058 | 0.053 | 925 |
| Student-t, 20 rows | nu | 0.8091 | 1.000 | 0.022 | 0.842 | 925 |
| Student-t, 20 rows | effect size | 0.9957 | 1.000 | 0.016 | 0.999 | 925 |
| Student-t, 20 rows | log scale ratio | 0.1520 | 0.912 | 0.040 | 0.469 | 925 |
| Student-t, 20 rows | log likelihood | 0.0781 | 0.625 | 0.032 | 0.187 | 925 |
| Student-t, 20 rows | log prior | 0.5769 | 1.000 | 0.022 | 0.637 | 925 |
| Student-t, 20 rows | log likelihood treatment | 0.0521 | 0.469 | 0.032 | 0.306 | 925 |
| Student-t, 20 rows | reported | 0.0350 |  | 0.041 | 0.188 | 925 |
| Student-t, 200 rows | mu reference | 0.1407 | 1.000 | 0.037 | 0.333 | 1,293 |
| Student-t, 200 rows | difference | 0.1592 | 1.000 | 0.030 | 0.640 | 1,293 |
| Student-t, 200 rows | sigma reference | 0.6157 | 1.000 | 0.024 | 0.039 | 1,293 |
| Student-t, 200 rows | sigma treatment | 0.6391 | 1.000 | 0.026 | 0.825 | 1,293 |
| Student-t, 200 rows | nu | 0.2943 | 1.000 | 0.017 | 0.479 | 1,293 |
| Student-t, 200 rows | effect size | 0.6437 | 1.000 | 0.025 | 0.876 | 1,293 |
| Student-t, 200 rows | log scale ratio | 0.3797 | 1.000 | 0.025 | 0.536 | 1,293 |
| Student-t, 200 rows | log likelihood | 0.2173 | 1.000 | 0.036 | 0.620 | 1,293 |
| Student-t, 200 rows | log prior | 0.5233 | 1.000 | 0.021 | 0.108 | 1,293 |
| Student-t, 200 rows | log likelihood treatment | 0.1214 | 1.000 | 0.043 | 0.092 | 1,293 |
| Student-t, 200 rows | reported | 0.1592 |  | 0.030 | 0.588 | 1,293 |
| Student-t, 5 rows, covariate | mu reference | 0.8865 | 1.000 | 0.019 | 0.722 | 282 |
| Student-t, 5 rows, covariate | difference | 0.6686 | 1.000 | 0.027 | 0.662 | 282 |
| Student-t, 5 rows, covariate | sigma reference | 0.8308 | 1.000 | 0.013 | 0.647 | 282 |
| Student-t, 5 rows, covariate | sigma treatment | 0.0961 | 0.962 | 0.034 | 0.347 | 282 |
| Student-t, 5 rows, covariate | nu | 0.0180 | 0.198 | 0.051 | 0.136 | 282 |
| Student-t, 5 rows, covariate | b reference | 0.9111 | 1.000 | 0.017 | 0.236 | 282 |
| Student-t, 5 rows, covariate | b treatment | 0.8204 | 1.000 | 0.025 | 0.889 | 282 |
| Student-t, 5 rows, covariate | effect size | 0.4457 | 1.000 | 0.029 | 0.092 | 282 |
| Student-t, 5 rows, covariate | log scale ratio | 0.5596 | 1.000 | 0.025 | 0.186 | 282 |
| Student-t, 5 rows, covariate | log likelihood | 0.1280 | 1.000 | 0.040 | 0.001 | 282 |
| Student-t, 5 rows, covariate | log prior | 0.0105 | 0.126 | 0.040 | 0.125 | 282 |
| Student-t, 5 rows, covariate | log likelihood treatment | 0.7741 | 1.000 | 0.021 | 0.672 | 282 |
| Student-t, 20 rows, covariate | mu reference | 0.3951 | 1.000 | 0.027 | 0.210 | 487 |
| Student-t, 20 rows, covariate | difference | 0.2342 | 1.000 | 0.022 | 0.174 | 487 |
| Student-t, 20 rows, covariate | sigma reference | 0.4653 | 1.000 | 0.017 | 0.630 | 487 |
| Student-t, 20 rows, covariate | sigma treatment | 0.2505 | 1.000 | 0.022 | 0.544 | 487 |
| Student-t, 20 rows, covariate | nu | 0.6360 | 1.000 | 0.018 | 0.510 | 487 |
| Student-t, 20 rows, covariate | b reference | 0.3943 | 1.000 | 0.013 | 0.316 | 487 |
| Student-t, 20 rows, covariate | b treatment | 0.2488 | 1.000 | 0.025 | 0.850 | 487 |
| Student-t, 20 rows, covariate | effect size | 0.1737 | 1.000 | 0.027 | 0.512 | 487 |
| Student-t, 20 rows, covariate | log scale ratio | 0.3700 | 1.000 | 0.031 | 0.195 | 487 |
| Student-t, 20 rows, covariate | log likelihood | 0.0260 | 0.311 | 0.023 | 0.829 | 487 |
| Student-t, 20 rows, covariate | log prior | 0.5769 | 1.000 | 0.020 | 0.404 | 487 |
| Student-t, 20 rows, covariate | log likelihood treatment | 0.1928 | 1.000 | 0.027 | 0.667 | 487 |
| Student-t, 200 rows, covariate | mu reference | 0.2509 | 1.000 | 0.028 | 0.821 | 1,131 |
| Student-t, 200 rows, covariate | difference | 0.4173 | 1.000 | 0.025 | 0.060 | 1,131 |
| Student-t, 200 rows, covariate | sigma reference | 0.8330 | 1.000 | 0.020 | 0.934 | 1,131 |
| Student-t, 200 rows, covariate | sigma treatment | 0.2097 | 1.000 | 0.033 | 0.875 | 1,131 |
| Student-t, 200 rows, covariate | nu | 0.2204 | 1.000 | 0.037 | 0.032 | 1,131 |
| Student-t, 200 rows, covariate | b reference | 0.4277 | 1.000 | 0.027 | 0.655 | 1,131 |
| Student-t, 200 rows, covariate | b treatment | 0.0724 | 0.869 | 0.039 | 0.465 | 1,131 |
| Student-t, 200 rows, covariate | effect size | 0.4173 | 1.000 | 0.027 | 0.000 | 1,131 |
| Student-t, 200 rows, covariate | log scale ratio | 0.8476 | 1.000 | 0.024 | 0.691 | 1,131 |
| Student-t, 200 rows, covariate | log likelihood | 0.4678 | 1.000 | 0.032 | 0.290 | 1,131 |
| Student-t, 200 rows, covariate | log prior | 0.4610 | 1.000 | 0.033 | 0.010 | 1,131 |
| Student-t, 200 rows, covariate | log likelihood treatment | 0.3376 | 1.000 | 0.034 | 0.559 | 1,131 |
| lognormal, 20 rows | mu reference | 0.7496 | 1.000 | 0.022 | 0.850 | 1,585 |
| lognormal, 20 rows | difference | 0.8446 | 1.000 | 0.020 | 0.750 | 1,585 |
| lognormal, 20 rows | sigma reference | 0.0034 | 0.034 | 0.060 | 0.028 | 1,585 |
| lognormal, 20 rows | sigma treatment | 0.4195 | 1.000 | 0.023 | 0.581 | 1,585 |
| lognormal, 20 rows | effect size | 0.6987 | 1.000 | 0.017 | 0.130 | 1,585 |
| lognormal, 20 rows | log scale ratio | 0.0313 | 0.282 | 0.035 | 0.288 | 1,585 |
| lognormal, 20 rows | log likelihood | 0.5540 | 1.000 | 0.025 | 0.134 | 1,585 |
| lognormal, 20 rows | log prior | 0.6987 | 1.000 | 0.024 | 0.288 | 1,585 |
| lognormal, 20 rows | log likelihood treatment | 0.1863 | 1.000 | 0.029 | 0.353 | 1,585 |
| lognormal, 20 rows | difference in means | 0.2367 | 1.000 | 0.034 | 0.304 | 1,585 |
| lognormal, 20 rows, covariate | mu reference | 0.5402 | 1.000 | 0.014 | 0.876 | 1,642 |
| lognormal, 20 rows, covariate | difference | 0.6824 | 1.000 | 0.018 | 0.126 | 1,642 |
| lognormal, 20 rows, covariate | sigma reference | 0.9987 | 1.000 | 0.014 | 0.642 | 1,642 |
| lognormal, 20 rows, covariate | sigma treatment | 0.0522 | 0.574 | 0.048 | 0.237 | 1,642 |
| lognormal, 20 rows, covariate | b reference | 0.5489 | 1.000 | 0.025 | 0.055 | 1,642 |
| lognormal, 20 rows, covariate | b treatment | 0.9735 | 1.000 | 0.020 | 0.536 | 1,642 |
| lognormal, 20 rows, covariate | effect size | 0.9524 | 1.000 | 0.021 | 0.861 | 1,642 |
| lognormal, 20 rows, covariate | log scale ratio | 0.1155 | 1.000 | 0.040 | 0.037 | 1,642 |
| lognormal, 20 rows, covariate | log likelihood | 0.2385 | 1.000 | 0.035 | 0.848 | 1,642 |
| lognormal, 20 rows, covariate | log prior | 0.8209 | 1.000 | 0.025 | 0.894 | 1,642 |
| lognormal, 20 rows, covariate | log likelihood treatment | 0.0167 | 0.200 | 0.029 | 0.021 | 1,642 |
| lognormal, 20 rows, covariate | difference in means | 0.1263 | 1.000 | 0.030 | 0.852 | 1,642 |
| hurdle, 20 rows | mean log odds | 0.0386 | 0.425 | 0.045 | 0.333 | 1,048 |
| hurdle, 20 rows | log odds ratio | 0.1956 | 1.000 | 0.039 | 0.920 | 1,048 |
| hurdle, 20 rows | mu reference | 0.5946 | 1.000 | 0.016 | 0.272 | 1,048 |
| hurdle, 20 rows | difference | 0.6029 | 1.000 | 0.030 | 0.249 | 1,048 |
| hurdle, 20 rows | sigma reference | 0.8260 | 1.000 | 0.025 | 0.817 | 1,048 |
| hurdle, 20 rows | sigma treatment | 0.9983 | 1.000 | 0.014 | 0.907 | 1,048 |
| hurdle, 20 rows | mean reference | 0.3356 | 1.000 | 0.034 | 0.691 | 1,048 |
| hurdle, 20 rows | difference in means | 0.1354 | 1.000 | 0.019 | 0.620 | 1,048 |
| hurdle, 20 rows | log likelihood | 0.6510 | 1.000 | 0.019 | 0.277 | 1,048 |
| hurdle, 20 rows | log prior | 0.5044 | 1.000 | 0.019 | 0.660 | 1,048 |
| hurdle, 20 rows | log likelihood treatment | 0.6551 | 1.000 | 0.018 | 0.813 | 1,048 |
| binomial, 20 rows | mean log odds | 0.8585 | 1.000 | 0.021 | 0.917 | 1,460 |
| binomial, 20 rows | log odds ratio | 0.3666 | 1.000 | 0.027 | 0.258 | 1,460 |
| binomial, 20 rows | rate reference | 0.9576 | 1.000 | 0.020 | 0.981 | 1,460 |
| binomial, 20 rows | rate treatment | 0.6762 | 1.000 | 0.026 | 0.529 | 1,460 |
| binomial, 20 rows | difference | 0.7830 | 1.000 | 0.023 | 0.539 | 1,460 |
| binomial, 20 rows | log likelihood | 0.4200 | 1.000 | 0.031 | 0.121 | 1,460 |
| binomial, 20 rows | log prior | 0.4023 | 1.000 | 0.030 | 0.158 | 1,460 |
| binomial, 20 rows | log likelihood treatment | 0.6151 | 1.000 | 0.027 | 0.221 | 1,460 |
| count, 20 rows | mean log rate | 0.5938 | 1.000 | 0.023 | 0.341 | 593 |
| count, 20 rows | log rate ratio | 0.6987 | 1.000 | 0.017 | 0.869 | 593 |
| count, 20 rows | overdispersion reference | 0.3722 | 1.000 | 0.033 | 0.593 | 593 |
| count, 20 rows | overdispersion treatment | 0.8751 | 1.000 | 0.017 | 0.917 | 593 |
| count, 20 rows | difference | 0.4577 | 1.000 | 0.023 | 0.759 | 593 |
| count, 20 rows | log likelihood | 0.2044 | 1.000 | 0.023 | 0.591 | 593 |
| count, 20 rows | log prior | 0.9154 | 1.000 | 0.019 | 0.766 | 593 |
| count, 20 rows | log likelihood treatment | 0.8669 | 1.000 | 0.019 | 0.975 | 593 |
| survival, 20 rows | hazard reference1 | 0.3388 | 1.000 | 0.035 | 0.664 | 2,569 |
| survival, 20 rows | hazard reference2 | 0.3367 | 1.000 | 0.035 | 0.817 | 2,569 |
| survival, 20 rows | hazard reference3 | 0.6209 | 1.000 | 0.016 | 0.674 | 2,569 |
| survival, 20 rows | hazard reference4 | 0.7502 | 1.000 | 0.019 | 0.317 | 2,569 |
| survival, 20 rows | hazard reference5 | 0.6551 | 1.000 | 0.022 | 0.406 | 2,569 |
| survival, 20 rows | hazard treatment1 | 0.3471 | 1.000 | 0.016 | 0.950 | 2,569 |
| survival, 20 rows | hazard treatment2 | 0.7781 | 1.000 | 0.017 | 0.424 | 2,569 |
| survival, 20 rows | hazard treatment3 | 0.5769 | 1.000 | 0.018 | 0.747 | 2,569 |
| survival, 20 rows | hazard treatment4 | 0.9204 | 1.000 | 0.020 | 0.272 | 2,569 |
| survival, 20 rows | hazard treatment5 | 0.4910 | 1.000 | 0.031 | 0.566 | 2,569 |
| survival, 20 rows | difference | 0.8212 | 1.000 | 0.025 | 0.974 | 2,569 |
| survival, 20 rows | survival difference | 0.1620 | 1.000 | 0.029 | 0.247 | 2,569 |
| survival, 20 rows | log likelihood | 0.0452 | 0.633 | 0.033 | 0.093 | 2,569 |
| survival, 20 rows | log likelihood treatment | 0.1336 | 1.000 | 0.039 | 0.367 | 2,569 |
| control: wrong prior | mu reference | 0.0000 | 0.000 | 0.048 | 0.000 | 949 |
| control: wrong prior | difference | 0.0000 | 0.000 | 0.060 | 0.000 | 949 |
| control: wrong prior | sigma reference | 0.0000 | 0.000 | 0.189 | 0.000 | 949 |
| control: wrong prior | sigma treatment | 0.0000 | 0.000 | 0.210 | 0.000 | 949 |
| control: wrong prior | nu | 0.0000 | 0.000 | 0.313 | 0.000 | 949 |
| control: wrong prior | effect size | 0.0008 | 0.002 | 0.039 | 0.015 | 949 |
| control: wrong prior | log scale ratio | 0.0114 | 0.011 | 0.042 | 0.055 | 949 |
| control: wrong prior | log likelihood | 0.0000 | 0.000 | 0.110 | 0.000 | 949 |
| control: wrong prior | log prior | 0.0000 | 0.000 | 0.442 | 0.000 | 949 |
| control: wrong prior | log likelihood treatment | 0.0000 | 0.000 | 0.060 | 0.007 | 949 |
| control: wrong prior | reported | 0.0000 |  | 0.050 | 0.000 | 949 |
| control: ignored rows | mu reference | 0.8901 | 1.000 | 0.022 | 0.880 | 957 |
| control: ignored rows | difference | 0.4867 | 1.000 | 0.026 | 0.143 | 957 |
| control: ignored rows | sigma reference | 0.3943 | 1.000 | 0.017 | 0.549 | 957 |
| control: ignored rows | sigma treatment | 0.4380 | 1.000 | 0.031 | 0.401 | 957 |
| control: ignored rows | nu | 0.4728 | 1.000 | 0.028 | 0.462 | 957 |
| control: ignored rows | effect size | 0.8138 | 1.000 | 0.025 | 0.517 | 957 |
| control: ignored rows | log scale ratio | 0.1931 | 1.000 | 0.039 | 0.355 | 957 |
| control: ignored rows | log likelihood | 0.0000 | 0.000 | 0.153 | 0.000 | 957 |
| control: ignored rows | log prior | 0.5974 | 1.000 | 0.025 | 0.603 | 957 |
| control: ignored rows | log likelihood treatment | 0.0000 | 0.000 | 0.205 | 0.000 | 957 |
| control: ignored rows | reported | 0.4266 |  | 0.030 | 0.216 | 957 |

A design below 0.05 after the correction is simulated again with ten
times as many data sets, and that result decides. This happened to 2 of
them:

| Design | Quantity | Data sets | p-value | After Holm | Largest gap |
|:---|:---|---:|---:|---:|---:|
| lognormal, 20 rows | mu reference | 10,000 | 0.3127 | 1.000 | 0.005 |
| lognormal, 20 rows | difference | 10,000 | 0.8592 | 1.000 | 0.006 |
| lognormal, 20 rows | sigma reference | 10,000 | 0.3757 | 1.000 | 0.007 |
| lognormal, 20 rows | sigma treatment | 10,000 | 0.1893 | 1.000 | 0.010 |
| lognormal, 20 rows | effect size | 10,000 | 0.0442 | 0.442 | 0.007 |
| lognormal, 20 rows | log scale ratio | 10,000 | 0.5199 | 1.000 | 0.006 |
| lognormal, 20 rows | log likelihood | 10,000 | 0.1469 | 1.000 | 0.013 |
| lognormal, 20 rows | log prior | 10,000 | 0.2067 | 1.000 | 0.007 |
| lognormal, 20 rows | log likelihood treatment | 10,000 | 0.4620 | 1.000 | 0.010 |
| lognormal, 20 rows | difference in means | 10,000 | 0.2836 | 1.000 | 0.011 |
| Student-t, 20 rows | mu reference | 10,000 | 0.1312 | 1.000 | 0.011 |
| Student-t, 20 rows | difference | 10,000 | 0.5675 | 1.000 | 0.009 |
| Student-t, 20 rows | sigma reference | 10,000 | 0.3803 | 1.000 | 0.007 |
| Student-t, 20 rows | sigma treatment | 10,000 | 0.2347 | 1.000 | 0.009 |
| Student-t, 20 rows | nu | 10,000 | 0.4238 | 1.000 | 0.006 |
| Student-t, 20 rows | effect size | 10,000 | 0.9681 | 1.000 | 0.006 |
| Student-t, 20 rows | log scale ratio | 10,000 | 0.1879 | 1.000 | 0.008 |
| Student-t, 20 rows | log likelihood | 10,000 | 0.2086 | 1.000 | 0.012 |
| Student-t, 20 rows | log prior | 10,000 | 0.9112 | 1.000 | 0.006 |
| Student-t, 20 rows | log likelihood treatment | 10,000 | 0.0486 | 0.486 | 0.011 |
| Student-t, 20 rows | reported | 10,000 | 0.2094 |  | 0.009 |

Bins against every row, on the same data. `Worst gap` is in posterior
SDs:

| Values | nu | Rows per group | Points | Worst gap | Failed | Seconds, bins | Seconds, every row |
|:---|---:|---:|---:|---:|:---|---:|---:|
| t | 1.2 | 2,000 | 154 | 0.054 (0.040) | 0 of 12 | 0.8 | 1.6 |
| t | 2.0 | 2,000 | 165 | 0.088 (0.055) | 0 of 12 | 0.7 | 1.4 |
| t | 4.0 | 2,000 | 182 | 0.108 (0.039) | 0 of 12 | 0.8 | 1.4 |
| t | 30.0 | 2,000 | 192 | 0.137 (0.098) | 0 of 12 | 0.6 | 1.2 |
| t | 1.2 | 2,000 | 154 | 0.051 (0.044) | 0 of 12 | 0.7 | 1.4 |
| t | 2.0 | 2,000 | 152 | 0.037 (0.052) | 0 of 12 | 0.6 | 1.4 |
| t | 4.0 | 2,000 | 171 | 0.080 (0.050) | 0 of 12 | 0.6 | 1.6 |
| t | 30.0 | 2,000 | 191 | 0.108 (0.106) | 0 of 12 | 0.6 | 1.3 |
| t | 1.2 | 2,000 | 135 | 0.045 (0.047) | 0 of 12 | 0.6 | 1.4 |
| t | 2.0 | 2,000 | 154 | 0.086 (0.038) | 0 of 12 | 0.6 | 1.4 |
| t | 4.0 | 2,000 | 165 | 0.114 (0.037) | 0 of 12 | 0.7 | 1.4 |
| t | 30.0 | 2,000 | 189 | 0.109 (0.104) | 0 of 12 | 0.6 | 1.4 |
| t | 1.2 | 10,000 | 162 | 0.084 (0.038) | 0 of 12 | 0.6 | 6.2 |
| t | 2.0 | 10,000 | 180 | 0.112 (0.036) | 0 of 12 | 0.7 | 8.2 |
| t | 4.0 | 10,000 | 179 | 0.047 (0.036) | 0 of 12 | 0.7 | 7.6 |
| t | 30.0 | 10,000 | 196 | 0.046 (0.042) | 0 of 12 | 0.7 | 5.4 |
| t | 1.2 | 10,000 | 172 | 0.119 (0.040) | 0 of 12 | 0.7 | 5.7 |
| t | 2.0 | 10,000 | 172 | 0.051 (0.048) | 0 of 12 | 0.9 | 7.8 |
| t | 4.0 | 10,000 | 168 | 0.113 (0.043) | 0 of 12 | 0.7 | 7.4 |
| t | 30.0 | 10,000 | 196 | 0.114 (0.085) | 0 of 12 | 0.7 | 5.6 |
| t | 1.2 | 10,000 | 164 | 0.104 (0.041) | 0 of 12 | 0.6 | 6.1 |
| t | 2.0 | 10,000 | 169 | 0.042 (0.051) | 0 of 12 | 0.7 | 7.8 |
| t | 4.0 | 10,000 | 188 | 0.065 (0.036) | 0 of 12 | 0.8 | 7.7 |
| t | 30.0 | 10,000 | 199 | 0.199 (0.115) | 0 of 12 | 0.7 | 5.4 |

How often the sampler fails its own limits (Vehtari et al., 2021), and
whether a seed repeats the draws:

| Data | Fits that fail | With divergences | Smallest effective sample | Same seed, same draws |
|:---|---:|---:|---:|:---|
| 3 rows | 0.0% (0.0) | 0.0% (0.0) | 634 | yes |
| 3 rows, classic priors | 1.0% (0.3) | 0.0% (0.0) | 244 | yes |
| 5 rows | 0.1% (0.1) | 0.0% (0.0) | 306 | yes |
| 20 rows | 0.0% (0.0) | 0.0% (0.0) | 1,114 | yes |
| 800 rows | 0.0% (0.0) | 0.0% (0.0) | 1,783 | yes |
| Cauchy, 50 rows | 0.0% (0.0) | 0.0% (0.0) | 807 | yes |
| strong skew, 300 rows | 0.0% (0.0) | 0.0% (0.0) | 824 | yes |
| two peaks, 300 rows | 0.0% (0.0) | 0.0% (0.0) | 2,031 | yes |
| covariate, correlation 0.95 | 0.0% (0.0) | 0.0% (0.0) | 1,959 | yes |
| revenue, means | 0.0% (0.0) | 0.0% (0.0) | 2,098 | yes |
| conversions, 0.2% | 0.0% (0.0) | 0.0% (0.0) | 1,191 | yes |
| counts | 0.0% (0.0) | 0.0% (0.0) | 1,949 | yes |
| lognormal, 100 rows | 0.0% (0.0) | 0.0% (0.0) | 2,053 | yes |

The same model written for brms, an independent program. The gaps are in
posterior SDs, and their SD in Monte Carlo errors should be 1:

| Parameter | Data sets | Mean gap | Largest gap | SD of the gaps | Ratio of the SDs |
|:---|---:|---:|---:|---:|---:|
| difference | 30 | 0.0001 (0.0029) | 0.035 | 1.02 | 1.021 (0.007) |
| nu | 30 | -0.0047 (0.0029) | 0.033 | 1.01 | 0.997 (0.006) |
| sigma reference | 30 | -0.0018 (0.0027) | 0.039 | 0.95 | 1.000 (0.003) |
| sigma treatment | 30 | -0.0030 (0.0030) | 0.033 | 1.03 | 1.001 (0.003) |

The usual tests on the same data. `Disagree` is the share of data sets
where only one of the two intervals leaves out zero:

| Data | Gap, SEs | Width over the usual | Disagree | Right intervals, best2 | Right intervals, usual |
|:---|---:|---:|---:|---:|---:|
| normal, 20 rows | -0.09 (0.00) | 1.01 (0.00) | 6.2% (1.1) | 94.2% (1.0) | 93.8% (1.1) |
| normal, 200 rows | -0.01 (0.00) | 1.00 (0.00) | 2.2% (0.7) | 94.4% (1.0) | 94.4% (1.0) |
| heavy tails, 200 rows | 0.00 (0.03) | 0.74 (0.00) | 31.4% (2.1) | 95.0% (1.0) | 95.2% (1.0) |
| revenue, 2,000 rows | -0.00 (0.00) | 1.00 (0.00) | 1.6% (0.6) | 95.4% (0.9) | 95.8% (0.9) |
| covariate, 200 rows | 0.00 (0.00) | 1.01 (0.00) | 2.0% (0.6) | 96.4% (0.8) | 96.6% (0.8) |
| conversions, 2,000 rows | -0.02 (0.00) | 0.99 (0.00) | 0.4% (0.3) | 95.6% (0.9) | 95.4% (0.9) |

Against the original `BEST`, 16 runs of each one. The gaps are in
posterior SDs:

| Data          | Parameter       | Gap, mean | Gap, 2.5% | Gap, 97.5% |
|:--------------|:----------------|----------:|----------:|-----------:|
| smart_drug    | difference      |     0.001 |     0.007 |      0.008 |
| smart_drug    | sigma_reference |     0.001 |     0.001 |      0.006 |
| smart_drug    | sigma_treatment |    -0.002 |    -0.000 |     -0.001 |
| smart_drug    | nu              |     0.000 |     0.006 |     -0.002 |
| outliers_100  | difference      |    -0.000 |     0.002 |     -0.001 |
| outliers_100  | sigma_reference |    -0.002 |     0.003 |      0.001 |
| outliers_100  | sigma_treatment |    -0.001 |    -0.005 |      0.003 |
| outliers_100  | nu              |    -0.002 |    -0.001 |     -0.005 |
| normal_8      | difference      |     0.002 |    -0.003 |      0.001 |
| normal_8      | sigma_reference |    -0.000 |     0.003 |      0.006 |
| normal_8      | sigma_treatment |     0.002 |    -0.001 |      0.016 |
| normal_8      | nu              |    -0.000 |     0.000 |     -0.003 |
| unequal_20_60 | difference      |     0.001 |     0.000 |      0.003 |
| unequal_20_60 | sigma_reference |    -0.002 |     0.003 |     -0.004 |
| unequal_20_60 | sigma_treatment |    -0.002 |    -0.000 |     -0.004 |
| unequal_20_60 | nu              |    -0.005 |     0.000 |      0.002 |

| Data                   |      Rows | Seconds, best2 | Seconds, BEST | Memory, MB |
|:-----------------------|----------:|---------------:|--------------:|-----------:|
| smart drug (42 and 47) |        89 |           0.23 |          24.7 |        113 |
| 100 per arm            |       200 |           0.28 |          62.3 |         82 |
| 1,000 per arm          |     2,000 |           0.57 |               |         84 |
| 5,000 per arm          |    10,000 |           0.48 |               |         85 |
| 100,000 per arm        |   200,000 |           0.85 |               |        133 |
| 1,000,000 per arm      | 2,000,000 |           0.86 |               |        580 |

## 15. Published studies

Real data, with the answer that was published:

| Study | Effect | Call | Published | Its standard error | best2 | Its SD |
|:---|:---|:---|---:|---:|---:|---:|
| LaLonde (1986) | job training on yearly earnings, thousands of dollars | family = “mean” | 1.79 | 0.63 | 1.8 | 0.66 |
| LaLonde (1986) | the same, with the wrong shape | family = “hurdle” | 1.79 | 0.63 | 1.72 | 1 |
| Ball et al. (1973) | a television program on reading scores | pair = school | 13.4 | 4.6 | 13.4 | 5 |
| Project STAR | small classes on mathematics scores | covariates = school | 0.241 | 0.092 | 0.222 | 0.12 |
| Sommer & Zeger (1991) | vitamin A on survival, for the children who took it | best_uptake() | 0.0032 | 0.0012 | 0.00323 | 0.0012 |

The second row uses the wrong model on purpose: the mean is close, and
it’s much less sure. In the fourth row each school is a covariate, with
about two classes per school in each group, and each group has its own
slopes (Lin, 2013). The SD is then wider than the published standard
error, as `adjustment.R` measured for two rows per covariate
([`vignette("for-statisticians")`](https://jospablo777.github.io/best2/articles/for-statisticians.md)),
and
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
warns below 10 rows per covariate.

## 16. What best2 refuses, warns and tells

A fit that can’t be right is stopped. These are the cases:

| You give it | It says |
|----|----|
| Nearly half of a group on one value | The t model would collapse; use `family = "mean"` |
| 0/1 values to the default model | Use `family = "binomial"` |
| Missing or infinite values | How many, and how to remove them |
| A group with one row, or with all its values equal | There is no spread to estimate |
| A covariate that predicts the outcome exactly | Is it the outcome itself? |
| Values below zero for the lognormal, hurdle or count families | The family needs positive values |
| A table that is grouped, or still in the database | [`dplyr::ungroup()`](https://dplyr.tidyverse.org/reference/group_by.html), `collect()` or [`best_sql()`](https://jospablo777.github.io/best2/reference/best_sql.md) |

Everything else runs, and tells you when something is not right. This is
the complete list of warnings and notes, the same that
[`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md)
gives in the console:

| Type | What it means | What to do | Read |
|:---|:---|:---|:---|
| warning | Several rows come from the same user, store or day, and they look alike. The fit counts each row as a new unit, so it is too sure. | Fit one row per unit, with best_aggregate(), or a ratio with best_ratio(). | [`vignette("good-practices")`](https://jospablo777.github.io/best2/articles/good-practices.md) |
| warning | The groups don’t have the sizes of the plan. Something adds or loses units in one of them, and those units are seldom like the rest. | Find the cause before reading the effect. best_check_data() looks by segment and by day. | [`?best_check_data`](https://jospablo777.github.io/best2/reference/best_check_data.md) |
| note | The groups are nearly equal, and not equal enough for a split in equal parts. | If they were assigned in equal parts, look for the lost units. If not, give the plan in `allocation`. | [`?best_check_data`](https://jospablo777.github.io/best2/reference/best_check_data.md) |
| note | A covariate is different in each group. The test moved it, or the groups were different from the start. | Keep only covariates measured before the assignment. | [`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.md) |
| note | Some pairs had only one of their two rows, so they can’t be compared. | See why they are missing. If the treatment caused it, the pairs that stay are not a fair sample. | [`?best_fit`](https://jospablo777.github.io/best2/reference/best_fit.md) |
| note | With many groups, the best one is partly the luckiest one. | Pool them with best_pairs(pool = TRUE) before you name a winner. | [`vignette("many-groups")`](https://jospablo777.github.io/best2/articles/many-groups.md) |
| note | One value repeats a lot, such as the zeros of revenue. The t model sees a smooth curve and not that step. | For revenue or cost per unit use family = “mean”. | [`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md) |
| warning | One value holds a quarter of a group or more. The center sits near it and says little about the other rows. | For revenue or cost per unit use family = “mean”. Or compare the share at that value and the other rows apart. | [`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md) |
| warning | The outcome has a few whole values, like the stars of a rating. The distance between two of them means nothing. | Compare ratings with best_ratings(), and counts with family = “count”. | [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md) |
| note | Many values are equal in both groups. | Use the probability of superiority of best_check(), which counts the ties as half. | [`?best_check`](https://jospablo777.github.io/best2/reference/best_check.md) |
| note | The values are skewed. The t model alone was too sure about the centers, and the interval was widened to what the data support. | Nothing for the typical value. For the mean or the total use family = “mean”. | [`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.md) |
| warning | The difference in centers is not the difference in means, because the values are skewed. | Decide which one answers your question. For means use family = “mean”. | [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md) |
| warning | The mean that the model computes is not the mean of the data, because they are not lognormal. | Use family = “mean”. | [`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.md) |
| warning | A small group with a long tail: its mean looks too low most of the time, because the large values are rare. | Collect more rows in the small group, or use groups of equal size. | [`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.md) |
| note | One value holds a large part of the spread, so it decides much of the comparison of means. Small changes are missed, and large ones look smaller. | Cap the values at a limit fixed before the test, or use a family that fits them. | [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md) |
| note | There are so few rows that the answer leans on the prior. | Collect more rows, or say what difference you could believe in with best_priors(). | [`vignette("for-statisticians")`](https://jospablo777.github.io/best2/articles/for-statisticians.md) |
| note | The counts vary more than the model allows, so the interval uses the spread of the data. | Nothing. If a few users have most of the events, look at them. | [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md) |
| note | The counts vary less than the model says, and the interval is wider than it needs to be. | Use family = “mean” for a narrower one. | [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.md) |
| warning | A few rows move the result. | Look at those rows. Correct the errors, keep the true values, and say what you did. | [`?best_check`](https://jospablo777.github.io/best2/reference/best_check.md) |
| warning | Nobody in one group was followed up to the horizon, so the end of its curve is a guess. | Use a shorter horizon, or wait. | [`vignette("retention")`](https://jospablo777.github.io/best2/articles/retention.md) |
| warning | There are few rows for so many covariates, and the adjustment can do more harm than good. | Keep one or two: the same metric before the test is the best one. | [`?best_fit`](https://jospablo777.github.io/best2/reference/best_fit.md) |
| warning | One arm has a single value of a covariate that varies in the others, so the adjustment guesses outside the data. | Compare the rows the arms share, or leave the covariate out. | [`?best_fit`](https://jospablo777.github.io/best2/reference/best_fit.md) |
| note | Some rows have no value of a covariate. They take the mean and a column that marks them. | Nothing, if the values were missing before the assignment. | [`?best_fit`](https://jospablo777.github.io/best2/reference/best_fit.md) |
| note | With many rows the slopes are estimated first and the groups after. | Nothing. The result changes by about 2% of its SD. | [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md) |
| note | Conversions with covariates use a model of the means, as CUPED does. | Nothing in a large test. In a small one fit without covariates. | [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md) |
| note | Counts with covariates use a model of the means, as CUPED does. | Nothing in a large test. In a small one fit without covariates. | [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md) |
| note | Revenue with covariates uses a model of the means, as CUPED does. | Nothing in a large test. In a small one fit without covariates. | [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.md) |
| warning | The same test was decided before with fewer rows. Deciding again and again finds winners where there are none. | Plan the looks with best_plan() and follow them with best_monitor(). | [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md) |
| warning | The test has not reached its planned size. | Wait, or plan early looks with best_looks(). | [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md) |
| warning | The effect is not the same at each look. | Look at the timeline. best_exposure() separates a first impression from what stays. | [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md) |
| note | The probability is so close to the limit that another run of the sampler could change the decision. | Refit with best_sampler(“precise”). | [`?best_decide`](https://jospablo777.github.io/best2/reference/best_decide.md) |
| note | The interval is wider than the ROPE, so the data can’t show that the groups are equal. | Say “we don’t know yet” and not “there is no effect”. | [`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.md) |
| note | The report has no decision rule, so each reader will use a different one. | Run best_decide() and give its result to best_report(). | [`?best_report`](https://jospablo777.github.io/best2/reference/best_report.md) |
| note | Without a baseline the prior takes its scale from the first look. | Give the outcome from before the test as `baseline`. | [`?best_plan`](https://jospablo777.github.io/best2/reference/best_plan.md) |
| note | This run will take a while. | Nothing. | [`?best_monitor`](https://jospablo777.github.io/best2/reference/best_monitor.md) |
| note | This run will take a while. | Wait, or use fewer simulations with n_sims. | [`?best_power`](https://jospablo777.github.io/best2/reference/best_power.md) |
| note | The reference is close to zero, so a lift in percent is huge and jumps with each new row. | Read the difference in the units of the outcome. | [`?best_effects`](https://jospablo777.github.io/best2/reference/best_effects.md) |
| note | The change moved the number of sessions, so revenue per session can rise while revenue falls. | Compare the numerator per user first. | [`?best_ratio`](https://jospablo777.github.io/best2/reference/best_ratio.md) |
| note | The tails are so heavy that the SD has no finite value. | Use the effect size by scale, d_scale. | [`?best_effects`](https://jospablo777.github.io/best2/reference/best_effects.md) |
| note | The highest density interval of a ratio is not the ratio of the limits. | Use interval = “eti” for ratios and percentages. | [`?best_effects`](https://jospablo777.github.io/best2/reference/best_effects.md) |
| note | The classical comparison is not reliable with so few rows. | Read the Bayesian interval. | [`?best_frequentist`](https://jospablo777.github.io/best2/reference/best_frequentist.md) |
| note | There are too few rows to compare the tails of the groups. | Read the middle quantiles only. | [`?best_quantile_effects`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md) |
| note | The number is a lower limit of the true one. | Read it as “at least”. | [`?best_effects`](https://jospablo777.github.io/best2/reference/best_effects.md) |
| note | More people bought at a higher price than at a lower one. | Check how the prices were assigned. | [`?best_price`](https://jospablo777.github.io/best2/reference/best_price.md) |
| note | Some blocks of the switchback had no events. | Use longer blocks if there are many of them. | [`?best_switchback`](https://jospablo777.github.io/best2/reference/best_switchback.md) |
| warning | The answer depends on the prior as much as on the data. | Report the result with both priors, or collect more data. | [`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.md) |
| note | This check can’t see the effect of a flat prior. | Use best_sensitivity(method = “refit”). | [`?best_sensitivity`](https://jospablo777.github.io/best2/reference/best_sensitivity.md) |
| note | The quick check of the prior is not reliable for this fit. | Use best_sensitivity(method = “refit”). | [`?best_sensitivity`](https://jospablo777.github.io/best2/reference/best_sensitivity.md) |
| warning | The prior of the fit is too narrow to compute a stable Bayes factor. | Refit with a wider effect prior. | [`?best_bayes_factor`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md) |
| warning | The record has only significant results. The lost ones are what teaches how often a change does nothing. | Add every finished test to the record. | [`?best_shrink`](https://jospablo777.github.io/best2/reference/best_shrink.md) |
| note | With so few tests the spread of the true effects is nearly a guess. | Use it as a careful correction, and keep adding tests with best_registry_add(). | [`?best_shrink`](https://jospablo777.github.io/best2/reference/best_shrink.md) |
| note | These intervals trust the standard errors of small tests too much. | Read `lower` and `upper`, which use the degrees of freedom. | [`?best_shrink`](https://jospablo777.github.io/best2/reference/best_shrink.md) |
| warning | The early metrics say little about the long-term one. | Find better ones, or wait for the long-term metric. | [`?best_surrogate_index`](https://jospablo777.github.io/best2/reference/best_surrogate_index.md) |
| warning | The chains don’t agree yet, so the numbers can change with another run. | Refit with sampler = best_sampler(“precise”). Don’t use this fit. | [`?best_diagnose`](https://jospablo777.github.io/best2/reference/best_diagnose.md) |
| warning | The sampler failed in some corner of the model, and the interval can be wrong there. | Refit with sampler = best_sampler(adapt_delta = 0.999). | [`?best_diagnose`](https://jospablo777.github.io/best2/reference/best_diagnose.md) |
| note | The check of single rows takes too long with this much data. | Run it on a sample of rows. | [`?best_check`](https://jospablo777.github.io/best2/reference/best_check.md) |

## 17. Where each number comes from

The scripts are in [the folder `validation` of the
repository](https://github.com/jospablo777/best2/tree/main/validation).
[`manifest.csv`](https://github.com/jospablo777/best2/blob/main/validation/manifest.csv)
gives, for each table of this article, the command that produced it, the
commit of the code, the date, the minutes, the versions of R, rstan and
Stan, and the MD5 sum of the file. Each experiment has its own random
stream or seed, so the tables do not depend on the number of cores.

## References

Bradley, J. V. (1978). Robustness? *British Journal of Mathematical and
Statistical Psychology, 31*(2), 144-152.
https://doi.org/10.1111/j.2044-8317.1978.tb00581.x

Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing
type S (sign) and type M (magnitude) errors. *Perspectives on
Psychological Science, 9*(6), 641-651.
https://doi.org/10.1177/1745691614551642

Holm, S. (1979). A simple sequentially rejective multiple test
procedure. *Scandinavian Journal of Statistics, 6*(2), 65-70.

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman’s critique. *The Annals of Applied
Statistics, 7*(1), 295-318. https://doi.org/10.1214/12-AOAS583

Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
studies to evaluate statistical methods. *Statistics in Medicine,
38*(11), 2074-2102. https://doi.org/10.1002/sim.8086

Müller, U. K. (2013). Risk of Bayesian inference in misspecified models,
and the sandwich covariance matrix. *Econometrica, 81*(5), 1805-1849.
https://doi.org/10.3982/ECTA9097

Säilynoja, T., Bürkner, P.-C., & Vehtari, A. (2022). Graphical test for
discrete uniformity and its applications in goodness-of-fit evaluation
and multiple sample comparison. *Statistics and Computing, 32*, 32.
https://doi.org/10.1007/s11222-022-10090-6

Talts, S., Betancourt, M., Simpson, D., Vehtari, A., & Gelman, A.
(2018). Validating Bayesian inference algorithms with simulation-based
calibration. *arXiv:1804.06788*. https://arxiv.org/abs/1804.06788

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C.
(2021). Rank-normalization, folding, and localization: An improved R-hat
for assessing convergence of MCMC. *Bayesian Analysis, 16*(2), 667-718.
https://doi.org/10.1214/20-BA1221
