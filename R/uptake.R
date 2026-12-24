#' The effect on the people who took the treatment
#'
#' We offer a new feature to half of the users, and only some of them try it.
#' [best_fit()] gives the effect of the *offer*, on everybody who got it. To
#' know what the feature did for the people who used it, it is tempting to
#' compare the users who tried it with those who didn't. That comparison is
#' wrong: the people who try new things were different before the test. In the
#' trial of the example it doubles the effect.
#'
#' `best_uptake()` uses the random offer instead. The offer can only change
#' the outcome of the people who took the treatment because of it, so the
#' effect on them is the effect of the offer divided by the share of people it
#' moved (Angrist et al., 1996; Imbens & Rubin, 2015, ch. 23). It is the
#' average over those people, and says nothing about the ones who would never
#' take the treatment.
#'
#' @section What it assumes:
#' * The offer was random. [best_check_data()] tests the arm sizes.
#' * The offer does nothing by itself to the people who don't take the
#'   treatment. A message that annoys those who ignore it breaks this, and the
#'   data can't tell.
#' * Nobody does the opposite of the offer: no one takes the treatment only
#'   because it was not offered.
#'
#' Use it to learn how well the treatment works. To decide on a launch, the
#' effect of the offer is usually the right number, because after the launch
#' people will also be free not to use it.
#'
#' @section Formulas:
#' With \eqn{\bar y_k}{ybar_k} the mean outcome of arm \eqn{k} and \eqn{\bar
#' w_k}{wbar_k} the share that took the treatment, the effect on the takers is
#' \deqn{\tau = \frac{\bar y_t - \bar y_r}{\bar w_t - \bar w_r}.}{tau =
#'   (ybar_t - ybar_r) / (wbar_t - wbar_r).}
#' The two means of each arm are drawn together from their joint posterior, a
#' bivariate t distribution around the sample means with their covariance
#' matrix over \eqn{n_k}, so the uncertainty of the uptake and its correlation
#' with the outcome enter the interval.
#'
#' @param data A data frame with one row per unit.
#' @param outcome Numeric or logical column with the outcome.
#' @param group Column with the arm each unit was *assigned* to.
#' @param took Logical or 0/1 column: whether the unit *took* the treatment.
#' @param reference Value of `group` that was not offered the treatment.
#'   `NULL` takes the first.
#' @param mass,interval Probability and kind of the credible interval, as in
#'   [best_effects()].
#' @param draws Posterior draws.
#' @param seed Integer seed.
#' @returns A tibble of class `best2_uptake` with three rows per treatment:
#'   `offer` (the effect of being offered the treatment), `uptake` (the share
#'   of people the offer moved to take it) and `takers` (the effect on them),
#'   each with `median`, `lower`, `upper` and `p_positive`. The attribute
#'   `naive` holds the comparison between those who took the treatment and
#'   those who didn't, which the print shows as a warning.
#' @references
#' Angrist, J. D., Imbens, G. W., & Rubin, D. B. (1996). Identification of
#' causal effects using instrumental variables. *Journal of the American
#' Statistical Association, 91*(434), 444-455.
#' \doi{10.1080/01621459.1996.10476902}
#'
#' Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
#' social, and biomedical sciences*. Cambridge University Press.
#' \doi{10.1017/CBO9781139025751}
#'
#' Sommer, A., & Zeger, S. L. (1991). On estimating efficacy from clinical
#' trials. *Statistics in Medicine, 10*(1), 45-52.
#' \doi{10.1002/sim.4780100110}
#' @family effects and decisions
#' @export
#' @examples
#' # Vitamin A was offered to the children of some villages in Indonesia, and
#' # one in five did not get it (Sommer & Zeger, 1991). Did it save lives?
#' children <- data.frame(
#'   offered = rep(c("no", "yes"), c(11588, 12094)),
#'   took = rep(c(FALSE, FALSE, TRUE), c(11588, 2419, 9675)),
#'   survived = rep(
#'     c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE),
#'     c(11514, 74, 2385, 34, 9663, 12)
#'   )
#' )
#' best_uptake(children, survived, offered, took)
best_uptake <- function(data, outcome, group, took, reference = NULL,
                        mass = 0.95, interval = interval_type(),
                        draws = 10000, seed = 1) {
  check_data_frame(data)
  outcome <- one_column(data, rlang::enquo(outcome), "outcome")
  group <- one_column(data, rlang::enquo(group), "group")
  took <- one_column(data, rlang::enquo(took), "took")
  check_mass(mass)
  interval <- rlang::arg_match(interval, c("hdi", "eti"))
  check_count(draws, "draws", min = 100)
  seed <- check_seed(seed)
  y <- data[[outcome]]
  if (is.logical(y)) {
    y <- as.numeric(y)
  }
  check_outcome(y, outcome)
  w <- data[[took]]
  known <- (is.logical(w) || is.numeric(w)) && !anyNA(w)
  if (!known || !all(w %in% c(0, 1))) {
    best2_abort(
      c(
        "{.var {took}} must be {.code TRUE} (or 1) for the units that took the
         treatment and {.code FALSE} (or 0) for the others.",
        "x" = "It has other or missing values."
      ),
      class = "best2_error_bad_argument"
    )
  }
  w <- w == 1
  g <- data[[group]]
  if (is.null(reference)) {
    values <- if (is.factor(g)) levels(droplevels(g)) else sort(unique(g))
    reference <- values[1]
  }
  coded <- code_arms(g, group, reference)
  arms <- coded$arms$name
  if (length(unique(w)) < 2) {
    best2_abort(
      c(
        "{.var {took}} is the same for everybody.",
        "i" = "With full uptake the offer and the treatment are one thing:
               compare the arms with {.fn best_fit}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  means <- with_package_seed(seed, lapply(seq_along(arms), function(k) {
    own <- coded$index == k
    mean_draws(cbind(y[own], w[own]), draws)
  }))
  rows <- lapply(seq_along(arms)[-1], function(k) {
    offer <- means[[k]][, 1] - means[[1]][, 1]
    uptake <- means[[k]][, 2] - means[[1]][, 2]
    moved <- mean(uptake)
    # The usual limit for a weak instrument, F below 10.
    if (abs(moved) < sqrt(10) * stats::sd(uptake)) {
      best2_abort(
        c(
          "The offer hardly changed who took the treatment in
           {.val {arms[k]}}: {format_percent(mean(w[coded$index == k]))} took
           it, and {format_percent(mean(w[coded$index == 1]))} in
           {.val {arms[1]}}.",
          "i" = "The effect on the takers can't be estimated. Check that
                 {.var {took}} marks who took it and not who was offered it."
        ),
        class = "best2_error_too_few_rows"
      )
    }
    if (moved < 0) {
      best2_abort(
        c(
          "Fewer units took the treatment in {.val {arms[k]}} than in
           {.val {arms[1]}}.",
          "i" = "Is {.val {arms[k]}} the arm that was not offered it? Give it
                 as {.arg reference}."
        ),
        class = "best2_error_bad_argument"
      )
    }
    value <- list(offer = offer, uptake = uptake, takers = offer / uptake)
    limits <- vapply(value, compute_interval, numeric(2),
      mass = mass, interval = interval
    )
    tibble::tibble(
      contrast = paste(arms[k], "-", arms[1]), effect = names(value),
      median = vapply(value, stats::median, numeric(1), USE.NAMES = FALSE),
      lower = unname(limits[1, ]), upper = unname(limits[2, ]),
      p_positive = vapply(value, function(v) mean(v > 0), numeric(1),
        USE.NAMES = FALSE
      )
    )
  })
  warn_mean_skewness(mean_skewness(y, as.character(g), arms))
  out <- dplyr::bind_rows(rows)
  attr(out, "names_used") <- c(outcome, took)
  attr(out, "mass") <- mass
  attr(out, "interval") <- interval
  attr(out, "naive") <- mean(y[w]) - mean(y[!w])
  attr(out, "reference_uptake") <- mean(w[coded$index == 1])
  class(out) <- c("best2_uptake", class(out))
  out
}

# Draws of the means of the columns of x: a multivariate t around the sample
# means with the sample covariance over n and n - 1 degrees of freedom, the
# posterior of normal data under the flat prior of Jeffreys. In large samples
# it holds for any data with finite variance.
mean_draws <- function(x, draws) {
  n <- nrow(x)
  if (n < 10) {
    best2_abort(
      "An arm has {n} row{?s}; 10 or more are needed.",
      class = "best2_error_too_few_rows"
    )
  }
  root <- svd(stats::cov(x) / n)
  root <- root$u %*% diag(sqrt(root$d))
  noise <- matrix(stats::rnorm(draws * ncol(x)), draws) %*% t(root)
  noise <- noise * sqrt((n - 1) / stats::rchisq(draws, n - 1))
  sweep(noise, 2, colMeans(x), "+")
}

#' @export
print.best2_uptake <- function(x, ...) {
  if (!all(c("effect", "median", "lower", "upper") %in% names(x))) {
    return(NextMethod())
  }
  names_used <- attr(x, "names_used")
  label <- interval_label(attr(x, "mass"), attr(x, "interval"))
  cat(ui_strong(paste0(
    names_used[1], ": the offer and the people who took it (", names_used[2],
    ")"
  )), "\n", sep = "")
  for (contrast in unique(x$contrast)) {
    rows <- x[x$contrast == contrast, ]
    number <- function(effect) {
      r <- rows[rows$effect == effect, ]
      paste0(
        number_text(r$median), "  ", label, " ",
        brackets(number_text(r$lower), number_text(r$upper))
      )
    }
    share <- rows$median[rows$effect == "uptake"]
    cat(
      "\n", contrast, "\n",
      "  Everybody who was offered it:  ", number("offer"), "\n",
      "  People the offer moved:        ", format_percent(share), "\n",
      ui_strong(paste0("  Those people:                  ", number("takers"))),
      "\n",
      sep = ""
    )
  }
  cat("\n", ui_warn(paste(strwrap(paste0(
    "! Comparing who took it with who didn't would say ",
    signif(attr(x, "naive"), 3), ". Don't: they chose, and they were ",
    "different before the test."
  ), width = getOption("width")), collapse = "\n")), "\n", sep = "")
  invisible(x)
}
