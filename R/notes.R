# The warnings and messages of a fit travel with it. A message scrolls away, or
# is lost in a script that runs at night; the fit keeps a copy, its print says
# how many there are, and best_notes() shows them again with what to do.

# Are the conditions of a best_fit() call being kept already?
keeping_notes <- function() {
  isTRUE(getOption("best2.keeping_notes"))
}

# Evaluates a call of best_fit(), keeps its warnings and messages, and adds what
# needs the finished fit: the effects without the prior of the user, and the
# checks of the design, which look at the columns the model doesn't use.
keep_notes <- function(expr, data, call, weights) {
  withr::local_options(best2.keeping_notes = TRUE)
  kept <- new.env()
  kept$notes <- no_notes
  keep <- function(cnd) {
    kept$notes <- dplyr::bind_rows(kept$notes, tibble::tibble(
      type = if (inherits(cnd, "warning")) "warning" else "note",
      class = intersect(class(cnd), names(condition_classes))[1],
      message = unwrap_message(conditionMessage(cnd))
    ))
  }
  # Errors show the call that the user wrote, not the one inside.
  as_called <- function(cnd) {
    cnd$call <- call
    rlang::cnd_signal(cnd)
  }
  fit <- withCallingHandlers(
    {
      fit <- tryCatch(
        expr,
        best2_error_input = as_called, best2_error_unsupported = as_called
      )
      if (needs_free_fit(fit)) {
        fit$without_prior <- free_effects(fit, expand_weights(data, weights))
        warn_diagnostics(fit)
      }
      if (!fit$prior_only) {
        check_design(fit, data)
      }
      fit
    },
    best2_warning_data = keep,
    best2_warning_convergence = keep,
    best2_message_info = keep
  )
  fit$call <- call
  fit$notes <- dplyr::distinct(kept$notes)
  fit
}

# cli breaks a message at the width of the console. One line per sentence and
# one per bullet is better for a table.
unwrap_message <- function(x) {
  lines <- strsplit(cli::ansi_strip(x), "\n", fixed = TRUE)[[1]]
  bullet <- paste0("^(", paste(bullet_marks(), collapse = "|"), ") ")
  block <- cumsum(seq_along(lines) == 1 | grepl(bullet, lines))
  joined <- tapply(trimws(lines), block, paste, collapse = " ")
  paste(joined, collapse = "\n")
}

bullet_marks <- function() {
  c("\u2139", "\u2716", "\u2714", "!", "i", "x", "v")
}

no_notes <- tibble::tibble(
  type = character(), class = character(), message = character()
)

# The design of the test -------------------------------------------------------

# Two mistakes that no model can see, because they are not in the outcome.
check_design <- function(fit, data) {
  inform_small_arm(fit)
  warn_prior_conflict(fit)
  inform_arms_apart(fit, data)
  if (nrow(fit$arms) < 2 || is_paired(fit)) {
    return(invisible())
  }
  # In a table aggregated by value (`weights`) or by group (`trials`) a row
  # stands for many units, so only the sizes can be checked.
  raw <- nrow(data) == sum(fit$arms$n)
  repeated <- raw && warn_repeated_units(fit, data)
  # The test of the sizes counts units, and with repeated ones the rows aren't.
  if (!repeated) {
    inform_group_sizes(fit$arms, fit$allocation)
  }
  # Arms that don't overlap differ in that covariate too: one warning is
  # enough.
  if (raw && !warn_no_overlap(fit, data)) {
    inform_moved_covariates(fit, data)
  }
  invisible()
}

# Covariates that can't vary freely within an arm though they do in the data:
# a level of a category that one arm lacks, or islands that hold different
# species. Some slopes of that arm then come from the prior alone, and the
# adjusted difference is a guess outside the data. Linear adjustment is at its
# least reliable where the arms don't overlap (Imbens & Rubin, 2015, sec.
# 14.7); the remedy is to compare the part they share (ch. 16). Indicators of
# missing values are left out: they hold few rows and move the estimate little.
warn_no_overlap <- function(fit, data) {
  covariates <- fit$names$covariates
  if (length(covariates) == 0) {
    return(invisible(FALSE))
  }
  group <- as.character(data[[fit$names$group]])
  x <- suppressMessages(covariates_for(fit, data))
  if (is.null(x) || nrow(x) != length(group)) {
    return(invisible(FALSE))
  }
  numbers <- covariates[vapply(data[covariates], is.numeric, logical(1))]
  x <- x[, !colnames(x) %in% paste0(numbers, "_missing"), drop = FALSE]
  full_rank <- function(m) qr(cbind(1, m))$rank == ncol(m) + 1
  if (ncol(x) == 0 || !full_rank(x)) {
    return(invisible(FALSE))
  }
  owner <- function(column) {
    mine <- column == covariates | startsWith(column, paste0(covariates, "_"))
    covariates[mine][1]
  }
  found <- NULL
  for (arm in fit$arms$name) {
    inside <- x[group == arm, , drop = FALSE]
    # Too few rows is a warning of its own (check_rows_per_covariate()).
    if (nrow(inside) <= ncol(x) + 1) {
      next
    }
    q <- qr(cbind(1, inside))
    if (q$rank < ncol(x) + 1) {
      fixed <- q$pivot[seq(q$rank + 1, ncol(x) + 1)] - 1
      names <- unique(vapply(colnames(x)[fixed[fixed > 0]], owner, ""))
      found <- rbind(found, data.frame(arm = arm, covariate = names))
    }
  }
  if (is.null(found)) {
    return(invisible(FALSE))
  }
  arm <- found$arm[1]
  names <- unique(found$covariate[found$arm == arm])
  others <- setdiff(unique(found$arm), arm)
  best2_warn(
    c(
      "The arms don't overlap in {.var {names}}: within {arm} the values
       can't vary as they do in the data, so some slopes of {arm} come from
       the prior alone.",
      "i" = "The adjusted difference is then a guess outside the data (Imbens &
             Rubin, 2015, sec. 14.7).",
      "i" = if (length(others) > 0) "The same holds in {others}.",
      "i" = "Compare the rows the arms share, such as the levels present in
             every arm, or leave the covariate out."
    ),
    class = "best2_warning_covariate_no_overlap"
  )
  invisible(TRUE)
}


inform_small_arm <- function(fit) {
  n <- fit$arms$n
  if (identical(fit$family, "binomial")) {
    return(invisible())
  }
  if (length(n) == 1) {
    if (n < defaults$one_group_rows) {
      inform_small_group(n, is_paired(fit))
    }
    return(invisible())
  }
  if (min(n) >= defaults$small_arm) {
    return(invisible())
  }
  small <- fit$arms$name[n < defaults$small_arm]
  best2_inform(
    c(
      "{.val {small}} {?has/have} {n[n < defaults$small_arm]} rows, so the
       answer leans on the prior.",
      "i" = "The simulated tests start at {defaults$small_arm} rows per group,
             where the 95% interval held every true difference at least 95% of
             the time. Fewer rows were not tested.",
      "i" = "Say what difference you could believe in with
             {.code best_priors(effect = )}, or collect more rows."
    ),
    class = "best2_message_small_arm"
  )
}

inform_small_group <- function(n, paired) {
  rows <- if (paired) "pairs" else "rows"
  enough <- defaults$one_group_rows
  best2_inform(
    c(
      "There are only {n} {rows}, so the answer leans on the prior.",
      "i" = "The simulated tests start at {enough} {rows}, where the 95%
             interval held the true value 93% to 95% of the time. Fewer
             {rows} were not tested.",
      "i" = "Collect more {rows}. Until then, compare with the t interval of
             {.fn best_frequentist}, which is wider."
    ),
    class = "best2_message_small_arm"
  )
}

# A column that identifies who brought each row. Its values repeat, and all the
# rows of one value are in the same group, which chance doesn't do: the groups
# were assigned by it, or it belongs to one group. Two thousand of its values
# are enough to see it, so the cost is one pass over the column.
find_units <- function(data, arm, used) {
  share <- as.vector(table(arm)) / length(arm)
  found <- lapply(setdiff(names(data), used), function(name) {
    x <- data[[name]]
    plain <- is.character(x) || is.factor(x) || is.numeric(x)
    if (!plain || is.numeric(x) && !whole_numbers(x)) {
      return(NULL)
    }
    ids <- unique(utils::head(x, 20000))
    ids <- utils::head(ids[!is.na(ids)], 2000)
    if (length(ids) < 20) {
      return(NULL)
    }
    index <- match(x, ids)
    rows <- which(!is.na(index))
    index <- index[rows]
    own <- arm[rows]
    n <- tabulate(index, length(ids))
    other <- own != own[match(seq_along(ids), index)][index]
    mixed <- tabulate(index[other], length(ids)) > 0
    repeated <- n > 1
    if (sum(repeated) < 20) {
      return(NULL)
    }
    # Chance that the rows of a value fall in one group if each row was
    # assigned on its own.
    alone <- vapply(n[repeated], function(k) sum(share^k), numeric(1))
    noise <- sqrt(sum(alone * (1 - alone)))
    together <- sum(!mixed[repeated])
    nested <- together > 0.95 * sum(repeated) &&
      together - sum(alone) > 4 * max(noise, 1)
    if (nested) {
      data.frame(column = name, rows = mean(n))
    }
  })
  found <- do.call(rbind, found)
  if (is.null(found)) {
    return(NULL)
  }
  # The column with the most rows per value holds the others: a user brings
  # several sessions.
  found[order(-found$rows), ][1, ]
}

whole_numbers <- function(x) {
  x <- utils::head(x[!is.na(x)], 1000)
  all(x == round(x))
}

# TRUE when it warned.
warn_repeated_units <- function(fit, data) {
  if (ncol(data) <= length(unlist(fit$names))) {
    return(invisible(FALSE))
  }
  arm <- as.character(data[[fit$names$group]])
  unit <- find_units(data, arm, unlist(fit$names))
  if (is.null(unit)) {
    return(invisible(FALSE))
  }
  column <- unit$column
  id <- data[[column]]
  y <- as.numeric(data[[fit$names$outcome]])
  # With several groups, the comparison with the most dependence counts.
  widening <- function(rows) {
    effects <- vapply(fit$arms$name[-1], function(a) {
      keep <- rows & arm %in% c(fit$arms$name[1], a)
      if (length(unique(arm[keep])) < 2) {
        return(1)
      }
      test <- design_effect(y[keep], arm[keep], id[keep])
      if (test$z > stats::qnorm(0.999)) test$effect else 1
    }, numeric(1))
    sqrt(max(effects))
  }
  # In a large table, 2,000 units say whether it is worth counting them all.
  known <- !is.na(id)
  sample <- known & id %in% utils::head(unique(id[known]), 2000)
  if (widening(sample) < 1.05) {
    return(invisible(FALSE))
  }
  wider <- widening(known)
  if (wider < 1.05) {
    return(invisible(FALSE))
  }
  best2_warn(
    c(
      "The rows are not independent: {.var {column}} repeats, and its rows are
       alike.",
      "x" = "Each value of {.var {column}} has {signif(unit$rows, 2)} rows on
             average, all in one group. The intervals should be about
             {signif(wider, 2)} times as wide.",
      "i" = "Fit one row per {.var {column}}: {.fn best_aggregate} adds them up,
             and {.fn best_ratio} compares a ratio such as revenue per
             session."
    ),
    class = "best2_warning_repeated_units"
  )
  invisible(TRUE)
}

# Groups of nearly the same size were probably assigned in equal parts. When
# chance doesn't explain the gap, the assignment or the log lost units
# (Fabijan et al., 2019).
inform_group_sizes <- function(arms, allocation) {
  n <- arms$n
  equal <- sum(n) / length(n)
  if (!is.null(allocation) || max(abs(n / equal - 1)) > 0.1) {
    return(invisible())
  }
  p <- srm_test(n, rep(1 / length(n), length(n)))
  if (p >= defaults$srm_p) {
    return(invisible())
  }
  sizes <- paste(commas(n), collapse = " and ")
  best2_inform(
    c(
      "The groups have {sizes} rows. If you assigned them in equal parts, such
       a gap has a probability of {signif(p, 1)}.",
      "i" = "Units may be missing from one group, and the missing ones are
             seldom like the rest. See {.fn best_check_data}.",
      "i" = "If the parts were not equal, {.arg allocation} takes the plan."
    ),
    class = "best2_message_group_sizes"
  )
}

# A covariate that differs between the groups. With random assignment the test
# moved it or the assignment is broken; without it, the groups differ.
inform_moved_covariates <- function(fit, data) {
  if (length(fit$names$covariates) == 0) {
    return(invisible())
  }
  balance <- check_balance(fit, data)
  moved <- balance$status == "warning"
  if (!any(moved)) {
    return(invisible())
  }
  worst <- balance[moved, ]
  worst <- worst[which.max(abs(worst$value)), ]
  best2_inform(
    c(
      "The covariate {.var {worst$arm}} differs between the groups by
       {signif(abs(worst$value), 2)} SDs, more than chance explains.",
      "i" = "If you assigned the groups at random, it was measured after the
             start and the change moved it: leave it out, or the fit removes
             part of the effect.",
      "i" = "If you didn't, the groups were different from the start, and the
             result is only as good as the list of covariates."
    ),
    class = "best2_message_covariate_moved"
  )
}

# Hints under the print of a fit -----------------------------------------------

# What a reader should know before quoting the number. At most one line of each.
format_hints <- function(x) {
  if (x$prior_only) {
    return(paste(
      "This fit sampled the prior alone: the numbers above say what the prior",
      "expects, and nothing about the data."
    ))
  }
  c(if (nrow(x$arms) <= 2) hints_of_size(x), hint_of_notes(x$notes))
}

# About one difference: a clear one from few rows, or a clear and tiny one.
hints_of_size <- function(x) {
  limits <- posterior_interval(x$draws$difference)
  if (limits[1] <= 0 && limits[2] >= 0) {
    return(character())
  }
  family <- x$family %||% "student"
  # The fits of measured values are scaled by the SD of the outcome.
  size <- max(abs(limits)) / x$scaling$scale
  measured <- family == "student" && nrow(x$arms) == 2
  c(
    if (any(x$arms$n < 20) && family != "binomial") {
      paste(
        "Few rows: an estimate that stands out here is often larger than the",
        "truth. Read the whole interval."
      )
    },
    if (measured && is.null(x$rope) && size < 0.1) {
      paste0(
        "A clear difference, and a small one: less than ",
        ceiling(100 * size) / 100, " SDs. Does it matter? The argument ",
        "`rope` sets the smallest one that does."
      )
    }
  )
}

hint_of_notes <- function(notes) {
  if (is.null(notes) || nrow(notes) == 0) {
    return(character())
  }
  warnings <- sum(notes$type == "warning")
  others <- nrow(notes) - warnings
  count <- function(n, word) {
    if (n > 0) paste0(n, " ", word, if (n > 1) "s")
  }
  line <- paste0(
    paste(c(count(warnings, "warning"), count(others, "note")),
      collapse = " and "
    ),
    " about this fit: best_notes(fit)"
  )
  if (warnings > 0) ui_warn(paste("!", line)) else line
}

cat_hints <- function(x) {
  hints <- format_hints(x)
  if (length(hints) > 0) {
    cat("\n")
    cat_wrapped(hints, exdent = 2)
  }
}

# best_notes() -----------------------------------------------------------------

#' Read the warnings of a fit again
#'
#' [best_fit()] looks for problems in the data and in the design, and tells
#' you. Those messages scroll away, or are lost in a script that runs at night,
#' so the fit keeps a copy. `best_notes(fit)` shows them again, with what each
#' one means and what to do. `best_notes()` without a fit gives the whole list
#' of warnings and notes of the package.
#'
#' A warning says that a number can be wrong. A note says something that you
#' should know to read it. No notes means that we didn't find a problem, not
#' that there is none: [best_check()] and [best_assumptions()] look deeper.
#'
#' Scripts can react to one of them by its `class`, for example with
#' `tryCatch(best_fit(...), best2_warning_repeated_units = function(w) ...)`.
#' `options(best2.quiet = TRUE)` silences the notes on the console, and the fit
#' still keeps them.
#'
#' @param fit An object returned by [best_fit()], or nothing for the list of
#'   all the warnings and notes.
#' @returns A tibble of class `best2_notes` with the columns `type` (`warning`
#'   or `note`), `class`, `message` (what it said in this fit), `means`, `do`
#'   and `read`, the article or help page that explains it.
#' @family checks
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(checkout, minutes, arm, seed = 1)
#' best_notes(fit)
#' }
#'
#' # Every warning and note that best2 can give
#' best_notes()
best_notes <- function(fit = NULL) {
  guide <- note_guide()
  if (is.null(fit)) {
    out <- guide
  } else {
    check_fit(fit)
    out <- dplyr::left_join(fit$notes %||% no_notes, guide[-1], by = "class")
    out <- out[c("type", "class", "message", "means", "do", "read")]
  }
  out <- result_table(out, "best2_notes")
  out
}

#' @export
print.best2_notes <- function(x, ...) {
  if (!is_whole(x, some_rows = TRUE)) {
    return(NextMethod())
  }
  if (nrow(x) == 0) {
    cat(
      ui_good(cli::symbol$tick), " No warnings and no notes. best_check() and ",
      "best_assumptions() look deeper.\n",
      sep = ""
    )
    return(invisible(x))
  }
  x <- x[order(x$type != "warning"), ]
  for (i in seq_len(nrow(x))) {
    warning <- x$type[i] == "warning"
    mark <- if (warning) ui_warn("!") else ui_confirm("i")
    own <- if ("message" %in% names(x)) x$message[i] else x$class[i]
    # The bullets with advice say the same as the guide; the others have the
    # numbers of this fit.
    said <- strsplit(own, "\n", fixed = TRUE)[[1]]
    said <- sub("^(\u2716|x) ", "", said[!grepl("^(\u2139|i) ", said)])
    own <- strwrap(paste(said, collapse = " "), indent = 0, exdent = 2)
    cat(mark, " ", ui_strong(paste(own, collapse = "\n")), "\n", sep = "")
    details <- c(
      if (!is.na(x$means[i])) paste("Means:", x$means[i]),
      if (!is.na(x$do[i])) paste("Do:", x$do[i]),
      if (!is.na(x$read[i])) paste("Read:", x$read[i])
    )
    cat(strwrap(details, indent = 4, exdent = 6), sep = "\n")
    cat("\n")
  }
  invisible(x)
}
