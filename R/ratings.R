#' Compare ratings
#'
#' Stars, satisfaction from 1 to 5, pain from 0 to 10: a rating says which
#' answer is better and not by how much. The step from 1 to 2 stars need not
#' be the step from 4 to 5. Models that take ratings as measurements can get
#' the effect wrong, even its sign (Liddell & Kruschke, 2018).
#'
#' `best_ratings()` uses only the order. It takes a random rating of each arm
#' and asks which one is higher, the question of the Mann-Whitney test
#' (Chechile, 2020), and gives the share of each answer. The net share, the
#' chance that the new one is higher minus the chance that it is lower, is
#' Cliff's delta (Cliff, 1993): 0 when no arm tends to be rated higher, 1 when
#' every rating of the treatment beats every rating of the reference.
#' `autoplot()` draws the share of each rating in the arms.
#'
#' @section Formulas:
#' The ratings of arm \eqn{k} follow the categories with shares
#' \eqn{p_{kj}}{p_kj}. With \eqn{n_{kj}}{n_kj} ratings in category \eqn{j} and
#' \eqn{\bar p_j}{pbar_j} the pooled shares, a Dirichlet prior worth half a
#' rating gives
#' \deqn{(p_{k1}, \dots, p_{kJ}) \sim \mathrm{Dirichlet}\left(n_{k1} +
#'   \tfrac{1}{2} \bar p_1, \dots, n_{kJ} + \tfrac{1}{2} \bar p_J\right),}{
#'   (p_k1, ..., p_kJ) ~ Dirichlet(n_k1 + pbar_1 / 2, ..., n_kJ + pbar_J / 2),}
#' drawn exactly. The chance that a rating of the treatment is higher is
#' \eqn{\sum_{i < j} p_{ri}\, p_{tj}}{sum over i < j of p_ri p_tj}, and the
#' net share takes away the sum over \eqn{i > j}.
#'
#' @param data A data frame with one row per rating. When one person gives
#'   several ratings they are not independent: keep one per person.
#' @param rating Column with the rating: whole numbers, or a factor whose
#'   levels go from the worst to the best.
#' @param group Column with the arm of each row.
#' @param reference Value of `group` used as reference. `NULL` takes the first.
#' @param top The lowest rating that counts as a good one, for the share of
#'   good ratings. `NULL` takes the highest rating.
#' @param mass,interval Probability and kind of the credible interval, as in
#'   [best_effects()].
#' @param draws Posterior draws.
#' @param seed Integer seed.
#' @returns A tibble of class `best2_ratings` with four rows per treatment:
#'   `net` (the net share), `higher` and `lower` (the chance that a random
#'   rating of the treatment is higher, or lower, than one of the reference)
#'   and `top` (the difference in the share of good ratings), each with
#'   `median`, `lower_limit`, `upper_limit` and `p_positive`. The attribute
#'   `shares` holds the share of each rating in each arm with its interval.
#' @references
#' Chechile, R. A. (2020). A Bayesian analysis for the Mann-Whitney statistic.
#' *Communications in Statistics - Theory and Methods, 49*(3), 670-696.
#' \doi{10.1080/03610926.2018.1549247}
#'
#' Cliff, N. (1993). Dominance statistics: Ordinal analyses to answer ordinal
#' questions. *Psychological Bulletin, 114*(3), 494-509.
#' \doi{10.1037/0033-2909.114.3.494}
#'
#' Liddell, T. M., & Kruschke, J. K. (2018). Analyzing ordinal data with
#' metric models: What could possibly go wrong? *Journal of Experimental
#' Social Psychology, 79*, 328-348. \doi{10.1016/j.jesp.2018.08.009}
#' @family effects and decisions
#' @export
#' @examples
#' set.seed(1)
#' reviews <- data.frame(
#'   packaging = rep(c("old", "new"), each = 400),
#'   stars = c(
#'     sample(1:5, 400, TRUE, c(0.10, 0.10, 0.20, 0.35, 0.25)),
#'     sample(1:5, 400, TRUE, c(0.12, 0.06, 0.12, 0.30, 0.40))
#'   )
#' )
#' ratings <- best_ratings(reviews, stars, packaging,
#'   reference = "old", top = 4
#' )
#' ratings
#' autoplot(ratings)
best_ratings <- function(data, rating, group, reference = NULL, top = NULL,
                         mass = 0.95, interval = interval_type(),
                         draws = 10000, seed = 1) {
  check_data_frame(data)
  rating <- one_column(data, rlang::enquo(rating), "rating")
  group <- one_column(data, rlang::enquo(group), "group")
  check_mass(mass)
  interval <- rlang::arg_match(interval, c("hdi", "eti"))
  check_count(draws, "draws", min = 100)
  seed <- check_seed(seed)
  coded <- code_ratings(data[[rating]], rating)
  g <- data[[group]]
  if (is.null(reference)) {
    values <- if (is.factor(g)) levels(droplevels(g)) else sort(unique(g))
    reference <- values[1]
  }
  arms <- code_arms(g, group, reference)
  names <- arms$arms$name
  j <- length(coded$levels)
  top_index <- if (is.null(top)) {
    j
  } else {
    match(as.character(top), coded$levels)
  }
  if (is.na(top_index) || top_index == 1) {
    best2_abort(
      c(
        "{.arg top} must be one of the ratings above the lowest.",
        "i" = "Ratings: {.val {coded$levels}}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  counts <- table(
    factor(arms$index, seq_along(names)), factor(coded$index, seq_len(j))
  )
  pooled <- colSums(counts) / sum(counts)
  shares <- with_package_seed(seed, lapply(seq_along(names), function(k) {
    weight <- counts[k, ] + defaults$ratings_weight * pooled
    parts <- matrix(
      stats::rgamma(draws * j, rep(weight, each = draws)), draws
    )
    parts / rowSums(parts)
  }))
  summarise <- function(value) {
    limits <- compute_interval(value, mass, interval)
    tibble::tibble(
      median = stats::median(value), lower_limit = limits[1],
      upper_limit = limits[2], p_positive = mean(value > 0)
    )
  }
  rows <- lapply(seq_along(names)[-1], function(k) {
    pair <- rating_order(shares[[1]], shares[[k]])
    good <- function(p) rowSums(p[, top_index:j, drop = FALSE])
    dplyr::bind_cols(
      tibble::tibble(
        contrast = paste(names[k], "-", names[1]),
        effect = c("net", "higher", "lower", "top")
      ),
      dplyr::bind_rows(
        summarise(pair$higher - pair$lower), summarise(pair$higher),
        summarise(pair$lower), summarise(good(shares[[k]]) - good(shares[[1]]))
      )
    )
  })
  out <- dplyr::bind_rows(rows)
  attr(out, "shares") <- dplyr::bind_rows(lapply(seq_along(names), function(k) {
    dplyr::bind_rows(lapply(seq_len(j), function(i) {
      dplyr::bind_cols(
        tibble::tibble(
          arm = names[k], rating = coded$levels[i],
          count = as.numeric(counts[k, i])
        ),
        summarise(shares[[k]][, i])[1:3]
      )
    }))
  }))
  attr(out, "rating") <- rating
  attr(out, "levels") <- coded$levels
  attr(out, "top") <- coded$levels[top_index]
  attr(out, "mass") <- mass
  attr(out, "interval") <- interval
  class(out) <- c("best2_ratings", class(out))
  out
}

# Draws of the chance that a rating of the second arm is higher, and lower,
# than one of the first, from the draws of their shares.
rating_order <- function(reference, treatment) {
  below <- function(p) {
    cumulative <- t(apply(p, 1, cumsum))
    cbind(0, cumulative[, -ncol(p), drop = FALSE])
  }
  list(
    higher = rowSums(treatment * below(reference)),
    lower = rowSums(reference * below(treatment))
  )
}

code_ratings <- function(y, name, call = rlang::caller_env()) {
  if (anyNA(y)) {
    best2_abort(
      "{.var {name}} has {sum(is.na(y))} missing rating{?s}.",
      class = "best2_error_missing_values", call = call
    )
  }
  if (is.factor(y)) {
    levels <- levels(droplevels(y))
    index <- match(as.character(y), levels)
  } else if (is.numeric(y) && all(y == round(y))) {
    levels <- sort(unique(y))
    index <- match(y, levels)
    levels <- as.character(levels)
  } else {
    best2_abort(
      c(
        "{.var {name}} must hold whole numbers or be a factor.",
        "i" = "For text answers give the order:
               {.code factor(x, levels = c(\"bad\", \"fair\", \"good\"))}."
      ),
      class = "best2_error_outcome_type", call = call
    )
  }
  if (length(levels) < 2) {
    best2_abort(
      "Every rating in {.var {name}} is the same.",
      class = "best2_error_outcome_type", call = call
    )
  }
  if (length(levels) > 30) {
    best2_abort(
      c(
        "{.var {name}} has {length(levels)} different values, too many for a
         rating.",
        "i" = "Is it a measurement? Compare it with {.fn best_fit}."
      ),
      class = "best2_error_outcome_type", call = call
    )
  }
  list(levels = levels, index = index)
}

#' @export
print.best2_ratings <- function(x, ...) {
  needed <- c("contrast", "effect", "median", "lower_limit", "upper_limit")
  if (!all(needed %in% names(x)) || is.null(attr(x, "levels"))) {
    return(NextMethod())
  }
  levels <- attr(x, "levels")
  label <- interval_label(attr(x, "mass"), attr(x, "interval"))
  cat(ui_strong(attr(x, "rating")), ui_muted(paste0(
    "  ratings from ", levels[1], " to ", levels[length(levels)]
  )), "\n", sep = "")
  points <- function(r) {
    paste0(
      signed_points(r$median), " points, ", label, " ",
      brackets(signed_points(r$lower_limit), signed_points(r$upper_limit))
    )
  }
  for (contrast in unique(x$contrast)) {
    rows <- x[x$contrast == contrast, ]
    row <- function(name) rows[rows$effect == name, ]
    arms <- strsplit(contrast, " - ", fixed = TRUE)[[1]]
    higher <- row("higher")$median
    lower <- row("lower")$median
    cat(
      "\nA random rating of ", arms[1], " against one of ", arms[2], ":\n",
      "  higher ", format_percent(higher), ", the same ",
      format_percent(1 - higher - lower), ", lower ", format_percent(lower),
      "\n",
      ui_strong(paste0("  net ", points(row("net")))), "\n",
      "  ", arms[1], " tends to be rated higher with probability ",
      format_percent(row("net")$p_positive), "\n",
      "  ratings of ", attr(x, "top"),
      if (attr(x, "top") != levels[length(levels)]) " or more", ": ",
      points(row("top")), "\n",
      sep = ""
    )
  }
  invisible(x)
}

# A difference of shares in whole points with its sign; a zero has none.
signed_points <- function(share) {
  points <- round(100 * share)
  ifelse(points == 0, "0", sprintf("%+.0f", points))
}

#' Plot the ratings of each arm
#'
#' The share of each rating in each arm, with its credible interval, so you
#' can see where the answers moved: from the middle to the top, or to both
#' ends.
#'
#' @param object A result of [best_ratings()].
#' @param style `"modern"`, `"dark"`, `"kruschke"` or a [best_style()].
#' @param ... Must be empty.
#' @returns A `ggplot`.
#' @family charts
#' @export
autoplot.best2_ratings <- function(object,
                                   style = getOption("best2.style", "modern"),
                                   ...) {
  rlang::check_dots_empty()
  style <- resolve_style(style)
  shares <- attr(object, "shares")
  levels <- attr(object, "levels")
  arms <- unique(shares$arm)
  shares$rating <- factor(shares$rating, levels)
  shares$arm <- factor(shares$arm, arms)
  others <- grDevices::colorRampPalette(
    c(style$treatment, style$muted)
  )(max(1, length(arms) - 1))
  colors <- stats::setNames(c(style$reference, others), arms)
  net <- object[object$effect == "net", ]
  first <- net[1, ]
  title <- paste0(
    sub(" - ", " against ", first$contrast, fixed = TRUE), ": net ",
    signed_points(first$median), " points, ",
    interval_label(attr(object, "mass"), attr(object, "interval")), " ",
    signed_points(first$lower_limit), " to ",
    signed_points(first$upper_limit)
  )
  dodge <- ggplot2::position_dodge(width = 0.78)
  ggplot2::ggplot(
    shares,
    ggplot2::aes(.data$rating, .data$median, fill = .data$arm)
  ) +
    ggplot2::geom_col(position = dodge, width = 0.7) +
    ggplot2::geom_linerange(
      ggplot2::aes(ymin = .data$lower_limit, ymax = .data$upper_limit),
      position = dodge, color = style$ink, linewidth = 0.6
    ) +
    ggplot2::scale_fill_manual(values = colors, name = NULL) +
    ggplot2::scale_y_continuous(
      labels = function(v) paste0(100 * v, "%"),
      expand = ggplot2::expansion(c(0, 0.08))
    ) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(paste0(
        "Bars: share of each rating in the arm (posterior median). Lines: ",
        format_level(attr(object, "mass")), " ",
        interval_label(long = TRUE, interval = attr(object, "interval")),
        ". The net share is the chance that a random rating is higher minus ",
        "the chance that it is lower."
      )),
      x = attr(object, "rating"), y = NULL,
      alt = paste0("Share of each rating by arm. ", title, ".")
    ) +
    theme_best(style) +
    ggplot2::theme(
      legend.position = "top", legend.justification = "left",
      axis.text.y = ggplot2::element_text(
        color = style$muted, size = ggplot2::rel(0.9)
      )
    )
}
