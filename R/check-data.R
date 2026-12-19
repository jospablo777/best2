#' Check the data before reading any effect
#'
#' A broken assignment biases every estimate, and no model can repair it.
#' `best_check_data()` runs the checks that come before the analysis:
#'
#' * **Sample ratio.** One chi-square test of the arm sizes against the
#'   planned shares over all arms, with the observed and expected counts.
#'   With `segments`, the same test in each segment, with
#'   Benjamini-Hochberg adjusted p-values: a mismatch in one segment points
#'   to a cause in that segment, such as an old browser the treatment does
#'   not support; with `time`, in each period, where a mismatch on the
#'   first day only points to caching or a late start (Fabijan et al.,
#'   2019, sec. 6, rules 2, 3 and 8).
#'   With `unit`, it counts units and not rows: a change that brings people
#'   back adds rows to its arm, and that is not a mismatch.
#' * **Units.** With `unit`, units found in more than one arm (the
#'   assignment changed for them) and units with more than one row in an
#'   arm (the model expects one row per unit; aggregate first).
#' * **Trigger.** With `trigger`, a logical column marking the units that
#'   reached the changed part of the product (in the reference arm, those
#'   that would have), the share triggered must be the same in every arm,
#'   and the sample ratio is tested again among the triggered units. A
#'   mismatch only among them points to the trigger condition or its
#'   logging (Fabijan et al., 2019, sec. 6, rule 1). With `outcome` as well,
#'   the units that were not triggered are compared between the arms: they
#'   never saw the change, so they must look like an A/A test. A difference
#'   among them, flagged at p below 0.01, means that the trigger misses users
#'   the change reached, that the logging differs, or that users influence
#'   each other, and the triggered analysis can't be trusted (Machmouchi &
#'   Gupta, 2021, the "triggered-complement" analysis).
#' * **Balance.** With `covariates`, measured before assignment, the
#'   standardized difference of each between the arms and Welch's test,
#'   adjusted by Benjamini-Hochberg. Random assignment makes small
#'   differences common; a difference flagged at adjusted p below 0.001
#'   points to an assignment that depends on the covariate.
#'
#' @section Formulas:
#' With \eqn{n_k} rows in arm \eqn{k}, \eqn{N = \sum_k n_k}{N = sum of n_k}
#' and planned shares \eqn{\pi_k}{pi_k}, the sample ratio statistic is
#' \eqn{\sum_k (n_k - N\pi_k)^2 / (N\pi_k)}{sum_k (n_k - N pi_k)^2 / (N
#' pi_k)}, chi-square with \eqn{K - 1} degrees of freedom, and a mismatch
#' is flagged below p = 0.001. The standardized difference of a covariate
#' between the reference and arm \eqn{k} is \eqn{(\bar x_k - \bar x_1) /
#' \sqrt{(s_1^2 + s_k^2)/2}}{(xbar_k - xbar_1) / sqrt((s_1^2 + s_k^2) /
#' 2)}. Benjamini-Hochberg adjusted p-values are
#' \eqn{\min_{j \ge i} \min(1, m\, p_{(j)}/j)}{min over j >= i of min(1,
#' m p_(j) / j)} for the \eqn{i}-th smallest of \eqn{m} p-values
#' (Benjamini & Hochberg, 1995).
#'
#' @param data A data frame with one row per unit, or several when `unit` says
#'   who they belong to.
#' @param group Column with the arm of each row.
#' @param allocation Planned share of each arm, in the order of the arms
#'   (sorted, or factor levels). `NULL` (default) expects equal shares.
#' @param unit Optional column with the unit identifier, such as a user id.
#' @param segments Optional columns to repeat the sample ratio test in, as a
#'   tidy selection.
#' @param time Optional column with the time of each row; the sample ratio
#'   test is repeated by day (dates and times) or by value.
#' @param covariates Optional numeric columns measured before assignment,
#'   as a tidy selection.
#' @param trigger Optional logical column: whether each unit was triggered,
#'   that is, reached the part of the product that changed.
#' @param outcome Optional numeric column with the metric of the test, to
#'   compare the units that were not triggered. Needs `trigger`.
#' @returns A tibble of class `best2_data_check` with `check`, `status`
#'   (`"ok"` or `"warning"`), `detail` and `value`. The attribute `counts`
#'   holds the observed and expected counts of each arm, and `segments` the
#'   sample ratio test of each segment.
#' @references
#' Benjamini, Y., & Hochberg, Y. (1995). Controlling the false discovery
#' rate: A practical and powerful approach to multiple testing. *Journal of
#' the Royal Statistical Society: Series B, 57*(1), 289-300.
#' \doi{10.1111/j.2517-6161.1995.tb02031.x}
#'
#' Fabijan, A., Gupchup, J., Gupta, S., Omhover, J., Qin, W., Vermeer, L., &
#' Dmitriev, P. (2019). Diagnosing sample ratio mismatch in online
#' controlled experiments: A taxonomy and rules of thumb for practitioners.
#' In *Proceedings of the 25th ACM SIGKDD International Conference on
#' Knowledge Discovery & Data Mining* (pp. 2156-2164).
#' \doi{10.1145/3292500.3330722}
#'
#' Machmouchi, W., & Gupta, S. (2021). *Patterns of trustworthy
#' experimentation: Post-experiment stage*. Microsoft Experimentation
#' Platform.
#' <https://www.microsoft.com/en-us/research/articles/patterns-of-trustworthy-experimentation-post-experiment-stage/>
#' @family checks
#' @export
#' @examples
#' best_check_data(checkout, arm, covariates = minutes_before)
#'
#' # A user who switched arms, and a mismatch in one segment
#' visits <- data.frame(
#'   user = c(1:1000, 5),
#'   arm = c(rep(c("A", "B"), 500), "B"),
#'   device = rep(c("phone", "desktop"), length.out = 1001)
#' )
#' best_check_data(visits, arm, unit = user, segments = device)
best_check_data <- function(data,
                            group,
                            allocation = NULL,
                            unit = NULL,
                            segments = NULL,
                            time = NULL,
                            covariates = NULL,
                            trigger = NULL,
                            outcome = NULL) {
  check_data_frame(data)
  group <- one_column(data, rlang::enquo(group), "group")
  unit <- one_column(data, rlang::enquo(unit), "unit", optional = TRUE)
  time <- one_column(data, rlang::enquo(time), "time", optional = TRUE)
  trigger <- one_column(data, rlang::enquo(trigger), "trigger",
    optional = TRUE
  )
  outcome <- one_column(data, rlang::enquo(outcome), "outcome",
    optional = TRUE
  )
  if (!is.null(outcome) && is.null(trigger)) {
    best2_abort(
      c(
        "{.arg outcome} needs {.arg trigger}.",
        "i" = "It compares the units that never reached the change. To read
               the effect of the test, use {.fn best_fit}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  segments <- names(tidyselect::eval_select(rlang::enquo(segments), data))
  covariates <- names(tidyselect::eval_select(rlang::enquo(covariates), data))
  g <- data[[group]]
  if (anyNA(g)) {
    best2_abort(
      "{.var {group}} has {sum(is.na(g))} missing arm{?s}.",
      class = "best2_error_missing_values"
    )
  }
  arms <- if (is.factor(g)) levels(droplevels(g)) else sort(unique(g))
  g <- as.character(g)
  if (length(arms) < 2) {
    best2_abort(
      "{.var {group}} has one arm; the checks compare two or more.",
      class = "best2_error_bad_argument"
    )
  }
  shares <- allocation %||% rep(1, length(arms))
  ok <- is.numeric(shares) && length(shares) == length(arms) &&
    all(shares > 0)
  if (!ok) {
    best2_abort(
      "{.arg allocation} must give one positive share per arm
       ({length(arms)}).",
      class = "best2_error_bad_argument"
    )
  }
  if (!is.null(names(allocation))) {
    if (!setequal(names(allocation), as.character(arms))) {
      best2_abort(
        c(
          "The names of {.arg allocation} must be the arms.",
          "x" = "Names: {.val {names(allocation)}}; arms: {.val {arms}}."
        ),
        class = "best2_error_bad_argument"
      )
    }
    shares <- unname(shares[as.character(arms)])
  }
  shares <- shares / sum(shares)
  # The units were assigned, so they are what is counted. A change that brings
  # people back adds rows to its arm and no units.
  id <- if (!is.null(unit)) data[[unit]]
  counts <- count_units(g, arms, id)
  srm <- srm_row(counts, shares, arms, unit)
  rows <- list(srm$row)
  segment_table <- NULL
  if (length(segments) > 0 || !is.null(time)) {
    split_by <- c(
      stats::setNames(lapply(segments, function(s) data[[s]]), segments),
      if (!is.null(time)) {
        stats::setNames(list(time_periods(data[[time]])), time)
      }
    )
    segment_table <- srm_segments(g, arms, shares, split_by, id)
    rows <- c(rows, list(segment_row(segment_table, srm$p)))
  }
  if (!is.null(trigger)) {
    rows <- c(rows, trigger_rows(
      data[[trigger]], g, arms, shares, trigger,
      units = id
    ))
  }
  if (!is.null(outcome)) {
    rows <- c(rows, list(
      untriggered_row(data[[outcome]], data[[trigger]], g, arms, outcome)
    ))
  }
  if (!is.null(unit)) {
    rows <- c(rows, unit_rows(data[[unit]], g, unit))
  }
  if (length(covariates) > 0) {
    rows <- c(rows, list(balance_row(data, g, arms, covariates)))
  }
  out <- dplyr::bind_rows(rows)
  attr(out, "counts") <- srm$counts
  attr(out, "segments") <- segment_table
  class(out) <- c("best2_data_check", class(out))
  out
}

one_column <- function(data, quo, name, optional = FALSE,
                       call = rlang::caller_env()) {
  if (optional && rlang::quo_is_null(quo)) {
    return(NULL)
  }
  selected <- names(tidyselect::eval_select(quo, data))
  if (length(selected) != 1) {
    best2_abort(
      "{.arg {name}} must select one column.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  selected
}

data_check_row <- function(check, status, detail, value = NA_real_) {
  tibble::tibble(
    check = check, status = status, detail = detail,
    value = value
  )
}

# Rows of each arm or, with their ids, different units. A unit found in two arms
# counts in both; unit_rows() reports it.
count_units <- function(g, arms, id = NULL) {
  if (!is.null(id)) {
    g <- g[!is.na(id) & !duplicated(data.frame(g, id))]
  }
  as.numeric(table(factor(g, levels = arms)))
}

srm_row <- function(counts, shares, arms, unit = NULL) {
  n <- sum(counts)
  expected <- n * shares
  p <- srm_test(counts, shares)
  bad <- p < defaults$srm_p
  table <- tibble::tibble(
    arm = arms, observed = counts, expected = expected,
    share = counts / n, planned = shares
  )
  detail <- paste0(
    "Sample ratio", if (!is.null(unit)) paste0(" by ", unit), ": ", paste0(
      arms, " ", format(counts, big.mark = ",", trim = TRUE), " (expected ",
      format(round(expected), big.mark = ",", trim = TRUE), ")",
      collapse = ", "
    ), "; ", format_p(p, "p"), ".",
    if (bad) {
      worst <- which.max(abs(counts - expected) / sqrt(expected))
      paste0(
        " Mismatch: ", arms[worst], " has ",
        if (counts[worst] > expected[worst]) "more" else "fewer",
        if (is.null(unit)) " rows" else paste0(" values of ", unit),
        " than planned. No effect can be trusted until the cause is ",
        "found; a very uneven ratio points to logging that misses most ",
        "users of one arm."
      )
    } else if (n < 100) {
      " With fewer than 100 rows the test can miss a mismatch."
    } else {
      ""
    }
  )
  list(
    row = data_check_row(
      "sample_ratio", if (bad) "warning" else "ok",
      detail, p
    ),
    p = p, counts = table
  )
}

time_periods <- function(x) {
  if (inherits(x, c("POSIXt", "Date"))) as.Date(x) else x
}

srm_segments <- function(g, arms, shares, split_by, id = NULL) {
  rows <- list()
  for (column in names(split_by)) {
    values <- split_by[[column]]
    levels <- sort(unique(values[!is.na(values)]))
    for (i in seq_along(levels)) {
      value <- levels[i]
      keep <- !is.na(values) & values == value
      counts <- count_units(g[keep], arms, id[keep])
      if (sum(counts) < 20) next
      rows[[length(rows) + 1]] <- tibble::tibble(
        column = column, segment = as.character(value), rows = sum(counts),
        p_value = srm_test(counts, shares)
      )
    }
  }
  out <- dplyr::bind_rows(rows)
  if (nrow(out) > 0) {
    out$p_adjusted <- stats::p.adjust(out$p_value, method = "BH")
  }
  out
}

segment_row <- function(table, overall_p) {
  if (is.null(table) || nrow(table) == 0) {
    return(data_check_row(
      "sample_ratio_segments", "ok",
      "Sample ratio by segment: no segment has 20 or more rows."
    ))
  }
  flagged <- table[table$p_adjusted < defaults$srm_p, ]
  detail <- if (nrow(flagged) == 0) {
    paste0(
      "Sample ratio by segment: none of ", nrow(table),
      " segments shows a mismatch."
    )
  } else {
    # A column with the mismatch in a few of its values names the cause; one
    # with it everywhere, such as each day, only repeats the total.
    places <- lapply(split(table, table$column), function(one) {
      bad <- one$p_adjusted < defaults$srm_p
      local <- any(bad) && mean(bad) <= 0.5
      list(
        local = local,
        text = if (local) {
          paste0(one$column[1], " = ", one$segment[bad], collapse = ", ")
        } else if (any(bad)) {
          paste0(sum(bad), " of ", length(bad), " values of ", one$column[1])
        }
      )
    })
    text <- unlist(lapply(places, `[[`, "text"))
    local <- vapply(places, `[[`, logical(1), "local")
    paste0(
      "Sample ratio by segment: mismatch in ",
      paste(c(
        text[names(text) %in% names(places)[local]],
        text[!names(text) %in% names(places)[local]]
      ), collapse = " and in "),
      ". ",
      if (any(local)) {
        paste0("Look for the cause in ", paste(
          unlist(lapply(places[local], `[[`, "text")),
          collapse = " and "
        ), ".")
      } else {
        "Widespread, so the cause is likely systemic."
      }
    )
  }
  data_check_row(
    "sample_ratio_segments",
    if (nrow(flagged) > 0) "warning" else "ok",
    detail, min(table$p_adjusted)
  )
}

trigger_rows <- function(triggered, g, arms, shares, name, units = NULL,
                         call = rlang::caller_env()) {
  if (!is.logical(triggered) || anyNA(triggered)) {
    best2_abort(
      "{.var {name}} must be a logical column without missing values.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  if (!is.null(units)) {
    # A unit is triggered when any of its rows is, so those rows go first.
    own <- order(!triggered)
    own <- own[!is.na(units[own])]
    own <- own[!duplicated(data.frame(g, units)[own, ])]
    g <- g[own]
    triggered <- triggered[own]
  }
  table <- table(factor(g, levels = arms), triggered)
  hits <- if ("TRUE" %in% colnames(table)) table[, "TRUE"] else 0 * table[, 1]
  totals <- rowSums(table)
  rates <- hits / totals
  p_rate <- if (sum(hits) > 0 && sum(hits) < sum(totals)) {
    suppressWarnings(stats::prop.test(hits, totals)$p.value)
  } else {
    1
  }
  differ <- p_rate < defaults$srm_p
  rate_row <- data_check_row(
    "trigger_rate", if (differ) "warning" else "ok",
    paste0(
      "Triggered: ", paste0(arms, " ", format_percent(rates), collapse = ", "),
      " (", format_p(p_rate, "p"), ").",
      if (differ) {
        paste(
          " The treatment changed who reaches the trigger, so the triggered",
          "units of the arms are not comparable."
        )
      } else {
        ""
      }
    ),
    p_rate
  )
  inside <- data_check_row(
    "sample_ratio_triggered", "ok",
    "Sample ratio among triggered units: none triggered."
  )
  if (sum(hits) > 0) {
    p_srm <- srm_test(as.numeric(hits), shares)
    bad <- p_srm < defaults$srm_p
    inside <- data_check_row(
      "sample_ratio_triggered", if (bad) "warning" else "ok",
      paste0(
        "Sample ratio among triggered units: ", format_p(p_srm, "p"), ".",
        if (bad) " Look at the trigger condition and its logging." else ""
      ),
      p_srm
    )
  }
  list(rate_row, inside)
}

# Units that never reached the change: an A/A comparison by Welch's test, over
# all arms at once (Welch's one-way analysis for more than two).
untriggered_row <- function(y, triggered, g, arms, name,
                            call = rlang::caller_env()) {
  y <- if (is.logical(y)) as.numeric(y) else y
  check_outcome(y, name, call = call)
  y <- y[!triggered]
  g <- factor(g[!triggered], levels = arms)
  if (any(table(g) < 2)) {
    return(data_check_row(
      "untriggered_effect", "ok",
      "Units not triggered: too few to compare the arms."
    ))
  }
  spread <- tapply(y, g, stats::var)
  means <- tapply(y, g, mean)
  p <- if (all(spread == 0)) {
    as.numeric(length(unique(means)) == 1)
  } else {
    stats::oneway.test(y ~ g, var.equal = any(spread == 0))$p.value
  }
  bad <- p < 0.01
  data_check_row(
    "untriggered_effect", if (bad) "warning" else "ok",
    paste0(
      "Units not triggered, mean ", name, ": ",
      paste0(arms, " ", signif(means, 3), collapse = ", "), " (",
      format_p(p, "p"), ").",
      if (bad) {
        paste(
          " They never saw the change and still differ: the trigger misses",
          "users, the logging differs, or users influence each other."
        )
      } else {
        ""
      }
    ),
    p
  )
}

unit_rows <- function(units, g, unit_name) {
  unknown <- sum(is.na(units))
  g <- g[!is.na(units)]
  units <- units[!is.na(units)]
  # Integer codes: with millions of rows, splitting by unit takes seconds.
  known <- unique(units)
  key <- match(units, known)
  first <- match(seq_along(known), key)
  crossing <- unique(units[g != g[first][key]])
  share <- length(crossing) / max(length(known), 1)
  arm <- match(g, unique(g))
  repeated <- unique(units[duplicated(key + (arm - 1) * length(known))])
  missing_row <- if (unknown > 0) {
    list(data_check_row(
      "units_known", "warning",
      paste0(
        unknown, if (unknown == 1) " row has" else " rows have", " no ",
        unit_name, ", so nothing says whose they are. They are left out of ",
        "the two checks below."
      ),
      unknown
    ))
  }
  c(missing_row, list(
    data_check_row(
      "units_in_one_arm",
      if (length(crossing) > 0) "warning" else "ok",
      if (length(crossing) == 0) {
        paste0("Every ", unit_name, " is in one arm.")
      } else {
        paste0(
          length(crossing), " ", unit_name, " value",
          if (length(crossing) > 1) "s are" else " is",
          " in more than one arm (", format_percent(share), "), for ",
          "example ", paste(utils::head(crossing, 5), collapse = ", "),
          ". The assignment changed for them; drop them, or find why."
        )
      },
      share
    ),
    data_check_row(
      "one_row_per_unit",
      if (length(repeated) > 0) "warning" else "ok",
      if (length(repeated) == 0) {
        paste0("Each ", unit_name, " has one row in its arm.")
      } else {
        paste0(
          length(repeated), " ", unit_name, " value",
          if (length(repeated) > 1) "s have" else " has",
          " more than one row in an arm. The model expects one row per ",
          "unit: aggregate each unit's rows first."
        )
      },
      length(repeated)
    )
  ))
}

balance_row <- function(data, g, arms, covariates) {
  reference <- g == arms[1]
  rows <- list()
  for (cov in covariates) {
    x <- data[[cov]]
    if (!is.numeric(x)) next
    for (arm in arms[-1]) {
      a <- x[reference & !is.na(x)]
      b <- x[g == arm & !is.na(x)]
      if (length(a) < 2 || length(b) < 2) next
      pooled <- sqrt((stats::var(a) + stats::var(b)) / 2)
      rows[[length(rows) + 1]] <- tibble::tibble(
        covariate = cov, arm = arm,
        smd = if (pooled > 0) (mean(b) - mean(a)) / pooled else 0,
        p_value = if (pooled > 0) stats::t.test(b, a)$p.value else 1
      )
    }
  }
  table <- dplyr::bind_rows(rows)
  if (nrow(table) == 0) {
    return(data_check_row("balance", "ok", "Balance: no numeric covariate."))
  }
  table$p_adjusted <- stats::p.adjust(table$p_value, method = "BH")
  flagged <- table[table$p_adjusted < 0.001, ]
  largest <- table[which.max(abs(table$smd)), ]
  data_check_row(
    "balance",
    if (nrow(flagged) > 0) "warning" else "ok",
    paste0(
      "Balance: largest standardized difference ",
      sprintf("%.3f", largest$smd), " (", largest$covariate, ", ",
      largest$arm, ").",
      if (nrow(flagged) > 0) {
        paste0(
          " Imbalance beyond chance in ",
          paste(unique(flagged$covariate), collapse = ", "),
          ": the assignment may depend on it."
        )
      } else {
        ""
      }
    ),
    max(abs(table$smd))
  )
}

#' @export
print.best2_data_check <- function(x, ...) {
  n_warn <- sum(x$status == "warning")
  headline <- if (n_warn == 0) {
    "The data pass the checks before analysis."
  } else {
    paste0(
      n_warn, " check", if (n_warn > 1) "s" else "",
      " failed: find the cause before reading any effect."
    )
  }
  cat(if (n_warn > 0) ui_bad(headline) else ui_good(headline), "\n\n",
    sep = ""
  )
  for (i in seq_len(nrow(x))) {
    mark <- if (x$status[i] == "ok") {
      ui_good(cli::symbol$tick)
    } else {
      ui_bad(cli::symbol$cross)
    }
    cat_wrapped(paste(mark, x$detail[i]), indent = 2, exdent = 4)
  }
  invisible(x)
}
