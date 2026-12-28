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
  paste0(format_level(mass), " ", short)
}

# Numbers in text --------------------------------------------------------------
#
# With a decimal comma, `options(OutDec = ",")`, a comma can't part thousands or
# the ends of an interval as well: "[-0,4, 3,4]" and "1,375" have two readings.
# Intervals take a semicolon then, and thousands a space, from five digits on
# (BIPM, 2019, sec. 5.4.4). format(), paste() and formatC() follow the option,
# also in as.character(), so a number never travels as text and back. sprintf()
# always writes a point: fixed_text() takes its place.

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

#' The numbers of an axis, written as those of the title
#'
#' format() turns 100000 into 1e+05 when that is shorter. Up to 15 digits these
#' stay whole, with their thousands apart; tiny numbers keep the exponent.
#' @noRd
axis_number <- function(x) {
  shown <- abs(x[is.finite(x)])
  large <- length(shown) > 0 && max(shown) >= 1000 && max(shown) < 1e15
  text <- if (large) {
    format(x,
      big.mark = thousands_mark(x), scientific = FALSE, trim = TRUE,
      justify = "left"
    )
  } else {
    format(x, trim = TRUE, justify = "left")
  }
  text[is.na(x)] <- NA
  text
}

#' What parts the numbers of a list, such as the ends of an interval or the
#' parameters of a prior
#' @noRd
list_mark <- function() {
  if (decimal_comma()) "; " else ", "
}

#' An interval of numbers that are already text: `[-0.4, 3.4]`
#' @noRd
brackets <- function(lower, upper) {
  paste0("[", lower, list_mark(), upper, "]")
}

#' A number with a fixed count of decimals and the decimal mark of the session
#' @noRd
fixed_text <- function(x, digits, sign = FALSE) {
  if (length(x) == 0) {
    return(character())
  }
  text <- formatC(as.vector(x),
    format = "f", digits = digits, flag = if (sign) "+" else ""
  )
  ifelse(is.na(x), "NA", text)
}

#' A sentence that has numbers in it, with the decimal mark of the session
#' @noRd
decimal_text <- function(text) {
  if (!decimal_comma()) {
    return(text)
  }
  gsub("([0-9])[.]([0-9])", "\\1,\\2", text)
}

#' A number with `digits` significant figures, as paste() writes it, with the
#' decimal mark of the session
#' @noRd
number_text <- function(x, digits = 3) {
  text <- as.character(signif(x, digits))
  if (decimal_comma()) sub(".", ",", text, fixed = TRUE) else text
}

format_percent <- function(p) {
  ifelse(
    p < 0.01, "<1%",
    ifelse(p > 0.99, ">99%", paste0(round(100 * p), "%"))
  )
}

#' A level that somebody chose, such as 95%, 97.5% or 99.99%, as it was given
#'
#' Three significant figures of its distance to 0% or 100%, whichever is
#' nearer, so that no level is printed as another one.
#' @noRd
format_level <- function(p) {
  vapply(p, function(one) {
    side <- signif(100 * min(one, 1 - one), 3)
    shown <- if (one > 0.5) 100 - side else side
    paste0(format(round(shown, 10), digits = 12), "%")
  }, character(1))
}

#' A probability next to the limit that judges it
#'
#' It takes as many digits as it needs to fall on its side of the limit: 0.946
#' is 94.6% when a zone needs 95%, and 95% anywhere else.
#' @noRd
format_beside <- function(p, limit) {
  one <- function(p, limit) {
    if (is.na(p)) {
      return("NA")
    }
    side <- sign(round(p - limit, 10))
    # Beyond 1% and 99% with the limit there too, "<1%" says nothing.
    digits <- if (max(p, limit) < 0.01 || min(p, limit) > 0.99) 1 else 0
    while (digits < 8 && sign(round(100 * p, digits) - 100 * limit) != side) {
      digits <- digits + 1
    }
    if (digits == 0) {
      return(format_percent(p))
    }
    end <- 10^-digits
    if (100 * p < end / 2) {
      return(paste0("<", number_text(end), "%"))
    }
    if (100 * p > 100 - end / 2) {
      return(paste0(">", format(100 - end), "%"))
    }
    paste0(formatC(100 * p, format = "f", digits = digits), "%")
  }
  unlist(Map(one, p, limit), use.names = FALSE)
}

#' A share that was counted, where none and all are exact, next to its limit if
#' it has one
#' @noRd
format_share <- function(p, limit = NULL) {
  shown <- if (is.null(limit)) format_percent(p) else format_beside(p, limit)
  ifelse(p == 0, "0%", ifelse(p == 1, "100%", shown))
}

#' A probability on the scale from 0 to 1, for metrics that never reach the ends
#' @noRd
format_unit <- function(p, digits = 3) {
  end <- 10^-digits
  ifelse(
    p < end, paste0("<", number_text(end)),
    ifelse(
      p > 1 - end, paste0(">", number_text(1 - end)),
      number_text(p, digits)
    )
  )
}

#' The singular or the plural of a word for a count
#' @noRd
plural <- function(n, one, many = paste0(one, "s")) {
  if (n == 1) one else many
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

# Tables of results -----------------------------------------------------------

# A table of results is a tibble whose print method writes a text from its
# columns. It keeps its shape, so that print() can tell when it was changed.
result_table <- function(x, class) {
  attr(x, "shape") <- list(columns = names(x), rows = nrow(x))
  class(x) <- c(class, class(x))
  x
}

# Whether the text of a table still describes it. After select(), mutate(),
# count() or bind_rows() the table prints as a plain tibble, with the columns
# that it has. `some_rows = TRUE` is for the texts that speak of each row
# alone, which hold after filter().
is_whole <- function(x, some_rows = FALSE) {
  shape <- attr(x, "shape", exact = TRUE)
  if (is.null(shape)) {
    return(TRUE)
  }
  rows <- if (some_rows && nrow(x) > 0) {
    nrow(x) <= shape$rows
  } else {
    nrow(x) == shape$rows
  }
  rows && setequal(names(x), shape$columns)
}

# References -------------------------------------------------------------------
#
# Bureau International des Poids et Mesures. (2019). The International System of
# Units (SI) (9th ed.). https://www.bipm.org/en/publications/si-brochure
