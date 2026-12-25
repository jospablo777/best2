# The arguments that take columns of the data, read by tidyselect. People write
# calculations there, such as log(y) or clicks / views, formulas as in t.test(),
# and data$y. tidyselect fails on most of them with a message about something
# else, and it reads x / y as "x without y", so they are caught here.

#' Names of the columns that an argument selects
#'
#' `several` is for the arguments that take more than one column.
#' @noRd
columns_of <- function(data, quo, arg, several = FALSE,
                       call = rlang::caller_env()) {
  expr <- rlang::quo_squash(quo)
  parts <- selection_parts(expr)
  for (part in parts) {
    if (rlang::is_call(part, "~")) {
      abort_formula(part, data, arg, several, call)
    }
    if (rlang::is_call(part, "/")) {
      abort_calculation(part, data, arg, several, call)
    }
    if (holds_rows(part, data, rlang::quo_get_env(quo))) {
      abort_extract(part, data, arg, several, call)
    }
  }
  tryCatch(
    names(tidyselect::eval_select(
      quo, data,
      allow_rename = FALSE, error_call = call
    )),
    error = function(cnd) {
      abort_missing_column(cnd, parts, data, call)
      for (part in parts) {
        abort_calculation(part, data, arg, several, call)
      }
      rlang::cnd_signal(cnd)
    }
  )
}

#' The name of the one column that an argument selects
#' @noRd
select_column <- function(data, column, arg, call = rlang::caller_env()) {
  check_given(column, arg, call)
  name <- columns_of(data, column, arg, call = call)
  if (length(name) != 1) {
    best2_abort(
      c(
        "{.arg {arg}} must select one column.",
        "x" = "It selects {length(name)}."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  name
}

#' One column, or none for an argument whose default is `NULL`
#' @noRd
one_column <- function(data, quo, name, optional = FALSE,
                       call = rlang::caller_env()) {
  if (optional && rlang::quo_is_null(quo)) {
    return(NULL)
  }
  select_column(data, quo, name, call = call)
}

#' Name of a column for a plan, which is written before the data exist
#' @noRd
planned_column <- function(quo, arg, call = rlang::caller_env()) {
  check_given(quo, arg, call)
  expr <- rlang::quo_squash(quo)
  if (is.symbol(expr) || rlang::is_string(expr)) {
    return(rlang::as_string(expr))
  }
  best2_abort(
    c(
      "{.arg {arg}} must be the name of a column.",
      "x" = "{.code {code_text(expr)}} isn't a name.",
      "i" = "The data of the test must hold that column."
    ),
    class = "best2_error_bad_argument",
    call = call
  )
}

check_given <- function(quo, arg, call) {
  if (rlang::quo_is_missing(quo)) {
    best2_abort(
      "{.arg {arg}} is missing, with no default.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

# The parts of a selection, through the operators that join selections. A minus
# between two parts is a subtraction.
selection_parts <- function(expr) {
  joins <- rlang::is_call(expr, c("c", "(", "!", "&", "|", ":")) ||
    rlang::is_call(expr, "-", n = 1)
  if (!joins) {
    return(list(expr))
  }
  # c(x, ) ends with an empty argument.
  inner <- Filter(\(x) !rlang::is_missing(x), as.list(expr)[-1])
  do.call(c, c(list(list()), lapply(unname(inner), selection_parts)))
}

# TRUE for data$y: a vector with one value per row, which selects nothing. A
# vector of names, such as settings$covariates, is a selection.
holds_rows <- function(expr, data, env) {
  if (!rlang::is_call(expr, c("$", "[["), n = 2)) {
    return(FALSE)
  }
  value <- tryCatch(rlang::eval_bare(expr, env), error = function(cnd) NULL)
  length(value) == nrow(data) && !all(value %in% names(data))
}

code_text <- function(expr) {
  paste(rlang::expr_deparse(expr, width = Inf), collapse = " ")
}

what_it_takes <- function(several) {
  if (several) "columns of {.arg data}" else "a column of {.arg data}"
}

abort_formula <- function(expr, data, arg, several, call) {
  shown <- code_text(expr)
  used <- intersect(all.vars(expr), names(data))
  both <- arg == "outcome" && length(expr) == 3 && length(used) == 2
  hint <- if (both) {
    "Give the outcome and the group as two arguments, {.code {used[1]}} and
     {.code {used[2]}}?"
  } else if (length(used) == 1) {
    "Write {.code {used}}?"
  } else if (length(used) > 1 && several) {
    "Write {.code c({paste(used, collapse = ', ')})}?"
  }
  best2_abort(
    c(
      paste0(
        "{.arg {arg}} must be ", what_it_takes(several),
        ", and {.code {shown}} is a formula."
      ),
      "i" = hint
    ),
    class = "best2_error_bad_argument",
    call = call
  )
}

abort_extract <- function(expr, data, arg, several, call) {
  shown <- code_text(expr)
  name <- tryCatch(rlang::as_string(expr[[3]]), error = function(cnd) "")
  best2_abort(
    c(
      paste0(
        "{.arg {arg}} must be ", what_it_takes(several), ", by ",
        if (several) "their names." else "its name."
      ),
      "i" = if (name %in% names(data)) {
        "Write {.code {name}} in place of {.code {shown}}?"
      } else {
        "Add {.code {shown}} to {.arg data} and give its new name?"
      }
    ),
    class = "best2_error_bad_argument",
    call = call
  )
}

# Returns for an expression that calculates nothing from the columns.
abort_calculation <- function(expr, data, arg, several, call) {
  used <- intersect(all.vars(expr), names(data))
  if (!is.call(expr) || length(used) == 0 || is_helper(expr)) {
    return(invisible())
  }
  shown <- code_text(expr)
  new <- name_of_calculation(shown, names(data))
  # The way to write several covariates in a formula.
  is_list <- several && setequal(all.names(expr), c("+", used))
  best2_abort(
    c(
      paste0(
        "{.arg {arg}} must be ", what_it_takes(several),
        ", and {.code {shown}} is a calculation."
      ),
      "i" = if (is_list) {
        "Write {.code c({paste(used, collapse = ', ')})}?"
      } else {
        "Add it to the data first, with
         {.code dplyr::mutate(data, {new} = {shown})}?"
      }
    ),
    class = "best2_error_bad_argument",
    call = call
  )
}

is_helper <- function(expr) {
  helpers <- c(
    "all_of", "any_of", "contains", "ends_with", "everything", "last_col",
    "matches", "num_range", "one_of", "starts_with", "where"
  )
  rlang::is_call(expr, c(helpers, "if")) ||
    rlang::is_call(expr, helpers, ns = c("tidyselect", "dplyr"))
}

# log(Ozone) gives log_Ozone, and status == 2 gives status_2.
name_of_calculation <- function(text, taken) {
  name <- gsub("^_+|_+$", "", gsub("[^[:alnum:]]+", "_", text))
  if (!grepl("^[[:alpha:]]", name) || nchar(name) > 30 || name %in% taken) {
    return("new_column")
  }
  name
}

# Returns for the errors that have another reason.
abort_missing_column <- function(cnd, parts, data, call) {
  names <- vapply(Filter(is.symbol, parts), as.character, character(1))
  unknown <- setdiff(names, names(data))
  inner <- if (is.null(cnd$parent)) cnd else cnd$parent
  if (inherits(inner, "vctrs_error_subscript_oob")) {
    unknown <- if (is.character(inner$i)) {
      setdiff(inner$i, names(data))
    } else {
      # A position, such as 9 in data with three columns.
      paste(vapply(parts, code_text, character(1)), collapse = ", ")
    }
  }
  if (length(unknown) == 0) {
    return(invisible())
  }
  best2_abort(
    c(
      "{cli::qty(unknown)}Column{?s} {.var {unknown}} {?doesn't/don't} exist.",
      "i" = "Columns in {.arg data}: {.var {names(data)}}."
    ),
    class = "best2_error_missing_column",
    call = call
  )
}
