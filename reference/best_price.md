# Choose a price from a price test

In a price test each visitor sees one price, assigned at random, and
buys or not. `best_price()` estimates the share who buy at each price
(the demand curve), the profit per visitor it implies, and which of the
tested prices earns the most, with the profit you would give up by
choosing each one.

## Usage

``` r
best_price(
  data,
  price,
  bought,
  visitors = NULL,
  unit_cost = 0,
  rope = NULL,
  monotone = TRUE,
  interval = interval_type(),
  draws = 4000,
  seed = 1
)
```

## Arguments

- data:

  A data frame with one row per visitor, or one row per price with
  `visitors`.

- price:

  Column with the price each visitor saw.

- bought:

  Column that says whether the visitor bought (0/1 or logical), or the
  number of buyers when `visitors` is given.

- visitors:

  Optional column with the number of visitors of each row.

- unit_cost:

  Cost of each sale, in the units of the price. With the default 0 the
  profit is the revenue.

- rope:

  Smallest profit per visitor that matters, a positive number. Adds
  `p_near_best`, the probability that a price is within `rope` of the
  best one.

- monotone:

  `TRUE` (default) makes the share who buy fall with the price. `FALSE`
  estimates each price on its own.

- interval:

  `"hdi"` for 95% highest density intervals or `"eti"` for equal-tailed
  ones. The default comes from `getOption("best2.interval")`, which is
  `"hdi"` unless set.

- draws:

  Number of posterior draws.

- seed:

  Seed of the draws.

## Value

A tibble of class `best2_price` with one row per price, from the lowest:
`price`, `visitors`, `buyers`; the share who buy, `demand`, and the
`profit` per visitor, each with its posterior median and 95% credible
interval (`_lower`, `_upper`); `p_best`, the probability that the price
earns the most; `expected_loss`, the profit per visitor given up on
average by choosing it; and `p_near_best` with `rope`. The attribute
`best` is the price with the smallest expected loss, and `between` a
tibble with the most a price in each gap could earn.
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html)
draws the demand curve and the profit.

## Details

A visitor buys when the price is at or below what the product is worth
to them, so the share who buy can only fall as the price rises (Koenker
& Gu, 2026, sec. 10.1.1). Separate estimates of each price ignore this,
and noise can make a higher price look more popular than a lower one.
The draws of the shares are therefore made to fall with the price by
isotonic regression (Dunson & Neelon, 2003), so neighbouring prices
share information. If the data clearly contradict this, a message says
so: check the assignment, or whether the price works as a signal of
quality, and use `monotone = FALSE`.

A test says what happens at the tested prices. Between two of them, the
share who buy lies between the shares at both, and nothing more is known
without assuming a shape for the curve. The attribute `between` gives
the most that a price in each gap could earn, which shows where a
further price is worth testing.

Profit per visitor counts this purchase only. A price also changes
refunds, repeat purchases and how people see the product, which a short
test doesn't show.

## Formulas

Price \\v_k\\ was shown to \\n_k\\ visitors and \\s_k\\ bought. With
uniform priors the shares have the posteriors \$\$p_k \mid s_k \sim
\mathrm{Beta}(1 + s_k,\\ 1 + n_k - s_k).\$\$ Each joint draw is replaced
by the closest non-increasing sequence, with weights \\n_k\\: \$\$D_k =
\min\_{i \le k} \max\_{j \ge k} \frac{\sum\_{l=i}^{j} n_l
p_l}{\sum\_{l=i}^{j} n_l}.\$\$ With unit cost \\c\\, the profit per
visitor is \\\pi_k = (v_k - c) D_k\\, the expected loss of price \\k\\
is \\E\[\max_j \pi_j - \pi_k\]\\, and a price between \\v_k\\ and
\\v\_{k+1}\\ earns less than \\(v\_{k+1} - c) D_k\\.

## References

Dunson, D. B., & Neelon, B. (2003). Bayesian inference on
order-constrained parameters in generalized linear models. *Biometrics,
59*(2), 286-295.
[doi:10.1111/1541-0420.00035](https://doi.org/10.1111/1541-0420.00035)

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

## See also

Other effects and decisions:
[`best_bayes_factor()`](https://jospablo777.github.io/best2/reference/best_bayes_factor.md),
[`best_bias()`](https://jospablo777.github.io/best2/reference/best_bias.md),
[`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md),
[`best_decide_metrics()`](https://jospablo777.github.io/best2/reference/best_decide_metrics.md),
[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md),
[`best_estimate()`](https://jospablo777.github.io/best2/reference/best_estimate.md),
[`best_impact()`](https://jospablo777.github.io/best2/reference/best_impact.md),
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md),
[`best_quantile_effects()`](https://jospablo777.github.io/best2/reference/best_quantile_effects.md),
[`best_rank()`](https://jospablo777.github.io/best2/reference/best_rank.md),
[`best_ratings()`](https://jospablo777.github.io/best2/reference/best_ratings.md),
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md),
[`best_summarise()`](https://jospablo777.github.io/best2/reference/best_summarise.md),
[`best_uptake()`](https://jospablo777.github.io/best2/reference/best_uptake.md)

## Examples

``` r
test <- data.frame(
  price = c(9, 12, 15, 19),
  visitors = c(1500, 1500, 1500, 1500),
  buyers = c(141, 124, 96, 63)
)
prices <- best_price(test, price, buyers,
  visitors = visitors, unit_cost = 3, rope = 0.05
)
prices
#> Best tested price: 15 (profit 0.77 per visitor, 95% HDI 0.635 to 0.926)
#>   earns the most with probability 54%; choosing it gives up 0.0329 per visitor on average
#>   within 0.05 of the best with 95% probability: none yet
#>   an untested price between 15 and 19 could earn at most 1.03 per visitor
#> 
#> # A tibble: 4 × 12
#>   price visitors buyers demand demand_lower demand_upper profit profit_lower
#>   <dbl>    <dbl>  <dbl>  <dbl>        <dbl>        <dbl>  <dbl>        <dbl>
#> 1     9     1500    141 0.0945       0.0812       0.109   0.567        0.487
#> 2    12     1500    124 0.0829       0.0702       0.0961  0.746        0.632
#> 3    15     1500     96 0.0642       0.0529       0.0771  0.770        0.635
#> 4    19     1500     63 0.0423       0.0329       0.0528  0.678        0.526
#> # ℹ 4 more variables: profit_upper <dbl>, p_best <dbl>, expected_loss <dbl>,
#> #   p_near_best <dbl>
autoplot(prices)
```
