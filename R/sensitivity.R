#' Sensitivity of the result to the priors
#'
#' Two ways to see how much the result depends on the prior:
#'
#' * `"powerscale"` (default) weakens and strengthens the prior and the
#'   likelihood by power-scaling and measures how much each posterior changes,
#'   with importance sampling on the existing draws, so nothing is refitted
#'   (Kallioinen et al., 2024). A prior sensitivity of 0.05 or more means the
#'   prior matters. The pattern names the cause: the data dominate (only the
#'   likelihood matters), prior-data conflict (both matter), or weak data
#'   (only the prior matters). It cannot assess uniform priors, such as the
#'   scale priors of `best_priors("classic")`.
#' * `"refit"` fits the model again under other priors and reports the
#'   estimate and the ROPE probabilities under each, as the reporting
#'   guidelines of Kruschke (2021) ask. It needs the data. Long fits are
#'   shared out among the cores.
#'
#' @section Formulas:
#' Power-scaling the prior by \eqn{\alpha}{alpha} gives the posterior
#' \eqn{p_\alpha(\theta \mid y) \propto p(\theta)^\alpha\, p(y \mid
#' \theta)}{p_alpha(theta | y) proportional to p(theta)^alpha p(y |
#' theta)}, and likewise for the likelihood (Kallioinen et al., 2024, sec.
#' 2.1). Pareto-smoothed importance weights \eqn{p(\theta)^{\alpha -
#' 1}}{p(theta)^(alpha - 1)} on the existing draws (sec. 2.3) give the
#' weighted ECDF
#' \eqn{\hat P_\alpha}{P_alpha} of each quantity, and the sensitivity is
#' \deqn{D_{\mathrm{CJS}} = \frac{\mathrm{CJS_{dist}}(\hat P_1, \hat
#'   P_{1/(1+\delta)}) + \mathrm{CJS_{dist}}(\hat P_1, \hat
#'   P_{1+\delta})}{2 \log_2(1 + \delta)},}{D_CJS = (CJS_dist(P_1,
#'   P_(1/(1 + delta))) + CJS_dist(P_1, P_(1 + delta))) / (2 log2(1 +
#'   delta)),}
#' the derivative of the cumulative Jensen-Shannon distance with respect to
#' \eqn{\log_2 \alpha}{log2(alpha)} at \eqn{\alpha = 1}{alpha = 1}, with
#' \eqn{\delta = 0.01}{delta = 0.01} (Kallioinen et al., 2024, sec. 2.4,
#' p. 7). They suggest 0.05 as the threshold (sec. 2.4.4, p. 7).
#'
#' @param fit An object returned by [best_fit()].
#' @param method `"powerscale"` or `"refit"`.
#' @param data The data used to fit. Required for `"refit"`.
#' @param priors For `"refit"`, a named list of [best_priors()] objects.
#'   `NULL` uses the default priors, the classic priors, a normal likelihood,
#'   a prior on `nu` that keeps the standard deviation finite, and effect
#'   priors half and twice as wide as the default, after the prior of the fit
#'   (`"yours"`) if you chose one. Rates measured on the same
#'   units (`best_fit(family = "binomial", pair = )`) take no other priors:
#'   their refit puts half a unit, 2 units (the default) and 8 units of prior
#'   on the patterns, and needs no `data`.
#' @param contrast For `"refit"` with more than two arms, which treatment to
#'   compare with the reference.
#' @returns A tibble of class `best2_sensitivity`. For `"powerscale"`: one row
#'   per parameter with the prior and likelihood sensitivity and the
#'   diagnosis, with the difference of the logs (`log_difference`), where the
#'   lognormal and hurdle families have their prior. For `"refit"`: one row per
#'   prior with the median, the 95%
#'   interval and the ROPE probabilities of the difference. `autoplot()` draws
#'   the `"refit"` result.
#' @references
#' Kallioinen, N., Paananen, T., `r "B\u00fcrkner"`, P.-C., & Vehtari, A.
#' (2024).
#' Detecting and diagnosing prior and likelihood sensitivity with
#' power-scaling. *Statistics and Computing, 34*, 57.
#' \doi{10.1007/s11222-023-10366-5}
#'
#' Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
#' Human Behaviour, 5*, 1282-1291. \doi{10.1038/s41562-021-01177-7}
#' @family checks
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' if (requireNamespace("priorsense", quietly = TRUE)) best_sensitivity(fit)
#' refits <- best_sensitivity(fit, method = "refit", data = smart_drug)
#' refits
#' autoplot(refits)
#' }
best_sensitivity <- function(fit, method = c("powerscale", "refit"),
                             data = NULL, priors = NULL, contrast = 1) {
  check_result(fit)
  method <- rlang::arg_match(method)
  if (!contrast %in% seq_len(max(1, nrow(fit$arms) - 1))) {
    best2_abort(
      "{.arg contrast} must be a number from 1 to
       {max(1, nrow(fit$arms) - 1)}.",
      class = "best2_error_bad_argument"
    )
  }
  out <- if (method == "powerscale") {
    rlang::check_installed("priorsense",
      reason = "to measure sensitivity by power-scaling"
    )
    table <- powerscale_table(fit)
    if (is.null(table)) {
      best2_abort(
        c(
          "The power-scaling estimate failed for this fit.",
          "i" = "Use {.code method = \"refit\"} with the data?"
        ),
        class = "best2_error_unsupported"
      )
    }
    tibble::as_tibble(table)
  } else if (!is.null(fit$matched)) {
    # Paired rates take one prior, uniform on each rate; its weight is what
    # can change, and the patterns are stored in the fit.
    if (!is.null(priors)) {
      best2_abort(
        c(
          "Paired rates take no other priors.",
          "i" = "Leave {.arg priors} out: the refit changes the weight of the
                 prior on the patterns."
        ),
        class = "best2_error_unsupported"
      )
    }
    matched_sensitivity(fit, contrast)
  } else {
    if (is.null(data)) {
      best2_abort(
        c(
          "{.code method = \"refit\"} needs {.arg data}.",
          "i" = "The fit doesn't keep the raw data. Pass the data used to fit
                 it?"
        ),
        class = "best2_error_bad_argument"
      )
    }
    check_fit_data(fit, data)
    data <- fit_data(fit, data)
    refit_priors(
      fit, data, priors %||% alternative_priors(fit, data), contrast
    )
  }
  attr(out, "method") <- method
  attr(out, "family") <- fit$family %||% "student"
  out <- result_table(out, "best2_sensitivity")
  out
}

# Power-scaling ----------------------------------------------------------------

# Lognormal and hurdle fits have their prior on the difference of the logs. The
# difference in means also holds the spread of each arm, which can hide a prior
# that decides the difference of the logs.
log_difference_names <- function(fit) {
  if (!isTRUE(fit$family %in% c("lognormal", "hurdle"))) {
    return(character())
  }
  k <- nrow(fit$arms) - 1
  if (k == 1) "log_difference" else paste0("log_difference[", seq_len(k), "]")
}

powerscale_table <- function(fit) {
  names <- variable_names(nrow(fit$arms))
  logs <- log_difference_names(fit)
  for (k in seq_along(logs)) {
    fit$draws[[logs[k]]] <- effect_draws(fit, k)
  }
  variables <- c(names$mu, names$sigma, names$difference, logs)
  if (identical(fit$family, "survival")) {
    # The comparisons only: the prior is centred at the pooled curve, so it
    # moves the arms toward each other.
    k <- nrow(fit$arms)
    variables <- c(names$difference, if (k == 2) {
      "survival_difference"
    } else {
      paste0("survival_difference[", seq_len(k - 1), "]")
    })
  }
  if (!all(is.infinite(fit$draws$nu))) {
    variables <- c(variables, "nu")
  }
  if (fit$priors$preset == "classic") {
    best2_inform(
      c(
        "Can't check sensitivity to the uniform priors on {.field sigma}.",
        "i" = "Power-scaling leaves a uniform prior unchanged.",
        "i" = "Use {.code method = \"refit\"} for the classic priors?"
      ),
      class = "best2_message_powerscale_uniform"
    )
  }
  draws <- posterior::subset_draws(
    fit$draws,
    variable = c(variables, "lprior", "log_lik")
  )
  result <- tryCatch(
    suppressWarnings(priorsense::powerscale_sensitivity(
      draws,
      variable = variables
    )),
    error = function(e) NULL
  )
  if (is.null(result)) {
    return(NULL)
  }
  table <- as.data.frame(result)[, c("variable", "prior", "likelihood")]
  table$diagnosis <- ifelse(
    table$prior >= 0.05 & table$likelihood >= 0.05,
    "prior-data conflict",
    ifelse(
      table$prior >= 0.05,
      "weak data: the prior dominates",
      ifelse(table$likelihood >= 0.05, "data dominate",
        "little information from either"
      )
    )
  )
  table
}

# Refits -----------------------------------------------------------------------

# The prior that the user chose goes first. The others are wide, and agree with
# each other however far it takes the estimate.
alternative_priors <- function(fit, data) {
  chosen <- !is.null(fit$priors$effect) || !is.null(fit$priors$center)
  c(
    if (chosen) list("yours" = fit$priors),
    default_alternatives(fit, data)
  )
}

default_alternatives <- function(fit, data) {
  family <- fit$family %||% "student"
  if (family == "survival") {
    best2_abort(
      c(
        "The survival family has one prior, so there are no others to
         refit with.",
        "i" = "Use {.code method = \"powerscale\"}, or give {.arg priors}."
      ),
      class = "best2_error_unsupported"
    )
  }
  if (family %in% c("binomial", "count")) {
    # The default prior is on the log odds or log rate ratio, Normal(0, 1).
    out <- list(
      "default" = best_priors(),
      "effect prior half as wide" = best_priors(
        effect = prior_normal(0, 0.5)
      ),
      "effect prior twice as wide" = best_priors(
        effect = prior_normal(0, 2)
      )
    )
    if (family == "binomial") {
      out[["independent Beta(1, 1)"]] <- best_priors("independent")
    }
    return(out)
  }
  y <- as.numeric(data[[fit$names$outcome]])
  distance <- if (is.null(fit$names$group)) {
    fit$arms$reference_value - mean(y)
  } else {
    0
  }
  width <- default_spread(stats::sd(y), distance)
  base <- fit$priors
  if (family %in% c("lognormal", "hurdle")) {
    # Fitted on the log scale, where the t likelihood and the classic
    # priors are not used.
    width <- default_spread(stats::sd(log(y[y > 0])))
    return(list(
      "default" = best_priors(),
      "effect prior half as wide" = best_priors(
        effect = prior_normal(0, 0.5 * width)
      ),
      "effect prior twice as wide" = best_priors(
        effect = prior_normal(0, 2 * width)
      )
    ))
  }
  if (means_only(fit)) {
    # The t model and the classic priors compare centers.
    return(list(
      "default" = best_priors(),
      "effect prior half as wide" = best_priors(
        effect = prior_normal(0, 0.5 * width)
      ),
      "effect prior twice as wide" = best_priors(
        effect = prior_normal(0, 2 * width)
      )
    ))
  }
  list(
    "default" = best_priors(),
    "classic (Kruschke, 2013)" = best_priors("classic"),
    "normal likelihood" = best_priors(nu = prior_fixed(Inf)),
    "nu above 2.5 (finite SD)" = best_priors(
      nu = prior_exponential(mean = 27.5, lower = 2.5)
    ),
    "effect prior half as wide" = best_priors(
      effect = prior_normal(0, 0.5 * width), nu = base$nu
    ),
    "effect prior twice as wide" = best_priors(
      effect = prior_normal(0, 2 * width), nu = base$nu
    )
  )
}

refit_priors <- function(fit, data, priors, contrast = 1) {
  valid <- is.list(priors) && !is.null(names(priors)) &&
    all(vapply(priors, inherits, logical(1), "best2_priors"))
  if (!valid) {
    best2_abort(
      "{.arg priors} must be a named list of {.fn best_priors} objects.",
      class = "best2_error_bad_argument"
    )
  }
  one <- function(label, sampler) {
    refit <- if (identical(priors[[label]], fit$priors)) {
      fit
    } else {
      suppressMessages(suppressWarnings(refit_with(
        fit, data,
        priors[[label]], sampler
      )))
    }
    difference <- contrast_draws(refit, contrast)$difference
    limits <- posterior_interval(difference)
    rope <- fit$rope
    tibble::tibble(
      prior = label,
      median = stats::median(difference),
      lower = limits[1],
      upper = limits[2],
      p_lower = if (is.null(rope)) NA_real_ else mean(difference < rope[1]),
      p_inside = if (is.null(rope)) {
        NA_real_
      } else {
        mean(difference >= rope[1] & difference <= rope[2])
      },
      p_higher = if (is.null(rope)) NA_real_ else mean(difference > rope[2]),
      converged = refit$diagnostics$converged
    )
  }
  labels <- names(priors)
  rows <- map_fits(labels, one, fit$sampler,
    label = "Fitting with other priors"
  )
  dplyr::bind_rows(rows)
}

# Fits the same question with other priors, and with the scale of the first fit
# for the default ones.
refit_with <- function(fit, data, priors, sampler = fit$sampler) {
  withr::local_options(best2.fitting_again = TRUE)
  settings <- fit$settings
  group <- fit$names$group
  covariates <- fit$names$covariates
  if ((fit$family %||% "student") %in% c("lognormal", "hurdle")) {
    return(best_fit(
      data, !!rlang::sym(fit$names$outcome), !!rlang::sym(group),
      reference = fit$arms$name[1], family = fit$family,
      covariates = tidyselect::all_of(covariates),
      missing_covariate = settings$missing_covariate %||% "error",
      rope = fit$rope, better = fit$better,
      priors = priors, sampler = sampler, seed = fit$seed
    ))
  }
  if (identical(fit$family, "survival")) {
    event <- fit$names$event
    event <- if (is.null(event)) NULL else rlang::sym(event)
    return(best_fit(
      data, !!rlang::sym(fit$names$outcome), !!rlang::sym(group),
      reference = fit$arms$name[1], family = "survival",
      event = !!event, horizon = fit$horizon,
      rope = fit$rope, better = fit$better,
      priors = priors, sampler = sampler, seed = fit$seed
    ))
  }
  if (identical(fit$family, "count")) {
    exposure <- fit$names$exposure
    exposure <- if (is.null(exposure)) NULL else rlang::sym(exposure)
    return(best_fit(
      data, !!rlang::sym(fit$names$outcome), !!rlang::sym(group),
      reference = fit$arms$name[1], family = "count",
      exposure = !!exposure,
      rope = fit$rope, better = fit$better,
      priors = priors, sampler = sampler, seed = fit$seed
    ))
  }
  if (identical(fit$family, "binomial")) {
    trials <- fit$names$trials
    trials <- if (is.null(trials)) NULL else rlang::sym(trials)
    return(best_fit(
      data, !!rlang::sym(fit$names$outcome), !!rlang::sym(group),
      reference = fit$arms$name[1], family = "binomial",
      trials = !!trials,
      rope = fit$rope, better = fit$better,
      priors = priors, sampler = sampler, seed = fit$seed
    ))
  }
  family <- if (means_only(fit)) "mean" else "student"
  if (is.null(group)) {
    best_fit(
      data, !!rlang::sym(fit$names$outcome),
      reference = fit$arms$reference_value, family = family,
      rope = fit$rope, better = fit$better,
      priors = priors, sampler = sampler, seed = fit$seed,
      scaling = fit$scaling
    )
  } else {
    best_fit(
      data, !!rlang::sym(fit$names$outcome), !!rlang::sym(group),
      reference = fit$arms$name[1], family = family,
      covariates = tidyselect::all_of(covariates),
      rope = fit$rope, better = fit$better,
      missing_covariate = settings$missing_covariate %||% "error",
      priors = priors, sampler = sampler, seed = fit$seed,
      scaling = fit$scaling
    )
  }
}

#' @export
print.best2_sensitivity <- function(x, ...) {
  if (!is_whole(x)) {
    return(NextMethod())
  }
  if (identical(attr(x, "method"), "powerscale")) {
    cat(ui_strong(paste(
      "Power-scaling sensitivity (Kallioinen et al., 2024).",
      decimal_text("Values of 0.05 or more matter.")
    )), "\n", sep = "")
    sensitive <- x$variable[x$prior >= 0.05]
    cat(if (length(sensitive) == 0) {
      ui_good(paste(cli::symbol$tick, "The data dominate the prior."))
    } else {
      ui_warn(paste0(
        "! The prior matters for ", paste(sensitive, collapse = ", "),
        if (identical(attr(x, "family"), "survival")) {
          ". The events are few; wait for more."
        } else {
          ". Compare priors with method = \"refit\"."
        }
      ))
    }, "\n\n", sep = "")
  } else {
    cat(ui_strong("The difference under other priors."), "\n", sep = "")
    width <- stats::median(x$upper - x$lower)
    moved <- diff(range(x$median))
    cat(if (moved < 0.25 * width) {
      ui_good(paste(
        cli::symbol$tick, "The estimate barely moves across priors."
      ))
    } else {
      ui_warn(paste0(
        "! The estimate moves by ", signif(moved, 2), " across priors, ",
        "more than a quarter of its interval. Report the prior you chose ",
        "and why."
      ))
    }, "\n\n", sep = "")
  }
  print(tibble::as_tibble(unclass(x)), ...)
  invisible(x)
}

#' @export
autoplot.best2_sensitivity <- function(object, ...) {
  if (!identical(attr(object, "method"), "refit")) {
    best2_abort(
      "Only the {.code method = \"refit\"} result can be drawn.",
      class = "best2_error_unsupported"
    )
  }
  draw_priors(object)
}
