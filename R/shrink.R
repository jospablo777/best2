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
#' estimate exceeds the cost of the change. That rule minimizes the expected
#' loss when gains and losses count by their size (Johns, 1957; Koenker &
#' Gu, 2026, sec. 7.1). With `fdr`, the launch list is instead the longest
#' list, taken in order of the posterior probability that the effect beats
#' the cost, whose estimated share of false launches stays at or below
#' `fdr` (Koenker & Gu, 2026, prop. 7.4). Either way the print reports the
#' estimated share of launches whose true effect does not beat the cost:
#' the mean of 1 - P(effect > cost) over the launched experiments (Koenker
#' & Gu, 2026, p. 121).
#'
#' `effects = "nonparametric"` makes no assumption about the shape of the
#' distribution of true effects. It is fitted by nonparametric maximum
#' likelihood (Kiefer & Wolfowitz, 1956), which finds a discrete
#' distribution with a few points; each estimate is pulled toward the points
#' near it. It adapts to effects that cluster or are skewed, where the t and
#' normal shapes pull estimates toward the wrong value (Koenker & Gu, 2026,
#' ch. 4). The points are a device for the estimates, not groups of
#' experiments: read the shrunken estimates, not the points (Koenker & Gu,
#' 2026, sec. 5.3). Shrunken estimates come from the points; intervals come
#' from a smooth version of the distribution (Efron, 2016), since intervals from
#' a few points can miss the estimate they surround (Koenker & Gu, 2026, secs.
#' 11.3 and 11.5). The probability of beating the cost is the smaller of the
#' two, because the points alone are too sure of it. The fit is a plug-in
#' estimate, so its intervals leave out the uncertainty about the distribution
#' itself. It needs many experiments; use it with 50 or more.
#'
#' The estimates must not be shrunk already: take them from tests analysed
#' one at a time with flat or weak priors, on a common scale such as percent
#' lift. Shrinkage improves the estimates as a group; it does not control the
#' rate of false positives of any one test (Kruschke & Vanpaemel, 2015).
#'
#' @section Formulas:
#' Experiment \eqn{j = 1, \dots, J}{j = 1, ..., J} reports an estimate
#' \eqn{x_j} with standard error \eqn{s_j} of its true effect
#' \eqn{\theta_j}{theta_j}:
#' \deqn{x_j \mid \theta_j \sim N(\theta_j, s_j^2).}{x_j | theta_j ~
#'   N(theta_j, s_j^2).}
#'
#' *t and normal distributions of effects* (Azevedo et al., 2019). With
#' \eqn{u} the SD of the estimates, used as the unit of the priors,
#' \deqn{\theta_j = \mu + \tau\, z_j / \sqrt{w_j}, \quad z_j \sim N(0, 1),
#'   \quad w_j \sim \mathrm{Gamma}(\nu/2, \nu/2),}{theta_j = mu + tau z_j
#'   / sqrt(w_j),  z_j ~ N(0, 1),  w_j ~ Gamma(nu/2, nu/2),}
#' so \eqn{\theta_j}{theta_j} follows a t distribution with location
#' \eqn{\mu}{mu}, scale \eqn{\tau}{tau} and \eqn{\nu}{nu} degrees of freedom;
#' the normal distribution fixes \eqn{w_j = 1}. Priors:
#' \eqn{\mu/u \sim N(0, 1)}{mu/u ~ N(0, 1)}, \eqn{\tau/u}{tau/u} half-normal
#' with scale 1, and \eqn{\nu \sim \mathrm{Gamma}(2, 0.1)}{nu ~ Gamma(2,
#' 0.1)} restricted to \eqn{\nu > 1}{nu > 1}. The shrunken estimate is the
#' posterior mean \eqn{E(\theta_j \mid x)}{E(theta_j | x)}, which also
#' averages over \eqn{\mu, \tau, \nu}{mu, tau, nu}.
#'
#' *Nonparametric distribution* (Kiefer & Wolfowitz, 1956; Koenker & Gu,
#' 2026, ch. 4 and sec. 12.2). The distribution \eqn{G} of the
#' \eqn{\theta_j}{theta_j} is fitted on a grid \eqn{t_1 < \dots <
#' t_m}{t_1 < ... < t_m} (\eqn{m = 300}) spanning the estimates, with masses
#' \eqn{w_k \ge 0}{w_k >= 0}, by maximizing
#' \deqn{\ell(w) = \sum_j \log \sum_k w_k\, \phi_{jk}, \quad \phi_{jk} =
#'   \frac{1}{s_j}\,\phi\left(\frac{x_j - t_k}{s_j}\right), \quad \sum_k w_k
#'   = 1.}{l(w) = sum_j log sum_k w_k phi_jk,
#'   phi_jk = phi((x_j - t_k) / s_j) / s_j,  sum_k w_k = 1.}
#' At the maximum the Gateaux derivative \eqn{D(t_k) = \frac{1}{J}\sum_j
#' \phi_{jk} / f_j - 1 \le 0}{D(t_k) = mean_j(phi_jk / f_j) - 1 <= 0}, with
#' \eqn{f_j = \sum_k w_k \phi_{jk}}{f_j = sum_k w_k phi_jk}, for every
#' \eqn{k}, with equality where \eqn{w_k > 0} (Koenker & Gu, 2026, p. 230);
#' `autoplot(type = "certificate")` draws it. The posterior of experiment
#' \eqn{j} puts mass \eqn{w_k \phi_{jk} / f_j}{w_k phi_jk / f_j} on
#' \eqn{t_k}, and its mean is the shrunken estimate. Intervals use smooth
#' masses on the same grid,
#' \deqn{w_k \propto \exp(q(t_k)^\top \alpha),}{w_k proportional to
#'   exp(q(t_k)' alpha),}
#' with \eqn{q} a natural cubic spline basis with five degrees of freedom
#' and \eqn{\alpha}{alpha} maximizing \eqn{\ell(w) - \lVert \alpha
#' \rVert}{l(w) - |alpha|} (Efron, 2016; Koenker & Gu, 2026, sec. 3.3).
#'
#' *Estimated standard errors.* With `df`, the normal likelihood above is
#' replaced by the t of the standard error's degrees of freedom \eqn{d_j},
#' \deqn{(x_j - \theta_j) / s_j \sim t_{d_j},}{(x_j - theta_j) / s_j ~
#'   t(d_j),}
#' the likelihood left after integrating the unknown variance out of the
#' normal model (Koenker & Gu, 2026, sec. 6.3, p. 105). With `pool_se`,
#' each variance is first combined with the variance \eqn{s_0^2} of all the
#' tests, which counts as \eqn{d_0} degrees of freedom (Smyth, 2004, sec.
#' 3):
#' \deqn{\tilde s_j^2 = \frac{d_0 s_0^2 + d_j s_j^2}{d_0 + d_j},}{s~_j^2 =
#'   (d_0 s_0^2 + d_j s_j^2) / (d_0 + d_j),}
#' and the likelihood has \eqn{d_0 + d_j} degrees of freedom. \eqn{d_0} and
#' \eqn{s_0} come from the mean and variance of the log variances (Smyth,
#' 2004, sec. 6.2). The squared standard errors are turned into variances
#' of the outcome with the factor of two equal arms, \eqn{4 / (d_j + 2)}.
#'
#' *Launch rules.* With cost \eqn{c} and \eqn{P_j = P(\theta_j > c \mid
#' x)}{P_j = P(theta_j > c | x)}, the default launches when
#' \eqn{E(\theta_j \mid x) > c}{E(theta_j | x) > c}, the Bayes rule for a
#' loss linear in the effect (Koenker & Gu, 2026, sec. 7.1). With `fdr`,
#' experiments are taken in decreasing order of \eqn{P_j} for as long as
#' the estimated share of false launches
#' \deqn{\widehat{\mathrm{FDR}} = \frac{1}{|S|} \sum_{j \in S} (1 - P_j)}{FDR
#'   = mean of (1 - P_j) over the launched set S}
#' stays at or below `fdr` (Koenker & Gu, 2026, prop. 7.4, p. 132).
#'
#' *Robust intervals* (Armstrong et al., 2022; Koenker & Gu, 2026, sec.
#' 11.2). With \eqn{\bar x}{xbar} the mean of the estimates,
#' \eqn{\mu_2 = \max(\overline{(x_j - \bar x)^2 - s_j^2}, \epsilon)}{mu_2 =
#' max(mean((x_j - xbar)^2 - s_j^2), eps)} and \eqn{w_j = \mu_2 / (\mu_2 +
#' s_j^2)}{w_j = mu_2 / (mu_2 + s_j^2)}, the interval is
#' \deqn{\bar x + w_j (x_j - \bar x) \pm \chi_j\, w_j s_j,}{xbar + w_j (x_j
#'   - xbar) +/- chi_j w_j s_j,}
#' where \eqn{\chi_j}{chi_j} is the smallest value whose worst-case
#' non-coverage \eqn{\rho(s_j^2/\mu_2, \chi_j)}{rho(s_j^2/mu_2, chi_j)} is
#' 0.05. Here \eqn{r(t, \chi) = \Phi(-\chi - \sqrt t) + \Phi(-\chi + \sqrt
#' t)}{r(t, chi) = Phi(-chi - sqrt(t)) + Phi(-chi + sqrt(t))} is the
#' non-coverage for a squared normalized bias \eqn{t}, and
#' \eqn{\rho(m, \chi)}{rho(m, chi)} is its least concave majorant in
#' \eqn{t}, evaluated at \eqn{m}: the largest average non-coverage over all
#' distributions of effects with that second moment.
#'
#' @param data A data frame with one row per experiment.
#' @param estimate,std_error Columns of the estimates and their standard
#'   errors.
#' @param label Optional column naming each experiment.
#' @param cost Cost of a launch in the units of the estimates.
#' @param effects Distribution of true effects: `"t"` (default), `"normal"`
#'   or `"nonparametric"`.
#' @param robust_intervals `FALSE` (default) or `TRUE` to add robust
#'   empirical Bayes confidence intervals (Armstrong et al., 2022): columns
#'   `robust_center`, `robust_lower` and `robust_upper`. They cover the true
#'   effects 95% of the time on average over the experiments, for any
#'   distribution of effects with the estimated spread, and are centred on
#'   linear (normal) shrinkage toward the mean of the estimates. They are
#'   frequentist confidence intervals, unlike the credible intervals in
#'   `lower` and `upper` (Koenker & Gu, 2026, sec. 11.2).
#' @param fdr `NULL` (default) launches when the shrunken estimate beats
#'   `cost`. A number between 0 and 1 launches the longest list whose
#'   estimated share of false launches is at most `fdr`. The estimate leans on
#'   the distribution of the effects, which fewer than 50 experiments say
#'   little about. From 50 on, the probability of beating the cost is the
#'   smaller of the one from `effects` and the nonparametric one. Even so, in
#'   simulations where 80% of the changes did nothing, lists asked for 10%
#'   held about 15% of useless changes (`vignette("when-to-trust")`).
#' @param df Optional column with the degrees of freedom of each standard
#'   error, about the total rows minus 2 for a difference of two means. A
#'   small test can look precise by luck; with `df` its estimate gets the t
#'   likelihood that allows for it. Worth giving when some tests have fewer
#'   than about 50 rows; with hundreds of rows it changes nothing.
#' @param pool_se `TRUE` lets the tests share information on the spread of
#'   the outcome, so a standard error that is small by luck is raised toward
#'   what the other tests suggest (Smyth, 2004). Use it when every test
#'   measures the same outcome on similar units, such as the segments of one
#'   experiment. Needs `df`.
#' @param sampler As in [best_fit()]. The default takes `adapt_delta = 0.99`,
#'   since hierarchical models need small steps where the scale is small.
#' @param seed Seed of the fit. Not used by `"nonparametric"`, which has no
#'   random step.
#' @returns An object of class `best2_shrink`: a tibble `experiments` with
#'   `label`, `estimate`, `std.error`, the shrunken `mean`, its 95% interval
#'   `lower` and `upper`, `p_above_cost` and `launch` (with `df` and
#'   `pooled_se` when those arguments are used); a tibble
#'   `distribution` with the location and scale of the fitted distribution
#'   of effects (and `nu` for the t); `false_launch_rate`, the estimated
#'   share of launches that do not beat the cost; `expected_gain`, the sum
#'   over the launches of the shrunken estimate minus the cost, next to the
#'   same sum from the raw estimates, which the winner's curse makes larger
#'   (Koenker & Gu, 2026, sec. 4.4); and the draws of the
#'   distribution's parameters, or for `"nonparametric"` its points and
#'   their masses in `population`. `autoplot()` draws the `"forest"` and
#'   `"shrinkage"` charts.
#' @references
#' Efron, B. (2016). Empirical Bayes deconvolution estimates. *Biometrika,
#' 103*(1), 1-20. \doi{10.1093/biomet/asv068}
#'
#' Johns, M. V., Jr. (1957). Non-parametric empirical Bayes procedures.
#' *The Annals of Mathematical Statistics, 28*(3), 649-669.
#' \doi{10.1214/aoms/1177706877}
#'
#' Kiefer, J., & Wolfowitz, J. (1956). Consistency of the maximum
#' likelihood estimator in the presence of infinitely many incidental
#' parameters. *The Annals of Mathematical Statistics, 27*(4), 887-906.
#' \doi{10.1214/aoms/1177728066}
#'
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#'
#' Koenker, R., & Mizera, I. (2014). Convex optimization, shape constraints,
#' compound decisions, and empirical Bayes rules. *Journal of the American
#' Statistical Association, 109*(506), 674-685.
#' \doi{10.1080/01621459.2013.869224}
#'
#' Armstrong, T. B., Kolesar, M., & Plagborg-Moller, M. (2022). Robust
#' empirical Bayes confidence intervals. *Econometrica, 90*(6), 2567-2602.
#' \doi{10.3982/ECTA18597}
#'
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
#'
#' Smyth, G. K. (2004). Linear models and empirical Bayes methods for
#' assessing differential expression in microarray experiments.
#' *Statistical Applications in Genetics and Molecular Biology, 3*(1), 1-25.
#' \doi{10.2202/1544-6115.1027}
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
                        effects = c("t", "normal", "nonparametric"),
                        fdr = NULL,
                        robust_intervals = FALSE,
                        df = NULL,
                        pool_se = FALSE,
                        sampler = best_sampler(adapt_delta = 0.99),
                        seed = 1) {
  check_data_frame(data)
  effects <- rlang::arg_match(effects)
  check_number(cost, "cost")
  check_fdr(fdr)
  if (!rlang::is_bool(pool_se)) {
    best2_abort(
      "{.arg pool_se} must be {.code TRUE} or {.code FALSE}.",
      class = "best2_error_bad_argument"
    )
  }
  if (!rlang::is_bool(robust_intervals)) {
    best2_abort(
      "{.arg robust_intervals} must be {.code TRUE} or {.code FALSE}.",
      class = "best2_error_bad_argument"
    )
  }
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
  noise <- resolve_noise(data, se, rlang::enquo(df), pool_se)
  warn_record(x / se)
  fitted <- if (effects == "nonparametric") {
    shrink_nonparametric(x, noise$se, cost, noise$df)
  } else {
    careful_probability(
      shrink_parametric(x, noise$se, cost, effects, sampler, seed, noise$df),
      x, noise$se, cost, noise$df
    )
  }
  experiments <- tibble::tibble(
    label = labels,
    estimate = x,
    std.error = se,
    mean = fitted$mean,
    lower = fitted$lower,
    upper = fitted$upper,
    p_above_cost = fitted$p_above_cost,
    launch = launch_rule(fitted$mean, fitted$p_above_cost, cost, fdr)
  )
  if (noise$estimated) {
    experiments <- tibble::add_column(experiments,
      df = noise$df, .after = "std.error"
    )
  }
  if (pool_se) {
    experiments <- tibble::add_column(experiments,
      pooled_se = noise$se, .after = "std.error"
    )
  }
  if (robust_intervals) {
    if (min(noise$df) < 30) {
      best2_inform(
        c(
          "The robust intervals take the standard errors as known.",
          "i" = "Some have fewer than 30 degrees of freedom, so these
                 intervals can be too narrow; {.field lower} and
                 {.field upper} use {.arg df}."
        ),
        class = "best2_message_robust_known_se"
      )
    }
    robust <- ebci_intervals(x, noise$se)
    experiments$robust_center <- robust$center
    experiments$robust_lower <- robust$lower
    experiments$robust_upper <- robust$upper
  }
  structure(
    list(
      experiments = experiments,
      distribution = fitted$distribution,
      hyper = fitted$hyper,
      effect_draws = fitted$effect_draws,
      population = fitted$population,
      certificate = fitted$certificate,
      npmle = fitted$npmle,
      cost = cost,
      fdr = fdr,
      false_launch_rate = false_launch_rate(experiments),
      expected_gain = expected_gain(experiments, cost),
      effects = effects,
      pooling = noise$pooling,
      converged = fitted$converged,
      sampler = if (effects != "nonparametric") sampler,
      seed = seed
    ),
    class = "best2_shrink"
  )
}

# The advice of refit_advice() for the distribution of effects.
shrink_advice <- function(sampler, effects, mark = "`") {
  tried <- took_many_draws(sampler) && sampler$adapt_delta >= 0.999
  if (!tried) {
    return(paste0(
      "Refit with ", mark, "sampler = best_sampler(\"precise\", ",
      "adapt_delta = 0.999)", mark
    ))
  }
  other <- if (effects == "t") "normal" else "nonparametric"
  paste0(
    "A longer run does not settle this fit, so use ", mark, "effects = \"",
    other, "\"", mark
  )
}

#' Standard errors and degrees of freedom the fit uses
#' @noRd
resolve_noise <- function(data, se, df_quo, pool, call = rlang::caller_env()) {
  if (rlang::quo_is_null(df_quo)) {
    if (pool) {
      best2_abort(
        c(
          "{.arg pool_se} needs {.arg df}.",
          "i" = "The degrees of freedom say how much each standard error can
                 be trusted on its own. For the difference of two means they
                 are about the total number of rows minus 2."
        ),
        class = "best2_error_bad_argument",
        call = call
      )
    }
    return(list(se = se, df = rep(Inf, length(se)), estimated = FALSE))
  }
  name <- select_column(data, df_quo, "df", call = call)
  df <- check_df(data[[name]], name, call = call)
  if (!pool) {
    return(list(se = se, df = df, estimated = TRUE))
  }
  pooled <- pool_variances(se, df)
  list(
    se = pooled$se, df = pooled$df, estimated = TRUE,
    pooling = pooled[c("prior_df", "prior_sd")]
  )
}

#' The probability of beating the cost when no single shape is sure
#'
#' A t distribution of effects can't say that most changes do nothing and the
#' rest work. When that is the truth its probabilities are too high: lists
#' asked for 10% of false launches held 20% to 32% with 200 experiments
#' (validation/launches.R). From 50 experiments on, the nonparametric fit can
#' tell, and the smaller of the two probabilities is used.
#' @noRd
careful_probability <- function(fitted, x, se, cost, df) {
  if (length(x) < 50) {
    return(fitted)
  }
  free <- suppressWarnings(shrink_nonparametric(x, se, cost, df))
  fitted$p_above_cost <- pmin(fitted$p_above_cost, free$p_above_cost)
  fitted
}

#' Fit a t or normal distribution of effects with Stan
#' @noRd
shrink_parametric <- function(x, se, cost, effects, sampler, seed,
                              df = rep(Inf, length(x))) {
  unit <- stats::sd(x)
  if (!is.finite(unit) || unit == 0) {
    unit <- stats::median(se)
  }
  stanfit <- sample_stan(
    "shrink",
    list(
      J = length(x), estimate = x / unit, se = se / unit,
      gaussian = as.integer(effects == "normal"),
      known_se = as.integer(all(df >= max_df)),
      df = as.array(pmin(df, max_df))
    ), sampler, seed,
    # Two parameters per test, whose steps are short.
    work = 10 * length(x),
    label = paste("Learning from", length(x), "tests"),
    pars = c("location", "scale", "nu", "effect"), include = TRUE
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
    advice <- shrink_advice(sampler, effects)
    best2_warn(
      c(
        "The fit of the distribution of effects did not converge.",
        "i" = "{advice}?"
      ),
      class = "best2_warning_not_converged"
    )
  }
  list(
    mean = unname(colMeans(effect)),
    lower = unname(apply(effect, 2, stats::quantile, 0.025, names = FALSE)),
    upper = unname(apply(effect, 2, stats::quantile, 0.975, names = FALSE)),
    p_above_cost = unname(colMeans(effect > cost)),
    distribution = tibble::tibble(
      parameter = c("location", "scale", "nu"),
      median = vapply(hyper, stats::median, numeric(1)),
      lower = vapply(hyper, stats::quantile, numeric(1), 0.025),
      upper = vapply(hyper, stats::quantile, numeric(1), 0.975)
    ),
    hyper = hyper,
    effect_draws = thin_effects(effect),
    population = NULL,
    certificate = NULL,
    converged = converged
  )
}

# A record with only winners teaches that every change works. A program where
# half of the tests reach 1.96 gives ten of them in a row once in a thousand.
warn_record <- function(z) {
  n <- length(z)
  if (n >= 10 && all(abs(z) > 1.96)) {
    best2_warn(
      c(
        "All the {n} tests of this record are significant.",
        "x" = "If the others were left out, the fit learns that every change
               works and hardly corrects the winners.",
        "i" = "Add every finished test, whatever its result."
      ),
      class = "best2_warning_only_winners"
    )
  } else if (n < 20) {
    best2_inform(
      c(
        "{n} tests say little about how true effects are spread.",
        "i" = "The correction leans on the shape chosen in {.arg effects}. From
               20 tests on, the record speaks for itself."
      ),
      class = "best2_message_few_tests"
    )
  }
}

# At most 1,000 draws of each effect, for sums over experiments: 8 KB each.
thin_effects <- function(effect, size = 1000L) {
  keep <- unique(round(seq(1, nrow(effect), length.out = size)))
  unname(effect[keep, , drop = FALSE])
}

#' Fit the distribution of effects by nonparametric maximum likelihood
#' @noRd
shrink_nonparametric <- function(x, se, cost, df = Inf) {
  fit <- npmle_fit(x, se, df)
  if (!fit$converged) {
    best2_warn(
      c(
        "The nonparametric fit stopped before reaching its maximum.",
        "i" = "The largest Gateaux derivative is {signif(fit$certificate, 2)};
               at the maximum it is 0 (Koenker & Gu, 2026, p. 230)."
      ),
      class = "best2_warning_not_converged"
    )
  }
  posterior <- npmle_posterior(fit, x, se, df)
  # Means come from the fitted points and intervals from a smooth distribution
  # (Koenker & Gu, 2026, secs. 11.3 and 11.5). The probability of beating the
  # cost is the smaller of the two. The points alone are too sure: a point just
  # above the cost gives all its tests a probability near 1, and a list asked
  # for 10% of false launches had 18% to 28% (validation/launches.R).
  smooth <- smooth_prior(fit, x, se, df)
  smooth_posterior <- npmle_posterior(smooth, x, se, df)
  population <- npmle_atoms(fit)
  above <- fit$grid > cost
  p_above <- pmin(
    rowSums(posterior[, above, drop = FALSE]),
    rowSums(smooth_posterior[, above, drop = FALSE])
  )
  location <- sum(population$effect * population$mass)
  spread <- sqrt(sum(population$mass * (population$effect - location)^2))
  list(
    mean = drop(posterior %*% fit$grid),
    lower = discrete_quantile(smooth_posterior, fit$grid, 0.025),
    upper = discrete_quantile(smooth_posterior, fit$grid, 0.975),
    p_above_cost = p_above,
    distribution = tibble::tibble(
      parameter = c("location", "scale"),
      median = c(location, spread),
      lower = NA_real_,
      upper = NA_real_
    ),
    hyper = NULL,
    population = population,
    certificate = fit$certificate,
    npmle = list(
      grid = fit$grid, mass = fit$mass,
      derivative = npmle_derivative(fit, x, se, df),
      smooth_mass = smooth$mass
    ),
    converged = fit$converged
  )
}

#' Launch decisions: the shrunken mean against the cost, or the longest list
#' in order of P(effect > cost) whose estimated false launch share is at
#' most `fdr` (Koenker & Gu, 2026, prop. 7.4).
#' @noRd
launch_rule <- function(mean, p_above_cost, cost, fdr) {
  if (is.null(fdr)) {
    return(mean > cost)
  }
  order_p <- order(p_above_cost, decreasing = TRUE)
  running <- cumsum(1 - p_above_cost[order_p]) / seq_along(order_p)
  size <- sum(running <= fdr)
  launch <- rep(FALSE, length(mean))
  launch[order_p[seq_len(size)]] <- TRUE
  launch
}

#' Expected total gain of the launch list
#'
#' The sum over launched experiments of the shrunken estimate minus the
#' cost, and the same sum with the raw estimates. The raw sum is larger
#' because the winners of many tests were partly lucky (the winner's curse,
#' Koenker & Gu, 2026, sec. 4.4); the gap is how much the raw estimates
#' overstate what the launches will bring.
#' @noRd
expected_gain <- function(experiments, cost) {
  launched <- experiments$launch
  c(
    shrunken = sum(experiments$mean[launched] - cost),
    raw = sum(experiments$estimate[launched] - cost)
  )
}

#' Estimated share of launches whose true effect does not beat the cost
#' (Koenker & Gu, 2026, p. 121).
#' @noRd
false_launch_rate <- function(experiments) {
  launched <- experiments$launch
  if (!any(launched)) {
    return(NA_real_)
  }
  mean(1 - experiments$p_above_cost[launched])
}

check_fdr <- function(fdr, call = rlang::caller_env()) {
  if (is.null(fdr)) {
    return(invisible())
  }
  ok <- is.numeric(fdr) && length(fdr) == 1 && !is.na(fdr) &&
    fdr > 0 && fdr < 1
  if (!ok) {
    best2_abort(
      c(
        "{.arg fdr} must be a number between 0 and 1.",
        "i" = "{.code fdr = 0.1} keeps the estimated share of false
               launches at or below 10%."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  invisible()
}

#' @export
print.best2_shrink <- function(x, ...) {
  e <- x$experiments
  d <- x$distribution
  cat(ui_strong(paste0(
    nrow(e), " experiments, ", x$effects, " distribution of true effects"
  )), "\n", sep = "")
  digits <- function(v) signif(v, 3)
  if (x$effects == "nonparametric") {
    cat("  mean effect ", digits(d$median[1]), ", spread (SD) ",
      digits(d$median[2]), ", fitted as ", nrow(x$population), " ",
      plural(nrow(x$population), "point"), " of mass\n",
      sep = ""
    )
  } else {
    cat("  typical effect ", digits(d$median[1]), ", scale ",
      digits(d$median[2]),
      if (x$effects == "t") paste0(", nu ", digits(d$median[3])) else "",
      "\n",
      sep = ""
    )
  }
  if (!is.null(x$pooling)) {
    cat("  standard errors pooled: ",
      if (is.infinite(x$pooling$prior_df)) {
        "every test gets the common spread of the outcome"
      } else {
        paste0(
          "the other tests count as ", digits(x$pooling$prior_df),
          " more degrees of freedom for each"
        )
      }, "\n",
      sep = ""
    )
  }
  moved <- abs(e$mean - e$estimate)
  distance <- pmax(abs(e$estimate - d$median[1]), 1e-12)
  pulled <- stats::median(moved / distance)
  cat("  estimates moved a median ", format_percent(min(pulled, 1)),
    " of the way to the typical effect\n",
    sep = ""
  )
  launch <- e$label[e$launch]
  rule <- if (is.null(x$fdr)) {
    paste0("shrunken estimate above ", format_limit(x$cost))
  } else {
    paste0(
      "longest list with at most ", format_level(x$fdr),
      " false launches"
    )
  }
  cat(ui_good(paste0(
    "  launch rule (", rule, "): ",
    length(launch), " of ", nrow(e),
    if (length(launch) > 0 && length(launch) <= 10) {
      paste0(" (", paste(launch, collapse = ", "), ")")
    } else {
      ""
    }
  )), "\n", sep = "")
  gain <- x$expected_gain
  if (!is.null(gain) && any(e$launch)) {
    cat("  expected total gain of these launches: ",
      signif(gain[["shrunken"]], 3),
      " (the raw estimates say ", signif(gain[["raw"]], 3), ")\n",
      sep = ""
    )
  }
  if (!is.na(x$false_launch_rate)) {
    cat("  about ", format_percent(x$false_launch_rate),
      " of these launches would not beat ", format_limit(x$cost), "\n",
      sep = ""
    )
  }
  if ("robust_lower" %in% names(e)) {
    cat(ui_muted(paste(
      "  robust_*: 95% robust EB confidence intervals (Armstrong et al.,",
      "2022), centred on linear shrinkage\n"
    )))
  }
  cat("\n")
  print(e, ...)
  invisible(x)
}

#' Draws of the true effect of a new experiment
#'
#' The posterior predictive of the fitted distribution of effects: over the
#' draws of its location, scale and nu for the t and normal fits, so their
#' uncertainty is carried along, and from the points of mass for the
#' nonparametric fit, which is a plug-in estimate.
#' @noRd
new_effects <- function(shrink, n = 4000L) {
  with_package_seed(shrink$seed, {
    if (identical(shrink$effects, "nonparametric")) {
      p <- shrink$population
      p$effect[sample.int(nrow(p), n, replace = TRUE, prob = p$mass)]
    } else {
      h <- shrink$hyper
      t <- ifelse(is.infinite(h$nu), stats::rnorm(nrow(h)),
        stats::rt(nrow(h), pmax(h$nu, 1))
      )
      h$location + h$scale * t
    }
  })
}

# Quantile of the absolute true effect under the fitted distribution, from
# the posterior predictive of a new experiment.
effect_quantile <- function(shrink, p) {
  stats::quantile(abs(new_effects(shrink)), p, names = FALSE)
}

# Posterior mean of a true effect given an estimate x with standard error se,
# under a fixed t distribution of effects (Azevedo et al., 2019, p. 44,
# note 3), by numerical integration. `df` are the degrees of freedom of the
# standard error.
shrink_mean <- function(x, se, location, scale, nu, df = Inf) {
  vapply(x, function(xi) {
    g <- function(y) {
      stats::dt((y - location) / scale, nu) / scale *
        stats::dt((y - xi) / se, df)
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
