#' One row per unit from event data
#'
#' The model of [best_fit()] treats each row as an independent observation,
#' which holds only for the unit that was randomized, usually the user.
#' Data logged per session, per page view or per order have many rows per
#' user, and treating them as independent understates the uncertainty.
#' `best_aggregate()` sums each outcome over each unit's rows and counts the
#' rows, so every unit becomes one row. Analyse a per-unit total, such as
#' revenue per user, with [best_fit()]; analyse a ratio over events, such
#' as revenue per session, with [best_ratio()], giving it the summed
#' outcome and the count of rows (Deng et al., 2018, sec. 3). A summed
#' count of events, such as errors, goes to `best_fit(family = "count",
#' exposure = rows)`, which compares events per session.
#'
#' A unit found in more than one arm is an error: its assignment changed,
#' and its rows can't be given to either arm. [best_check_data()] finds
#' such units first.
#'
#' @param data A data frame with one row per event.
#' @param unit Column with the identifier of the randomized unit.
#' @param group Column with the arm of each row.
#' @param ... Numeric columns to sum per unit, as a tidy selection.
#' @param rows Name of the column that counts each unit's rows. Default
#'   `"rows"`.
#' @returns A tibble with one row per unit: the unit, its arm, the count of
#'   rows, and the sum of each selected column.
#' @references
#' Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
#' metric analytics: A practical guide with novel ideas. In *Proceedings of
#' the 24th ACM SIGKDD International Conference on Knowledge Discovery &
#' Data Mining* (pp. 233-242). \doi{10.1145/3219819.3219919}
#' @family checks
#' @export
#' @examples
#' sessions <- data.frame(
#'   user = c(1, 1, 2, 3, 3, 3),
#'   arm = c("old", "old", "new", "old", "old", "old"),
#'   revenue = c(0, 12, 5, 0, 0, 30)
#' )
#' users <- best_aggregate(sessions, user, arm, revenue)
#' users
#' # Revenue per session, with the session count as the denominator:
#' # best_ratio(users, revenue, rows, arm)
best_aggregate <- function(data, unit, group, ..., rows = "rows") {
  check_data_frame(data)
  unit <- one_column(data, rlang::enquo(unit), "unit")
  group <- one_column(data, rlang::enquo(group), "group")
  outcomes <- columns_of(data, rlang::quo(c(!!!rlang::enquos(...))), "...",
    several = TRUE
  )
  outcomes <- setdiff(outcomes, c(unit, group))
  if (length(outcomes) == 0) {
    best2_abort(
      "Select one or more numeric columns to sum, after {.arg group}.",
      class = "best2_error_bad_argument"
    )
  }
  for (column in outcomes) {
    if (!is.numeric(data[[column]])) {
      best2_abort(
        "{.var {column}} must be numeric to be summed.",
        class = "best2_error_outcome_type"
      )
    }
  }
  bad_name <- !is.character(rows) || length(rows) != 1 ||
    rows %in% c(unit, group, outcomes)
  if (bad_name) {
    best2_abort(
      "{.arg rows} must be a new column name.",
      class = "best2_error_bad_argument"
    )
  }
  units <- data[[unit]]
  arm <- data[[group]]
  if (anyNA(units) || anyNA(arm)) {
    best2_abort(
      c(
        "{sum(is.na(units) | is.na(arm))} row{?s} ha{?s/ve} no
         {.var {unit}} or no {.var {group}}.",
        "i" = "A row without its unit can't be added to anyone. Drop these
               rows, and check first that every arm lost the same share."
      ),
      class = "best2_error_missing_values"
    )
  }
  # Units in order of appearance. Integer codes keep this fast with millions of
  # rows, and the identifiers are copied, never turned into text.
  known <- unique(units)
  key <- match(units, known)
  first <- match(seq_along(known), key)
  mixed <- which(arm != arm[first][key])
  if (length(mixed) > 0) {
    crossing <- unique(units[mixed])
    best2_abort(
      c(
        "{length(crossing)} unit{?s} {?is/are} in more than one arm, for
         example {.val {as.character(utils::head(crossing, 3))}}.",
        "i" = "Their assignment changed; drop them or find why first, with
               {.fn best_check_data}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  out <- tibble::tibble(
    unit = known, group = arm[first],
    rows = as.numeric(tabulate(key, length(known)))
  )
  names(out) <- c(unit, group, rows)
  sums <- rowsum(as.matrix(data[outcomes]), key, reorder = FALSE)
  for (column in outcomes) {
    out[[column]] <- as.numeric(sums[, column])
  }
  out
}
