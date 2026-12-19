#' SQL that brings only counts out of the database
#'
#' A test with millions of users doesn't need millions of rows in R.
#' `best_sql()` writes the query that aggregates a table in the database so
#' that only counts come out: for a measured outcome, each distinct value per
#' arm with its count, for [best_fit()] with `weights = n` (also with
#' `family = "count"`, where the values are counts); for conversions,
#' the successes and the trials per arm, for `best_fit(family = "binomial",
#' trials = trials)`. Rounding the outcome first (`digits`) keeps the number
#' of distinct values small; best2 fits distinct values with their counts
#' exactly, as `vignette("model")` explains.
#'
#' The query uses `SELECT`, `GROUP BY`, `COUNT`, `SUM` and `ROUND`, which
#' common databases share. Names are quoted with double quotes, the SQL
#' standard; check the dialect of your database.
#'
#' @param table Name of the table or view, quoted as given. For a table in a
#'   schema give both names, `c("sales", "orders")`.
#' @param outcome,group Names of the outcome and arm columns.
#' @param family `"student"` (default) or `"mean"` for a measured outcome,
#'   `"count"` for counts of events per unit, or `"binomial"` for a 0/1
#'   conversion column.
#' @param digits For a measured outcome, the decimal places to round to
#'   before counting, or `NULL` to count the values as they are.
#' @param where Optional SQL condition to filter rows, such as
#'   `"experiment = 'checkout-2026-12'"`.
#' @returns A character string with the query.
#' @family fitting
#' @export
#' @examples
#' cat(best_sql("events", "minutes", "arm", digits = 1))
#' cat(best_sql("events", "converted", "arm", family = "binomial"))
best_sql <- function(table,
                     outcome,
                     group,
                     family = c("student", "mean", "count", "binomial"),
                     digits = NULL,
                     where = NULL) {
  family <- rlang::arg_match(family)
  named <- is.character(table) && length(table) %in% 1:3 && all(nzchar(table))
  if (!isTRUE(named)) {
    best2_abort(
      c(
        "{.arg table} must be a name, or up to three of them.",
        "i" = "Give the schema first: {.code c(\"sales\", \"orders\")}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  for (arg in c("outcome", "group")) {
    value <- get(arg)
    if (!is.character(value) || length(value) != 1 || !nzchar(value)) {
      best2_abort(
        "{.arg {arg}} must be one name.",
        class = "best2_error_bad_argument"
      )
    }
  }
  if (!is.null(digits)) check_count(digits, "digits", min = 0)
  quote <- function(x) paste0('"', gsub('"', '""', x, fixed = TRUE), '"')
  source <- paste(quote(table), collapse = ".")
  filter <- if (is.null(where)) "" else paste0("\nWHERE ", where)
  g <- quote(group)
  y <- quote(outcome)
  if (family == "binomial") {
    return(paste0(
      "SELECT ", g, ",\n",
      "       SUM(", y, ") AS successes,\n",
      "       COUNT(*) AS trials\n",
      "FROM ", source, filter, "\n",
      "GROUP BY ", g
    ))
  }
  value <- if (is.null(digits)) y else paste0("ROUND(", y, ", ", digits, ")")
  paste0(
    "SELECT ", g, ",\n",
    "       ", value, " AS ", y, ",\n",
    "       COUNT(*) AS n\n",
    "FROM ", source, filter, "\n",
    "GROUP BY ", g, ", ", value
  )
}
