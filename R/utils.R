# Shared argument checks.

check_number <- function(x, name, min = -Inf, allow_infinite = FALSE,
                         call = rlang::caller_env()) {
  is_number <- is.numeric(x) && length(x) == 1 && !is.na(x)
  if (!is_number || (!allow_infinite && is.infinite(x)) || x <= min) {
    limit <- if (is.finite(min)) paste(" greater than", min) else ""
    best2_abort(
      "{.arg {name}} must be a single number{limit}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

check_mass <- function(mass, name = "mass", call = rlang::caller_env()) {
  is_number <- is.numeric(mass) && length(mass) == 1 && !is.na(mass)
  if (!is_number || mass <= 0 || mass >= 1) {
    best2_abort(
      c(
        "{.arg {name}} must be between 0 and 1.",
        "x" = "You supplied {.val {format(mass)}}."
      ),
      class = "best2_error_mass",
      call = call
    )
  }
}

# Runs code with a fixed seed and a fixed generator, restoring the user's
# random state afterwards. The generator is set too, because parallel
# workers of future run L'Ecuyer-CMRG, under which the same seed gives other
# numbers.
with_package_seed <- function(seed, code) {
  withr::with_seed(
    seed,
    code,
    .rng_kind = "Mersenne-Twister",
    .rng_normal_kind = "Inversion",
    .rng_sample_kind = "Rejection"
  )
}

#' Kind of credible interval reported for fits
#'
#' `getOption("best2.interval")`: `"hdi"` (the default), the highest density
#' interval of Kruschke (2013), or `"eti"`, the equal-tailed interval between
#' the (1 - mass) / 2 and (1 + mass) / 2 posterior quantiles.
#' @noRd
interval_type <- function(call = rlang::caller_env()) {
  type <- getOption("best2.interval", "hdi")
  if (!(is.character(type) && length(type) == 1 && type %in% c("hdi", "eti"))) {
    best2_abort(
      c(
        "The option {.code best2.interval} must be {.val hdi} or {.val eti}.",
        "i" = "Set it with {.code options(best2.interval = \"hdi\")}."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  type
}

#' Credible interval of posterior draws, of the kind in the option
#' @noRd
posterior_interval <- function(draws, mass = 0.95, interval = interval_type()) {
  compute_interval(draws, mass, interval)
}

#' Name of the credible interval for labels: "95% HDI" or "95% ETI", or the
#' long form for legends and subtitles.
#' @noRd
interval_label <- function(mass = 0.95, interval = interval_type(),
                           long = FALSE) {
  short <- if (interval == "hdi") "HDI" else "ETI"
  if (long) {
    return(if (interval == "hdi") {
      "highest density interval (HDI)"
    } else {
      "equal-tailed interval (ETI)"
    })
  }
  paste0(format_percent(mass), " ", short)
}

# Numbers in text --------------------------------------------------------------
#
# With a decimal comma, `options(OutDec = ",")`, a comma can't part thousands or
# the ends of an interval as well: "[-0,4, 3,4]" and "1,375" have two readings.
# Intervals take a semicolon then, and thousands a space, from five digits on
# (BIPM, 2019, sec. 5.4.4).

decimal_comma <- function() {
  identical(getOption("OutDec"), ",")
}

thousands_mark <- function(x) {
  if (!decimal_comma()) {
    return(",")
  }
  if (all(abs(x) < 1e4, na.rm = TRUE)) "" else " "
}

#' Whole numbers with their thousands apart; `trim` drops the padding that
#' format() gives a vector
#' @noRd
count_text <- function(n, trim = FALSE) {
  format(n, big.mark = thousands_mark(n), trim = trim)
}

commas <- function(n) count_text(n, trim = TRUE)

#' An interval of numbers that are already text: `[-0.4, 3.4]`
#' @noRd
brackets <- function(lower, upper) {
  paste0("[", lower, if (decimal_comma()) "; " else ", ", upper, "]")
}

#' A number with `digits` significant figures, as paste() writes it, with the
#' decimal mark of the session
#' @noRd
number_text <- function(x, digits = 3) {
  text <- as.character(signif(x, digits))
  if (decimal_comma()) sub(".", ",", text, fixed = TRUE) else text
}

capitalize <- function(x) {
  paste0(toupper(substr(x, 1, 1)), substr(x, 2, nchar(x)))
}

# The columns of a classed tibble as a plain tibble, for printing.
unclass_tibble <- function(x) {
  tibble::new_tibble(
    lapply(stats::setNames(names(x), names(x)), function(n) x[[n]]),
    nrow = nrow(x)
  )
}

# posterior caps the ESS of draws that look antithetic, and says so in a
# warning that names no parameter and asks nothing of the user. The checks of
# best2 read the capped values and judge them.
quiet_capped_ess <- function(expr) {
  withCallingHandlers(expr, warning = function(w) {
    if (grepl("ESS has been capped", conditionMessage(w), fixed = TRUE)) {
      invokeRestart("muffleWarning")
    }
  })
}

# References -------------------------------------------------------------------
#
# Bureau International des Poids et Mesures. (2019). The International System of
# Units (SI) (9th ed.). https://www.bipm.org/en/publications/si-brochure
