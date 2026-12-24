# Input checks and data preparation for best_fit().
#
# Everything here runs before the sampler, so an error costs milliseconds.
# prepare_data() returns a `best2_data` object: arms, scaled points and
# covariates, ready for stan.R.

check_data_frame <- function(data, call = rlang::caller_env()) {
  if (inherits(data, c("tbl_lazy", "ArrowTabular", "arrow_dplyr_query"))) {
    best2_abort(
      c(
        "{.arg data} must be in memory.",
        "i" = "It is a {.cls {class(data)[1]}} table.",
        "i" = "Call {.code dplyr::collect()} first?"
      ),
      class = "best2_error_lazy_table",
      call = call
    )
  }
  if (!is.data.frame(data)) {
    best2_abort(
      "{.arg data} must be a data frame, not {.obj_type_friendly {data}}.",
      class = "best2_error_not_data_frame",
      call = call
    )
  }
  if (nrow(data) == 0) {
    best2_abort(
      "{.arg data} has no rows.",
      class = "best2_error_too_few_rows",
      call = call
    )
  }
  if (inherits(data, "grouped_df")) {
    groups <- setdiff(names(attr(data, "groups")), ".rows")
    best2_abort(
      c(
        "{.arg data} must not be grouped.",
        "i" = "It is grouped by {.var {groups}}.",
        "i" = "Fit one model per group with {.code dplyr::group_modify()}, or
               remove the groups with {.code dplyr::ungroup()}?"
      ),
      class = "best2_error_grouped_data",
      call = call
    )
  }
}

# The data given next to a fit must be those it was made from: the same
# columns, arms and rows per arm.
check_fit_data <- function(fit, data, call = rlang::caller_env()) {
  check_data_frame(data, call = call)
  names <- fit$names
  needed <- c(names$outcome, names$group, names$covariates)
  missing <- setdiff(needed, names(data))
  if (length(missing) > 0) {
    best2_abort(
      c(
        "{.arg data} lacks the column{?s} {.var {missing}} of the fit.",
        "i" = "Give the data that {.fn best_fit} was run on."
      ),
      class = "best2_error_missing_column",
      call = call
    )
  }
  # Conversions given as counts have one row per arm, and one group has no
  # column to count.
  if (is.null(names$group) || !is.null(names$trials)) {
    return(invisible())
  }
  counts <- table(factor(as.character(data[[names$group]]), fit$arms$name))
  if (any(as.vector(counts) != fit$arms$n)) {
    best2_abort(
      c(
        "{.arg data} is not the data of the fit.",
        "x" = "Rows per arm: {as.vector(counts)} in {.arg data},
               {fit$arms$n} in the fit.",
        "i" = "If the fit used {.arg weights}, give one row per unit."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
}

check_outcome <- function(x, name, call = rlang::caller_env()) {
  if (is.logical(x)) {
    best2_abort(
      c(
        "{.var {name}} must be numeric, not logical.",
        "i" = "For conversions use {.code family = \"binomial\"}; to
               analyse them as numbers, use {.code as.numeric({name})}?"
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  if (!is.numeric(x)) {
    best2_abort(
      "{.var {name}} must be numeric, not {.obj_type_friendly {x}}.",
      class = "best2_error_outcome_type",
      call = call
    )
  }
  n_missing <- sum(is.na(x))
  if (n_missing > 0) {
    best2_abort(
      c(
        "{.var {name}} has {n_missing} missing value{?s}.",
        "i" = "Remove them with {.code tidyr::drop_na(data, {name})}, or
               impute them first."
      ),
      class = "best2_error_missing_values",
      call = call
    )
  }
  n_infinite <- sum(is.infinite(x))
  if (n_infinite > 0) {
    rows <- utils::head(which(is.infinite(x)), 5)
    best2_abort(
      c(
        "{.var {name}} has {n_infinite} infinite value{?s}.",
        "x" = "Rows: {rows}{if (n_infinite > 5) ', ...'}."
      ),
      class = "best2_error_infinite_values",
      call = call
    )
  }
}

# Codes the arms. The reference is arm 1; the others follow the order of the
# factor levels, or sorted order for other types.
code_arms <- function(x, name, reference, minimum = 2,
                      call = rlang::caller_env()) {
  if (anyNA(x)) {
    best2_abort(
      c(
        "{.var {name}} has {sum(is.na(x))} missing value{?s}.",
        "i" = "Every row must belong to an arm."
      ),
      class = "best2_error_missing_values",
      call = call
    )
  }
  levels <- if (is.factor(x)) {
    levels(droplevels(x))
  } else if (is.logical(x)) {
    c("FALSE", "TRUE")[c(FALSE, TRUE) %in% x]
  } else {
    as.character(sort(unique(x)))
  }
  if (length(levels) < 2) {
    best2_abort(
      c(
        "{.var {name}} must have at least 2 values.",
        "x" = "It has {length(levels)}: {.val {levels}}."
      ),
      class = "best2_error_group_levels",
      call = call
    )
  }
  if (is.null(reference)) {
    if (is.factor(x)) {
      reference <- levels[1]
    } else if (is.logical(x)) {
      reference <- "FALSE"
    } else {
      best2_abort(
        c(
          "{.arg reference} is required because {.var {name}} is a
           {.cls {class(x)[1]}} column.",
          "i" = "Use {.code reference = {.val {levels[1]}}} or
                 {.code reference = {.val {levels[2]}}}."
        ),
        class = "best2_error_reference_required",
        call = call
      )
    }
  }
  reference <- as.character(reference)
  if (length(reference) != 1 || !reference %in% levels) {
    best2_abort(
      c(
        "{.arg reference} must be one of {.val {levels}}.",
        "x" = "You supplied {.val {reference}}."
      ),
      class = "best2_error_reference_unknown",
      call = call
    )
  }
  arm_names <- c(reference, setdiff(levels, reference))
  index <- match(as.character(x), arm_names)
  n <- tabulate(index, nbins = length(arm_names))
  if (any(n < minimum)) {
    small <- arm_names[n < minimum]
    best2_abort(
      c(
        "Each arm must have at least {minimum} row{?s}.",
        "x" = "{.val {small}} ha{?s/ve} {n[n < minimum]}."
      ),
      class = "best2_error_too_few_rows",
      call = call
    )
  }
  list(
    index = index,
    arms = tibble::tibble(
      arm = seq_along(arm_names),
      name = arm_names,
      n = n,
      role = c("reference", rep("treatment", length(arm_names) - 1))
    )
  )
}

check_constant_arms <- function(profiles, arms, outcome,
                                call = rlang::caller_env()) {
  constant <- which(vapply(profiles, function(p) p$n_distinct == 1, logical(1)))
  if (length(constant) > 0) {
    k <- constant[1]
    value <- shown_value(profiles[[k]]$sorted[1])
    best2_abort(
      c(
        "Can't estimate the scale of {arm_label(arms$name[k])}: all
         {arms$n[k]} values are {value}.",
        "i" = "Check that {.var {outcome}} is the right column?"
      ),
      class = "best2_error_constant_group",
      call = call
    )
  }
}

# A ROPE is one positive number (a symmetric region) or two increasing numbers,
# in outcome units.
check_rope <- function(rope, call = rlang::caller_env()) {
  if (is.null(rope)) {
    return(NULL)
  }
  is_finite <- is.numeric(rope) && !anyNA(rope) && all(is.finite(rope))
  is_half_width <- is_finite && length(rope) == 1 && rope > 0
  is_limits <- is_finite && length(rope) == 2 && rope[1] < rope[2]
  ok <- is_half_width || is_limits
  if (!ok) {
    best2_abort(
      c(
        "{.arg rope} must be one positive number or two increasing numbers,
         in outcome units.",
        "x" = "You supplied {rope}.",
        "i" = "Use {.code rope = 0.5} for differences between -0.5 and 0.5."
      ),
      class = "best2_error_rope_shape",
      call = call
    )
  }
  if (length(rope) == 1) c(-rope, rope) else as.numeric(rope)
}

check_allocation <- function(allocation, arms, call = rlang::caller_env()) {
  if (is.null(allocation)) {
    return(NULL)
  }
  k <- nrow(arms)
  if (k == 2 && length(allocation) == 1) {
    allocation <- c(1 - allocation, allocation)
  }
  ok <- is.numeric(allocation) && length(allocation) == k &&
    !anyNA(allocation) && all(allocation > 0) &&
    abs(sum(allocation) - 1) < 1e-8
  if (!ok) {
    best2_abort(
      c(
        "{.arg allocation} must give the planned share of each arm, summing
         to 1.",
        "i" = "With two arms, one number is the share of the treatment, for
               example {.code allocation = 0.5}."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  if (!is.null(names(allocation))) {
    if (!setequal(names(allocation), arms$name)) {
      best2_abort(
        c(
          "The names of {.arg allocation} must be the arms.",
          "x" = "Names: {.val {names(allocation)}}; arms: {.val {arms$name}}."
        ),
        class = "best2_error_bad_argument",
        call = call
      )
    }
    allocation <- allocation[arms$name]
  }
  unname(allocation)
}

check_covariates <- function(data, names, used, missing_covariate,
                             call = rlang::caller_env()) {
  repeated <- intersect(names, used)
  if (length(repeated) > 0) {
    best2_abort(
      "{.var {repeated}} can't be a covariate and the outcome or group.",
      class = "best2_error_covariate",
      call = call
    )
  }
  for (name in names) {
    x <- data[[name]]
    if (is_category(x)) {
      check_category(x, name, call)
      next
    }
    if (!is.numeric(x) && !is.logical(x)) {
      best2_abort(
        c(
          "Covariate {.var {name}} must hold numbers or categories, not
           {.obj_type_friendly {x}}.",
          "i" = "Turn a date into a number, such as days since sign-up?"
        ),
        class = "best2_error_covariate",
        call = call
      )
    }
    if (any(is.infinite(x))) {
      best2_abort(
        "Covariate {.var {name}} has infinite values.",
        class = "best2_error_covariate",
        call = call
      )
    }
    if (anyNA(x) && missing_covariate == "error") {
      best2_abort(
        c(
          "Covariate {.var {name}} has {sum(is.na(x))} missing value{?s}.",
          "i" = "Use {.code missing_covariate = \"indicator\"} to keep these
                 rows with an indicator of the missing value (Deng et al.,
                 2013)?"
        ),
        class = "best2_error_missing_values",
        call = call
      )
    }
    if (length(unique(x[!is.na(x)])) < 2) {
      best2_abort(
        "Covariate {.var {name}} is constant.",
        class = "best2_error_covariate",
        call = call
      )
    }
  }
}

# Covariate matrix. A category becomes one 0/1 column per level except its most
# common one, and missing categories are a level of their own. Missing numbers
# take the mean, with an indicator column (Deng et al., 2013, p. 127). With
# `info`, the covariates of a fit, new data get the levels and means of the
# data it was fitted to.
build_covariates <- function(data, names, info = NULL) {
  columns <- list()
  flags <- list()
  levels <- list()
  for (name in names) {
    x <- data[[name]]
    if (is_category(x)) {
      x <- as.character(x)
      x[is.na(x)] <- "missing"
      keep <- info$levels[[name]] %||%
        names(sort(table(x), decreasing = TRUE))[-1]
      levels[[name]] <- keep
      for (level in keep) {
        columns[[paste0(name, "_", level)]] <- as.numeric(x == level)
      }
      next
    }
    x <- as.numeric(x)
    missing <- is.na(x)
    if (any(missing)) {
      best2_inform(
        "{sum(missing)} row{?s} ha{?s/ve} no value of {.var {name}}; they use
         the mean and an indicator.",
        class = "best2_message_missing_covariate"
      )
      x[missing] <- if (is.null(info)) {
        mean(x, na.rm = TRUE)
      } else {
        info$mean[[name]]
      }
      flags[[paste0(name, "_missing")]] <- as.numeric(missing)
    }
    columns[[name]] <- x
  }
  columns <- c(columns, flags)
  if (length(columns) == 0) {
    return(matrix(numeric(), nrow = nrow(data), ncol = 0))
  }
  out <- do.call(cbind, columns)
  attr(out, "levels") <- levels
  out
}

check_category <- function(x, name, call) {
  levels <- unique(as.character(x))
  if (length(levels) < 2) {
    best2_abort(
      "Covariate {.var {name}} is constant.",
      class = "best2_error_covariate", call = call
    )
  }
  if (length(levels) > defaults$max_levels) {
    best2_abort(
      c(
        "Covariate {.var {name}} has {length(levels)} categories; the most is
         {defaults$max_levels}.",
        "i" = "Each one costs a slope per arm. Join the rare ones, or leave the
               covariate out if it identifies the units."
      ),
      class = "best2_error_covariate", call = call
    )
  }
}

is_category <- function(x) is.factor(x) || is.character(x)

# Data checks ------------------------------------------------------------------

# Whether whole numbers could be ratings: few of them, repeated, on a scale up
# to 10, or up to 100 in steps of 5 or more. Weights in grams, ages and
# temperatures are whole numbers too, and a handful of rows has few values of
# anything.
looks_ordinal <- function(values, rows) {
  k <- length(values)
  if (k < 2 || k > defaults$ordinal_max_levels || rows < 2 * k) {
    return(FALSE)
  }
  largest <- max(abs(values))
  if (any(abs(values - round(values)) > 1e-8 * max(1, largest))) {
    return(FALSE)
  }
  largest <= 10 || (largest <= 100 && common_step(round(values)) >= 5)
}

# Greatest common divisor of whole numbers.
common_step <- function(values) {
  Reduce(function(a, b) {
    while (b > 0) {
      rest <- a %% b
      a <- b
      b <- rest
    }
    a
  }, abs(values))
}

check_ordinal <- function(y, outcome, profiles = NULL) {
  if (isTRUE(getOption("best2.linear_adjustment"))) {
    return(invisible())
  }
  values <- if (is.null(profiles)) {
    unique(y)
  } else {
    many <- vapply(profiles, function(p) p$n_distinct, numeric(1))
    if (any(many > defaults$ordinal_max_levels)) {
      return(invisible())
    }
    unique(unlist(lapply(profiles, function(p) p$sorted[p$ends])))
  }
  rows <- if (is.null(profiles)) {
    length(y)
  } else {
    sum(vapply(profiles, function(p) p$n, numeric(1)))
  }
  k <- length(values)
  if (looks_ordinal(values, rows)) {
    best2_warn(
      c(
        "{.var {outcome}} looks ordinal: it takes {k} distinct values.",
        "i" = "Metric models can misestimate effects on ordinal data, even
               their sign (Liddell & Kruschke, 2018).",
        "i" = "If it counts events, such as orders per user, it is not a
               rating: use {.code family = \"count\"}, which compares mean
               counts.",
        "i" = "If it is a rating, {.fn best_ratings} compares it using only
               its order."
      ),
      class = "best2_warning_ordinal"
    )
  }
}

# A value that holds a share m / n of an arm makes the t likelihood grow like
# sigma^(nu (n - m) - m) as sigma shrinks to 0, so it has no maximum once the
# share passes nu / (1 + nu). The sampler then collapses sigma onto the value.
# Fits are refused a little before that limit, at 90% of it, for the smallest
# nu the prior allows.
degenerate_share <- function(nu_lower) {
  if (is.infinite(nu_lower)) 0.9 else 0.9 * nu_lower / (1 + nu_lower)
}

# The values that hold a large share of an arm: an error when the model can't
# describe them, and otherwise what report_masses() needs after the fit.
check_point_mass <- function(profiles, arms, nu_lower = 1,
                             call = rlang::caller_env()) {
  # The collapse guarded against is the t model's; the normal model of a
  # 0/1 outcome keeps a positive scale.
  if (isTRUE(getOption("best2.linear_adjustment"))) {
    return(invisible())
  }
  limit <- degenerate_share(nu_lower)
  # With two rows each value holds half of the arm, and nothing repeats.
  collapses <- vapply(profiles, function(p) {
    p$top_count / p$n >= limit && p$top_count > 1 && p$n_distinct > 1
  }, logical(1))
  if (any(collapses)) {
    family <- family_with_zeros(profiles)
    worst <- profiles[[which(collapses)[1]]]
    value <- shown_value(worst$top_value)
    model <- if (is.finite(nu_lower)) {
      "t"
    } else if (takes_logs()) {
      "lognormal"
    } else {
      "normal"
    }
    best2_abort(
      c(
        paste0(
          name_masses(profiles[collapses], arms$name[collapses]),
          "; the ", model, " model can't describe that."
        ),
        "i" = if (is.finite(nu_lower)) {
          "With so many equal values, the most likely t distribution
           has a scale of 0 at {value}, and the fit collapses there."
        } else {
          "The spread, and with it the interval, would come from the few
           rows that differ."
        },
        point_mass_hint(worst, value, family)
      ),
      class = "best2_error_point_mass",
      # What to use instead, for code that catches the error.
      family = family,
      call = call
    )
  }
  masses <- lapply(seq_along(profiles), function(k) {
    p <- profiles[[k]]
    share <- p$top_count / p$n
    # The 2% rule of Saeilynoja et al. (2025) needs enough rows: a value must
    # also repeat at least 5 times and 3 times as often as a typical value.
    frequent <- p$n_distinct > defaults$ordinal_max_levels &&
      p$top_count >= 5 && p$top_count >= 3 * p$median_count
    # At the edge of the range it is zeros in revenue or a cap. Inside, it takes
    # a quarter of the rows, half of the way to the limit, to move the center,
    # and a value that comes up like its neighbors is there by rounding.
    at_edge <- p$top_value %in% p$sorted[c(1, p$n)]
    large <- share >= defaults$large_mass_share
    special <- if (at_edge) {
      share > defaults$point_mass_share
    } else {
      large && stands_out(p$top_count, neighbor_counts(p))
    }
    if (frequent && special) {
      list(arm = k, name = arms$name[k], profile = p, large = large)
    }
  })
  invisible(Filter(Negate(is.null), masses))
}

# Rounded values repeat too, each about as often as its neighbors, up to chance
# (a Poisson count).
stands_out <- function(count, near) {
  count >= 5 && count > 2 * mean(near) + 4 * sqrt(mean(near))
}

# How often the values next to the most common one come up.
neighbor_counts <- function(profile) {
  below <- profile$sorted[profile$sorted < profile$top_value]
  above <- profile$sorted[profile$sorted > profile$top_value]
  c(
    if (length(below) > 0) sum(below == below[length(below)]),
    if (length(above) > 0) sum(above == above[1])
  )
}

# A value that holds a quarter of an arm pulls the center of the t model to it,
# and near half of the rows the interval shrinks around that value as well. How
# much depends on where the value is, so the fit itself is judged: does the
# interval of its center hold the center of the other rows? The normal model
# estimates means, which every row moves by right.
report_masses <- function(fit, data, masses) {
  if (length(masses) == 0) {
    return(invisible())
  }
  outcome <- fit$names$outcome
  if (!all(is.infinite(fit$draws$nu))) {
    masses <- lapply(masses, function(m) c(m, pull_of(fit, data, m)))
    pulled <- Filter(function(m) m$large && m$pulled, masses)
    if (length(pulled) > 0) {
      return(warn_large_mass(pulled))
    }
  }
  share <- vapply(masses, function(m) {
    m$profile$top_count / m$profile$n
  }, numeric(1))
  largest <- masses[[which.max(share)]]
  value <- shown_value(largest$profile$top_value)
  best2_inform(
    c(
      "{.var {outcome}} has a point mass at {value}
       ({format_share(max(share))} of {arm_label(largest$name)}).",
      "i" = "The model treats {.var {outcome}} as continuous, so its
             predictions put no mass at {value}.",
      point_mass_hint(largest$profile, value)
    ),
    class = "best2_message_point_mass"
  )
}

# The interval of the center of an arm and the center of the rows that don't
# hold its most common value, both at the average covariates.
pull_of <- function(fit, data, mass) {
  y <- as.numeric(data[[fit$names$outcome]])
  mine <- if (is.null(fit$names$group)) {
    rep(TRUE, length(y))
  } else {
    as.character(data[[fit$names$group]]) == mass$name
  }
  value <- if (length(fit$names$covariates) > 0) {
    adjusted_values(fit, data)$value
  } else {
    y
  }
  others <- value[mine & y != mass$profile$top_value]
  rest <- trimmed_center(
    tibble::tibble(value = others, weight = 1, ss = 0), 0.2
  )$estimate
  center <- variable_names(nrow(fit$arms))$mu[mass$arm]
  interval <- posterior_interval(fit$draws[[center]])
  list(
    rest = rest, interval = interval,
    pulled = rest < interval[[1]] || rest > interval[[2]]
  )
}

warn_large_mass <- function(masses) {
  profiles <- lapply(masses, `[[`, "profile")
  names <- vapply(masses, `[[`, character(1), "name")
  values <- vapply(profiles, `[[`, numeric(1), "top_value")
  effect <- if (length(masses) == 1) {
    "it pulls the center to it"
  } else if (length(unique(values)) == 1) {
    "it pulls the centers to it"
  } else {
    "they pull the centers to them"
  }
  gap <- vapply(masses, function(m) {
    max(m$interval[[1]] - m$rest, m$rest - m$interval[[2]])
  }, numeric(1))
  worst <- masses[[which.max(gap)]]
  largest <- profiles[[which.max(gap)]]
  # With enough digits to see that the center of the others is outside.
  limits <- range(worst$interval)
  digits <- 3
  while (digits < 7 && signif(worst$rest, digits) %in% signif(limits, digits)) {
    digits <- digits + 1
  }
  limits <- number_text(limits, digits)
  rest <- number_text(worst$rest, digits)
  value <- shown_value(largest$top_value)
  best2_warn(
    c(
      paste0(name_masses(profiles, names), ", and ", effect, "."),
      "x" = "The {interval_label()} of the center of {arm_label(worst$name)} is
             {brackets(limits[1], limits[2])}, and the center of its other rows
             is {rest}. The difference in centers doesn't describe those rows.",
      point_mass_hint(largest, value)
    ),
    class = "best2_warning_large_mass"
  )
}

# What the model takes for the outcome: the logs of the values in the lognormal
# families, the changes in a paired design. A message speaks of the data that
# the user gave.
outcome_kind <- function() {
  getOption("best2.outcome_kind", "values")
}

takes_logs <- function() {
  outcome_kind() %in% c("logs", "logs above zero")
}

shown_value <- function(x) {
  format(if (takes_logs()) exp(x) else x)
}

# "a", or the changes in "y".
arm_label <- function(name) {
  before <- switch(outcome_kind(),
    changes = "the changes in ",
    "logs above zero" = "the values above zero of ",
    ""
  )
  paste0(before, "\"", name, "\"")
}

# "58% of "a" and 75% of "b" is the single value 0", with the three largest
# shares when there are more. cli reads the text, so braces are doubled.
name_masses <- function(profiles, names) {
  share <- vapply(profiles, function(p) p$top_count / p$n, numeric(1))
  value <- vapply(profiles, function(p) shown_value(p$top_value), character(1))
  names <- gsub("}", "}}", gsub("{", "{{", names, fixed = TRUE), fixed = TRUE)
  arm <- paste(format_share(share), "of", arm_label(names))
  shown <- utils::head(order(-share), 3)
  shown <- if (length(share) > 3) shown else seq_along(share)
  rest <- length(share) - length(shown)
  if (length(unique(value)) == 1) {
    groups <- c(arm[shown], if (rest > 0) paste(rest, "more groups"))
    return(paste(join_words(groups), "is the single value", value[1]))
  }
  groups <- paste(arm[shown], "is the single value", value[shown])
  join_words(c(groups, if (rest > 0) paste(rest, "more groups have one too")))
}

join_words <- function(x) {
  if (length(x) < 2) {
    return(x)
  }
  paste(paste(x[-length(x)], collapse = ", "), "and", x[length(x)])
}

#' Hint for an outcome with a point mass
#'
#' Zeros below positive values (revenue per visitor) have two families; any
#' other mass gets the general advice.
#' @noRd
point_mass_hint <- function(profile, value, family = "mean") {
  few <- profile$n_distinct <= defaults$ordinal_max_levels
  if (few && all(profile$sorted == round(profile$sorted))) {
    return(c(
      "i" = "If it is a rating, {.fn best_ratings} compares it using only its
             order.",
      "i" = "If it counts events, use {.code family = \"count\"}; for the means
             of anything, {.code family = \"mean\"}."
    ))
  }
  zeros_below <- profile$top_value == 0 && profile$sorted[1] >= 0 &&
    outcome_kind() != "changes"
  if (zeros_below && family == "hurdle") {
    return(c(
      "i" = "Use {.code family = \"hurdle\"}: the share above zero and the size
             of the other values, whose tail is long and looks lognormal.",
      "i" = "{.code family = \"mean\"} assumes no shape, but with this tail one
             value holds much of the spread and it misses most changes."
    ))
  }
  if (zeros_below) {
    return(c(
      "i" = "Use {.code family = \"mean\"}: it compares the means per row,
             zeros included.",
      "i" = "{.code family = \"hurdle\"} also tells the share above zero from
             the size of the other values, which must be lognormal."
    ))
  }
  c("i" = "For the means use {.code family = \"mean\"}. Or analyse the share at
           {value} and the other values separately?")
}

# The family for values with many zeros. The comparison of means is right for
# any shape. When one value holds much of the spread it sees almost no change,
# and then the hurdle family is better, if the values above zero are lognormal
# (validation/zeros.R). With 200 of them per group the test of their shape finds
# the other shapes in 85% to 100% of the samples at the 5% level; with 50 it
# misses half of them, and a wrong shape gives a mean that is off by orders of
# magnitude, so then it stays with the means.
family_with_zeros <- function(profiles) {
  positive <- lapply(profiles, function(p) p$sorted[p$sorted > 0])
  long <- max(vapply(profiles, function(p) {
    tail_share(p$sorted, rep("a", p$n), "a")
  }, numeric(1))) >= defaults$tail_share
  enough <- min(lengths(positive)) >= 200
  none_below <- all(vapply(profiles, function(p) p$sorted[1] >= 0, logical(1)))
  if (!long || !enough || !none_below) {
    return("mean")
  }
  lognormal <- vapply(positive, function(y) {
    with_package_seed(7, lognormal_gap(y))$p >= 0.05
  }, logical(1))
  if (all(lognormal)) "hurdle" else "mean"
}

# Share of pairs (reference, treatment) with equal values, from the runs of
# the sorted arms.
tie_share_sorted <- function(a, b) {
  ends_a <- run_ends(a)
  ends_b <- run_ends(b)
  fa <- diff(c(0L, ends_a)) / length(a)
  fb <- diff(c(0L, ends_b)) / length(b)
  common <- match(a[ends_a], b[ends_b])
  sum(fa * fb[common], na.rm = TRUE)
}


# The share of tied pairs is at most the largest share of one value in either
# arm, so the exact count is needed only when both arms have a large tie.
check_ties <- function(profiles) {
  if (isTRUE(getOption("best2.linear_adjustment"))) {
    return(invisible())
  }
  bound <- min(vapply(profiles, function(p) p$top_count / p$n, numeric(1)))
  if (bound <= defaults$tie_share) {
    return(invisible())
  }
  share <- tie_share_sorted(profiles[[1]]$sorted, profiles[[2]]$sorted)
  if (share > defaults$tie_share) {
    best2_inform(
      c(
        "{format_share(share)} of pairs across the arms are tied.",
        "i" = "Superiority from the model treats the outcome as continuous;
               {.fn best_check} reports the empirical value with ties."
      ),
      class = "best2_message_ties"
    )
  }
}

srm_test <- function(n, allocation) {
  expected <- sum(n) * allocation
  statistic <- sum((n - expected)^2 / expected)
  stats::pchisq(statistic, df = length(n) - 1, lower.tail = FALSE)
}

check_srm <- function(arms, allocation) {
  if (is.null(allocation)) {
    return(invisible(NA_real_))
  }
  p <- srm_test(arms$n, allocation)
  if (p < defaults$srm_p) {
    planned <- paste(format_level(allocation), collapse = " / ")
    observed <- paste(arms$n, collapse = " / ")
    best2_warn(
      c(
        "The arm sizes don't match the planned allocation.",
        "x" = "Planned {planned}; observed {observed} rows
               (p = {signif(p, 2)}).",
        "i" = "A broken assignment can bias every estimate. Check it before
               reading the effect?"
      ),
      class = "best2_warning_srm"
    )
  }
  invisible(p)
}

# A covariate that predicts the outcome exactly within an arm leaves no
# residual spread, and the model has nothing to estimate the scale from.
check_exact_covariates <- function(residual, z, index, arms, names,
                                   call = rlang::caller_env()) {
  for (k in arms$arm) {
    rows <- index == k
    raw <- stats::sd(z[rows])
    if (is.finite(raw) && raw > 0 && stats::sd(residual[rows]) < 1e-8 * raw) {
      best2_abort(
        c(
          "The covariates predict {.var {arms$name[k]}} exactly.",
          "i" = "In that arm the outcome is a linear function of
                 {.var {names}}, so no variation is left to compare.",
          "i" = "Is a covariate the outcome itself, or computed from it?"
        ),
        class = "best2_error_exact_covariate",
        call = call
      )
    }
  }
  invisible()
}

# A covariate that is a combination of others has no slope of its own: the data
# say nothing about how to share the effect between them.
check_collinear_covariates <- function(x, call = rlang::caller_env()) {
  if (ncol(x) < 2) {
    return(invisible())
  }
  q <- qr(cbind(1, scale(x, scale = FALSE)))
  if (q$rank == ncol(x) + 1) {
    return(invisible())
  }
  fixed <- colnames(x)[q$pivot[seq(q$rank + 1, ncol(x) + 1)] - 1]
  one <- length(fixed) == 1
  best2_abort(
    c(
      "{.var {fixed}} {if (one) 'is' else 'are'} a linear combination of the
       other covariates.",
      "i" = "Leave {if (one) 'it' else 'them'} out: the data can't tell
             {if (one) 'its slope' else 'their slopes'} from the others'."
    ),
    class = "best2_error_covariate",
    call = call
  )
}

check_rows_per_covariate <- function(arms, p) {
  if (p == 0) {
    return(invisible())
  }
  low <- arms$n / p < defaults$rows_per_covariate
  if (any(low)) {
    best2_warn(
      c(
        "{.val {arms$name[low]}} ha{?s/ve} few rows for {p} covariate{?s},
         so the arms share one set of slopes.",
        "i" = "Each arm gets its own slopes from about
               {defaults$rows_per_covariate} rows per covariate on (Lin, 2013);
               shared slopes assume that the covariates act alike in every
               arm."
      ),
      class = "best2_warning_few_rows_per_covariate"
    )
  }
}

# 0/1 or logical outcomes are conversions; the t model can't describe them.
check_binary <- function(y, outcome, paired = FALSE,
                         call = rlang::caller_env()) {
  # Conversions, counts and values with zeros take the normal model on
  # purpose when they have covariates; best_fit() sets this option around
  # that call only.
  if (isTRUE(getOption("best2.linear_adjustment"))) {
    return(invisible())
  }
  observed <- y[!is.na(y)]
  zero_one <- is.numeric(y) && length(unique(observed)) == 2 &&
    all(observed %in% c(0, 1))
  binary <- is.logical(y) || zero_one
  if (binary) {
    best2_abort(
      c(
        "{.var {outcome}} takes only the values 0 and 1: it records
         conversions.",
        "i" = if (paired) {
          "Use {.code family = \"binomial\"} with {.arg pair} to compare
           the rates of the same units."
        } else {
          "Use {.code family = \"binomial\"} to compare conversion rates."
        }
      ),
      class = "best2_error_binary_outcome",
      call = call
    )
  }
}

# References ----------------------------------------------------------------
#
# Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the sensitivity
# of online controlled experiments by utilizing pre-experiment data. In
# Proceedings of the Sixth ACM International Conference on Web Search and Data
# Mining (pp. 123-132). https://doi.org/10.1145/2433396.2433413
#
# Saeilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025).
# Recommendations for visual predictive checks in Bayesian workflow. Journal
# of Visualization and Interaction. https://doi.org/10.54337/jovi.v1i1.11478
