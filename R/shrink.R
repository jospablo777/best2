#' Shrink the estimates of many experiments
#'
#' The experiment that looks best among many is partly lucky, so its estimate
#' is too large: the winner's curse. Fitting the distribution of true effects
#' across experiments and pulling each estimate toward it corrects this
#' (Azevedo et al., 2019). Effects of experiments at Bing, Facebook and eBay
#' were fat-tailed (p. 44), so the default distribution is a t: small
#' estimates are pulled hard toward the typical effect, large ones barely,
#' because a large true effect is rare but not impossible. A normal
#' distribution pulls every estimate by the same share and can bias the
#' large ones (Azevedo et al., 2019, p. 44).
#'
#' With `cost`, each experiment gets a launch rule: launch when the shrunken
#' estimate exceeds the cost of the change.
#'
#' The estimates must not be shrunk already: take them from tests analysed
#' one at a time with flat or weak priors, on a common scale such as percent
#' lift. Shrinkage improves the estimates as a group; it does not control the
#' rate of false positives of any one test (Kruschke & Vanpaemel, 2015).
#'
#' @param data A data frame with one row per experiment.
#' @param estimate,std_error Columns of the estimates and their standard
#'   errors.
#' @param label Optional column naming each experiment.
#' @param cost Cost of a launch in the units of the estimates.
#' @param effects `"t"` (default) or `"normal"` distribution of true effects.
#' @param sampler As in [best_fit()]. The default takes `adapt_delta = 0.95`,
#'   since hierarchical models need small steps where the scale is small.
#' @param seed Seed of the fit.
#' @returns An object of class `best2_shrink`: a tibble `experiments` with
#'   `label`, `estimate`, `std.error`, the shrunken `mean`, its 95% interval
#'   `lower` and `upper`, `p_above_cost` and `launch`; a tibble
#'   `distribution` with the location, scale and `nu` of the fitted
#'   distribution of effects; and the draws. `autoplot()` draws the
#'   `"forest"` and `"shrinkage"` charts.
#' @references
#' Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
#' Empirical Bayes estimation of treatment effects with many A/B tests: An
#' overview. *AEA Papers and Proceedings, 109*, 43-47.
#' \doi{10.1257/pandp.20191003}
#'
#' Kruschke, J. K., & Vanpaemel, W. (2015). Bayesian estimation in
#' hierarchical models. In J. R. Busemeyer, Z. Wang, J. T. Townsend, & A.
#' Eidels (Eds.), *The Oxford handbook of computational and mathematical
#' psychology* (pp. 279-299). Oxford University Press.
#' \doi{10.1093/oxfordhb/9780199957996.013.13}
#' @family planning
#' @export
#' @examples
#' \donttest{
#' set.seed(1)
#' true <- 0.2 * rt(40, 2)
#' past <- data.frame(id = 1:40, lift = true + rnorm(40, 0, 0.3), se = 0.3)
#' shrunk <- best_shrink(past, lift, se, label = id, cost = 0.1)
#' shrunk
#' autoplot(shrunk)
#' }
best_shrink <- function(data,
                        estimate,
                        std_error,
                        label = NULL,
                        cost = 0,
                        effects = c("t", "normal"),
                        sampler = best_sampler(adapt_delta = 0.95),
                        seed = 1) {
  check_data_frame(data)
  effects <- rlang::arg_match(effects)
  check_number(cost, "cost")
  seed <- check_seed(seed)
  estimate_name <- select_column(data, rlang::enquo(estimate), "estimate")
  se_name <- select_column(data, rlang::enquo(std_error), "std_error")
  label_quo <- rlang::enquo(label)
  labels <- if (rlang::quo_is_null(label_quo)) {
    as.character(seq_len(nrow(data)))
  } else {
    as.character(data[[select_column(data, label_quo, "label")]])
  }
  x <- data[[estimate_name]]
  se <- data[[se_name]]
  check_outcome(x, estimate_name)
  check_outcome(se, se_name)
  if (any(se <= 0)) {
    best2_abort(
      "Every standard error in {.var {se_name}} must be positive.",
      class = "best2_error_bad_argument"
    )
  }
  if (length(x) < 5) {
    best2_abort(
      c(
        "Shrinkage needs at least 5 experiments; there are {length(x)}.",
        "i" = "The spread of true effects can't be estimated from fewer."
      ),
      class = "best2_error_too_few_rows"
    )
  }
  unit <- stats::sd(x)
  if (!is.finite(unit) || unit == 0) {
    unit <- stats::median(se)
  }
  stanfit <- withCallingHandlers(
    rstan::sampling(
      stanmodels$shrink,
      data = list(
        J = length(x), estimate = x / unit, se = se / unit,
        gaussian = as.integer(effects == "normal")
      ),
      chains = sampler$chains, iter = sampler$iter, warmup = sampler$warmup,
      cores = resolve_cores(sampler, length(x)), seed = seed,
      control = list(adapt_delta = sampler$adapt_delta),
      pars = c("location", "scale", "nu", "effect"),
      refresh = 0, show_messages = FALSE
    ),
    warning = function(w) invokeRestart("muffleWarning")
  )
  raw <- posterior::as_draws_df(as.array(stanfit))
  effect <- as.matrix(posterior::subset_draws(
    posterior::as_draws_matrix(raw),
    variable = "effect"
  )) * unit
  hyper <- tibble::tibble(
    location = raw$location * unit,
    scale = raw$scale * unit,
    nu = if (effects == "normal") Inf else raw$nu
  )
  diagnostics <- posterior::summarise_draws(
    posterior::subset_draws(raw, variable = c("location", "scale", "nu")),
    "rhat", "ess_bulk", "ess_tail"
  )
  converged <- all(diagnostics$rhat < defaults$rhat_max, na.rm = TRUE) &&
    all(diagnostics$ess_bulk >= defaults$ess_min, na.rm = TRUE)
  if (!converged) {
    best2_warn(
      c(
        "The fit of the distribution of effects did not converge.",
        "i" = "Refit with {.code sampler = best_sampler(\"precise\",
               adapt_delta = 0.99)}?"
      ),
      class = "best2_warning_not_converged"
    )
  }
  experiments <- tibble::tibble(
    label = labels,
    estimate = x,
    std.error = se,
    mean = colMeans(effect),
    lower = apply(effect, 2, stats::quantile, 0.025, names = FALSE),
    upper = apply(effect, 2, stats::quantile, 0.975, names = FALSE),
    p_above_cost = colMeans(effect > cost),
    launch = colMeans(effect) > cost
  )
  distribution <- tibble::tibble(
    parameter = c("location", "scale", "nu"),
    median = vapply(hyper, stats::median, numeric(1)),
    lower = vapply(hyper, stats::quantile, numeric(1), 0.025),
    upper = vapply(hyper, stats::quantile, numeric(1), 0.975)
  )
  structure(
    list(
      experiments = experiments, distribution = distribution,
      hyper = hyper, cost = cost, effects = effects,
      converged = converged, seed = seed
    ),
    class = "best2_shrink"
  )
}

#' @export
print.best2_shrink <- function(x, ...) {
  e <- x$experiments
  d <- x$distribution
  cat(ui_strong(paste0(
    nrow(e), " experiments, ", x$effects, " distribution of true effects"
  )), "\n", sep = "")
  digits <- function(v) signif(v, 3)
  cat("  typical effect ", digits(d$median[1]), ", scale ",
    digits(d$median[2]),
    if (x$effects == "t") paste0(", nu ", digits(d$median[3])) else "",
    "\n",
    sep = ""
  )
  moved <- abs(e$mean - e$estimate)
  distance <- pmax(abs(e$estimate - d$median[1]), 1e-12)
  pulled <- stats::median(moved / distance)
  cat("  estimates moved a median ", format_percent(min(pulled, 1)),
    " of the way to the typical effect\n",
    sep = ""
  )
  launch <- e$label[e$launch]
  cat(ui_good(paste0(
    "  launch rule (shrunken estimate above ", format_limit(x$cost), "): ",
    length(launch), " of ", nrow(e),
    if (length(launch) > 0 && length(launch) <= 10) {
      paste0(" (", paste(launch, collapse = ", "), ")")
    } else {
      ""
    }
  )), "\n\n", sep = "")
  print(e, ...)
  invisible(x)
}

# Quantile of the absolute true effect under the fitted distribution, from
# the posterior predictive of a new experiment.
effect_quantile <- function(shrink, p) {
  h <- shrink$hyper
  new <- with_package_seed(shrink$seed, {
    t <- ifelse(is.infinite(h$nu), stats::rnorm(nrow(h)),
      stats::rt(nrow(h), pmax(h$nu, 1))
    )
    h$location + h$scale * t
  })
  stats::quantile(abs(new), p, names = FALSE)
}

# Posterior mean of a true effect given an estimate x with standard error se,
# under a fixed t distribution of effects (Azevedo et al., 2019, p. 44,
# note 3), by numerical integration.
shrink_mean <- function(x, se, location, scale, nu) {
  vapply(x, function(xi) {
    g <- function(y) {
      stats::dt((y - location) / scale, nu) / scale *
        stats::dnorm((y - xi) / se)
    }
    span <- 40 * max(scale, se)
    cuts <- c(
      min(location, xi) - span, sort(c(location, xi)),
      max(location, xi) + span
    )
    piecewise <- function(f) {
      sum(vapply(seq_len(length(cuts) - 1), function(i) {
        stats::integrate(f, cuts[i], cuts[i + 1],
          subdivisions = 1000L,
          rel.tol = 1e-10
        )$value
      }, numeric(1)))
    }
    numerator <- piecewise(function(y) y * g(y))
    denominator <- piecewise(g)
    numerator / denominator
  }, numeric(1))
}
