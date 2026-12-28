

# best2 <a href="https://jospablo777.github.io/best2/"><img src="man/figures/logo.png" align="right" height="139" alt="Logo of best2: a drinking cap that says #1, with bottles A and B whose tubes meet in a bell curve"></a>

<!-- badges: start -->

[![R-CMD-check](https://github.com/jospablo777/best2/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/jospablo777/best2/actions/workflows/R-CMD-check.yaml) [![lint](https://github.com/jospablo777/best2/actions/workflows/lint.yaml/badge.svg)](https://github.com/jospablo777/best2/actions/workflows/lint.yaml) [![Codecov test coverage](https://codecov.io/gh/jospablo777/best2/graph/badge.svg)](https://app.codecov.io/gh/jospablo777/best2) [![R-universe version](https://jospablo777.r-universe.dev/badges/best2.png)](https://jospablo777.r-universe.dev/best2) <!-- badges: end -->

best2 compares groups. It estimates how much they differ, with the Bayesian model of Kruschke (2013) fitted by Stan. It takes a data frame, tells you the size of the difference in the units of your outcome with its uncertainty, says whether the difference is large enough to matter, and draws charts that a reader understands without a statistics course. The groups can come from an A/B test, a clinical trial, a lab experiment or a classroom study.

The documentation, with articles, worked examples and every function, is at **<https://jospablo777.github.io/best2/>**.

best2 is an alternative to hypothesis tests based on p-values. A p-value says how unusual the data would be if the groups were the same. best2 gives the probability that one group is higher, the size of the difference, and the probability that the difference is too small to matter. That last number also lets you conclude that two groups are practically equal, which a large p-value can't show (Kruschke, 2013).

The model uses a t distribution for each group, so a few extreme values do not distort the result, and it gives each group its own spread (Kruschke, 2013). For A/B tests, best2 adds the checks that make a result trustworthy: the metric before the test, the data before the effect, the plan before the looks. The classical tests are there as a second view for readers who ask for them.

## Installation

``` r
install.packages("best2",
  repos = c("https://jospablo777.r-universe.dev", "https://cloud.r-project.org")
)
```

This brings best2 already compiled for Windows and macOS from [R-universe](https://jospablo777.r-universe.dev/best2), which rebuilds it after every change, so there is nothing else to install. To get it from GitHub:

``` r
pak::pak("jospablo777/best2")
```

best2 runs on Linux, macOS and Windows. On every change, R CMD check runs on Linux (Ubuntu on x86-64 with R 4.2 to R-devel, and on ARM64), macOS and Windows.

Installing from GitHub, or on Linux, compiles the package's Stan models once, so you need a C++ toolchain:

- **Linux:** a C++ compiler and GNU make, for example `sudo apt install build-essential` on Debian and Ubuntu, or `sudo dnf install gcc-c++ make` on Fedora. pak installs the dependencies as binaries where it can, and `pak::pkg_sysreqs("jospablo777/best2")` lists the system libraries they need on your distribution.
- **macOS:** the Xcode command line tools (`xcode-select --install`).
- **Windows:** Rtools for your version of R.

The compilation takes a few minutes and up to about 5 GB of memory (2 to 3 minutes and 5.1 GB on Ubuntu 26.04 for ARM64), so a machine with less memory needs swap.

## Compare two groups

`smart_drug` holds the fictitious IQ scores of 47 people who took a drug and 42 who took a placebo, the example of Kruschke (2013). We take differences under one IQ point as too small to matter:

``` r
library(best2)

iq_fit <- best_fit(smart_drug, iq, group, rope = 1, seed = 1)
iq_fit
#> iq: drug minus placebo
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   1.02  95% HDI [0.15, 1.86]
#> 
#>   drug higher with probability 99%
#>   Inside +/-1 (too small to matter): 49%
#>   Higher by more than 1: 51%
#>   Lower by more than 1: <1%
#> 
#> placebo: 42 rows, drug: 47 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.044.
```

The drug group scores higher with 99% probability, by about one point, and that point may or may not be large enough to matter: the two are about equally likely. A *t* test on the same data gives p = 0.11, which says nothing about the size of the difference. The chart shows it, next to the people behind it:

``` r
autoplot(iq_fit, type = "estimation")
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="man/figures/README-estimation-dark.png">
  <img src="man/figures/README-estimation-light.png" alt="IQ scores of the placebo and drug groups, next to the posterior of their difference" width="100%">
</picture>

`best_effects()` gives the size of the difference in other units, such as a standardized effect size and the probability that a random person of one group scores above a random person of the other. The same code compares three or more groups with a reference, or one group with a fixed value.

## Run an A/B test

`checkout` holds checkout times from a simulated test of a new page. Shorter is better, and differences under a quarter of a minute are too small to matter.

``` r
fit <- best_fit(
  checkout, minutes, arm,
  covariates = minutes_before,
  rope = 0.25,
  better = "lower",
  seed = 1
)
fit
#> minutes: new minus old, adjusted for minutes_before
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric, at equal covariates, for
#> the population that the rows come from.
#> 
#>   -0.38  95% HDI [-0.51, -0.26]
#> 
#>   Without covariates: -0.42 [-0.68, -0.18]
#>   Covariates explain 36% of the outcome variance: the difference has 70% of its unadjusted variance, worth 1.44 times the rows.
#> 
#>   new lower with probability >99%
#>   Inside +/-0.25 (too small to matter): 2%
#>   Higher by more than 0.25: <1%
#>   Lower by more than 0.25: 98%
#> 
#> old: 800 rows, new: 800 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.0049.
```

The checkout time in the week before the test is a covariate: it narrows the interval to about half of the unadjusted one, which the print shows next to it.

``` r
best_decide(fit)
#> ✔ new is lower than old by more than 0.25 (probability 98%).
#> The 95% HDI is 0.027 ROPE widths beyond the limit (new - old).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric, at equal covariates, for
#> the population that the rows come from.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 new - old rope       -0.25       0.25   0.982   0.0177        0 better  
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

``` r
autoplot(fit, type = "overview")
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="man/figures/README-overview-dark.png">
  <img src="man/figures/README-overview-light.png" alt="Overview of the effect of the new checkout page" width="100%">
</picture>

`best_effects()` gives the percent lift, standardized effect sizes and the probability that a random user of one page is faster than a random user of the other. `autoplot()` draws fifteen charts; `type = "dots"` shows the result as 20 equally likely outcomes, which most readers estimate more precisely than a density.

## Before, during and after a test

We wrote best2 to cover a test from start to end, with the checks we want at each step. Every function answers a question:

<picture> <source media="(prefers-color-scheme: dark)" srcset="man/figures/map-dark.png"> <img src="man/figures/map-light.png" alt="Map of best2: questions before the data, while they arrive, at the end and after many tests, with the functions that answer each one" width="100%"> </picture>

In more detail, with the studies behind each one:

- **Before:** `best_aa()` runs simulated A/A tests on your historical data to see if the metric behaves when nothing changes (Mitchell et al., 2020; Sherman & Singh, 2021), and `best_metric()` tries caps and a log scale on a heavy-tailed metric and recommends the least aggressive version that passes, fixed before the test because caps chosen after seeing the result raise false positives (André, 2022). `best_plan()` fixes the ROPE, the size, the looks, the cap and the priors, reports the error rates of the plan, and takes several treatments. `best_power()` says how often a test of that size finds the effect, or picks the best of several treatments, and `best_simulate()` draws experiments whose answer is known, to practise on.
- **During:** `best_check_data()` tests the arm sizes for a sample ratio mismatch (Fabijan et al., 2019), units that switched arms, triggered units and covariate balance, with the false discovery rate controlled across checks (Benjamini & Hochberg, 1995), before any effect is read; `best_aggregate()` turns event logs into one row per user, for the delta method (Deng et al., 2018). `best_monitor()` applies the plan at each look, with spending boundaries (Lan & DeMets, 1983) or a Bayes factor rule that allows looks at any time (Schultzberg & Frånberg, 2026; Ville, 1939). `best_predictive_success()` says how the test is likely to end (Zaidi et al., 2025), `best_more_data()` what more rows are worth (Raiffa & Schlaifer, 1961; Feit & Berman, 2019), and `best_exposure()` whether the effect is a first impression or stays (Hohnhold et al., 2015; Sadeghi et al., 2022).
- **After:** `best_decide()` for one metric, with the ROPE decision rule (Kruschke, 2018), and `best_decide_metrics()` for success metrics and guardrails (Schultzberg et al., 2024); `best_pairs()` and `best_rank()` for more than two groups (Gelman et al., 2012); `best_impact()` for the total that the change brings (Deng & Hu, 2015); `best_assumptions()` for what the result takes for granted, with a test of repeated users (Deng et al., 2018); `best_check()` for the fit, with convergence diagnostics (Vehtari et al., 2021), prior sensitivity (Kallioinen et al., 2024) and influence of single rows (Vehtari et al., 2017); `best_check_stability()` for effects that fade (Cochran, 1954; Higgins & Thompson, 2002); `best_placebo()` for two periods of the same series, repeated at earlier dates where nothing happened (Bertrand et al., 2004); `best_frequentist()` for the classical tests next to the posterior (Welch, 1947; Yuen, 1974; Lin, 2013; Schuirmann, 1987); `best_ratio()` for ratio metrics such as revenue per session (Deng et al., 2018); `best_uptake()` for the effect on those who used what was offered (Angrist et al., 1996); `best_price()` for the price that earns the most per visitor (Dunson & Neelon, 2003; Koenker & Gu, 2026); `best_bayes_factor()`, `best_quantile_effects()` (Rousselet et al., 2017) and `best_false_positive_risk()` (Wacholder et al., 2004; Kohavi et al., 2022) for the questions that come next; `best_check_interference()` (Saveski et al., 2017), `best_check_interaction()` (Jeng, 2023) and `best_check_overlap()` for users who affect each other and tests that run together.
- **Across tests:** `best_registry_add()` keeps every result, `best_shrink()` learns what effects to expect (Azevedo et al., 2019; Efron, 2016; Koenker & Gu, 2026) and pools the standard errors of small tests (Smyth, 2004), `best_impact()` adds up what a year of launches brought without the winner's curse (Laird & Louis, 1987), `best_calibrate()` checks its predictions against follow-ups (Romano et al., 2019), `best_threshold_sweep()` shows how strict the launch bar should be, and `best_quality()` scores each test's design, execution and decision (Mueller, 2024).

## Compared with BEST

best2 succeeds the `BEST` package by John Kruschke and Mike Meredith, archived on CRAN in 2023. Rest in peace, `BEST`: he was number one. best2 reproduces its posterior when its priors are requested (`best_priors("classic")`), and adds:

|  | BEST | best2 |
|----|----|----|
| Sampler | JAGS, a separate installation | Stan, compiled with the package |
| Time for 89 rows | 24.7 s | 0.3 s |
| One million rows per group | not practical | about 2 s |
| More than half of the values are equal, as zeros in revenue | the interval collapses, without a warning (`vignette("large-samples")`) | refused, with the name of the family to use |
| Groups | two | two or more, ranked and in pairs, or one against a value |
| Outcomes | measured | measured, means of values of any shape (Lin, 2013), conversions (Gronau et al., 2021), counts per unit or per exposure (negative binomial; Simpson et al., 2017; Müller, 2013), skewed positive (lognormal), zeros and positive values (hurdle), time to an event with censoring, compared by restricted mean survival time (Hjort, 1990; Royston & Parmar, 2013), ratio metrics (Deng et al., 2018), ratings compared by their order (Chechile, 2020) |
| Covariates | none | one slope per group, as CUPED does (Deng et al., 2013; Lin, 2013), also for conversions and counts |
| Decision | HDI and ROPE | ROPE rule with stated costs (Kruschke, 2018; Koenker & Gu, 2026), HDI rule on request, Bayes factors (Schultzberg & Frånberg, 2026), several metrics with guardrails (Schultzberg et al., 2024), a warning when the same test is decided again |
| Checks | posterior predictive plot | `best_check()`: convergence (Vehtari et al., 2021), predictive statistics (Gabry et al., 2019), influence, prior sensitivity (Kallioinen et al., 2024), agreement with classical tests; checks of the data, of the metric and of stability over time; shift (Rousselet et al., 2017) and PIT charts (Säilynoja et al., 2025) |
| Reporting | none | `best_report()` writes the items of the Bayesian analysis reporting guidelines (Kruschke, 2021) |
| Planning | power by simulation | ROPE candidates, plans with interim looks (Lan & DeMets, 1983) or looks at any time (Schultzberg & Frånberg, 2026), CUPED, monitoring with actions, power with looks, Type S and M errors (Gelman & Carlin, 2014), predictive probability of success (Zaidi et al., 2025), shrinkage across tests (Koenker & Gu, 2026) |
| Evidence | the paper | exact posteriors, agreement with BEST, and the error rates of every method on simulated experiments with a known truth (`vignette("inference-tests")`) |
| Output | lists and base graphics | tibbles, `broom` methods, `ggplot2` charts, JSON for pipelines, SQL that aggregates in the database, a registry of results |

## Learn more

- [`vignette("best2")`](https://jospablo777.github.io/best2/articles/best2.html) walks through one analysis from question to chart.
- [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.html) checks the metric, plans, monitors and decides an A/B test.
- [`vignette("penguins")`](https://jospablo777.github.io/best2/articles/penguins.html) compares the Palmer penguins: sexes, species, a trap with islands and birds caught in pairs.
- [`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.html) reads a result: what each verdict means, surprising wins, many metrics, interference.
- [`vignette("many-groups")`](https://jospablo777.github.io/best2/articles/many-groups.html) compares more than two groups: which is the best, which differ, and how much of the lead is luck.
- [`vignette("comparing-models")`](https://jospablo777.github.io/best2/articles/comparing-models.html) compares machine learning models on the same test items, and says where best2 is not the tool.
- [`vignette("good-practices")`](https://jospablo777.github.io/best2/articles/good-practices.html) shows with charts what to do and what not to do: pitfalls, patterns, anti-patterns and a checklist.
- [`vignette("troubled-test")`](https://jospablo777.github.io/best2/articles/troubled-test.html) is an exercise: a test that looked great, and the three problems behind it.
- [`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.html) is a map of what you can trust, what can fool you and what to do about it.
- [`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.html) shows how often the answers are right, with thousands of simulated experiments, and the caveats they revealed.
- [`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.html) goes up to 10 million rows per group, and shows how the intervals of the original `BEST` collapse when many rows are equal.
- [`vignette("recorded-behaviour")`](https://jospablo777.github.io/best2/articles/recorded-behaviour.html) has every result of every simulation, for each kind of data.
- [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.html) covers skewed data, zeros and bounds.
- [`vignette("retention")`](https://jospablo777.github.io/best2/articles/retention.html) compares the time until users churn or buy, with censoring.
- [`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.html) says what the default prior believes and when to change it.
- [`vignette("automation")`](https://jospablo777.github.io/best2/articles/automation.html) runs tests from a scheduled job.
- [`vignette("migrating-from-best")`](https://jospablo777.github.io/best2/articles/migrating-from-best.html) maps `BEST` code to best2.
- [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.html) writes out the model and its validation.
- `?best_fit`, `?best_decide` and `?autoplot.best2_fit` document every option; the site lists [all the functions](https://jospablo777.github.io/best2/reference/index.html).

## Authors

Little Mai supervises the project, she is a big fan of John Kruschke.

<img src="man/figures/little-mai.jpg" width="320" alt="Little Mai next to a copy of Doing Bayesian Data Analysis by John K. Kruschke, with four dogs on its cover">

## References

The model and the region of practical equivalence come from Kruschke (2013); the `BEST` package by John K. Kruschke and Mike Meredith implemented it first, and best2 shares no code with it. Every other method in best2 comes from the works below, cited where it is used: each help page lists the works behind its function, and `vignette("model")` gives the validation of each part.

André, Q. (2022). Outlier exclusion procedures must be blind to the researcher's hypothesis. *Journal of Experimental Psychology: General, 151*(1), 213-223. <https://doi.org/10.1037/xge0001069>

Angrist, J. D., Imbens, G. W., & Rubin, D. B. (1996). Identification of causal effects using instrumental variables. *Journal of the American Statistical Association, 91*(434), 444-455. <https://doi.org/10.1080/01621459.1996.10476902>

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019). Empirical Bayes estimation of treatment effects with many A/B tests: An overview. *AEA Papers and Proceedings, 109*, 43-47. <https://doi.org/10.1257/pandp.20191003>

Benjamini, Y., & Hochberg, Y. (1995). Controlling the false discovery rate: A practical and powerful approach to multiple testing. *Journal of the Royal Statistical Society: Series B, 57*(1), 289-300. <https://doi.org/10.1111/j.2517-6161.1995.tb02031.x>

Chechile, R. A. (2020). A Bayesian analysis for the Mann-Whitney statistic. *Communications in Statistics - Theory and Methods, 49*(3), 670-696. <https://doi.org/10.1080/03610926.2018.1549247>

Bertrand, M., Duflo, E., & Mullainathan, S. (2004). How much should we trust differences-in-differences estimates? *The Quarterly Journal of Economics, 119*(1), 249-275. <https://doi.org/10.1162/003355304772839588>

Cochran, W. G. (1954). The combination of estimates from different experiments. *Biometrics, 10*(1), 101-129. <https://doi.org/10.2307/3001666>

Deng, A., & Hu, V. (2015). Diluted treatment effect estimation for trigger analysis in online controlled experiments. In *Proceedings of the Eighth ACM International Conference on Web Search and Data Mining* (pp. 349-358). https://doi.org/10.1145/2684822.2685307

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in metric analytics: A practical guide with novel ideas. In *Proceedings of the 24th ACM SIGKDD International Conference on Knowledge Discovery & Data Mining* (pp. 233-242). <https://doi.org/10.1145/3219819.3219919>

Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the sensitivity of online controlled experiments by utilizing pre-experiment data. *WSDM '13*, 123-132. <https://doi.org/10.1145/2433396.2433413>

Dunson, D. B., & Neelon, B. (2003). Bayesian inference on order-constrained parameters in generalized linear models. *Biometrics, 59*(2), 286-295. <https://doi.org/10.1111/1541-0420.00035>

Efron, B. (2016). Empirical Bayes deconvolution estimates. *Biometrika, 103*(1), 1-20. <https://doi.org/10.1093/biomet/asv068>

Fabijan, A., Gupchup, J., Gupta, S., Omhover, J., Qin, W., Vermeer, L., & Dmitriev, P. (2019). Diagnosing sample ratio mismatch in online controlled experiments: A taxonomy and rules of thumb for practitioners. In *Proceedings of the 25th ACM SIGKDD International Conference on Knowledge Discovery & Data Mining* (pp. 2156-2164). <https://doi.org/10.1145/3292500.3330722>

Feit, E. M., & Berman, R. (2019). Test & roll: Profit-maximizing A/B tests. *Marketing Science, 38*(6), 1038-1058. https://doi.org/10.1287/mksc.2019.1194

Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A. (2019). Visualization in Bayesian workflow. *Journal of the Royal Statistical Society: Series A, 182*(2), 389-402. <https://doi.org/10.1111/rssa.12378>

Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing type S (sign) and type M (magnitude) errors. *Perspectives on Psychological Science, 9*(6), 641-651. <https://doi.org/10.1177/1745691614551642>

Gelman, A., Hill, J., & Yajima, M. (2012). Why we (usually) don't have to worry about multiple comparisons. *Journal of Research on Educational Effectiveness, 5*(2), 189-211. https://doi.org/10.1080/19345747.2011.618213

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed Bayesian inference for the A/B test. *Journal of Statistical Software, 100*(17), 1-39. <https://doi.org/10.18637/jss.v100.i17>

Higgins, J. P. T., & Thompson, S. G. (2002). Quantifying heterogeneity in a meta-analysis. *Statistics in Medicine, 21*(11), 1539-1558. <https://doi.org/10.1002/sim.1186>

Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta processes in models for life history data. *The Annals of Statistics, 18*(3), 1259-1294. <https://doi.org/10.1214/aos/1176347749>

Hohnhold, H., O'Brien, D., & Tang, D. (2015). Focusing on the long-term: It's good for users and business. In *Proceedings of the 21th ACM SIGKDD International Conference on Knowledge Discovery and Data Mining* (pp. 1849-1858). https://doi.org/10.1145/2783258.2788583

Jeng, M. (2023, August 2). *A/B interactions: A call to relax*. Microsoft Research, Experimentation Platform. <https://www.microsoft.com/en-us/research/articles/a-b-interactions-a-call-to-relax/>

Kallioinen, N., Paananen, T., Bürkner, P.-C., & Vehtari, A. (2024). Detecting and diagnosing prior and likelihood sensitivity with power-scaling. *Statistics and Computing, 34*, 57. <https://doi.org/10.1007/s11222-023-10366-5>

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and duals*. Cambridge University Press.

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition busters: Common misunderstandings in online controlled experiments. In *Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery and Data Mining* (pp. 3168-3177). <https://doi.org/10.1145/3534678.3539160>

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test. *Journal of Experimental Psychology: General, 142*(2), 573-603. <https://doi.org/10.1037/a0029146>

Kruschke, J. K. (2018). Rejecting or accepting parameter values in Bayesian estimation. *Advances in Methods and Practices in Psychological Science, 1*(2), 270-280. <https://doi.org/10.1177/2515245918771304>

Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature Human Behaviour, 5*, 1282-1291. <https://doi.org/10.1038/s41562-021-01177-7>

Laird, N. M., & Louis, T. A. (1987). Empirical Bayes confidence intervals based on bootstrap samples. *Journal of the American Statistical Association, 82*(399), 739-750. https://doi.org/10.1080/01621459.1987.10478490

Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries for clinical trials. *Biometrika, 70*(3), 659-663. <https://doi.org/10.1093/biomet/70.3.659>

Lin, W. (2013). Agnostic notes on regression adjustments to experimental data: Reexamining Freedman's critique. *The Annals of Applied Statistics, 7*(1), 295-318. <https://doi.org/10.1214/12-AOAS583>

Mitchell, C., Drake, A., Litz, J., & Vaz, G. (2020, October 21). p-Values for your p-values: Validating metric trustworthiness by simulated A/A tests. *Microsoft Research blog, Experimentation Platform*. <https://www.microsoft.com/en-us/research/articles/p-values-for-your-p-values-validating-metric-trustworthiness-by-simulated-a-a-tests/>

Mueller, M. J. I. (2024). *Meta-experiments: Improving experimentation through experimentation*. arXiv. <https://doi.org/10.48550/arXiv.2406.16629>

Müller, U. K. (2013). Risk of Bayesian inference in misspecified models, and the sandwich covariance matrix. *Econometrica, 81*(5), 1805-1849. <https://doi.org/10.3982/ECTA9097>

Raiffa, H., & Schlaifer, R. (1961). *Applied statistical decision theory*. Harvard University.

Romano, Y., Patterson, E., & Candès, E. (2019). Conformalized quantile regression. *Advances in Neural Information Processing Systems, 32*.

Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond differences in means: Robust graphical methods to compare two groups in neuroscience. *European Journal of Neuroscience, 46*(2), 1738-1748. <https://doi.org/10.1111/ejn.13610>

Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time: An alternative to the hazard ratio for the design and analysis of randomized trials with a time-to-event outcome. *BMC Medical Research Methodology, 13*, 152. <https://doi.org/10.1186/1471-2288-13-152>

Sadeghi, S., Gupta, S., Gramatovici, S., Lu, J., Ai, H., & Zhang, R. (2022). Novelty and primacy: A long-term estimator for online experiments. *Technometrics, 64*(4), 524-534. https://doi.org/10.1080/00401706.2022.2124309

Säilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025). Recommendations for visual predictive checks in Bayesian workflow. *Journal of Visualization and Interaction*. <https://doi.org/10.54337/jovi.v1i1.11478>

Saveski, M., Pouget-Abadie, J., Saint-Jacques, G., Duan, W., Ghosh, S., Xu, Y., & Airoldi, E. M. (2017). Detecting network effects: Randomizing over randomized experiments. In *Proceedings of the 23rd ACM SIGKDD International Conference on Knowledge Discovery and Data Mining* (pp. 1027-1035). <https://doi.org/10.1145/3097983.3098192>

Schuirmann, D. J. (1987). A comparison of the two one-sided tests procedure and the power approach for assessing the equivalence of average bioavailability. *Journal of Pharmacokinetics and Biopharmaceutics, 15*(6), 657-680. <https://doi.org/10.1007/BF01068419>

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures for A/B testing: An overview. *arXiv*. <https://doi.org/10.48550/arXiv.2608.12949>

Schultzberg, M., Ankargren, S., & Frånberg, M. (2024). Risk-aware product decisions in A/B tests with multiple metrics. *arXiv*. <https://doi.org/10.48550/arXiv.2402.11609>

Sherman, J., & Singh, J. (2021, November 4). Simulated bootstrapped A/A tests. *Twitch blog*. <https://blog.twitch.tv/en/2021/11/04/simulated-bootstrapped-aa-tests-1/>

Simpson, D., Rue, H., Riebler, A., Martins, T. G., & Sørbye, S. H. (2017). Penalising model component complexity: A principled, practical approach to constructing priors. *Statistical Science, 32*(1), 1-28. <https://doi.org/10.1214/16-STS576>

Smyth, G. K. (2004). Linear models and empirical Bayes methods for assessing differential expression in microarray experiments. *Statistical Applications in Genetics and Molecular Biology, 3*(1), 1-25. <https://doi.org/10.2202/1544-6115.1027>

Vehtari, A., Gelman, A., & Gabry, J. (2017). Practical Bayesian model evaluation using leave-one-out cross-validation and WAIC. *Statistics and Computing, 27*(5), 1413-1432. <https://doi.org/10.1007/s11222-016-9696-4>

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C. (2021). Rank-normalization, folding, and localization: An improved R-hat for assessing convergence of MCMC (with discussion). *Bayesian Analysis, 16*(2), 667-718. <https://doi.org/10.1214/20-BA1221>

Ville, J. (1939). *Étude critique de la notion de collectif*. Gauthier-Villars.

Wacholder, S., Chanock, S., Garcia-Closas, M., El Ghormli, L., & Rothman, N. (2004). Assessing the probability that a positive report is false: An approach for molecular epidemiology studies. *Journal of the National Cancer Institute, 96*(6), 434-442. <https://doi.org/10.1093/jnci/djh075>

Welch, B. L. (1947). The generalization of "Student's" problem when several different population variances are involved. *Biometrika, 34*(1-2), 28-35. <https://doi.org/10.1093/biomet/34.1-2.28>

Yuen, K. K. (1974). The two-sample trimmed t for unequal population variances. *Biometrika, 61*(1), 165-170. <https://doi.org/10.1093/biomet/61.1.165>

Zaidi, A., Friedberg, R., Khan, S., Leow, Y.-Y., Soneji, M., Nassif, H., & Mudd, R. (2025). Bayesian predictive probabilities for online experimentation. *arXiv*. <https://doi.org/10.48550/arXiv.2511.06320>
