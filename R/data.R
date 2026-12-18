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
