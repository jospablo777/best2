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
    base = values[complete, 1],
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
  if (!prior_only) {
    fit$pair$base <- pair_base(
      paired$base, paired$data[[outcome]], as.numeric(fit$draws$difference),
      fit$seed
    )
    fit$pair$sd_base <- stats::sd(paired$base)
  }
  fit$contrasts$treatment <- paired$pair$treatment
  fit$contrasts$reference <- paired$pair$reference
  fit$call <- call
  fit
}

#' Draws of the mean of the reference rows, for the lift of a paired fit
#'
#' The model describes the differences alone. When both values of a pair are
#' normal, the reference value given the difference is a regression on it, which
#' the differences don't inform, so its posterior under flat priors completes
#' the one of the fit (Gelman et al., 2013, sec. 14.2): at each draw of the mean
#' difference, the mean of the reference is the height of the regression line
#' there. The lift then counts that pairs with a high start may change more.
#' @param base,change The reference value and the difference of each pair.
#' @param draws The draws of the mean difference.
#' @returns One draw per draw, or `NULL` with fewer than 4 pairs.
#' @noRd
pair_base <- function(base, change, draws, seed) {
  n <- length(base)
  if (n < 4) {
    return(NULL)
  }
  away <- change - mean(change)
  squares <- sum(away^2)
  slope <- if (squares > 0) sum(away * base) / squares else 0
  rest <- base - mean(base) - slope * away
  spread <- sqrt(sum(rest^2) / (n - 2))
  from <- draws - mean(change)
  error <- spread * sqrt(1 / n + if (squares > 0) from^2 / squares else 0)
  mean(base) + slope * from +
    error * with_package_seed(seed, stats::rt(length(draws), n - 2))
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
        "the pairs are worth ", fixed_text(1 / ratio, 1),
        " times as many rows in two separate groups."
      )
    } else {
      "pairing gained nothing here."
    }
  )
}

# References -------------------------------------------------------------------
#
# Gelman, A., Carlin, J. B., Stern, H. S., Dunson, D. B., Vehtari, A., & Rubin,
# D. B. (2013). Bayesian data analysis (3rd ed.). CRC Press.
# https://doi.org/10.1201/b16018
#
# Imbens, G. W., & Rubin, D. B. (2015). Causal inference for statistics,
# social, and biomedical sciences. Cambridge University Press.
# https://doi.org/10.1017/CBO9781139025751
