#' Smart drug example
#'
#' Fictitious IQ scores of 47 people who took a drug and 42 who took a placebo,
#' used in Kruschke (2013).
#'
#' @references
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#' @format A data frame with 89 rows and 2 columns:
#' \describe{
#'   \item{group}{Factor with levels `placebo` and `drug`.}
#'   \item{iq}{IQ score.}
#' }
#' @source Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#'   *Journal of Experimental Psychology: General, 142*(2), 573-603.
#'   \doi{10.1037/a0029146}
"smart_drug"

#' Checkout times in an A/B test
#'
#' Simulated data from an A/B test of a new checkout page, with 800 users in
#' each arm. Checkout times are right-skewed and include a few very slow
#' sessions, as real timing data do.
#'
#' @format A tibble with 1,600 rows and 3 columns:
#' \describe{
#'   \item{arm}{Factor with levels `old` (reference) and `new`.}
#'   \item{minutes}{Time to complete checkout, in minutes.}
#'   \item{minutes_before}{The same user's checkout time in the week before
#'     the test, a covariate measured before assignment.}
#' }
#' @source Simulated; the script is `data-raw/checkout.R` in the source
#'   repository. The new page shortens the typical time by about 0.4 minutes.
#' @examples
#' \donttest{
#' fit <- best_fit(checkout, minutes, arm, rope = 0.25, better = "lower")
#' fit
#' }
"checkout"

#' Palmer penguins with their nests
#'
#' Size and sex of 344 adult penguins of three species, measured on three
#' islands of the Palmer Archipelago, Antarctica, from 2007 to 2009 (Gorman,
#' Williams & Fraser, 2014). The birds were sampled in pairs: each nest gives
#' two adults, most often a female and a male. Used in `vignette("penguins")`.
#'
#' @format A tibble with 344 rows and 9 columns:
#' \describe{
#'   \item{species}{Factor: `Adelie`, `Chinstrap` or `Gentoo`.}
#'   \item{island}{Factor: `Biscoe`, `Dream` or `Torgersen`.}
#'   \item{sex}{Factor: `female` or `male`; missing for 11 birds.}
#'   \item{body_mass}{Body mass, in grams; missing for 2 birds.}
#'   \item{flipper_len}{Flipper length, in millimetres.}
#'   \item{bill_len}{Bill length, in millimetres.}
#'   \item{bill_dep}{Bill depth, in millimetres.}
#'   \item{year}{Season of the study: 2007, 2008 or 2009.}
#'   \item{nest}{The nest: season, island and the nest number of the study.
#'     Each nest has two rows.}
#' }
#' @details The first eight columns are `datasets::penguins`, in base R from
#'   version 4.5 on; `nest` comes from the column `Individual ID` of
#'   `datasets::penguins_raw`. The data are in the public domain (CC0).
#' @source Horst, A. M., Hill, A. P., & Gorman, K. B. (2020). *palmerpenguins:
#'   Palmer Archipelago (Antarctica) penguin data* (R package version 0.1.0).
#'   \doi{10.5281/zenodo.3960218}. The script is `data-raw/palmer_penguins.R`
#'   in the source repository.
#' @references
#' Gorman, K. B., Williams, T. D., & Fraser, W. R. (2014). Ecological sexual
#' dimorphism and environmental variability within a community of Antarctic
#' penguins (genus *Pygoscelis*). *PLoS ONE, 9*(3), e90081.
#' \doi{10.1371/journal.pone.0090081}
#' @examples
#' table(palmer_penguins$species, palmer_penguins$island)
"palmer_penguins"
