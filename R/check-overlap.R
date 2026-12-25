#' Check whether two concurrent tests interact
#'
#' Users usually take part in several tests at once. When the effect of one
#' test depends on the arm a user has in another (a new checkout button and
#' a new price shown together, for example), each test's result holds only
#' for the mix of the other test's arms it ran with. `best_check_overlap()`
#' takes the users in both tests, with their arm in each, and estimates the
#' interaction: how much the effect of the first test changes between the
#' arms of the second.
#'
#' The estimate comes from least squares of the outcome on both assignments
#' and their product, with HC2 standard errors (MacKinnon & White, 1985),
#' which allow each of the four groups its own variance. Two independent
#' randomizations make the four groups comparable, so the interaction is
#' the difference of two differences in means.
#'
#' @section Formulas:
#' With \eqn{\bar y_{ab}}{ybar_ab} the mean outcome of the users in arm
#' \eqn{a} of the first test and arm \eqn{b} of the second (0 for the
#' reference),
#' \deqn{\hat\gamma = (\bar y_{11} - \bar y_{01}) - (\bar y_{10} - \bar
#'   y_{00}),}{gamma = (ybar_11 - ybar_01) - (ybar_10 - ybar_00),}
#' the coefficient of the product in the regression, with its HC2 standard
#' error and a normal test against zero.
#'
#' @param data A data frame with one row per user in both tests.
#' @param outcome Numeric column with the outcome.
#' @param first,second Columns with each user's arm in the two tests, each
#'   with two arms; the first level, or the first value in sorted order, is
#'   the reference.
#' @param alpha Level of the test. Default 0.01, since a program with many
#'   pairs of tests checks many interactions.
#' @returns A tibble of class `best2_overlap` with the effect of the first
#'   test in each arm of the second, the `interaction` with its standard
#'   error, interval and p-value, and `interacts`.
#' @references
#' MacKinnon, J. G., & White, H. (1985). Some heteroskedasticity-consistent
#' covariance matrix estimators with improved finite sample properties.
#' *Journal of Econometrics, 29*(3), 305-325.
#' \doi{10.1016/0304-4076(85)90158-7}
#' @family checks
#' @export
#' @examples
#' set.seed(1)
#' users <- data.frame(
#'   button = sample(c("old", "new"), 4000, replace = TRUE),
#'   price = sample(c("old", "new"), 4000, replace = TRUE)
#' )
#' # The new button helps more with the new price
#' users$spend <- 10 + 0.5 * (users$button == "new") +
#'   0.8 * (users$button == "new" & users$price == "new") + rnorm(4000, 0, 3)
#' best_check_overlap(users, spend, button, price)
best_check_overlap <- function(data, outcome, first, second, alpha = 0.01) {
  check_data_frame(data)
  check_mass(alpha, "alpha")
  outcome <- one_column(data, rlang::enquo(outcome), "outcome")
  first <- one_column(data, rlang::enquo(first), "first")
  second <- one_column(data, rlang::enquo(second), "second")
  y <- data[[outcome]]
  check_outcome(y, outcome)
  two_arms <- function(column) {
    g <- data[[column]]
    arms <- if (is.factor(g)) levels(droplevels(g)) else sort(unique(g))
    if (anyNA(g)) {
      best2_abort(
        "{sum(is.na(g))} row{?s} ha{?s/ve} no {.var {column}}.",
        class = "best2_error_missing_values"
      )
    }
    if (length(arms) != 2) {
      best2_abort(
        "{.var {column}} must have two arms; it has {length(arms)}.",
        class = "best2_error_bad_argument"
      )
    }
    list(arms = as.character(arms), treated = as.character(g) == arms[2])
  }
  a <- two_arms(first)
  b <- two_arms(second)
  cells <- table(a$treated, b$treated)
  if (any(cells < 2)) {
    best2_abort(
      "Each pair of arms needs 2 or more users.",
      class = "best2_error_too_few_rows"
    )
  }
  ta <- as.numeric(a$treated)
  tb <- as.numeric(b$treated)
  design <- cbind(1, ta, tb, ta * tb)
  fit <- stats::lm.fit(design, y)
  bread <- solve(crossprod(design))
  hat <- rowSums((design %*% bread) * design)
  meat <- crossprod(design * (fit$residuals / sqrt(1 - hat)))
  covariance <- bread %*% meat %*% bread
  gamma <- unname(fit$coefficients[4])
  se <- sqrt(covariance[4, 4])
  # A constant outcome leaves a standard error of rounding error, near 1e-15,
  # and an interaction of the same size: test the outcome itself.
  if (length(unique(y)) < 2 || !is.finite(se) || se == 0) {
    best2_abort(
      "{.var {outcome}} is constant, so there is nothing to compare.",
      class = "best2_error_constant_group"
    )
  }
  p <- 2 * stats::pnorm(-abs(gamma / se))
  z <- stats::qnorm(0.975)
  effect_in <- function(k) {
    mean(y[a$treated & tb == k]) - mean(y[!a$treated & tb == k])
  }
  out <- tibble::tibble(
    first = first, second = second,
    effect_in_reference = effect_in(0),
    effect_in_treatment = effect_in(1),
    interaction = gamma, std_error = se,
    lower = gamma - z * se, upper = gamma + z * se,
    p_value = p, interacts = p < alpha
  )
  attr(out, "arms") <- list(first = a$arms, second = b$arms)
  out <- result_table(out, "best2_overlap")
  out
}

#' @export
print.best2_overlap <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  arms <- attr(x, "arms")
  cat(
    "Effect of ", x$first, " (", arms$first[2], " minus ", arms$first[1],
    "): ", signif(x$effect_in_reference, 3), " with ", x$second, " = ",
    arms$second[1], ", ", signif(x$effect_in_treatment, 3), " with ",
    x$second, " = ", arms$second[2], ".\n",
    "Interaction ", number_text(x$interaction), " ",
    brackets(number_text(x$lower), number_text(x$upper)), " (",
    format_p(x$p_value, "p"), ").\n",
    sep = ""
  )
  if (x$interacts) {
    cat(ui_bad(paste(
      "! The tests interact: each result holds only for the mix of the",
      "other test's arms it ran with. Report the effect in each arm."
    )), "\n", sep = "")
  } else {
    cat(ui_good(paste(
      cli::symbol$tick, "No evidence that the tests interact."
    )), "\n", sep = "")
  }
  invisible(x)
}
