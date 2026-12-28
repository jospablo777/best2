# An exercise: the test that looked great

Imagine that it’s Monday and a colleague sends you a table and a
message: “the new product page is a success, people spend more, can you
confirm it before the meeting?”. The table is real in the sense that
matters: it has the problems that real tables have. In this exercise we
look for them together, one at a time, and at the end we open the box
and see what the truth was.

Try to guess what’s wrong before reading each section. That’s the fun
part.

``` r

library(best2)
library(dplyr)
library(ggplot2)
```

## The table

``` r

visits
#> # A tibble: 133,603 × 5
#>    user   page    day phone  spend
#>    <chr>  <chr> <int> <chr>  <dbl>
#>  1 u00001 old      10 recent     0
#>  2 u00001 old       1 recent     0
#>  3 u00001 old       8 recent     0
#>  4 u00002 new       9 recent     0
#>  5 u00002 new      12 recent     0
#>  6 u00002 new      14 recent     0
#>  7 u00002 new       5 recent     0
#>  8 u00002 new      13 recent     0
#>  9 u00003 old       4 recent     0
#> 10 u00003 old       3 recent     0
#> # ℹ 133,593 more rows
```

Each row is a visit: who came, which page they saw, on which day of the
two weeks, with a recent or an old phone, and how much they spent. Half
of the users were sent to each page at random.

Your colleague computed the mean spend per visit:

``` r

visits |>
  summarise(visits = n(), mean_spend = mean(spend), .by = page)
#> # A tibble: 2 × 3
#>   page  visits mean_spend
#>   <chr>  <int>      <dbl>
#> 1 old    72726       2.34
#> 2 new    60877       2.52
```

The new page shows more spend.

## First try

``` r

best_fit(visits, spend, page, reference = "old")
#> Error in `best_fit()`:
#> ! 91% of "old" and 90% of "new" is the single value 0; the t model can't
#>   describe that.
#> ℹ With so many equal values, the most likely t distribution has a scale of 0 at
#>   0, and the fit collapses there.
#> ℹ Use `family = "mean"`: it compares the means per row, zeros included.
#> ℹ `family = "hurdle"` also tells the share above zero from the size of the
#>   other values, which must be lognormal.
```

**The first trap: most visits end without a purchase.** The default
model describes a typical value, and here the typical visit spends zero.
The t model would put its center on that zero and say that both pages
are the same, with a certainty that comes from nowhere. best2 refuses,
and points to the model of the means. The meeting is about money, so the
mean is the right question anyway.

## Second try

``` r

fit <- best_fit(
  visits, spend, page,
  reference = "old", family = "mean", seed = 1
)
#> Warning: The rows are not independent: `user` repeats, and its rows are alike.
#> ✖ Each value of `user` has 3 rows on average, all in one group. The intervals
#>   should be about 1.1 times as wide.
#> ℹ Fit one row per `user`: `best_aggregate()` adds them up, and `best_ratio()`
#>   compares a ratio such as revenue per session.
fit
#> spend: new minus old
#> Estimates the difference in means, whatever the shape of the values.
#> 
#>   0.186  95% HDI [0.097, 0.269]
#> 
#>   new higher with probability >99%
#> 
#> old: 72,726 rows, new: 60,877 rows. Normal model, default priors; means
#> compared. Another seed would move the limits by about 0.0057.
#> 
#> A clear difference, and a small one: less than 0.04 SDs. Does it matter? The
#>   argument `rope` sets the smallest one that does.
#> ! 1 warning about this fit: best_notes(fit)
```

The probability is what your colleague wanted. Many analyses end here.
But there’s a warning, and it travels with the fit:

``` r

best_notes(fit)
#> ! The rows are not independent: `user` repeats, and its rows are alike.
#>   Each value of `user` has 3 rows on average, all in one group. The
#>   intervals should be about 1.1 times as wide.
#>     Means: Several rows come from the same user, store or day, and they
#>       look alike. The fit counts each row as a new unit, so it is too
#>       sure.
#>     Do: Fit one row per unit, with best_aggregate(), or a ratio with
#>       best_ratio().
#>     Read: vignette("good-practices")
```

**The second trap: the rows are visits, and we assigned users.** Two
visits of the same person are alike. The fit counts them as two people,
and the interval is narrower than it should be.

[`best_aggregate()`](https://jospablo777.github.io/best2/reference/best_aggregate.md)
gives one row per user:

``` r

by_user <- best_aggregate(visits, user, page, spend, rows = "visits")
by_user
#> # A tibble: 44,369 × 4
#>    user   page  visits spend
#>    <chr>  <chr>  <dbl> <dbl>
#>  1 u00001 old        3   0  
#>  2 u00002 new        5   0  
#>  3 u00003 old        4   0  
#>  4 u00004 old        3   0  
#>  5 u00005 new        4  16.6
#>  6 u00006 old        4  30.5
#>  7 u00007 old        5   0  
#>  8 u00008 old        4  66.9
#>  9 u00009 new        4   0  
#> 10 u00010 new        2   0  
#> # ℹ 44,359 more rows
fit <- best_fit(
  by_user, spend, page,
  reference = "old", family = "mean", seed = 1
)
#> The groups have 24,142 and 20,227 rows. If you assigned them in equal parts,
#> such a gap has a probability of 4e-77.
#> ℹ Units may be missing from one group, and the missing ones are seldom like the
#>   rest. See `best_check_data()`.
#> ℹ If the parts were not equal, `allocation` takes the plan.
fit
#> spend: new minus old
#> Estimates the difference in means, whatever the shape of the values.
#> 
#>   0.56  95% HDI [0.23, 0.84]
#> 
#>   new higher with probability >99%
#> 
#> old: 24,142 rows, new: 20,227 rows. Normal model, default priors; means
#> compared. Another seed would move the limits by about 0.015.
#> 
#> A clear difference, and a small one: less than 0.06 SDs. Does it matter? The
#>   argument `rope` sets the smallest one that does.
#> 1 note about this fit: best_notes(fit)
```

It’s still positive, and quite sure. Now the message is about the size
of the groups.

## The split

We should have asked this first. Before any effect,
[`best_check_data()`](https://jospablo777.github.io/best2/reference/best_check_data.md)
looks at the data themselves:

``` r

check <- best_check_data(
  visits, page,
  unit = user, segments = phone, time = day
)
check
#> 3 checks failed: find the cause before reading any effect.
#> 
#>   ✖ Sample ratio by user: new 20,227 (expected 22,184), old 24,142 (expected
#>     22,184); p < 0.001. Mismatch: new has fewer values of user than planned. No
#>     effect can be trusted until the cause is found; a very uneven ratio points
#>     to logging that misses most users of one arm.
#>   ✖ Sample ratio by segment: mismatch in phone = old and in 14 of 14 values of
#>     day. Look for the cause in phone = old.
#>   ✔ Every user is in one arm.
#>   ✖ 38583 user values have more than one row in an arm. The model expects one
#>     row per unit: aggregate each unit's rows first.
```

**The third trap, and the worst one: there are users missing.** We sent
half of the users to each page, and the new page has too few of them.
Chance doesn’t do that. And the check by segment says where they are:
among the old phones.

``` r

users <- distinct(visits, user, page, phone)
ggplot(count(users, page, phone), aes(n, phone, fill = page)) +
  geom_col(position = "dodge", width = 0.6) +
  scale_fill_manual(
    values = c(new = "#E06C2C", old = "#2F7FE6"), name = "Page"
  ) +
  labs(
    x = "Users", y = "Phone",
    title = "The new page lost its users with old phones"
  ) +
  theme_minimal()
```

![Users by page and phone. The new page has far fewer users with an old
phone](troubled-test_files/figure-html/unnamed-chunk-10-1.png)

Think about what happened. The new page is heavier. On some old phones
it didn’t load, and the visit never reached the log. In this shop the
people with an old phone spend less:

``` r

by_user |>
  left_join(users, by = c("user", "page")) |>
  summarise(users = n(), mean_spend = mean(spend), .by = c(phone, page)) |>
  arrange(phone, page)
#> # A tibble: 4 × 4
#>   phone  page  users mean_spend
#>   <chr>  <chr> <int>      <dbl>
#> 1 old    new    3631       3.00
#> 2 old    old    7249       3.09
#> 3 recent new   16596       8.60
#> 4 recent old   16893       8.74
```

Read that table slowly. Within the recent phones the two pages are about
the same, and within the old phones too. The new page “wins” only
because it lost customers who spend little. The page that breaks for a
part of your users looks *better* on average. And no model can see that
from the outcome alone: the numbers that are there are correct. What’s
wrong is who isn’t there.

## The honest answer

With recent phones nothing was lost, so there the comparison is fair. We
can keep only them, because the phone was there before the test. We
couldn’t do the same with something that the page could change, like the
number of visits.

``` r

recent <- filter(visits, phone == "recent")
filter(best_check_data(recent, page, unit = user), check == "sample_ratio")
#> # A tibble: 1 × 4
#>   check        status detail                                               value
#>   <chr>        <chr>  <chr>                                                <dbl>
#> 1 sample_ratio ok     Sample ratio by user: new 16,596 (expected 16,744),… 0.105
```

The split is healthy here. We also say what is too small to matter;
suppose that less than 0.75 per user doesn’t pay for the work:

``` r

by_user <- best_aggregate(recent, user, page, spend)
fit <- best_fit(
  by_user, spend, page,
  reference = "old", family = "mean", rope = 0.75, seed = 1
)
best_decide(fit)
#> = new and old are practically equivalent: the difference is within -0.75 and
#>   0.75 (probability >99%).
#> The 95% HDI is 0.17 ROPE widths inside the limit (new - old).
#> Estimates the difference in means, whatever the shape of the values.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision  
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>     
#> 1 new - old rope       -0.75       0.75  0.0005    1.000        0 equivalent
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

``` r

autoplot(fit)
```

![Posterior of the difference in spend per user, inside the region of
practical
equivalence](troubled-test_files/figure-html/unnamed-chunk-14-1.png)

On recent phones, the new page changes nothing that matters. On old
phones we don’t know, and we have a bug to report. That’s a much better
message for the meeting than “people spend more”: without it, the
company would have launched a page that doesn’t open for a part of its
customers.

## What was inside the box

We made these data. Both pages were identical: **the true effect was
zero** for everybody. Then we deleted half of the users with an old
phone from the new page. That was all it took for a strong “success”.

| What we did | What it said |
|----|----|
| Compared the means by hand | The new page sells more |
| One row per visit | Sure, and too sure |
| One row per user | Still positive: the missing users are still missing |
| Checked the split, and compared where it was healthy | No difference that matters |

## What to take home

1.  **Read the warnings.** Two of the three traps were announced by the
    software, and the third one by a check of one line.
2.  **Check the split before the effect.** After you see a result that
    you like, it’s hard to look for reasons against it.
3.  **A correct model on broken data gives a precise wrong answer.**
    More rows would have made it worse.
4.  **Keep the id of the user and the segments in the table.** Without
    `user` and `phone`, nobody could have found this.

[`vignette("good-practices")`](https://jospablo777.github.io/best2/articles/good-practices.md)
has the rest of the pitfalls and a checklist to print.

Change the exercise to break it in another way: send more visits to one
group, let some users see both pages, or add an outlier of 50,000. Run
the same steps and see which one catches it. It’s the fastest way to
learn to trust these tools, and to know when you shouldn’t.
