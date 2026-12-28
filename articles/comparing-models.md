# Comparing machine learning models

A team has a model in production and has trained a new one. Before the
new model replaces the old, two questions come up. Offline: on the same
test data, is the new one better, and by how much? Online: once it
serves real traffic, does it improve what the business measures? best2
answers both, and this tutorial shows how, where the usual comparisons
go wrong, and where best2 is not the tool to use.

The data in this tutorial are simulated, so that we know the truth. The
code is the same with real predictions.

``` r

library(best2)
```

## 1. Two models on the same test items

Each model answers the same 2,000 test items. Some items are hard for
both, some easy for both: the answers of the two models are correlated
through the items.

``` r

set.seed(20261221)
n <- 2000
difficulty <- stats::rnorm(n)
answer <- function(skill) {
  as.numeric(skill - 0.9 * difficulty + stats::rnorm(n, 0, 0.6) > 0)
}
items <- data.frame(
  item = rep(seq_len(n), 2),
  model = factor(rep(c("current", "candidate"), each = n),
    levels = c("current", "candidate")
  ),
  right = c(answer(0.55), answer(0.62))
)
tapply(items$right, items$model, mean)
#>   current candidate 
#>    0.6845    0.7050
```

The usual comparison treats the two columns of answers as two separate
samples. best2 does the same when we give it the rows without saying
that they belong together:

``` r

apart <- best_fit(items, right, model,
  family = "binomial", priors = best_priors("independent"), rope = 0.01
)
apart
#> right: candidate minus current
#> Estimates the difference in rates.
#> 
#>   2.1 points  95% HDI [-0.8, 5.1]
#> 
#>   candidate higher with probability 92%
#>   Inside +/-1 points (too small to matter): 21%
#>   Higher by more than 1 points: 77%
#>   Lower by more than 1 points: 2%
#> 
#> current: 1,369 of 2,000 (68.5%), candidate: 1,410 of 2,000 (70.5%). Independent
#> Beta priors. Another seed would move the limits by about 0.13 points.
```

That throws information away. The answers of an item belong together,
and `pair = item` says so:

``` r

paired <- best_fit(items, right, model,
  pair = item, family = "binomial", rope = 0.01
)
paired
#> right: candidate minus current
#> Estimates the difference in rates.
#> 
#>   2.1 points  95% HDI [0.0, 4.0]
#> 
#>   candidate higher with probability 97%
#>   Inside +/-1 points (too small to matter): 16%
#>   Higher by more than 1 points: 84%
#>   Lower by more than 1 points: <1%
#> 
#> current: 1,369 of 2,000 (68.5%), candidate: 1,410 of 2,000 (70.5%). Paired by
#> item: the same 2,000 units in every arm, uniform priors. Another seed would
#> move the limits by about 0.073 points.
```

The paired interval is 2.1 points \[-0.0, 4.0\], 30% narrower than the
unpaired one. Only the items on which the models disagree tell them
apart: an item that both get right, or both wrong, says nothing about
which is better. Pairing removes the difficulty of the items, which the
two models share, from the comparison.

The model behind `pair` counts the patterns of answers, one per item:
both right, only the candidate right, only the current model right, both
wrong. A Dirichlet prior on these four shares gives the posterior
exactly (Gelman et al., 2013, sec. 3.4), and the difference in accuracy
is the share of items only the candidate gets right minus the share only
the current model gets right. With more models on the same items the
patterns multiply, and the same code compares up to 10 models at once.
`validation/matched-rates.R` checks that the intervals hold the truth
from 50 to 100,000 items. When fewer than 10 items separate two models,
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
says so: the interval then leans on the prior, and is wider than it
needs to be.

## 2. How much better is worth a release

A new model costs something: the work of shipping it, a higher latency,
the risk of what the test set didn’t cover. We decide before looking at
the results how large a gain is too small to matter, here 1 point of
accuracy. That is the region of practical equivalence (ROPE), and
Benavoli et al. (2017, p. 12) use the same 1 point for classifiers.

``` r

best_decide(paired)
#> For candidate - current, practical equivalence can't be shown with this much
#> data.
#> ℹ The 95% HDI is wider than the ROPE. It would need about 8,235 rows per arm at
#>   this spread; there are 2,000.
#> ! Undecided: no zone holds more than 95% (below <1%, inside 16%, above 84%).
#> Estimates the difference in rates.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast        rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>           <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 candidate - cu… rope       -0.01       0.01   0.002    0.156    0.842 undecid…
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

The candidate is better by more than a point with probability 84%, short
of the 95% that the rule asks; a gain below 1 point still has 16%. The
rule doesn’t decide. More test items, or a test set closer to what the
model will see in production, would settle it.

## 3. Ten versions on one test set

A team rarely trains one candidate. It tunes, tries ten versions on the
same test set, and keeps the best. Here all ten versions have the same
skill:

``` r

versions <- do.call(rbind, lapply(1:10, function(v) {
  data.frame(
    item = seq_len(n), model = sprintf("v%02d", v), right = answer(0.6)
  )
}))
shares <- sort(tapply(versions$right, versions$model, mean), decreasing = TRUE)
round(shares, 3)
#>   v03   v05   v10   v09   v02   v04   v08   v06   v07   v01 
#> 0.717 0.717 0.714 0.712 0.711 0.710 0.707 0.701 0.701 0.700
```

The best version leads the worst by 1.7 points, and nothing separates
them but chance. The winner of a list keeps part of its luck.
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md)
reads the joint posterior of all the versions:

``` r

tuned <- suppressMessages(best_fit(versions, right, model,
  pair = item, family = "binomial", reference = "v01", rope = 0.01
))
best_rank(tuned)
#> Arms ranked by right (higher is better)
#> 
#>   v03  █████▌·············· best  28%, expected rank 3.1, within the ROPE of the best 71%
#>   v05  █████▎·············· best  26%, expected rank 3.1, within the ROPE of the best 72%
#>   v10  ███▎················ best  16%, expected rank 3.9, within the ROPE of the best 57%
#>   v09  ██▏················· best  11%, expected rank 4.5, within the ROPE of the best 46%
#>   v02  █▊·················· best   9%, expected rank 4.8, within the ROPE of the best 43%
#>   v04  █▏·················· best   6%, expected rank 5.4, within the ROPE of the best 34%
#>   v08  ▋··················· best   3%, expected rank 6.1, within the ROPE of the best 24%
#>   v07  ▏··················· best  <1%, expected rank 7.9, within the ROPE of the best 9%
#>   v06  ▏··················· best  <1%, expected rank 7.9, within the ROPE of the best 8%
#>   v01  ▏··················· best  <1%, expected rank 8.2, within the ROPE of the best 6%
#> 
#> No arm is clearly the best: v03 leads with 28%.
#> Part of a lead is luck, more so with many arms: test the leader again on units
#>   that played no part in choosing it.
```

No version is clearly the best. When versions are chosen on a test set,
test the chosen one again on data that played no part in the choice.

## 4. Several items per user, several data sets

When each user asks several questions, the questions of one user are not
independent: a user who asks hard questions makes both models fail. The
unit is then the user. Take the share of right answers of each model for
each user, and pair the users:

``` r

users <- 300
asked <- 5
user <- rep(seq_len(users), each = asked)
skill <- stats::rnorm(users)[user]
hardness <- stats::rnorm(users * asked)
reply <- function(level) {
  as.numeric(level + skill - hardness + stats::rnorm(users * asked, 0, 0.6) > 0)
}
questions <- data.frame(
  user = rep(user, 2),
  model = factor(rep(c("current", "candidate"), each = users * asked),
    levels = c("current", "candidate")
  ),
  right = c(reply(0.5), reply(0.6))
)
per_user <- stats::aggregate(right ~ user + model, data = questions, FUN = mean)
best_fit(per_user, right, model, pair = user, family = "mean", rope = 0.01)
#> right: candidate minus current, within pairs
#> Estimates the mean difference within pairs.
#> 
#>   0.035  95% HDI [0.016, 0.055]
#> 
#>   The two values of a pair correlate 0.84: the pairs are worth 6.3 times as many rows in two separate groups.
#> 
#>   candidate higher with probability >99%
#>   Inside +/-0.01 (too small to matter): <1%
#>   Higher by more than 0.01: >99%
#>   Lower by more than 0.01: <1%
#> 
#> 300 pairs. Normal model of the differences, default priors; means compared.
#> Another seed would move the limits by about 0.00072.
```

`family = "mean"` compares the means of the users’ shares, which needs
no assumption about their shape.

When the models are compared on several data sets or with several
training seeds, each comparison gives a difference and its standard
error.
[`best_shrink()`](https://jospablo777.github.io/best2/reference/best_shrink.md)
takes them together and says how much the difference varies from one
data set to the next.

## 5. Cross-validation folds are not independent

With cross-validation each model gets a score per fold, and it is
tempting to compare the scores as if each fold were a new sample. They
are not: the training sets of the folds overlap, so their results are
correlated, and a test that ignores it finds differences that aren’t
there (Benavoli et al., 2017, p. 6). The correlation can’t be estimated
from the data; Nadeau and Bengio (2003, as presented by Benavoli et al.,
2017, p. 6) proposed to take it as the share of the data in the test
fold, and the correlated t test widens the variance of the mean
difference from $`\sigma^2/n`$ to $`(1/n + \rho/(1 - \rho))\,\sigma^2`$
(Benavoli et al., 2017, eqs. 1 and 6). best2 has no version of this
test. For a decision, keep one test set that no fold touched and compare
the models on its items with `pair`, as in section 1.

## 6. Scores of a whole set: AUC and PR-AUC

Accuracy is a mean over items, and so is any score that each item gets
on its own: right or wrong, a log loss, a squared error. The area under
the ROC curve (AUC) and under the precision-recall curve (PR-AUC) are
not: they come from the ranking of all the items at once. best2 has no
function for them yet: a first trial of resampling the items held the
truth a little less often than the package asks of its intervals, and
the method waits for a full study.

Two facts help to read these scores. The PR-AUC of even the worst
ranking is not zero: it has a floor that depends on the share of
positives only, $`1 + (1 - \pi)\ln(1 - \pi)/\pi`$ for a share $`\pi`$
(Boyd et al., 2012, Theorem 2), so PR-AUCs of test sets with different
shares of positives can’t be compared. And PR-AUC is not the better
score whenever classes are imbalanced: it weighs the mistakes among the
highest scores more, which suits a use where only the top of the list is
acted on, while AUC weighs every mistake the same (McDermott et al.,
2024, sec. 4).

Often the question behind the score is simpler, and it is a mean over
items again. A fraud team reviews the 500 transactions with the highest
scores each day. Its question is how many frauds each model puts among
those 500: for each fraud, was it caught or not. That is a 0/1 value per
fraud, measured for both models on the same frauds, and section 1
applies. Recall within the budget is a share, so it moves with the share
of frauds as PR-AUC does: compare models on the same transactions, never
across periods.

``` r

m <- 50000
fraud <- stats::runif(m) < 0.01
shared <- stats::rnorm(m)
score <- function(lift) {
  0.9 * shared + sqrt(1 - 0.81) * stats::rnorm(m) + lift * fraud
}
caught <- function(s) rank(-s) <= 500
frauds <- which(fraud)
recall <- data.frame(
  transaction = rep(frauds, 2),
  model = factor(rep(c("current", "candidate"), each = length(frauds)),
    levels = c("current", "candidate")
  ),
  caught = c(caught(score(1.8))[frauds], caught(score(2.0))[frauds])
)
budget <- best_fit(recall, caught, model,
  pair = transaction, family = "binomial", rope = 0.02
)
budget
#> caught: candidate minus current
#> Estimates the difference in rates.
#> 
#>   3.0 points  95% HDI [-0.6, 6.7]
#> 
#>   candidate higher with probability 95%
#>   Inside +/-2 points (too small to matter): 30%
#>   Higher by more than 2 points: 70%
#>   Lower by more than 2 points: <1%
#> 
#> current: 135 of 491 (27.5%), candidate: 150 of 491 (30.5%). Paired by
#> transaction: the same 491 units in every arm, uniform priors. Another seed
#> would move the limits by about 0.16 points.
```

## 7. In production

In production the model meets data that drift, users who react to its
answers, and labels that arrive late. The comparison stays fair when
both models are judged on the same data: score every transaction with
both, let one of them decide (shadow scoring), and compare them on the
same rows with `pair`. Comparing the old model on last month’s traffic
with the new one on this month’s mixes the models with the months.

Labels such as chargebacks and cancellations arrive weeks later.
Evaluate only the period whose labels are complete; otherwise the newest
rows count as right when they are not yet known.

A customer with many transactions is one unit, and a comparison that
counts each row as independent is too sure.
`best_assumptions(fit, data, cluster = customer)` checks whether the
rows of a unit resemble each other.

The model that wins offline is then tested online, as any other change:
a plan with
[`best_plan()`](https://jospablo777.github.io/best2/reference/best_plan.md),
looks with
[`best_monitor()`](https://jospablo777.github.io/best2/reference/best_monitor.md),
and a guardrail on latency or complaints with
[`best_guardrail()`](https://jospablo777.github.io/best2/reference/best_guardrail.md).
[`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.md)
walks through it.

## 8. What best2 is not for

best2 compares groups, and with `pair` it compares models on the same
units. It does not choose features, tune hyperparameters or compute
calibration curves, and it has no function yet for whole-set scores such
as AUC (section 6). For a model trained on one set of rows and tested on
another set of different rows, no pairing exists and the comparison is
weak: design the evaluation so both models see the same items.

## References

Benavoli, A., Corani, G., Demsar, J., & Zaffalon, M. (2017). Time for a
change: A tutorial for comparing multiple classifiers through Bayesian
analysis. *Journal of Machine Learning Research, 18*, 1-36.
https://jmlr.org/papers/v18/16-305.html

Boyd, K., Santos Costa, V., Davis, J., & Page, C. D. (2012).
Unachievable region in precision-recall space and its effect on
empirical evaluation. In *Proceedings of the 29th International
Conference on Machine Learning*. https://arxiv.org/abs/1206.4667

Gelman, A., Carlin, J. B., Stern, H. S., Dunson, D. B., Vehtari, A., &
Rubin, D. B. (2013). *Bayesian data analysis* (3rd ed.). CRC Press.

McDermott, M. B. A., Zhang, H., Hansen, L. H., Angelotti, G., &
Gallifant, J. (2024). A closer look at AUROC and AUPRC under class
imbalance. In *Advances in Neural Information Processing Systems 37*.
https://arxiv.org/abs/2401.06091
