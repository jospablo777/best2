#' Predict a long-term outcome from short-term ones
#'
#' Some effects only show after months, such as retention or revenue over a
#' year, and a test can't wait that long. A surrogate index combines
#' short-term outcomes that predict the long-term one (Athey et al., 2019):
#' `best_surrogate_index()` learns how the short-term outcomes predict the
#' long-term one in historical data, where both were observed, and gives the
#' prediction for each unit of a new test. Fit it like any outcome with
#' [best_fit()]: the difference between the arms is the estimated effect on
#' the long-term outcome.
#'
#' Two assumptions carry the estimate. The change must act on the
#' long-term outcome only through the short-term ones (surrogacy), and the
#' link between them must be the same in the historical data and in the
#' test (comparability). Neither can be checked from the test alone; a
#' test that runs long enough on part of the traffic can check them later.
#' The index explains only part of the long-term outcome, given by the
#' \eqn{R^2}{R^2} of the historical fit, and a weak index warns.
#'
#' @section Formulas:
#' With long-term outcome \eqn{Y} and short-term outcomes \eqn{S} in the
#' historical data, least squares gives \eqn{\hat E[Y \mid S] = \hat\beta_0
#' + S^\top \hat\beta}{E[Y | S] = b0 + S'b}. For each unit \eqn{i} of the
#' test, the index is \eqn{\hat E[Y \mid S_i]}{E[Y | S_i]}, and its
#' difference between the arms estimates the effect on \eqn{Y} under the
#' two assumptions above (Athey et al., 2019).
#'
#' @param history A data frame where the long-term and the short-term
#'   outcomes were both observed, such as users from before the test.
#' @param data The data of the test, with the short-term outcomes.
#' @param long_term Name of the long-term outcome in `history`.
#' @param surrogates Names of the short-term outcomes, present in both data
#'   frames.
#' @param name Name of the new column. Default `"surrogate_index"`.
#' @returns `data` with the index as a new column. The attribute `r2` is the
#'   share of the long-term outcome's variance the surrogates explain in
#'   `history`.
#' @references
#' Athey, S., Chetty, R., Imbens, G. W., & Kang, H. (2019). *The surrogate
#' index: Combining short-term proxies to estimate long-term treatment
#' effects more rapidly and precisely* (Working Paper 26463). National
#' Bureau of Economic Research. \doi{10.3386/w26463}
#' @family fitting
#' @export
#' @examples
#' set.seed(1)
#' history <- data.frame(week1 = rnorm(2000), week2 = rnorm(2000))
#' history$year <- 3 + 2 * history$week1 + history$week2 + rnorm(2000)
#' test <- data.frame(
#'   arm = rep(c("old", "new"), each = 500),
#'   week1 = rnorm(1000, rep(c(0, 0.1), each = 500)),
#'   week2 = rnorm(1000)
#' )
#' test <- best_surrogate_index(history, test, "year", c("week1", "week2"))
#' attr(test, "r2")
#' head(test)
best_surrogate_index <- function(history,
                                 data,
                                 long_term,
                                 surrogates,
                                 name = "surrogate_index") {
  check_data_frame(history)
  check_data_frame(data)
  ok <- is.character(long_term) && length(long_term) == 1 &&
    long_term %in% names(history)
  if (!ok) {
    best2_abort(
      "{.arg long_term} must name one column of {.arg history}.",
      class = "best2_error_missing_column"
    )
  }
  missing <- c(
    setdiff(surrogates, names(history)), setdiff(surrogates, names(data))
  )
  bad_names <- !is.character(surrogates) || length(surrogates) == 0 ||
    length(missing) > 0
  if (bad_names) {
    best2_abort(
      c(
        "{.arg surrogates} must name columns in both {.arg history} and
         {.arg data}.",
        if (length(missing) > 0) c("x" = "Missing: {.val {unique(missing)}}.")
      ),
      class = "best2_error_missing_column"
    )
  }
  columns <- c(long_term, surrogates)
  for (column in columns) {
    check_outcome(history[[column]], column)
  }
  for (column in surrogates) {
    check_outcome(data[[column]], column)
  }
  x_history <- cbind(1, as.matrix(history[surrogates]))
  fit <- stats::lm.fit(x_history, history[[long_term]])
  if (anyNA(fit$coefficients)) {
    best2_abort(
      "The surrogates are collinear in {.arg history}; drop one of them.",
      class = "best2_error_bad_argument"
    )
  }
  y <- history[[long_term]]
  r2 <- 1 - sum(fit$residuals^2) / sum((y - mean(y))^2)
  if (r2 < 0.3) {
    best2_warn(
      c(
        "The surrogates explain {format_percent(r2)} of {.var {long_term}}
         in {.arg history}.",
        "i" = "An index this weak carries only that part of an effect on
               the long-term outcome."
      ),
      class = "best2_warning_weak_surrogate"
    )
  }
  x_test <- cbind(1, as.matrix(data[surrogates]))
  data[[name]] <- drop(x_test %*% fit$coefficients)
  attr(data, "r2") <- r2
  data
}
