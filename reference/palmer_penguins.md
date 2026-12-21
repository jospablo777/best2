# Palmer penguins with their nests

Size and sex of 344 adult penguins of three species, measured on three
islands of the Palmer Archipelago, Antarctica, from 2007 to 2009
(Gorman, Williams & Fraser, 2014). The birds were sampled in pairs: each
nest gives two adults, most often a female and a male. Used in
[`vignette("penguins")`](https://jospablo777.github.io/best2/articles/penguins.md).

## Usage

``` r
palmer_penguins
```

## Format

A tibble with 344 rows and 9 columns:

- species:

  Factor: `Adelie`, `Chinstrap` or `Gentoo`.

- island:

  Factor: `Biscoe`, `Dream` or `Torgersen`.

- sex:

  Factor: `female` or `male`; missing for 11 birds.

- body_mass:

  Body mass, in grams; missing for 2 birds.

- flipper_len:

  Flipper length, in millimetres.

- bill_len:

  Bill length, in millimetres.

- bill_dep:

  Bill depth, in millimetres.

- year:

  Season of the study: 2007, 2008 or 2009.

- nest:

  The nest: season, island and the nest number of the study. Each nest
  has two rows.

## Source

Horst, A. M., Hill, A. P., & Gorman, K. B. (2020). *palmerpenguins:
Palmer Archipelago (Antarctica) penguin data* (R package version 0.1.0).
[doi:10.5281/zenodo.3960218](https://doi.org/10.5281/zenodo.3960218) .
The script is `data-raw/palmer_penguins.R` in the source repository.

## Details

The first eight columns are
[`datasets::penguins`](https://rdrr.io/r/datasets/penguins.html), in
base R from version 4.5 on; `nest` comes from the column `Individual ID`
of [`datasets::penguins_raw`](https://rdrr.io/r/datasets/penguins.html).
The data are in the public domain (CC0).

## References

Gorman, K. B., Williams, T. D., & Fraser, W. R. (2014). Ecological
sexual dimorphism and environmental variability within a community of
Antarctic penguins (genus *Pygoscelis*). *PLoS ONE, 9*(3), e90081.
[doi:10.1371/journal.pone.0090081](https://doi.org/10.1371/journal.pone.0090081)

## Examples

``` r
table(palmer_penguins$species, palmer_penguins$island)
#>            
#>             Biscoe Dream Torgersen
#>   Adelie        44    56        52
#>   Chinstrap      0    68         0
#>   Gentoo       124     0         0
```
