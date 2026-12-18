#' Check whether a concurrent test changes this test's effect
#'
#' When users take part in several tests at once, one test can change the
#' effect of another: a red ad text is fine on a grey background and
#' unreadable on a red one. `best_check_interaction()` estimates this
#' test's effect within each arm of the other test and checks whether the
#' estimates agree, by Cochran's Q, the chi-square test the Microsoft
#' Experimentation Platform uses for these interactions (Jeng, 2023). With
#' several outcomes the p-values are adjusted by the procedure of Benjamini
#' and Hochberg (1995).
#'
#' Interactions are rare. Across four Microsoft products with hundreds of
#' concurrent tests, three showed none, and one showed abnormally small
#' p-values for 1 in 50,000 pairs of tests and metrics, none with
#' significant effects in opposite directions (Jeng, 2023). The case that
#' matters for a decision is the last one, so it is reported on its own.
#' The check also tests that the two tests assigned users independently,
#' which overlapping tests assume.
#'
#' @section Formulas:
#' With the estimates \eqn{d_j} and standard errors \eqn{s_j} of the effect
#' in the \eqn{J} arms of the other test (Welch), weights \eqn{w_j =
#' 1/s_j^2} and their weighted mean \eqn{\bar d}{dbar},
#' \deqn{Q = \sum_j w_j (d_j - \bar d)^2 \sim \chi^2_{J - 1}}{Q = sum of w_j
#'   (d_j - dbar)^2 ~ chi-square(J - 1)}
#' when the effect is the same in every arm (Cochran, 1954).
#'
#' @param data A data frame with one row per unit.
#' @param outcome One or more numeric outcome columns, as a tidy selection.
#' @param group Column with the arm of this test; the first level, or the
#'   first value in sorted order, is the reference.
#' @param other Column with the arm of the concurrent test.
#' @param alpha Level for the adjusted p-values and for each arm's effect
#'   in the check for opposite directions.
#' @returns A tibble of class `best2_interaction` with one row per outcome:
#'   `outcome`, `q`, `df`, `p_value`, `p_adjusted`, `opposite` (significant
#'   effects in opposite directions) and `status`. The attribute `effects`
#'   holds the effect in each arm of the other test, and `independence` the
#'   p-value of the chi-square test that the two assignments are
#'   independent.
#' @references
#' Jeng, M. (2023, August 2). *A/B interactions: A call to relax*. Microsoft
#' Research, Experimentation Platform.
#' <https://www.microsoft.com/en-us/research/articles/a-b-interactions-a-call-to-relax/>
#'
#' Cochran, W. G. (1954). The combination of estimates from different
#' experiments. *Biometrics, 10*(1), 101-129. \doi{10.2307/3001666}
#'
#' Benjamini, Y., & Hochberg, Y. (1995). Controlling the false discovery
#' rate: A practical and powerful approach to multiple testing. *Journal of
#' the Royal Statistical Society: Series B, 57*(1), 289-300.
#' \doi{10.1111/j.2517-6161.1995.tb02031.x}
#' @family checks
#' @export
#' @examples
#' set.seed(1)
#' n <- 4000
#' users <- data.frame(
#'   text = sample(c("black", "red"), n, replace = TRUE),
#'   background = sample(c("grey", "red"), n, replace = TRUE)
#' )
#' # Red text helps on grey and hurts on red.
#' effect <- ifelse(users$background == "red", -0.3, 0.2)
#' users$clicks <- 1 + (users$text == "red") * effect + rnorm(n)
#' best_check_interaction(users, clicks, text, background)
best_check_interaction <- function(data, outcome, group, other,
                                   alpha = 0.05) {
  call <- rlang::current_env()
  check_data_frame(data)
  check_mass(alpha, "alpha")
  outcomes <- names(tidyselect::eval_select(rlang::enquo(outcome), data))
  if (length(outcomes) == 0) {
    best2_abort("{.arg outcome} must select a column.",
      class = "best2_error_bad_argument"
    )
  }
  group <- one_column(data, rlang::enquo(group), "group")
  other <- one_column(data, rlang::enquo(other), "other")
  g <- data[[group]]
  arms <- if (is.factor(g)) levels(droplevels(g)) else sort(unique(g))
  if (length(arms) != 2) {
    best2_abort(
      "{.fn best_check_interaction} compares two arms; {.var {group}} has
       {length(arms)}.",
      class = "best2_error_bad_argument"
    )
  }
  h <- data[[other]]
  strata <- if (is.factor(h)) levels(droplevels(h)) else sort(unique(h))
  if (length(strata) < 2 || anyNA(h) || anyNA(g)) {
    best2_abort(
      "{.var {other}} must have two or more arms and no missing values,
       and so must {.var {group}}.",
      class = "best2_error_bad_argument"
    )
  }
  g <- as.character(g)
  h <- as.character(h)
  independence <- suppressWarnings(
    stats::chisq.test(table(g, h), correct = FALSE)$p.value
  )
  parts <- lapply(outcomes, function(name) {
    y <- data[[name]]
    check_outcome(y, name, call = call)
    per_arm <- lapply(strata, function(s) {
      a <- y[h == s & g == arms[1]]
      b <- y[h == s & g == arms[2]]
      if (length(a) < 2 || length(b) < 2) {
        best2_abort(
          "Each arm of {.var {other}} needs 2 rows or more in each arm of
           {.var {group}}.",
          class = "best2_error_too_few_rows",
          call = call
        )
      }
      estimate <- mean(b) - mean(a)
      se <- sqrt(stats::var(a) / length(a) + stats::var(b) / length(b))
      tibble::tibble(
        outcome = name, other_arm = s, rows = length(a) + length(b),
        estimate = estimate, std_error = se,
        lower = estimate - stats::qnorm(1 - alpha / 2) * se,
        upper = estimate + stats::qnorm(1 - alpha / 2) * se
      )
    })
    table <- dplyr::bind_rows(per_arm)
    w <- 1 / table$std_error^2
    pooled <- sum(w * table$estimate) / sum(w)
    q <- sum(w * (table$estimate - pooled)^2)
    df <- nrow(table) - 1
    z <- table$estimate / table$std_error
    cut <- stats::qnorm(1 - alpha / 2)
    row <- tibble::tibble(
      outcome = name, q = q, df = df,
      p_value = stats::pchisq(q, df, lower.tail = FALSE),
      opposite = any(z > cut) && any(z < -cut)
    )
    list(row = row, effects = table)
  })
  out <- dplyr::bind_rows(lapply(parts, `[[`, "row"))
  out$p_adjusted <- stats::p.adjust(out$p_value, method = "BH")
  out$status <- ifelse(out$opposite, "harm",
    ifelse(out$p_adjusted < alpha, "warning", "ok")
  )
  out <- out[, c(
    "outcome", "q", "df", "p_value", "p_adjusted", "opposite", "status"
  )]
  attr(out, "effects") <- dplyr::bind_rows(lapply(parts, `[[`, "effects"))
  attr(out, "independence") <- independence
  attr(out, "names_used") <- c(group = group, other = other)
  attr(out, "arms") <- arms
  attr(out, "alpha") <- alpha
  class(out) <- c("best2_interaction", class(out))
  out
}

#' @export
print.best2_interaction <- function(x, ...) {
  used <- attr(x, "names_used")
  arms <- attr(x, "arms")
  effects <- attr(x, "effects")
  independence <- attr(x, "independence")
  cat(ui_strong(paste0(
    "Effect of ", used[["group"]], " (", arms[2], " - ", arms[1],
    ") in each arm of ", used[["other"]]
  )), "\n", sep = "")
  if (independence < defaults$srm_p) {
    cat(ui_warn(paste0(
      "! The two assignments are not independent (chi-square p = ",
      signif(independence, 2), "): the tests may be isolated, or one ",
      "assignment depends on the other. Arms of ", used[["other"]],
      " then differ in more than the other test."
    )), "\n", sep = "")
  }
  marks <- ui_status(x$status)
  for (i in seq_len(nrow(x))) {
    row <- x[i, ]
    part <- effects[effects$outcome == row$outcome, ]
    cat("\n", marks[i], " ", row$outcome, ": Q = ", signif(row$q, 3),
      " on ", row$df, " df, ", format_p(row$p_adjusted, "adjusted p"),
      if (row$opposite) "; significant effects in opposite directions",
      "\n",
      sep = ""
    )
    for (j in seq_len(nrow(part))) {
      cat("    ", used[["other"]], " = ", part$other_arm[j], ": ",
        signif(part$estimate[j], 3), " [", signif(part$lower[j], 3), ", ",
        signif(part$upper[j], 3), "]\n",
        sep = ""
      )
    }
  }
  cat("\n", ui_muted(paste(
    "Interactions are rare: 1 in 50,000 pairs of tests and metrics in one",
    "Microsoft product, none in opposite directions (Jeng, 2023)."
  )), "\n", sep = "")
  invisible(x)
}
