#' Keep a record of every test
#'
#' A program learns from its past tests only if it keeps all of them: the
#' winners, the nulls, the losers and the invalid ones. An archive of
#' launched changes holds winners only, and a prior fitted on it expects
#' effects that are too large (Schultzberg & `r "Fr\u00e5nberg"`, 2026).
#' `best_registry_add()` appends a test's result to a CSV file, one row per
#' contrast, and `best_registry_read()` reads them back, ready for
#' [best_shrink()], for `best_decide(history = )` and for
#' [best_threshold_sweep()].
#'
#' Each row stores the estimate and its standard error with the fit's prior
#' divided out, the normal approximation of the likelihood that
#' [best_bayes_factor()] uses, because [best_shrink()] expects estimates that
#' no prior has pulled yet. A CSV file can be kept under version control and
#' read by any tool.
#'
#' @param path Path of the CSV file. It is created with a header if it does
#'   not exist.
#' @param fit A fit from [best_fit()].
#' @param experiment Name or identifier of the test.
#' @param metric Name of the metric; tests are shrunk metric by metric. In
#'   `best_registry_read()`, optional metric names to keep.
#' @param program Optional team or product area. In `best_registry_read()`,
#'   optional programs to keep.
#' @param decision Optional result of [best_decide()] for `fit`.
#' @param quality Optional result of [best_quality()] for the test; its
#'   score is stored, so the quality of a program can be followed over time.
#' @param date Date the test ended. Default today.
#' @returns `best_registry_add()` returns the rows written, invisibly.
#'   `best_registry_read()` returns a tibble with `experiment`, `metric`,
#'   `program`, `date`, `contrast`, `estimate`, `std_error`, `n_reference`,
#'   `n_treatment`, `decision`, `rope_lower`, `rope_upper`, `srm_p`,
#'   `family`, `version` and `quality`.
#' @references
#' Schultzberg, M., & `r "Fr\u00e5nberg"`, M. (2026). Bayesian inference
#' procedures for A/B testing: An overview. *arXiv*.
#' \doi{10.48550/arXiv.2608.12949}
#' @family planning
#' @export
#' @examples
#' \donttest{
#' path <- tempfile(fileext = ".csv")
#' fit <- best_fit(checkout, minutes, arm, rope = 0.25, seed = 1)
#' best_registry_add(path, fit, experiment = "new checkout", metric = "minutes")
#' best_registry_read(path)
#' unlink(path)
#' }
best_registry_add <- function(path,
                              fit,
                              experiment,
                              metric,
                              program = NA_character_,
                              decision = NULL,
                              date = Sys.Date(),
                              quality = NULL) {
  check_fit(fit)
  check_class(decision, "best2_decision", "best_decide")
  check_class(quality, "best2_quality", "best_quality")
  ok <- is.character(path) && length(path) == 1 && nzchar(path)
  if (!ok) {
    best2_abort("{.arg path} must be one file path.",
      class = "best2_error_bad_argument"
    )
  }
  for (arg in c("experiment", "metric")) {
    value <- get(arg)
    if (!is.character(value) || length(value) != 1 || !nzchar(value)) {
      best2_abort("{.arg {arg}} must be one name.",
        class = "best2_error_bad_argument"
      )
    }
  }
  family <- fit$family %||% "student"
  # Only the Student-t family puts its effect prior on the difference
  # itself; the others place it on another scale (log odds, log rates, log
  # values), so their draws of the difference are used as they are.
  fitted <- if (identical(fit$priors$preset, "classic")) {
    NULL
  } else if (family != "student") {
    NULL
  } else {
    resolve_prior(
      fit$priors$effect %||% prior_normal(0, fit$scaling$scale),
      fit$scaling$scale
    )
  }
  labels <- contrast_labels(fit)
  rows <- lapply(seq_along(labels), function(k) {
    draws <- contrast_draws(fit, k)$difference
    likelihood <- suppressWarnings(likelihood_from_draws(draws, fitted))
    data.frame(
      experiment = experiment,
      metric = metric,
      program = as.character(program),
      date = format(as.Date(date)),
      contrast = labels[k],
      estimate = likelihood$estimate,
      std_error = sqrt(likelihood$variance),
      n_reference = fit$arms$n[1],
      n_treatment = fit$arms$n[k + 1],
      decision = if (is.null(decision)) NA_character_ else decision$decision[k],
      rope_lower = fit$rope[1] %||% NA_real_,
      rope_upper = fit$rope[2] %||% NA_real_,
      srm_p = fit$srm_p %||% NA_real_,
      family = family,
      version = as.character(utils::packageVersion("best2")),
      quality = if (is.null(quality)) NA_real_ else attr(quality, "score")
    )
  })
  out <- do.call(rbind, rows)
  append_rows(out, path)
  invisible(tibble::as_tibble(out))
}

# Adds rows to the file. A file from an older version can have fewer columns;
# appending to it would put values under the wrong names, so it is read,
# completed and written again.
append_rows <- function(rows, path, call = rlang::caller_env()) {
  if (!dir.exists(dirname(path))) {
    best2_abort(
      "The folder {.path {dirname(path)}} doesn't exist.",
      class = "best2_error_bad_argument", call = call
    )
  }
  write <- function(x, to, append = FALSE) {
    utils::write.table(x, to,
      sep = ",", row.names = FALSE, col.names = !append, append = append,
      qmethod = "double"
    )
  }
  if (!file.exists(path) || file.size(path) == 0) {
    return(write(rows, path))
  }
  header <- names(utils::read.csv(path, nrows = 1, check.names = FALSE))
  if (identical(header, names(rows))) {
    return(write(rows, path, append = TRUE))
  }
  if (!all(c("experiment", "metric", "estimate", "std_error") %in% header)) {
    best2_abort(
      c(
        "{.path {path}} is not a registry of best2.",
        "i" = "Its columns are {.var {header}}."
      ),
      class = "best2_error_bad_argument", call = call
    )
  }
  # Everything is kept as text, so a name such as "007" survives.
  old <- utils::read.csv(path, check.names = FALSE, colClasses = "character")
  rows <- as.data.frame(lapply(rows, as.character))
  old[setdiff(names(rows), header)] <- NA
  rows[setdiff(header, names(rows))] <- NA
  both <- rbind(old[names(rows)], rows)
  # Written next to the file first, so a failure never loses the record.
  draft <- tempfile("registry", dirname(path), ".csv")
  write(both, draft)
  file.rename(draft, path)
}

#' @rdname best_registry_add
#' @export
best_registry_read <- function(path, metric = NULL, program = NULL) {
  if (!is.character(path) || length(path) != 1 || !file.exists(path)) {
    best2_abort(
      "{.arg path} must be an existing registry file.",
      class = "best2_error_bad_argument"
    )
  }
  header <- names(utils::read.csv(path, nrows = 1))
  # Names stay text even when they look like numbers.
  text <- intersect(c("experiment", "metric", "program", "contrast"), header)
  out <- tibble::as_tibble(utils::read.csv(
    path,
    colClasses = stats::setNames(rep("character", length(text)), text)
  ))
  if (!is.null(metric)) out <- out[out$metric %in% metric, ]
  if (!is.null(program)) out <- out[out$program %in% program, ]
  out
}
