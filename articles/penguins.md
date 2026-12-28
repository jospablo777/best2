# Penguins of the Palmer Archipelago

From 2007 to 2009, Kristen Gorman and the Palmer Station Long Term
Ecological Research program measured adult penguins of three species on
three islands of the Palmer Archipelago, in Antarctica (Gorman, Williams
& Fraser, 2014). At each study nest they caught both adults when the
first egg appeared, weighed them on spring scales that read to 25 g or
50 g, measured bills and flippers, and found the sex of each bird from a
blood sample.

In this tutorial we use these data to compare groups with best2. We
don’t need any background in A/B tests; we need a question about two
groups and a column of numbers. We will ask whether male penguins are
heavier than females, whether two species weigh the same, and what goes
wrong when we compare islands.

``` r

library(best2)
head(palmer_penguins)
#> # A tibble: 6 × 9
#>   species island    sex    body_mass flipper_len bill_len bill_dep  year nest   
#>   <fct>   <fct>     <fct>      <int>       <int>    <dbl>    <dbl> <int> <chr>  
#> 1 Adelie  Torgersen male        3750         181     39.1     18.7  2007 2007 T…
#> 2 Adelie  Torgersen female      3800         186     39.5     17.4  2007 2007 T…
#> 3 Adelie  Torgersen female      3250         195     40.3     18    2007 2007 T…
#> 4 Adelie  Torgersen <NA>          NA          NA     NA       NA    2007 2007 T…
#> 5 Adelie  Torgersen female      3450         193     36.7     19.3  2007 2007 T…
#> 6 Adelie  Torgersen male        3650         190     39.3     20.6  2007 2007 T…
```

The first eight columns are
[`datasets::penguins`](https://rdrr.io/r/datasets/penguins.html), part
of base R from version 4.5 on (Horst, Hill & Gorman, 2020). best2 keeps
a copy with one more column, `nest`, because the two birds of a nest
will matter in section 5.

``` r

table(palmer_penguins$species, palmer_penguins$island)
#>            
#>             Biscoe Dream Torgersen
#>   Adelie        44    56        52
#>   Chinstrap      0    68         0
#>   Gentoo       124     0         0
```

Adelie penguins live on all three islands; Chinstraps only on Dream and
Gentoos only on Biscoe. Keep this table in mind for section 4.

## 1. Are male Adelie penguins heavier than females?

### Decide what matters before looking

Before we fit anything, we write down how large a difference has to be
before we care about it. That range is the *region of practical
equivalence*, or ROPE. Here we take it from the way the birds were
weighed: the scales read to 25 g or 50 g, so differences of a few dozen
grams are within the error of weighing one bird. We call differences
within 100 g too small to matter. That is twice the error of the coarser
scale, and under 3% of the mass of an Adelie. A biologist with a
question about energy or breeding success might choose another range,
and should choose it for that question, before seeing the results.

### Fit

11 birds have no sex and 2 have no body mass. We can’t put a bird
without a sex in either group, so we leave those rows out and say so.

``` r

adelie <- subset(
  palmer_penguins,
  species == "Adelie" & !is.na(sex) & !is.na(body_mass)
)
table(adelie$sex)
#> 
#> female   male 
#>     73     73

by_sex <- best_fit(adelie, body_mass, sex, rope = 100, seed = 1)
by_sex
#> body_mass: male minus female
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   670  95% HDI [567, 777]
#> 
#>   male higher with probability >99%
#>   Inside +/-100 (too small to matter): <1%
#>   Higher by more than 100: >99%
#>   Lower by more than 100: <1%
#> 
#> female: 73 rows, male: 73 rows. Student-t model, default priors. Another seed
#> would move the limits by about 4.3.
```

`sex` is a factor whose first level is `female`, so the difference is
the mass of males minus the mass of females. The model gives each group
its own center and spread and uses t distributions, so one unusually
light or heavy bird cannot pull the estimate far (Kruschke, 2013).

### Read the result

The first line is the estimate: males are heavier by about 670 g \[567,
777\]. The interval is a 95% highest density interval (HDI): the
narrowest range that holds the difference with 95% probability, given
the data and the model. Every value inside it is more credible than
every value outside.

The lines below the estimate split the same probability into three
zones: below the ROPE, inside it, and above it. Here nearly all of it
lies above 100 g.

``` r

autoplot(by_sex)
```

![Posterior of the difference in body mass between male and female
Adelie penguins, with its 95% HDI and the ROPE of 100
g](penguins_files/figure-html/unnamed-chunk-5-1.png)

The curve is the posterior distribution of the difference: where the
curve is high, the difference is credible. Under it, the circle is the
median and the bars are the 50%, 80% and 95% HDIs, from thick to thin.
The black line marks no difference and the grey band is the ROPE. The
whole curve sits far to the right of the band.

### Decide

``` r

best_decide(by_sex)
#> ✔ male is higher than female by more than 100 (probability >99%).
#> The 95% HDI is 2.3 ROPE widths beyond the limit (male - female).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast      rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>         <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 male - female rope        -100        100       0        0        1 better  
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

The rule decides when more than 95% of the posterior falls in one zone
(Schwaferts & Augustin, 2020). Male Adelie penguins are heavier than
females, by much more than we said would matter.

[`best_effects()`](https://jospablo777.github.io/best2/reference/best_effects.md)
gives other measures of the same difference. `superiority` is the
probability that a random male is heavier than a random female.

``` r

best_effects(by_sex)
#> male - female  median and 95% HDI of body_mass
#>   Difference                    670  [567, 777]
#>   Lift (%)                     19.9  [16.4, 23.1]
#>   Effect size (by scale)       2.17  [1.74, 2.61]
#>   Effect size (by SD)           2.1  [1.69, 2.54]
#>   Ratio of scales              1.29  [0.992, 1.62]
#>   Probability of superiority  0.932  [0.889, 0.967]
#>   Overlap                     0.279  [0.193, 0.378]
#> 
#> The difference is the difference in centers, the location of a Student-t
#> distribution, which are the means only if the values are symmetric.
#> Another seed would move each limit by about 2% of the width of its interval.
#> The HDI of a ratio or a percentage depends on its scale, and the equal-tailed
#> interval doesn't (Etz et al., 2024): `interval = "eti"`.
#> The columns are contrast, metric, median, lower and upper; see ?best_effects for what each metric means.
```

## 2. Do Adelie and Chinstrap penguins weigh the same?

Now a harder question: do Adelie and Chinstrap penguins weigh the same,
within the same 100 g?

``` r

two_species <- subset(
  palmer_penguins,
  species %in% c("Adelie", "Chinstrap") & !is.na(body_mass)
)
two_species$species <- droplevels(two_species$species)

species_fit <- best_fit(two_species, body_mass, species, rope = 100, seed = 1)
species_fit
#> body_mass: Chinstrap minus Adelie
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   34  95% HDI [-86, 148]
#> 
#>   Chinstrap higher with probability 72%
#>   Inside +/-100 (too small to matter): 85%
#>   Higher by more than 100: 14%
#>   Lower by more than 100: 1%
#> 
#> Adelie: 151 rows, Chinstrap: 68 rows. Student-t model, default priors. Another
#> seed would move the limits by about 4.
best_decide(species_fit)
#> For Chinstrap - Adelie, practical equivalence can't be shown with this much
#> data.
#> ℹ The 95% HDI is wider than the ROPE. It would need about 138 rows per arm at
#>   this spread; there are 151 and 68.
#> ! Undecided: no zone holds more than 95% (below 1%, inside 85%, above 14%).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast        rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>           <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 Chinstrap - Ad… rope        -100        100  0.0132    0.850    0.137 undecid…
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

The estimate is 34 g \[-86, 148\]. Most of the posterior, 85%, lies
inside the ROPE, and still the rule doesn’t decide: the interval reaches
past 100 g on the right, and 15% of the probability lies outside the
ROPE. The message says why: with this many birds the interval is wider
than the ROPE, so the data can’t show that the species weigh the same.
They can’t show that they differ either.

The summary that fits these data is “we don’t know yet, but a large
difference is unlikely”. It is tempting to say “no difference”, and it
would be wrong: a difference of 120 g is still credible.

### Use what we know about each bird

Males are heavier than females in both species, so part of the spread
within each species is the difference between the sexes. If we tell the
model the sex of each bird, the comparison is made at equal sex, and the
interval narrows.

``` r

sexed <- subset(two_species, !is.na(sex))
species_sex <- best_fit(
  sexed, body_mass, species,
  covariates = sex, rope = 100, seed = 1
)
species_sex
#> body_mass: Chinstrap minus Adelie, adjusted for sex
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric, at equal covariates, for
#> the population that the rows come from.
#> 
#>   26  95% HDI [-65, 125]
#> 
#>   Without covariates: 29 [-94, 140]
#>   Covariates explain 41% of the outcome variance: the difference has 62% of its unadjusted variance, worth 1.62 times the rows.
#> 
#>   Chinstrap higher with probability 70%
#>   Inside +/-100 (too small to matter): 92%
#>   Higher by more than 100: 7%
#>   Lower by more than 100: <1%
#> 
#> Adelie: 146 rows, Chinstrap: 68 rows. Student-t model, default priors. Another
#> seed would move the limits by about 2.8.
```

The print shows the estimate with and without the covariate. Now 92% of
the posterior lies inside the ROPE: closer to a decision of “practically
the same”, but still short of 95%.

Sex is a fair covariate here because the species doesn’t change it: a
covariate must be something that the groups can’t have caused. Section 4
shows what happens when the groups differ in a covariate for reasons of
their own.

## 3. Three species at once

``` r

weighed <- subset(palmer_penguins, !is.na(body_mass))
three <- best_fit(weighed, body_mass, species, rope = 100, seed = 1)
three
#> body_mass: 3 arms against Adelie (reference)
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>  arm       difference 95% HDI        P(higher than Adelie)
#>  Chinstrap 31         [-78, 153]     69%                  
#>  Gentoo    1,374      [1,258, 1,490] >99%                 
#> 
#> Adelie: 151 rows, Chinstrap: 68 rows, Gentoo: 123 rows. Student-t model,
#> default priors.
```

With more than two groups, the fit compares each species with the first
one, Adelie. To compare every species with every other, we use
[`best_pairs()`](https://jospablo777.github.io/best2/reference/best_pairs.md):

``` r

pairs <- best_pairs(three)
pairs
#> 3 pairs by body_mass
#>   median, 95% HDI and chance that the first is higher
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#>   Chinstrap - Adelie     31  [-78, 153]       69%  undecided
#>   Gentoo - Adelie     1,374  [1,258, 1,490]  >99%  better
#>   Gentoo - Chinstrap  1,343  [1,213, 1,470]  >99%  better
#>   2 of 3 differ from zero when all are judged at once (95% band).
```

``` r

autoplot(pairs)
```

![Differences in body mass between each pair of species, with the 95%
HDI of each pair and the 95% band for the three pairs at once
](penguins_files/figure-html/unnamed-chunk-12-1.png)

Each row is one pair. The circle is the median of the difference and the
thick line its 95% HDI, the interval to read when we asked about that
one pair. The thin line is a band that holds all three differences at
once with 95% probability; it is the one to read when we go through the
list looking for the pairs that differ, and the last line of the print
counts the pairs whose band leaves out zero. The chart and the print
agree: Gentoo penguins are more than a kilogram heavier than either of
the others, and the pair Adelie and Chinstrap stays undecided, as in
section 2.
[`vignette("many-groups")`](https://jospablo777.github.io/best2/articles/many-groups.md)
explains how these joint intervals work.

## 4. A trap: comparing islands

Suppose we ask whether penguins on Dream weigh less than penguins on
Biscoe.

``` r

dream_biscoe <- subset(
  weighed, island %in% c("Biscoe", "Dream")
)
dream_biscoe$island <- droplevels(dream_biscoe$island)
islands <- best_fit(dream_biscoe, body_mass, island, rope = 100, seed = 1)
islands
#> body_mass: Dream minus Biscoe
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   -1,008  95% HDI [-1,144, -863]
#> 
#>   Dream higher with probability <1%
#>   Inside +/-100 (too small to matter): <1%
#>   Higher by more than 100: <1%
#>   Lower by more than 100: >99%
#> 
#> Biscoe: 167 rows, Dream: 124 rows. Student-t model, default priors. Another
#> seed would move the limits by about 6.6.
```

Penguins on Dream are lighter by about a kilogram, and the interval is
narrow. The number is correct and the conclusion is wrong. The table at
the top of this tutorial says why: most penguins on Biscoe are Gentoos,
the heaviest species, and Dream has none. The difference between the
islands is mostly a difference between species.

A first idea is to add the species as a covariate, as we did with sex:

``` r

islands_species <- best_fit(
  dream_biscoe, body_mass, island,
  covariates = species, rope = 100, seed = 1
)
#> Warning: The arms don't overlap in `species`: within Biscoe the values can't vary as
#> they do in the data, so some slopes of Biscoe come from the prior alone.
#> ℹ The adjusted difference is then a guess outside the data (Imbens & Rubin,
#>   2015, sec. 14.7).
#> ℹ The same holds in Dream.
#> ℹ Compare the rows the arms share, such as the levels present in every arm, or
#>   leave the covariate out.
islands_species
#> body_mass: Dream minus Biscoe, adjusted for species
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric, at equal covariates, for
#> the population that the rows come from.
#> 
#>   -772  95% HDI [-1,944, 521]
#> 
#>   Without covariates: -1,008 [-1,144, -863]
#> 
#>   Dream higher with probability 12%
#>   Inside +/-100 (too small to matter): 6%
#>   Higher by more than 100: 9%
#>   Lower by more than 100: 85%
#> 
#> Biscoe: 167 rows, Dream: 124 rows. Student-t model, default priors. Another
#> seed would move the limits by about 59.
#> 
#> ! 1 warning about this fit: best_notes(fit)
```

best2 warns that the islands don’t overlap in species. The adjustment
has to say what a Gentoo would weigh on Dream, where no Gentoo lives,
and the data have nothing to say about that: the answer comes from the
prior. The interval is now -772 g \[-1,944, 521\], 9 times as wide as
before. Linear adjustment is at its least reliable when the groups share
little (Imbens & Rubin, 2015, sec. 14.7).

The fair comparison uses the part that the islands share. Adelie
penguins live on both:

``` r

adelie_islands <- subset(dream_biscoe, species == "Adelie")
adelie_islands$island <- droplevels(adelie_islands$island)
same_species <- best_fit(
  adelie_islands, body_mass, island,
  rope = 100, seed = 1
)
same_species
#> body_mass: Dream minus Biscoe
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   -22  95% HDI [-211, 178]
#> 
#>   Dream higher with probability 42%
#>   Inside +/-100 (too small to matter): 68%
#>   Higher by more than 100: 11%
#>   Lower by more than 100: 22%
#> 
#> Biscoe: 44 rows, Dream: 56 rows. Student-t model, default priors. Another seed
#> would move the limits by about 11.
best_decide(same_species)
#> For Dream - Biscoe, practical equivalence can't be shown with this much data.
#> ℹ The 95% HDI is wider than the ROPE. It would need about 185 rows per arm at
#>   this spread; there are 44 and 56.
#> ! Undecided: no zone holds more than 95% (below 22%, inside 68%, above 11%).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast       rule  rope_lower rope_upper p_lower p_inside p_higher decision 
#>   <chr>          <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>    
#> 1 Dream - Biscoe rope        -100        100   0.216    0.677    0.106 undecided
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

Among Adelie penguins, the difference between the islands is -22 g
\[-211, 178\]: small, and not yet known well enough to decide. The
kilogram of the first fit has gone.

These data come from observation: nobody assigned the birds to an
island. Even the comparison within Adelie penguins can’t tell us why the
birds weigh what they weigh; the colonies may differ in age, in food or
in the dates of the visits. In an experiment the groups are made alike
by assigning units at random. In observational data we can only compare
groups that look alike in what we measured, and say so.

## 5. Rows that are not independent

The birds were caught in pairs, both adults of the same nest. Two birds
of one nest were caught at the same place and time and share the same
eggs, so they may resemble each other more than two birds taken at
random.
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
checks this when we tell it which rows belong together:

``` r

best_assumptions(by_sex, data = adelie, cluster = nest)
#> 7 hold, 1 needs attention, 3 for you to confirm
#> 
#> ! warn    Rows are independent: each unit appears once.
#>           Each nest has one row in each arm, so this is a paired design
#>           analysed as separate units. The variance of the difference within
#>           pairs is 0.86 times the one this fit takes.
#>           What to do: Compare within each nest: best_fit(pair = nest).
#>           See: ?best_fit, argument pair
#> ? confirm Units were assigned to the arms at random, in the planned shares.
#>           Give the planned shares as best_fit(allocation = ) to test the arm
#>           sizes against them.
#> ? confirm The arms have tails of similar weight (they share nu).
#>           Fewer than 100 rows in an arm: too few to compare the tails.
#> ? confirm Units in one arm don't change the outcomes of the other arm.
#>           Shared resources, markets or social contact between arms bias the
#>           difference (interference).
#> ✔ ok      The outcome is a measurement, not an ordinal rating.
#>           The outcome takes many values, or values that are no rating scale.
#> ✔ ok      No single value holds a large share of an arm.
#>           The most common value holds 10% of male.
#> ✔ ok      Each arm is symmetric around its center.
#>           The largest quantile skewness (0 when symmetric) is 0.14, in male.
#> ✔ ok      The arms may differ in spread.
#>           The model has a scale for each arm, so unequal spread is part of
#>           the model.
#> ✔ ok      The sampler converged.
#>           R-hat below 1.01 and bulk and tail ESS of at least 400.
#> ✔ ok      The prior on the difference is light next to the data.
#>           The prior counts as less than 1 row per arm against 73 in the
#>           smallest arm.
#> ✔ ok      The data, not the prior, decide the difference.
#>           The data dominate the prior for the difference; the prior matters
#>           for nu, which is ancillary.
```

The first warning is the one we were after. Each nest has one female and
one male, so the comparison of the sexes is a paired design: every male
has a female partner. The same check offers the fix, `pair = nest`,
which compares the two birds within each nest:

``` r

within_nests <- best_fit(
  adelie, body_mass, sex,
  pair = nest, rope = 100, seed = 1
)
#> 2 pairs have a row in only one arm and are left out.
within_nests
#> body_mass: male minus female, within pairs
#> Estimates the mean difference within pairs, as the center of the differences.
#> 
#>   680  95% HDI [580, 775]
#> 
#>   The two values of a pair correlate 0.15: the pairs are worth 1.2 times as many rows in two separate groups.
#> 
#>   male higher with probability >99%
#>   Inside +/-100 (too small to matter): <1%
#>   Higher by more than 100: >99%
#>   Lower by more than 100: <1%
#> 
#> 72 pairs. Student-t model of the differences, default priors. Another seed
#> would move the limits by about 4.5.
#> 
#> 1 note about this fit: best_notes(fit)
```

The fit uses the nests with both birds sexed and says how many it left
out. The masses of the two partners barely correlate, so pairing gains
little here: the estimate within nests is 680 g \[580, 775\], against
670 g \[567, 777\] before. When partners resemble each other, as twins
or the same person before and after do, pairing can narrow the interval
a lot.

For comparisons between species the nests are not a problem: the two
birds of a nest are a male and a female, and the same check finds no
dependence that chance doesn’t explain.

## 6. The same questions with a t test

Many readers know the t test, and best2 puts it next to the posterior:

``` r

best_frequentist(by_sex, adelie)
#> Frequentist results next to the Bayesian ones
#> A second view of the same data, not independent confirmation.
#> The Bayesian row estimates the difference in centers, the location of a
#> Student-t distribution, which are the means only if the values are symmetric.
#> 
#> male - female
#>   Bayesian, 95% HDI                    670  [567, 777]  decision: better
#>   Welch t, 95% CI                      675  [573, 776]  p < 0.001, TOST p = 1  decision: better
#>   Yuen trimmed, 95% CI                 661  [549, 772]  p < 0.001, TOST p = 1  decision: better
#> 
#> TOST p below 0.05 means the 90% CI lies inside the ROPE (Schuirmann, 1987).
```

For the sexes of Adelie penguins all the methods agree: the difference
is large and clear. Welch’s t test gives a 95% confidence interval close
to the HDI, and a p-value far below 0.05.

The two approaches answer different questions. The p-value is the
probability of data at least this far from zero if the true difference
were zero. The posterior gives the probability of each zone of the
difference given the data. With much data and a weak prior the intervals
are close, as here.

They part ways in section 2:

``` r

best_frequentist(species_fit, two_species)
#> Frequentist results next to the Bayesian ones
#> A second view of the same data, not independent confirmation.
#> The Bayesian row estimates the difference in centers, the location of a
#> Student-t distribution, which are the means only if the values are symmetric.
#> 
#> Chinstrap - Adelie
#>   Bayesian, 95% HDI                     34  [-86, 148]  decision: undecided
#>   Welch t, 95% CI                       32  [-86, 150]  p = 0.59, TOST p = 0.13  decision: undecided
#>   Yuen trimmed, 95% CI                  40  [-86, 167]  p = 0.53, TOST p = 0.18  decision: undecided
#> 
#> TOST p below 0.05 means the 90% CI lies inside the ROPE (Schuirmann, 1987).
```

Welch’s test gives a p-value well above 0.05 for Adelie and Chinstrap. A
large p-value means only that the data don’t rule out zero; it isn’t
evidence that the species weigh the same. The test that asks about
equivalence is TOST, the two one-sided tests against the ROPE
(Schuirmann, 1987). Its p-value is above 0.05 too, so it can’t show
equivalence either: the same “we don’t know yet” as the posterior. Where
the posterior adds something is in the zones: it says how much of the
probability lies inside the ROPE, here 85%, and that number moves toward
a decision as birds are added.

## What we learned

We decided what difference matters before fitting, and said where the
number came from. We read the interval and the zones: “heavier by 567 g
to 777 g” says more than “significant”. An undecided result is an answer
too, the data can’t tell yet, and a large p-value doesn’t turn it into
“the same”. Covariates helped when the groups couldn’t have caused them
and misled when the groups shared none of their values; best2 warns in
that case. Rows that belong together, such as the two birds of a nest,
need `cluster` in
[`best_assumptions()`](https://jospablo777.github.io/best2/reference/best_assumptions.md)
or `pair` in
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md).

[`vignette("best2")`](https://jospablo777.github.io/best2/articles/best2.md)
follows the same steps with an A/B test, and
[`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.md)
explains each line of the print.

## References

Gorman, K. B., Williams, T. D., & Fraser, W. R. (2014). Ecological
sexual dimorphism and environmental variability within a community of
Antarctic penguins (genus *Pygoscelis*). *PLoS ONE, 9*(3), e90081.
https://doi.org/10.1371/journal.pone.0090081

Horst, A. M., Hill, A. P., & Gorman, K. B. (2020). *palmerpenguins:
Palmer Archipelago (Antarctica) penguin data* (R package version 0.1.0).
https://doi.org/10.5281/zenodo.3960218

Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
social, and biomedical sciences: An introduction*. Cambridge University
Press. https://doi.org/10.1017/CBO9781139025751

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
https://doi.org/10.1037/a0029146

Schuirmann, D. J. (1987). A comparison of the two one-sided tests
procedure and the power approach for assessing the equivalence of
average bioavailability. *Journal of Pharmacokinetics and
Biopharmaceutics, 15*(6), 657-680. https://doi.org/10.1007/BF01068419

Schwaferts, P., & Augustin, T. (2020). *Bayesian decisions using regions
of practical equivalence (ROPE): Foundations* (Technical Report
No. 235). Department of Statistics, LMU Munich.
https://epub.ub.uni-muenchen.de/74222/
