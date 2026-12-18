#' How a test of this size can mislead
#'
#' A design analysis in the sense of Gelman and Carlin (2014): for a
#' plausible true difference and the standard error a test will have, the
#' chance that the estimate comes out significant (power), the chance that a
#' significant estimate has the wrong sign (Type S error) and how much a
#' significant estimate overstates the true difference on average (the
#' exaggeration ratio, or Type M error). Small tests of small effects are
#' the ones that mislead: below 50% power significant estimates are much too
#' large, and below 10% they are often the wrong sign (Gelman & Carlin,
#' 2014, Fig. 2).
#'
#' The true difference should come from outside the test: past experiments
#' ([best_shrink()]), or the smallest difference worth acting on. An estimate
#' from a pilot or from the test itself tends to be too large, and then the
#' analysis looks better than it is (Gelman & Carlin, 2014, p. 642).
#'
#' The calculation assumes a normal estimate with known standard error, as
#' Gelman and Carlin's `retrodesign()` with `df = Inf`. Winners chosen by
#' the Bayesian rules of [best_decide()] carry the same risk when the prior
#' is weak; [best_shrink()] corrects it across many tests.
#'
#' @section Formulas:
#' Write \eqn{D} for the true difference (taken positive; the results do not
#' depend on its sign), \eqn{s} for the standard error and \eqn{z} for the
#' \eqn{1 - \alpha/2} quantile of the standard normal, with \eqn{\Phi} and
#' \eqn{\phi} its distribution and density functions. The estimate
#' \eqn{d} is \eqn{N(D, s^2)} and is significant when \eqn{|d| > z s}
#' (Gelman & Carlin, 2014, p. 643). Then
#' \deqn{\mathrm{power} = \Phi\left(\frac{D - zs}{s}\right) +
#'   \Phi\left(\frac{-zs - D}{s}\right),}{power = Phi((D - z s) / s) +
#'   Phi((-z s - D) / s),}
#' \deqn{\mathrm{Type\ S} = \Phi\left(\frac{-zs - D}{s}\right) /
#'   \mathrm{power},}{Type S = Phi((-z s - D) / s) / power,}
#' and the exaggeration ratio is \eqn{E(|d| \mid |d| > zs) / D}{E(|d| given
#' |d| > z s) / D}, computed
#' from the moments of the truncated normal:
#' \deqn{E(|d|;\ |d| > zs) = D\,\Phi\left(\frac{D - zs}{s}\right) +
#'   s\,\phi\left(\frac{zs - D}{s}\right) - D\,\Phi\left(\frac{-zs -
#'   D}{s}\right) + s\,\phi\left(\frac{-zs - D}{s}\right).}{E(|d|; |d| >
#'   z s) = D Phi((D - z s)/s) + s phi((z s - D)/s)
#'   - D Phi((-z s - D)/s) + s phi((-z s - D)/s).}
#'
#' @param difference Plausible true difference, a nonzero number.
#' @param se Standard error of the estimate, for example
#'   `sd * sqrt(2 / n)` for `n` rows per arm.
#' @param alpha Two-sided significance level. Default 0.05.
#' @returns A tibble with `power`, `type_s` and `exaggeration`.
#' @references
#' Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing
#' type S (sign) and type M (magnitude) errors. *Perspectives on
#' Psychological Science, 9*(6), 641-651. \doi{10.1177/1745691614551642}
#' @family planning
#' @export
#' @examples
#' # A test whose standard error is as large as the true difference.
#' best_design(difference = 0.1, se = 0.1)
#' # The same difference with four times the rows per arm.
#' best_design(difference = 0.1, se = 0.05)
best_design <- function(difference, se, alpha = 0.05) {
  check_number(difference, "difference")
  if (difference == 0) {
    best2_abort(
      c(
        "{.arg difference} must not be 0.",
        "i" = "Type S and Type M errors are defined for a true difference
               that is not zero."
      ),
      class = "best2_error_bad_argument"
    )
  }
  check_number(se, "se", min = 0)
  check_mass(alpha, "alpha")
  # Work with a positive difference; the errors are symmetric in its sign.
  d <- abs(difference)
  z <- stats::qnorm(1 - alpha / 2)
  cut <- z * se
  # The estimate is N(d, se^2): significant above +cut or below -cut
  # (Gelman & Carlin, 2014, p. 643).
  above <- stats::pnorm((d - cut) / se)
  below <- stats::pnorm((-cut - d) / se)
  power <- above + below
  # E[|estimate| ; significant], from the truncated normal moments.
  upper_tail <- d * above + se * stats::dnorm((cut - d) / se)
  lower_tail <- -d * below + se * stats::dnorm((-cut - d) / se)
  tibble::tibble(
    power = power,
    type_s = below / power,
    exaggeration = (upper_tail + lower_tail) / (power * d)
  )
}
