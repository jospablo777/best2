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
