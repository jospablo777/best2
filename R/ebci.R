# Robust empirical Bayes confidence intervals of Armstrong, Kolesar &
# Plagborg-Moller (2022), described by Koenker & Gu (2026, sec. 11.2). The
# shrunken estimate mu + w (x - mu), w = mu2 / (mu2 + se^2), has bias
# b = (1 - 1 / w) (theta - mu) / se in units of its standard deviation w se.
# The interval estimate +/- chi w se misses theta with probability
# r(b, chi) = P(|Z - b| > chi). Over all distributions of theta with second
# moment mu2 around mu, E b^2 = se^2 / mu2, and the largest average
# non-coverage is the least concave majorant of t -> r(sqrt(t), chi)
# evaluated at that moment. The critical value makes it alpha. Only the
# second moment is constrained here (no kurtosis constraint), which gives
# the longer, more conservative intervals.

#' Non-coverage of the interval for a normalized bias of sqrt(t)
#' @noRd
ebci_miss <- function(t, chi) {
  s <- sqrt(t)
  stats::pnorm(-chi - s) + stats::pnorm(-chi + s)
}

#' Largest average non-coverage over biases with E b^2 = m2
#'
#' The least concave majorant of the non-coverage as a function of t = b^2:
#' a straight line from t = 0 to the point of tangency t0, then the curve.
#' t0 is where the slope of the chord from t = 0 is largest.
#' @noRd
ebci_worst_miss <- function(m2, chi) {
  base <- ebci_miss(0, chi)
  chord <- function(s) (ebci_miss(s^2, chi) - base) / s^2
  s0 <- stats::optimize(chord, c(1e-6, chi + 30), maximum = TRUE)$maximum
  t0 <- s0^2
  if (m2 >= t0) {
    return(ebci_miss(m2, chi))
  }
  base + m2 * (ebci_miss(t0, chi) - base) / t0
}

#' Critical value of the robust interval for a normalized second moment m2
#' @noRd
ebci_critical <- function(m2, alpha = 0.05) {
  z <- stats::qnorm(1 - alpha / 2)
  if (m2 <= 0) {
    return(z)
  }
  stats::uniroot(
    function(chi) ebci_worst_miss(m2, chi) - alpha,
    c(z, z + 2 * sqrt(m2) + 10),
    tol = 1e-10
  )$root
}

#' Robust intervals for estimates shrunk toward their mean
#'
#' The center mu is the mean of the estimates and the second moment
#' mu2 = mean((x - mu)^2 - se^2), as in the default of the ebci package
#' (Kolesar, 2021), floored at 1e-8 times the mean squared standard error so
#' that the shrinkage stays defined.
#' @noRd
ebci_intervals <- function(x, se, alpha = 0.05) {
  mu <- mean(x)
  mu2 <- max(mean((x - mu)^2 - se^2), 1e-8 * mean(se^2))
  w <- mu2 / (mu2 + se^2)
  center <- mu + w * (x - mu)
  chi <- vapply(se^2 / mu2, ebci_critical, numeric(1), alpha = alpha)
  half <- chi * w * se
  tibble::tibble(
    center = center, lower = center - half, upper = center + half,
    shrinkage = w, critical = chi
  )
}

# References ----------------------------------------------------------------
#
# Armstrong, T. B., Kolesar, M., & Plagborg-Moller, M. (2022). Robust
# empirical Bayes confidence intervals. Econometrica, 90(6), 2567-2602.
# https://doi.org/10.3982/ECTA18597
#
# Koenker, R., & Gu, J. (2026). Empirical Bayes: Some tools, rules and duals.
# Cambridge University Press.
#
# Kolesar, M. (2021). ebci: Robust empirical Bayes confidence intervals (R
# package version 1.0.0). https://CRAN.R-project.org/package=ebci
