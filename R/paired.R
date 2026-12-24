# Paired designs: the same person before and after, two eyes, twins, matched
# stores. Each pair gives one difference, and the differences are compared
# with zero (Imbens & Rubin, 2015, ch. 10). Two groups fitted apart would
# count the spread between pairs as noise.

is_paired <- function(fit) {
  !is.null(fit$pair)
}

# One row per complete pair: the row of the treatment, with the difference
# between the two values of the pair as its outcome. The other columns are
# kept for the checks.
pair_differences <- function(data, outcome, group, pair, reference = NULL,
                             call = rlang::caller_env()) {
  id <- data[[pair]]
  if (anyNA(id)) {
    best2_abort(
      "{.var {pair}} has {sum(is.na(id))} missing value{?s}.",
      class = "best2_error_missing_values", call = call
    )
  }
  y <- data[[outcome]]
  if (is.logical(y)) {
    y <- as.numeric(y)
  }
  check_outcome(y, outcome, call = call)
  arms <- code_arms(data[[group]], group, reference, call = call)
  if (nrow(arms$arms) != 2) {
    best2_abort(
      c(
        "A paired comparison needs two arms; {.var {group}} has
         {nrow(arms$arms)}.",
        "i" = "Filter the data to the two arms to compare."
      ),
      class = "best2_error_unsupported", call = call
    )
  }
  key <- match(id, unique(id))
  repeated <- duplicated(cbind(key, arms$index))
  if (any(repeated)) {
    best2_abort(
      c(
        "Each value of {.var {pair}} may have one row in each arm;
         {.val {as.character(id[repeated][1])}} has more.",
        "i" = "Average the rows of each pair and arm first?"
      ),
      class = "best2_error_bad_argument", call = call
    )
  }
  values <- matrix(NA_real_, max(key), 2)
  values[cbind(key, arms$index)] <- y
  complete <- stats::complete.cases(values)
  if (sum(complete) < 2) {
    best2_abort(
      c(
        "Fewer than 2 values of {.var {pair}} have a row in both arms.",
        "i" = "{.arg pair} is the column that links the two rows of a pair,
               such as a person measured before and after."
      ),
      class = "best2_error_too_few_rows", call = call
    )
  }
  treated <- which(arms$index == 2)
  treated <- treated[order(key[treated])]
  treated <- treated[complete[key[treated]]]
  out <- data[treated, , drop = FALSE]
  out[[outcome]] <- values[complete, 2] - values[complete, 1]
  # Without its column of arms, fit_data() knows these rows are differences.
  out[[group]] <- NULL
  spread <- c(stats::var(values[complete, 1]), stats::var(values[complete, 2]))
  list(
    data = out,
    pair = list(
      column = pair, group = group,
      treatment = arms$arms$name[2], reference = arms$arms$name[1],
      pairs = sum(complete), dropped = sum(!complete),
      # Variance of the difference in means within pairs over that of two
      # separate groups of the same size.
      variance_ratio = stats::var(out[[outcome]]) / sum(spread),
      correlation = if (all(spread > 0)) {
        stats::cor(values[complete, 1], values[complete, 2])
      } else {
        NA_real_
      }
    )
  )
}

fit_paired <- function(data, outcome, group, pair, reference, rope, better,
                       family, priors, sampler, prior_only, seed, scaling,
                       call) {
  # The differences of 0/1 values take three values, which the t model can't
  # describe; paired rates have their own model.
  if (family == "student") {
    check_binary(data[[outcome]], outcome,
      paired = TRUE, call = rlang::caller_env()
    )
  }
  paired <- pair_differences(data, outcome, group, pair, reference,
    call = rlang::caller_env()
  )
  if (paired$pair$dropped > 0) {
    best2_inform(
      "{paired$pair$dropped} pair{?s} {?has/have} a row in only one arm and
       {?is/are} left out.",
      class = "best2_message_pairs_dropped"
    )
  }
  fit <- withr::with_options(
    list(best2.outcome_kind = "changes"),
    best_fit(
      paired$data, !!rlang::sym(outcome),
      reference = 0, rope = rope, better = better, family = family,
      priors = priors, sampler = sampler, prior_only = prior_only,
      seed = seed, scaling = scaling
    )
  )
  fit$pair <- paired$pair
  fit$contrasts$treatment <- paired$pair$treatment
  fit$contrasts$reference <- paired$pair$reference
  fit$call <- call
  fit
}

# The data that a paired fit describes, from the data the user gave: one
# difference per pair. Other fits take their data as they are.
fit_data <- function(fit, data) {
  raw <- is_paired(fit) &&
    all(c(fit$pair$group, fit$pair$column) %in% names(data))
  if (!raw) {
    return(data)
  }
  pair_differences(
    data, fit$names$outcome, fit$pair$group, fit$pair$column,
    fit$pair$reference
  )$data
}

format_pairs <- function(fit) {
  ratio <- fit$pair$variance_ratio
  paste0(
    "  The two values of a pair correlate ",
    format_number(fit$pair$correlation, 2), ": ",
    if (ratio < 1) {
      paste0(
        "the pairs are worth ", sprintf("%.1f", 1 / ratio),
        " times as many rows in two separate groups."
      )
    } else {
      "pairing gained nothing here."
    }
  )
}

# References -------------------------------------------------------------------
#
# Imbens, G. W., & Rubin, D. B. (2015). Causal inference for statistics,
# social, and biomedical sciences. Cambridge University Press.
# https://doi.org/10.1017/CBO9781139025751
