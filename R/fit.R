#' Estimate the difference between groups
#'
#' Fits the Student-t model of Kruschke (2013): each arm has its own center and
#' scale, and the arms share the degrees of freedom `nu`. With small `nu` the
#' t distribution gives outliers little weight. The effect is always treatment
#' minus reference, in the units of the outcome.
#'
#' @section Large data:
#' Sampling time grows with the number of rows. An arm with more than 1,000
#' rows is reduced to its distinct values when it has at most `max_points` of
#' them (see [best_sampler()]), which is exact, or otherwise to 100 bins that
#' keep each bin's mean, count and sum of squares. The bins enter the
#' likelihood through a second-order expansion, exact for the normal
#' likelihood and for tied values. `best_sampler(max_points = Inf)` uses every
#' row.
#'
#' @section Covariates:
#' Covariates must be measured before the arms were assigned. Each arm gets its
#' own slopes, with covariates centred at their mean over all arms, so the
#' centers compare arms at the same covariate values and adjustment cannot
#' lose precision against no adjustment (Lin, 2013). When an arm has more than
#' 1,000 rows, the slopes are estimated first by least squares and the
#' adjusted outcome is fitted, as in CUPED (Deng et al., 2013). The error of
#' those slopes enters the draws. It counts when the arms differ in their
#' covariates, as groups that nobody assigned at random do.
#'
#' @section What the difference estimates:
#' Every print says it in one line. The difference is in
#'
#' * `"student"`: centers, the location of a Student-t distribution. They are
#'   the means only if the values are symmetric.
#' * `"mean"`: means, whatever the shape of the values.
#' * `"binomial"`: rates, a risk difference. The log odds ratio is in the draws.
#' * `"count"`: mean counts per unit, or per unit of `exposure`. The rate ratio
#'   is in the draws.
#' * `"lognormal"`: means, if the values are lognormal. The ratio of medians is
#'   in the draws.
#' * `"hurdle"`: means per row, zeros included, if the values above zero are
#'   lognormal.
#' * `"survival"`: mean time without the event up to `horizon`. The difference
#'   in survival at the horizon is in the draws.
#'
#' With `covariates` the difference compares groups with the same covariates,
#' and it is the one of the population that the rows come from.
#'
#' @section Formulas:
#' `family = "student"`. For row \eqn{i} in arm \eqn{k}, with covariates
#' \eqn{x_i} centred at their mean over all arms,
#' \deqn{y_i \sim t_\nu(\mu_k + x_i^\top \beta_k, \sigma_k),}{y_i ~
#'   t(nu, mu_k + x_i' beta_k, sigma_k),}
#' and the difference is \eqn{\delta_k = \mu_k - \mu_1}{delta_k = mu_k -
#' mu_1}, with arm 1 the reference (Kruschke, 2013, pp. 574-575). With \eqn{m}
#' and \eqn{s} the mean and SD of the outcome over all arms, the default
#' priors are
#' \deqn{\mu_1 \sim N(m, s), \quad \delta_k \sim N(0, 2.5 s), \quad \sigma_k
#'   \sim N^+(0, 2.5 s), \quad \nu - 1 \sim \mathrm{Exponential}(1/29),}{mu_1
#'   ~ N(m, s), delta_k ~ N(0, 2.5 s), sigma_k ~ half-N(0, 2.5 s), nu - 1 ~
#'   Exponential(1/29),}
#' and \eqn{\beta_k \sim N(0, 1)}{beta_k ~ N(0, 1)} in SDs of the outcome
#' per SD of the covariate. The prior on \eqn{\nu} is that of Kruschke (2013,
#' appendix A, p. 597); see [best_priors()] for the others. When the values
#' are skewed this model is too sure about the centers. Their draws are then
#' stretched to the covariance \eqn{H^{-1} J H^{-1}}{H^-1 J H^-1}, with
#' \eqn{H^{-1}}{H^-1} the covariance of the draws and \eqn{J} that of the
#' scores of the rows (`r "M\u00fcller"`, 2013), and a message says how much
#' wider the interval is. The draws are never narrowed, and the classic
#' priors, made to repeat BEST, are left alone. With a prior on the effect
#' that you chose the model runs twice. The first run has the default prior.
#' The covariance that the stretch adds to its centers is a normal error of the
#' centers in the second one, so your prior meets the data at their real
#' precision. The fit keeps the answer of the first run as what the data say
#' without your prior.
#'
#' `family = "mean"`. The same model and priors with \eqn{\nu =
#' \infty}{nu = Inf}, a normal distribution with its own SD in each arm, so
#' \eqn{\mu_k}{mu_k} is the mean of the arm whatever the shape of the
#' outcome.
#'
#' `family = "binomial"`. With \eqn{x_k} successes in \eqn{n_k} trials,
#' \eqn{x_k \sim \mathrm{Binomial}(n_k, p_k)}{x_k ~ Binomial(n_k, p_k)} and,
#' for two arms,
#' \deqn{\mathrm{logit}\, p_1 = \beta - \psi/2, \quad \mathrm{logit}\, p_2 =
#'   \beta + \psi/2, \quad \beta \sim N(b, 2), \quad \psi \sim N(0, 1),}{
#'   logit p_1 = beta - psi/2, logit p_2 = beta + psi/2, beta ~ N(b, 2),
#'   psi ~ N(0, 1),}
#' so \eqn{\psi}{psi} is the log odds ratio (Gronau et al., 2021), and
#' \eqn{b} the log odds of the pooled rate. The difference is \eqn{p_2 - p_1}.
#' `best_priors("independent")` gives each \eqn{p_k} a Beta(1, 1) prior.
#'
#' `family = "lognormal"`. \eqn{\log y_i \sim N(\mu_k, \sigma_k)}{log y_i ~
#' N(mu_k, sigma_k)}, the student model with \eqn{\nu = \infty}{nu = Inf}
#' on the log scale. The difference compares the means
#' \deqn{E[y \mid k] = \exp(\mu_k + \sigma_k^2/2),}{E[y | k] = exp(mu_k +
#'   sigma_k^2 / 2),}
#' and `ratio_medians` is \eqn{\exp(\mu_2 - \mu_1)}{exp(mu_2 - mu_1)}.
#'
#' `family = "hurdle"`. With \eqn{\pi_k}{pi_k} the share of positive values
#' (the binomial model) and the positive values lognormal, the mean per unit
#' is
#' \deqn{E[y \mid k] = \pi_k \exp(\mu_k + \sigma_k^2/2).}{E[y | k] = pi_k
#'   exp(mu_k + sigma_k^2 / 2).}
#' The two parts share no parameter, so they are fitted separately and their
#' draws combined.
#'
#' `family = "count"`. For row \eqn{i} in arm \eqn{k} with exposure
#' \eqn{e_i},
#' \deqn{y_i \sim \mathrm{NegBinomial}(m_i, \phi_k), \quad m_i = e_i
#'   e^{\eta_k}, \quad \mathrm{Var}(y_i) = m_i (1 + m_i / \phi_k),}{y_i ~
#'   NegBinomial(m_i, phi_k), m_i = e_i exp(eta_k), Var(y_i) = m_i (1 + m_i /
#'   phi_k),}
#' with \eqn{\eta_k = \alpha + \psi_k - \bar\psi}{eta_k = alpha + psi_k -
#' mean(psi)} and \eqn{\psi_1 = 0}{psi_1 = 0}, so \eqn{\psi_k}{psi_k} is
#' the log rate ratio, as the log odds ratio is for conversions. The priors
#' are \eqn{\alpha \sim N(\log \bar y, 2)}{alpha ~ N(log mean(y), 2)}, with
#' \eqn{\bar y}{mean(y)} the pooled count per unit of exposure,
#' \eqn{\psi_k \sim N(0, 1)}{psi_k ~ N(0, 1)}, and
#' \eqn{\phi_k \sim \mathrm{InvGamma}(0.4, 0.3)}{phi_k ~ InvGamma(0.4,
#' 0.3)}, close to the penalized complexity prior of Simpson et al. (2017)
#' for the dispersion. The difference is \eqn{e^{\eta_k} -
#' e^{\eta_1}}{exp(eta_k) - exp(eta_1)}. Row \eqn{i} weighs \eqn{1 / (1 +
#' m_i / \phi_k)}{1 / (1 + m_i / phi_k)} in the rate of its arm, which is the
#' total count over the total exposure when all the exposures are equal. When
#' an arm's counts vary more than the model allows, the spread of its log rate
#' is widened to the observed variance, the sandwich variance of the rate
#' (`r "M\u00fcller"`, 2013); it is never narrowed. With a prior on the effect
#' that you chose, the log likelihood of the arm is divided by the ratio of the
#' two variances and the draws stay as they are (Ribatet et al., 2009). With
#' `covariates` the count is the outcome of the normal model of
#' `family = "mean"`.
#'
#' `family = "survival"`. No shape is assumed for the survival curve. At
#' each event time \eqn{t_j} the curve of arm \eqn{k} falls by a share
#' \eqn{h_{kj}}{h_kj}. With \eqn{n_{kj}}{n_kj} units at risk,
#' \eqn{d_{kj}}{d_kj} events and \eqn{\bar h_j}{hbar_j} the share of the
#' pooled arms, a beta process prior (Hjort, 1990) worth half a unit gives
#' \deqn{h_{kj} \sim \mathrm{Beta}\left(\tfrac{1}{2} \bar h_j + d_{kj},
#'   \tfrac{1}{2} (1 - \bar h_j) + n_{kj} - d_{kj}\right),}{h_kj ~
#'   Beta(hbar_j / 2 + d_kj, (1 - hbar_j) / 2 + n_kj - d_kj),}
#' drawn exactly, so the posterior is centred at the Kaplan-Meier curve.
#' The restricted mean survival time is
#' \deqn{\mu_k = \int_0^h S_k(t)\, dt, \quad S_k(t) = \prod_{t_j \le t} (1 -
#'   h_{kj}),}{mu_k = integral from 0 to h of S_k(t) dt, S_k(t) = product
#'   over t_j <= t of (1 - h_kj),}
#' the area under the survival curve up to the horizon \eqn{h} (Royston &
#' Parmar, 2013), and the difference is \eqn{\mu_k - \mu_1}{mu_k - mu_1}.
#' `vignette("model")` gives the sampling parameterization and the
#' approximations for large data.
#'
#' @param data A data frame with one row per observation.
#' @param outcome Numeric column with the outcome.
#' @param group Column with the arm of each row. Leave it out to compare the
#'   center of one group with the value given in `reference`.
#' @param ... These dots are for future extensions and must be empty.
#' @param reference Value of `group` used as reference. For a factor the first
#'   level is used, and for a logical column `FALSE`. Required for other types.
#'   Without `group`, the number the center is compared with (default 0).
#' @param covariates Columns used for adjustment, as a tidy selection, all of
#'   them measured before the test. Numbers get one slope per arm, or one
#'   shared by the arms when an arm has fewer than 10 rows per covariate;
#'   the draws then keep a column per arm, with equal values.
#'   Categories (text or factors, up to 20 levels) get one for each level
#'   except the most common. The difference is the effect on the population
#'   that the units come from, as it is without covariates: the interval
#'   includes the uncertainty about the mean of the covariates in that
#'   population, which matters when the slopes of the arms differ (Lin, 2013,
#'   p. 307). A prior of your own on the effect acts on that same effect.
#' @param rope Region of practical equivalence, in outcome units: one positive
#'   number `w` for the region from `-w` to `w`, or two limits. Differences
#'   inside it are too small to matter. Set it before looking at the results.
#' @param better `"higher"` if larger outcomes are better, `"lower"` otherwise.
#'   It sets the colours of the charts and the wording of decisions.
#' @param family `"student"` (default) for measured outcomes, with the
#'   Student-t model of Kruschke (2013). `"binomial"` for conversion rates:
#'   the outcome is 0/1 or logical per row, or a count of successes with
#'   `trials`, and the model is the logistic model of Gronau et al. (2021).
#'   The difference is then in proportions (0.01 is one percentage point),
#'   and the ROPE is in the same units. With `covariates`, conversions are
#'   fitted as a normal model of the 0/1 outcome with a slope per arm, the
#'   linear adjustment CUPED applies to conversion metrics; it estimates the
#'   difference in proportions and suits large tests (Lin, 2013).
#'
#'   `"mean"` for the difference in means of an outcome of any shape: a
#'   normal model of the values, whose estimates are the sample means with
#'   their standard errors. In large samples it is right whatever the
#'   distribution, so it is the safe choice for revenue or time that no
#'   family describes. It gives up the resistance of the t model to
#'   outliers, and with few rows and long tails its intervals run narrow.
#'   It describes the means and not the single values, so it has no
#'   predictions or charts of them.
#'
#'   `"lognormal"` for positive, right-skewed outcomes such as spend per
#'   buyer or time on task: log(y) is normal in each arm, and the difference
#'   is the difference in means, exp(mu + sigma^2 / 2), in outcome units. The
#'   ratio of medians is in the draws as `ratio_medians`; it needs fewer rows,
#'   because it doesn't depend on the spread of the logs. With `covariates`,
#'   the slopes are on the log scale, and each arm's mean is averaged over
#'   the covariates of all units, so the difference stays a difference in
#'   means over the population of the test.
#'
#'   `"hurdle"` for outcomes with zeros and positive values, such as revenue
#'   per visitor: the share of positive values (binomial) times the mean of
#'   the positive values (lognormal). The difference is in means per unit.
#'   With `covariates`, the outcome is fitted as a normal model with a slope
#'   per arm, the linear adjustment CUPED applies to revenue metrics, which
#'   estimates the difference in means per row for any distribution (Lin,
#'   2013).
#'
#'   `"count"` for counts of events per unit, such as orders or errors per
#'   user: a negative binomial model with its own rate and dispersion in
#'   each arm. The difference is in mean counts per unit (or per unit of
#'   `exposure`), and the rate ratio is in the draws as `rate_ratio`. With
#'   `covariates`, counts are fitted as a normal model of the count with a
#'   slope per arm, the linear adjustment CUPED applies to count metrics; it
#'   estimates the difference in mean counts whatever their distribution
#'   (Lin, 2013).
#'
#'   `"survival"` for the time until an event, such as churn or a first
#'   purchase, with units still waiting when the data were taken (right
#'   censoring): a survival curve of any shape in each arm. The difference
#'   is in restricted mean survival time, the mean time without the event up
#'   to `horizon` (Royston & Parmar, 2013), and survival at the horizon is
#'   in the draws as `survival_*`. Hazard ratios are not reported, since they
#'   drift over time even for a constant effect (Koenker & Gu, 2026, p.
#'   144).
#' @param trials For `family = "binomial"`, a column with the number of tries
#'   in each row, when `outcome` counts successes. One row per arm is enough.
#' @param exposure For `family = "count"`, a column with the time or number
#'   of chances each unit had to produce events, such as sessions or days.
#'   Means are then per unit of exposure. The model takes one rate for all the
#'   units of an arm; `best_fit()` warns when the rate changes with the
#'   exposure, and [best_ratio()] compares the totals in that case. `NULL`
#'   gives every unit an exposure of 1.
#' @param event For `family = "survival"`, a column that is 1 (or `TRUE`)
#'   when the unit's event happened at the time in `outcome`, and 0 (or
#'   `FALSE`) when the unit was still waiting then. `NULL` treats every time
#'   as an event.
#' @param horizon For `family = "survival"`, the end of the window the arms
#'   are compared over, in the units of `outcome`, such as day 30 of a
#'   retention test. Fix it before looking at the data. Some units of every
#'   arm must be followed that long; `best_fit()` warns when none was, because
#'   the rest of the curve is then a guess.
#' @param pair A column that links two rows, one in each of two arms: the
#'   person measured before and after, the twins, the matched stores. The
#'   differences within the pairs are then compared with zero (Imbens &
#'   Rubin, 2015, ch. 10). Without it the two arms count as different units,
#'   and the spread between pairs hides the effect. Pairs with a row in only
#'   one arm are left out. With `family = "binomial"`, two or more arms (up to
#'   10) measured on the same units, such as models that answer the same
#'   questions: each unit's 0/1 values form a pattern, and the rates come from
#'   the posterior of the patterns, so the comparison keeps the pairing (see
#'   `vignette("comparing-models")`).
#' @param allocation Planned share of each arm, used to check that the arm sizes
#'   match the assignment (a sample ratio mismatch check). With two arms, one
#'   number is the share of the treatment.
#' @param missing_covariate `"error"` stops when a covariate has missing
#'   values. `"indicator"` replaces them with the mean and adds an indicator
#'   column (Deng et al., 2013).
#' @param priors Priors made with [best_priors()].
#' @param sampler Sampler settings made with [best_sampler()].
#' @param prior_only If `TRUE`, sample from the prior, to see what it expects
#'   before any data. The outcome still sets the scale of the default priors.
#'   The functions that need a result, such as [best_decide()], refuse a fit of
#'   the prior alone.
#' @param seed Integer seed. `NULL` draws one from the session and stores it in
#'   the result, so the fit can be repeated.
#' @param weights Optional column of whole-number counts: how many units
#'   each row stands for, as in a table aggregated by value (`GROUP BY arm,
#'   value` with `COUNT(*)`). Each row is counted that many times. The fit
#'   holds the expanded data in memory while it prepares them, as it would
#'   the raw rows.
#' @param scaling Centre and scale used to standardize the outcome, as
#'   `list(center = , scale = )` in outcome units. The default priors are
#'   set on that scale. `NULL` takes the mean and SD of the data. Fix it when
#'   the same experiment is fitted again as data arrive, so the prior does not
#'   move between looks; [best_monitor()] passes the values of its plan.
#' @returns An object of class `best2_fit`. Use [best_effects()],
#'   [best_decide()], [tidy()][best2_fit-methods], [as_draws_df()] and
#'   [autoplot()][autoplot.best2_fit] to read it.
#' @section Warnings and notes:
#' `best_fit()` looks for what makes an answer wrong, and tells you:
#'
#' * **The design.** Users with several rows that are alike, groups whose sizes
#'   don't match the plan or an equal split, covariates that differ between the
#'   groups.
#' * **The data.** A value that holds a quarter of a group or more and pulls the
#'   center away from the other rows, ratings and yes/no values in a model for
#'   measurements, skewed values whose center and mean differ, a small group
#'   with a long tail, means that don't match the lognormal shape or have too
#'   few rows for it, a horizon that nobody reached.
#' * **The prior.** A prior of yours that the data contradict. With few rows the
#'   answer can sit on such a prior and ignore the data.
#' * **The sampler.** Chains that don't agree.
#'
#' It refuses data that would give a wrong answer without any sign of it, such
#' as those with nearly half of a group on one value. The fit keeps all the
#' messages: [best_notes()] shows them again, with what to do.
#' `vignette("good-practices")` explains each problem with charts.
#'
#' @references
#' Imbens, G. W., & Rubin, D. B. (2015). *Causal inference for statistics,
#' social, and biomedical sciences*. Cambridge University Press.
#' \doi{10.1017/CBO9781139025751}
#'
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#'
#' Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
#' Bayesian inference for the A/B test. *Journal of Statistical Software,
#' 100*(17), 1-39. \doi{10.18637/jss.v100.i17}
#'
#' Lin, W. (2013). Agnostic notes on regression adjustments to experimental
#' data: Reexamining Freedman's critique. *The Annals of Applied Statistics,
#' 7*(1), 295-318. \doi{10.1214/12-AOAS583}
#'
#' Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the sensitivity
#' of online controlled experiments by utilizing pre-experiment data.
#' *WSDM '13*, 123-132. \doi{10.1145/2433396.2433413}
#'
#' `r "M\u00fcller"`, U. K. (2013). Risk of Bayesian inference in misspecified
#' models, and the sandwich covariance matrix. *Econometrica, 81*(5),
#' 1805-1849. \doi{10.3982/ECTA9097}
#'
#' Ribatet, M., Cooley, D., & Davison, A. C. (2009). *Bayesian inference from
#' composite likelihoods, with an application to spatial extremes*. arXiv.
#' \doi{10.48550/arXiv.0911.5357}
#'
#' Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta
#' processes in models for life history data. *The Annals of Statistics,
#' 18*(3), 1259-1294. \doi{10.1214/aos/1176347749}
#'
#' Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time: An
#' alternative to the hazard ratio for the design and analysis of randomized
#' trials with a time-to-event outcome. *BMC Medical Research Methodology,
#' 13*, 152. \doi{10.1186/1471-2288-13-152}
#'
#' Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
#' duals*. Cambridge University Press.
#'
#' Simpson, D., Rue, H., Riebler, A., Martins, T. G., & `r "S\u00f8rbye"`,
#' S. H. (2017). Penalising model component complexity: A principled,
#' practical approach to constructing priors. *Statistical Science, 32*(1),
#' 1-28. \doi{10.1214/16-STS576}
#' @family fitting
#' @export
#' @examples
#' \donttest{
#' fit <- best_fit(smart_drug, iq, group, rope = 2, seed = 1)
#' fit
#' best_effects(fit)
#' }
best_fit <- function(data,
                     outcome,
                     group,
                     ...,
                     reference = NULL,
                     covariates = NULL,
                     rope = NULL,
                     better = c("higher", "lower"),
                     family = c(
                       "student", "mean", "binomial", "lognormal", "hurdle",
                       "count", "survival"
                     ),
                     trials = NULL,
                     exposure = NULL,
                     event = NULL,
                     horizon = NULL,
                     pair = NULL,
                     allocation = NULL,
                     missing_covariate = c("error", "indicator"),
                     priors = best_priors(),
                     sampler = best_sampler(),
                     prior_only = FALSE,
                     seed = NULL,
                     scaling = NULL,
                     weights = NULL) {
  rlang::check_dots_empty()
  # The first call runs the fit inside the one that keeps its messages.
  if (!keeping_notes()) {
    call <- match.call()
    return(keep_notes(
      best_fit(
        data, {{ outcome }}, {{ group }},
        reference = reference, covariates = {{ covariates }}, rope = rope,
        better = better, family = family, trials = {{ trials }},
        exposure = {{ exposure }}, event = {{ event }}, horizon = horizon,
        pair = {{ pair }}, allocation = allocation,
        missing_covariate = missing_covariate, priors = priors,
        sampler = sampler, prior_only = prior_only, seed = seed,
        scaling = scaling, weights = {{ weights }}
      ),
      data, call, rlang::enquo(weights)
    ))
  }
  check_data_frame(data)
  data <- expand_weights(data, rlang::enquo(weights))
  better <- rlang::arg_match(better)
  missing_covariate <- rlang::arg_match(missing_covariate)
  if (!inherits(priors, "best2_priors")) {
    best2_abort(
      "{.arg priors} must be created with {.fn best_priors}.",
      class = "best2_error_bad_argument"
    )
  }
  priors <- plain_priors(priors)
  if (!inherits(sampler, "best2_sampler")) {
    best2_abort(
      "{.arg sampler} must be created with {.fn best_sampler}.",
      class = "best2_error_bad_argument"
    )
  }
  rope <- check_rope(rope)
  seed <- check_seed(seed)
  scaling <- check_scaling(scaling)
  family <- rlang::arg_match(family)
  # The selection is evaluated, not inspected: a caller that passes
  # `covariates = if (none) NULL else all_of(names)` must count as having
  # covariates only when the selection holds columns.
  covariate_names <- columns_of(
    data, rlang::enquo(covariates), "covariates",
    several = TRUE, call = rlang::current_env()
  )
  has_covariates <- length(covariate_names) > 0
  pair_quo <- rlang::enquo(pair)
  if (!rlang::quo_is_null(pair_quo)) {
    group_quo <- rlang::enquo(group)
    if (rlang::quo_is_missing(group_quo)) {
      best2_abort(
        "{.arg pair} needs a {.arg group} with the two arms to compare.",
        class = "best2_error_bad_argument"
      )
    }
    extra <- has_covariates || !is.null(allocation)
    if (extra || !family %in% c("student", "mean", "binomial")) {
      best2_abort(
        c(
          "{.arg pair} works with {.code family = \"student\"},
           {.code family = \"mean\"} and {.code family = \"binomial\"},
           without {.arg covariates} or {.arg allocation}.",
          "i" = "For counts of pairs use {.code family = \"mean\"}: it
                 compares their means."
        ),
        class = "best2_error_unsupported"
      )
    }
    if (family == "binomial") {
      return(fit_matched_rates(
        data, select_column(data, rlang::enquo(outcome), "outcome"),
        select_column(data, group_quo, "group"),
        select_column(data, pair_quo, "pair"), reference, rope, better,
        priors, sampler, prior_only, seed, match.call()
      ))
    }
    return(fit_paired(
      data, select_column(data, rlang::enquo(outcome), "outcome"),
      select_column(data, group_quo, "group"),
      select_column(data, pair_quo, "pair"), reference, rope, better, family,
      priors, sampler, prior_only, seed, scaling, match.call()
    ))
  }
  if (family == "mean") {
    group_quo <- rlang::enquo(group)
    outcome_name <- select_column(data, rlang::enquo(outcome), "outcome")
    if (is.logical(data[[outcome_name]])) {
      data[[outcome_name]] <- as.numeric(data[[outcome_name]])
    }
    return(fit_linear(
      data, outcome_name,
      if (!rlang::quo_is_missing(group_quo)) {
        select_column(data, group_quo, "group")
      },
      reference, covariate_names, rope, better, allocation,
      missing_covariate, priors, sampler, prior_only, seed, scaling
    ))
  }
  exposure_quo <- rlang::enquo(exposure)
  if (!rlang::quo_is_null(exposure_quo) && family != "count") {
    best2_abort(
      c(
        "{.arg exposure} is for {.code family = \"count\"}.",
        "i" = "For other outcomes per session, see {.fn best_ratio}."
      ),
      class = "best2_error_bad_argument"
    )
  }
  event_quo <- rlang::enquo(event)
  survival_arguments <- !rlang::quo_is_null(event_quo) || !is.null(horizon)
  if (family != "survival" && survival_arguments) {
    best2_abort(
      "{.arg event} and {.arg horizon} are for {.code family = \"survival\"}.",
      class = "best2_error_bad_argument"
    )
  }
  if (family == "survival") {
    group_quo <- rlang::enquo(group)
    if (rlang::quo_is_missing(group_quo)) {
      best2_abort(
        "Times to an event need a {.arg group} with two or more arms.",
        class = "best2_error_unsupported"
      )
    }
    if (has_covariates) {
      best2_abort(
        c(
          "Covariates are not available for the survival family.",
          "i" = "Compare the arms without them. If every unit was followed
                 up to the horizon, its event by then is a 0/1 outcome that
                 {.code family = \"binomial\"} adjusts for covariates."
        ),
        class = "best2_error_unsupported"
      )
    }
    event_name <- if (rlang::quo_is_null(event_quo)) {
      NULL
    } else {
      select_column(data, event_quo, "event")
    }
    return(fit_survival(
      data, select_column(data, rlang::enquo(outcome), "outcome"),
      select_column(data, group_quo, "group"), reference, event_name,
      horizon, defaults$survival_pieces, rope, better, allocation, priors,
      sampler, prior_only, seed,
      call = match.call()
    ))
  }
  if (family == "count") {
    group_quo <- rlang::enquo(group)
    if (rlang::quo_is_missing(group_quo)) {
      best2_abort(
        "Counts need a {.arg group} with two or more arms.",
        class = "best2_error_unsupported"
      )
    }
    outcome_name <- select_column(data, rlang::enquo(outcome), "outcome")
    group_name <- select_column(data, group_quo, "group")
    exposure_name <- if (rlang::quo_is_null(exposure_quo)) {
      NULL
    } else {
      select_column(data, exposure_quo, "exposure")
    }
    check_counts(data[[outcome_name]], outcome_name)
    if (has_covariates) {
      if (!is.null(exposure_name)) {
        best2_abort(
          c(
            "Counts with both {.arg covariates} and {.arg exposure} are not
             available.",
            "i" = "Fit the count per unit with covariates, or the rate per
                   unit of exposure without them."
          ),
          class = "best2_error_unsupported"
        )
      }
      best2_inform(
        c(
          "Counts with covariates: a normal model of the count with a slope
           per arm, as CUPED does for count metrics.",
          "i" = "It estimates the difference in mean counts whatever their
                 distribution and holds for large tests, where the estimate
                 is close to normal (Lin, 2013)."
        ),
        class = "best2_message_linear_count"
      )
      return(fit_linear(
        data, outcome_name, group_name, reference, covariate_names, rope,
        better, allocation, missing_covariate, priors, sampler, prior_only,
        seed, scaling
      ))
    }
    return(fit_count(
      data, outcome_name, group_name, reference, exposure_name, rope,
      better, allocation, priors, sampler, prior_only, seed,
      call = match.call()
    ))
  }
  if (family %in% c("lognormal", "hurdle")) {
    group_quo <- rlang::enquo(group)
    no_group <- rlang::quo_is_missing(group_quo)
    if (no_group) {
      best2_abort(
        "The {family} family needs a {.arg group}.",
        class = "best2_error_unsupported"
      )
    }
    outcome_name <- select_column(data, rlang::enquo(outcome), "outcome")
    group_name <- select_column(data, group_quo, "group")
    if (has_covariates && family == "hurdle") {
      y <- data[[outcome_name]]
      check_outcome(y, outcome_name)
      if (any(y < 0)) {
        best2_abort(
          "The hurdle family needs values of zero or more.",
          class = "best2_error_outcome_type"
        )
      }
      best2_inform(
        c(
          "Values with zeros and covariates: a normal model of the outcome
           with a slope per arm, as CUPED does for revenue metrics.",
          "i" = "It estimates the difference in means per row whatever
                 their distribution and holds for large tests, where the
                 estimate is close to normal (Lin, 2013)."
        ),
        class = "best2_message_linear_hurdle"
      )
      return(fit_linear(
        data, outcome_name, group_name, reference, covariate_names, rope,
        better, allocation, missing_covariate, priors, sampler, prior_only,
        seed, scaling
      ))
    }
    if (family == "lognormal") {
      return(fit_lognormal(
        data, outcome_name, group_name, reference, rope, better,
        allocation, priors, sampler, prior_only, seed,
        call = match.call(), covariates = covariate_names,
        missing_covariate = missing_covariate
      ))
    }
    return(fit_hurdle(
      data, outcome_name, group_name, reference, rope, better,
      allocation, priors, sampler, prior_only, seed,
      call = match.call()
    ))
  }
  if (family == "binomial") {
    outcome_name <- select_column(data, rlang::enquo(outcome), "outcome")
    group_quo <- rlang::enquo(group)
    if (rlang::quo_is_missing(group_quo)) {
      best2_abort(
        "Conversion rates need a {.arg group} with two or more arms.",
        class = "best2_error_bad_argument"
      )
    }
    trials_quo <- rlang::enquo(trials)
    trials_name <- if (rlang::quo_is_null(trials_quo)) {
      NULL
    } else {
      select_column(data, trials_quo, "trials")
    }
    if (has_covariates) {
      if (!is.null(trials_name)) {
        best2_abort(
          c(
            "Covariates need one row per unit, not counts with
             {.arg trials}.",
            "i" = "Give the 0/1 outcome of each unit with its covariates."
          ),
          class = "best2_error_unsupported"
        )
      }
      y <- data[[outcome_name]]
      binary <- (is.logical(y) || is.numeric(y)) && !anyNA(y) &&
        all(as.numeric(y) %in% c(0, 1))
      if (!binary) {
        best2_abort(
          "{.var {outcome_name}} must be 0/1 or logical for conversions.",
          class = "best2_error_outcome_type"
        )
      }
      data[[outcome_name]] <- as.numeric(y)
      best2_inform(
        c(
          "Conversions with covariates: a normal model of the 0/1 outcome
           with a slope per arm, as CUPED does for conversion metrics.",
          "i" = "It estimates the difference in proportions and holds for
                 large tests, where the estimate is close to normal (Lin,
                 2013, sec. 4.2)."
        ),
        class = "best2_message_linear_probability"
      )
      return(fit_linear(
        data, outcome_name, select_column(data, group_quo, "group"),
        reference, covariate_names, rope, better, allocation,
        missing_covariate, priors, sampler, prior_only, seed, scaling
      ))
    }
    return(fit_binomial(
      data, outcome_name, select_column(data, group_quo, "group"),
      reference, trials_name, rope, better, allocation, priors, sampler,
      prior_only, seed,
      call = match.call()
    ))
  }

  outcome_name <- select_column(data, rlang::enquo(outcome), "outcome")
  group_quo <- rlang::enquo(group)
  one_group <- rlang::quo_is_missing(group_quo)
  group_name <- if (one_group) {
    NULL
  } else {
    select_column(data, group_quo, "group")
  }
  if (one_group) {
    reference <- check_reference_value(reference)
    if (has_covariates) {
      best2_abort(
        c(
          "{.arg covariates} need a {.arg group}.",
          "i" = "Without a group, the fit compares one center with
                 {.arg reference}; there are no arms to adjust between."
        ),
        class = "best2_error_bad_argument"
      )
    }
  }
  prepared <- prepare_data(
    data,
    outcome = outcome_name,
    group = group_name,
    reference = reference,
    covariates = covariate_names,
    missing_covariate = missing_covariate,
    allocation = allocation,
    max_points = sampler$max_points,
    scaling = scaling,
    nu_lower = nu_lower_limit(priors)
  )
  adjusted <- length(covariate_names) > 0
  compared <- adjusted && !fitting_again()
  runs <- student_runs(priors, prior_only)
  labels <- run_labels(outcome_name, runs * (1 + compared))
  sampled <- sample_student(
    prepared, priors, prior_only, sampler, seed, labels
  )
  stanfit <- sampled$stanfit
  draws <- sampled$draws
  stretch <- attr(sampled$free %||% draws, "stretch")
  noise <- attr(sampled$free %||% draws, "noise")
  shift <- attr(draws, "shift")
  moved <- attr(draws, "moved")
  for (name in c(
    "stretch", "noise", "extra", "population", "shift", "moved"
  )) {
    attr(draws, name) <- NULL
  }
  diagnostics <- diagnose_fit(draws, stanfit, nrow(prepared$arms))
  unadjusted <- if (compared) {
    fit_unadjusted(
      data, outcome_name, group_name, reference,
      sampler, priors, prior_only, seed,
      labels = labels[-seq_len(runs)], scaling = prepared$scaling
    )
  }

  fit <- new_best2_fit(
    draws = draws,
    prepared = prepared,
    names = list(
      outcome = outcome_name,
      group = group_name,
      covariates = covariate_names
    ),
    rope = rope,
    better = better,
    priors = priors,
    sampler = sampler,
    prior_only = prior_only,
    seed = seed,
    diagnostics = diagnostics,
    stanfit = if (sampler$keep_stanfit) stanfit,
    call = match.call()
  )
  fit$unadjusted <- unadjusted
  # The predictions for a row use its own covariates, so they take this out.
  fit$covariates$shift <- shift
  fit$covariates$moved <- moved
  if (length(covariate_names) > 0) {
    fit <- store_adjusted_outcome(fit, data)
  }
  fit$settings <- list(missing_covariate = missing_covariate)
  if (!is.null(sampled$free)) {
    free <- fit
    free$priors["effect"] <- list(NULL)
    free$draws <- sampled$free
    free$stretch_noise <- noise$draws
    fit$without_prior <- effects_without_prior(free)
  }
  if (!is.null(stretch)) {
    # How many times wider the intervals are than those of the t model alone.
    fit$stretch <- stats::setNames(
      stretch, if (nrow(fit$arms) == 1) fit$arms$name else fit$arms$name[-1]
    )
    # For the Monte Carlo errors (R/mcse.R).
    fit$stretch_noise <- if (is.null(sampled$free)) noise$draws else noise$extra
    inform_stretch(fit)
  }
  if (!prior_only) {
    report_masses(fit, data, prepared$masses)
  }
  # With a second fit keep_notes() warns, once it knows what the data say.
  if (!needs_free_fit(fit)) {
    warn_diagnostics(fit)
  }
  fit
}

# The means of outcomes of any shape, and conversions, counts and revenue with
# covariates: the normal model of the outcome, with a slope per arm (Lin,
# 2013). Its posterior of each mean is centred at the sample mean with the
# standard error s / sqrt(n), so in large samples it is right whatever the
# distribution. The option turns off the checks that guard the t model
# against 0/1, ordinal and tied outcomes, which this model takes on purpose.
fit_linear <- function(data, outcome, group, reference, covariates, rope,
                       better, allocation, missing_covariate, priors,
                       sampler, prior_only, seed, scaling) {
  normal <- priors
  normal$nu <- prior_fixed(Inf)
  fit <- withr::with_options(
    list(best2.linear_adjustment = TRUE),
    if (is.null(group)) {
      best_fit(
        data, !!rlang::sym(outcome),
        reference = reference,
        covariates = tidyselect::all_of(covariates), rope = rope,
        better = better, priors = normal, sampler = sampler,
        prior_only = prior_only, seed = seed, scaling = scaling
      )
    } else {
      best_fit(
        data, !!rlang::sym(outcome), !!rlang::sym(group),
        reference = reference, covariates = tidyselect::all_of(covariates),
        rope = rope, better = better, allocation = allocation,
        missing_covariate = missing_covariate, priors = normal,
        sampler = sampler, prior_only = prior_only, seed = seed,
        scaling = scaling
      )
    }
  )
  # The model is about the means; it does not describe single values.
  fit$means_only <- TRUE
  if (!prior_only) {
    values <- if (length(covariates) > 0) {
      adjusted_values(fit, data)$value
    } else {
      as.numeric(data[[outcome]])
    }
    arm <- if (is.null(group)) {
      rep(fit$arms$name, length(values))
    } else {
      as.character(data[[group]])
    }
    fit$mean_skewness <- mean_skewness(values, arm, fit$arms$name)
    warn_mean_skewness(fit$mean_skewness, one_group = is.null(group))
    fit$tail_share <- tail_share(values, arm, fit$arms$name)
    inform_long_tail(fit$tail_share)
  }
  fit
}

means_only <- function(fit) {
  isTRUE(fit$means_only)
}

# The same model without covariates, so the adjusted and unadjusted
# differences can be shown together (Freedman, 2008). Returns the draws of the
# difference of each contrast.
fit_unadjusted <- function(data, outcome, group, reference, sampler, priors,
                           prior_only, seed, labels, scaling = NULL) {
  prepared <- suppressMessages(suppressWarnings(prepare_data(
    data, outcome, group, reference, character(), "error", NULL,
    sampler$max_points,
    scaling = scaling
  )))
  draws <- sample_student(
    prepared, priors, prior_only, sampler, seed, labels
  )$draws
  lapply(variable_names(nrow(prepared$arms))$difference, function(v) {
    draws[[v]]
  })
}

check_scaling <- function(scaling, call = rlang::caller_env()) {
  if (is.null(scaling)) {
    return(NULL)
  }
  ok <- is.list(scaling) && is.numeric(scaling$center) &&
    is.numeric(scaling$scale) && length(scaling$center) == 1 &&
    length(scaling$scale) == 1 && is.finite(scaling$center) &&
    is.finite(scaling$scale) && scaling$scale > 0
  if (!ok) {
    best2_abort(
      c(
        "{.arg scaling} must be {.code list(center = , scale = )} with a
         finite center and a positive scale.",
        "i" = "Take them from data collected before the experiment, such as
               the mean and SD of the outcome in the previous month."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  list(center = scaling$center, scale = scaling$scale)
}

check_seed <- function(seed, call = rlang::caller_env()) {
  if (is.null(seed)) {
    return(sample.int(.Machine$integer.max, 1))
  }
  ok <- is.numeric(seed) && length(seed) == 1 && !is.na(seed) &&
    seed == round(seed)
  if (!ok) {
    best2_abort(
      "{.arg seed} must be a whole number or {.code NULL}.",
      class = "best2_error_bad_argument",
      call = call
    )
  }
  as.integer(seed)
}

# Data -------------------------------------------------------------------------

prepare_data <- function(data, outcome, group, reference, covariates,
                         missing_covariate, allocation, max_points,
                         scaling = NULL, nu_lower = 1,
                         call = rlang::caller_env()) {
  y <- data[[outcome]]
  check_binary(y, outcome, call = call)
  check_outcome(y, outcome, call = call)
  y <- as.numeric(y)
  coded <- if (is.null(group)) {
    one_arm(y, outcome, reference)
  } else {
    code_arms(data[[group]], group, reference, call = call)
  }
  arms <- coded$arms
  index <- coded$index
  max_ends <- defaults$max_distinct_exact
  if (is.finite(max_points)) {
    max_ends <- max(max_points, max_ends)
  }
  profiles <- arm_profiles(y, index, arms, max_ends = max_ends)
  check_constant_arms(profiles, arms, outcome, call = call)
  check_covariates(data, covariates, c(outcome, group), missing_covariate,
    call = call
  )
  allocation <- check_allocation(allocation, arms, call = call)
  if (nrow(arms) > defaults$many_arms) {
    best2_inform(
      "{nrow(arms)} arms: consider pooling the arms in a hierarchical model.",
      class = "best2_message_many_arms"
    )
  }

  check_ordinal(y, outcome, profiles)
  masses <- check_point_mass(profiles, arms, nu_lower, call = call)
  if (nrow(arms) == 2) {
    check_ties(profiles)
  }
  if (nrow(arms) == 1) {
    allocation <- NULL
  }
  srm_p <- check_srm(arms, allocation)

  # Scaling constants are fixed before sampling. A monitored experiment passes
  # the constants of its plan, so the prior does not move between looks.
  scaling <- scaling %||% list(center = mean(y), scale = stats::sd(y))
  # Without covariates the standardized arms come from the sorted profiles;
  # the full standardized vector is built only when rows are kept or adjusted.
  compress_profiles <- length(covariates) == 0 && is.finite(max_points)
  z <- if (!compress_profiles) (y - scaling$center) / scaling$scale

  x <- build_covariates(data, covariates)
  check_collinear_covariates(x)
  check_rows_per_covariate(arms, ncol(x))
  covariate_info <- list(
    method = "none",
    names = colnames(x),
    mean = colMeans(x),
    sd = apply(x, 2, stats::sd),
    slopes = NULL,
    levels = attr(x, "levels"),
    x = matrix(numeric(), 0, 0)
  )
  if (ncol(x) > 0) {
    # Below this many rows per covariate in an arm, each arm's own slopes made
    # the interval of the difference up to 1.34 times too wide; the arms then
    # share one set (validation/adjustment.R, published.R).
    covariate_info$common <- any(
      arms$n / ncol(x) < defaults$rows_per_covariate
    )
    x_centered <- sweep(x, 2, covariate_info$mean)
    x_scaled <- sweep(x_centered, 2, covariate_info$sd, "/")
    large <- any(arms$n > defaults$max_rows_exact) && is.finite(max_points)
    if (large) {
      adjusted <- adjust_two_stage(z, x_scaled, index, arms,
        common = covariate_info$common
      )
      z <- adjusted$z
      covariate_info$method <- "two_stage"
      covariate_info$raw <- lapply(profiles, repeated_values)
      covariate_info$slopes <- slopes_to_outcome_units(
        adjusted$slopes, scaling$scale, covariate_info$sd, arms
      )
      covariate_info$slope_errors <- slope_covariance(
        z * scaling$scale, x_centered, index, arms,
        common = covariate_info$common
      )
      best2_inform(
        c(
          "Covariates: slopes estimated first by least squares in each arm,
           then the adjusted outcome is fitted.",
          "i" = "It is faster with more than {defaults$max_rows_exact} rows in
                 an arm. The error of the slopes enters the result afterwards."
        ),
        class = "best2_message_two_stage"
      )
    } else {
      covariate_info$method <- "model"
    }
    covariate_info$x_scaled <- x_scaled
    covariate_info$arm_means <- rowsum(x, index) / as.vector(table(index))
    covariate_info$covariance <- stats::cov(x)
    covariate_info$gain <- adjustment_gain(
      (y - scaling$center) / scaling$scale, x_scaled, index, arms,
      common = covariate_info$common
    )
  }

  if (compress_profiles) {
    robust <- list(
      center = vapply(profiles, function(p) p$median, numeric(1)),
      scale = vapply(profiles, function(p) p$mad, numeric(1))
    )
    robust$center <- (robust$center - scaling$center) / scaling$scale
    robust$scale <- robust_scale(
      robust$scale / scaling$scale, profiles,
      scaling
    )
    points <- profile_points(profiles, scaling, max_points)
  } else {
    # The sampler's parameters are scaled by each arm's robust center and
    # scale. With covariates in the model the posterior is about the
    # residual scale, which a predictive covariate makes much smaller than
    # the raw one; scaling by the raw spread left the sampler stuck at its
    # first step size. The residuals of per-arm least squares give the
    # scales the posterior has.
    # The chains also start at their slopes, and sample around them.
    squares <- if (covariate_info$method == "model") {
      adjust_two_stage(z, covariate_info$x_scaled, index, arms,
        common = covariate_info$common
      )
    }
    residual <- squares$z %||% z
    check_exact_covariates(residual, z, index, arms, covariate_info$names)
    robust <- robust_estimates(residual, index, arms)
    robust$slopes <- unname(squares$slopes)
    points <- build_points(z, index, arms, covariate_info, max_points)
  }
  if (ncol(x) > 0) {
    slopes <- if (covariate_info$method == "model") {
      robust$slopes
    } else {
      adjusted$slopes
    }
    covariate_info$population <- population_covariance(
      slopes * scaling$scale, covariate_info$x_scaled
    )
    if (large) {
      covariate_info$population <- covariate_info$population +
        lean_covariance(covariate_info)
    }
  }
  covariate_info$x <- if (covariate_info$method == "model") {
    covariate_info$x_scaled
  } else {
    matrix(numeric(), nrow(points), 0)
  }
  covariate_info$x_scaled <- NULL

  structure(
    list(
      arms = arms,
      points = points,
      covariates = covariate_info,
      scaling = scaling,
      robust = robust,
      allocation = allocation,
      srm_p = srm_p,
      sample = sample_values(profiles, arms),
      quantiles = arm_quantiles(profiles, arms),
      masses = masses
    ),
    class = "best2_data"
  )
}

# Median and scaled MAD of each arm on the standardized scale. The model
# expresses its parameters relative to them, which keeps warmup short.
robust_estimates <- function(z, index, arms) {
  center <- numeric(nrow(arms))
  scale <- numeric(nrow(arms))
  for (k in arms$arm) {
    values <- z[index == k]
    center[k] <- stats::median(values)
    spread <- stats::mad(values)
    if (spread <= 0) {
      spread <- stats::sd(values)
    }
    scale[k] <- spread
  }
  list(center = center, scale = scale)
}

# A MAD of 0 (more than half the arm at one value) falls back to the standard
# deviation, as in robust_estimates().
robust_scale <- function(scale, profiles, scaling) {
  zero <- which(scale <= 0)
  for (k in zero) {
    scale[k] <- stats::sd(profiles[[k]]$sorted) / scaling$scale
  }
  scale
}

# Standardized points of each arm from its sorted values.
profile_points <- function(profiles, scaling, max_points) {
  pieces <- lapply(seq_along(profiles), function(k) {
    profile <- profiles[[k]]
    z <- (profile$sorted - scaling$center) / scaling$scale
    p <- compress_arm(
      z,
      max_distinct = max_points, sorted = TRUE,
      n_distinct = profile$n_distinct, ends = profile$ends,
      center = (profile$median - scaling$center) / scaling$scale,
      spread = profile$mad / scaling$scale
    )
    method <- attr(p, "method")
    p <- tibble::add_column(p, arm = k, .before = 1)
    attr(p, "method") <- method
    p
  })
  points <- dplyr::bind_rows(pieces)
  attr(points, "method") <- vapply(pieces, attr, character(1), "method")
  points
}

# Points for the model, standardized. With covariates in the model every row is
# a point, because the residuals depend on the slopes.
build_points <- function(z, index, arms, covariate_info, max_points) {
  if (covariate_info$method == "model" || is.infinite(max_points)) {
    points <- tibble::tibble(
      arm = index,
      value = z,
      weight = 1,
      ss = 0
    )
    attr(points, "method") <- rep("rows", nrow(arms))
    return(points)
  }
  pieces <- lapply(arms$arm, function(k) {
    p <- compress_arm(z[index == k], max_distinct = max_points)
    method <- attr(p, "method")
    p <- tibble::add_column(p, arm = k, .before = 1)
    attr(p, "method") <- method
    p
  })
  points <- dplyr::bind_rows(pieces)
  attr(points, "method") <- vapply(pieces, attr, character(1), "method")
  points
}

# Per-arm least squares of the standardized outcome on the centred covariates
# (Lin, 2013). Returns the adjusted outcome and the slopes.
adjust_two_stage <- function(z, x, index, arms, common = FALSE) {
  slopes <- matrix(0, nrow(arms), ncol(x), dimnames = list(NULL, colnames(x)))
  if (common) {
    # One intercept per arm and one set of slopes.
    design <- cbind(outer(index, arms$arm, `==`) + 0, x)
    coef <- stats::lm.fit(design, z)$coefficients
    coef[is.na(coef)] <- 0
    slopes[] <- rep(coef[-seq_len(nrow(arms))], each = nrow(arms))
  }
  for (k in arms$arm[!common]) {
    rows <- index == k
    design <- cbind(1, x[rows, , drop = FALSE])
    coef <- stats::lm.fit(design, z[rows])$coefficients
    coef[is.na(coef)] <- 0
    slopes[k, ] <- coef[-1]
  }
  z_adjusted <- z - rowSums(x * slopes[index, , drop = FALSE])
  list(z = z_adjusted, slopes = slopes)
}

#' Precision gained by the covariates
#'
#' Per arm, the share of the outcome variance explained by least squares on
#' the covariates (R^2). Per contrast, the variance of the difference in
#' means after adjustment with each arm's slopes over the variance without
#' it, sum_k s_res,k^2 / n_k over sum_k s_k^2 / n_k (Lin, 2013, sec. 4.2;
#' with one covariate of correlation rho in each arm it is 1 - rho^2, Deng
#' et al., 2013, sec. 3.2). Its inverse is the effective traffic multiplier:
#' how many times more rows the test would need for the same precision
#' without the covariates.
#' @noRd
adjustment_gain <- function(z, x, index, arms, common = FALSE) {
  residual <- adjust_two_stage(z, x, index, arms, common = common)$z
  k <- nrow(arms)
  raw <- residual_var <- numeric(k)
  for (j in seq_len(k)) {
    rows <- index == j
    raw[j] <- stats::var(z[rows])
    # Degrees of freedom: the intercept and one slope per covariate, or, when
    # the arms share the slopes, this arm's share of them.
    slopes <- if (common) ncol(x) * sum(rows) / length(z) else ncol(x)
    residual_var[j] <- sum((residual[rows] - mean(residual[rows]))^2) /
      max(1, sum(rows) - 1 - slopes)
  }
  n <- arms$n
  r2 <- pmax(0, 1 - residual_var / raw)
  ratio <- if (k == 1) {
    residual_var[1] / raw[1]
  } else {
    vapply(seq_len(k - 1), function(j) {
      (residual_var[1] / n[1] + residual_var[j + 1] / n[j + 1]) /
        (raw[1] / n[1] + raw[j + 1] / n[j + 1])
    }, numeric(1))
  }
  list(
    r2 = stats::setNames(r2, arms$name),
    variance_ratio = ratio,
    multiplier = 1 / ratio
  )
}

slopes_to_outcome_units <- function(slopes, scale, covariate_sd, arms) {
  out <- sweep(slopes * scale, 2, covariate_sd, "/")
  tibble::tibble(
    arm = rep(arms$name, times = ncol(out)),
    covariate = rep(colnames(out), each = nrow(out)),
    slope = as.vector(out)
  )
}

# Up to 500 values per arm, for the charts that draw observations. Drawn
# with a fixed seed so the user's random stream is not touched.
sample_values <- function(profiles, arms, size = 500) {
  with_package_seed(1, {
    pieces <- lapply(seq_along(profiles), function(k) {
      values <- profiles[[k]]$sorted
      if (length(values) > size) {
        values <- values[sample.int(length(values), size)]
      }
      tibble::tibble(arm = arms$name[k], value = values)
    })
  })
  dplyr::bind_rows(pieces)
}

# Percentiles of each arm (type 7, as stats::quantile()) read from the sorted
# values.
arm_quantiles <- function(profiles, arms) {
  probs <- seq(0, 1, by = 0.01)
  pieces <- lapply(seq_along(profiles), function(k) {
    sorted <- profiles[[k]]$sorted
    h <- (length(sorted) - 1) * probs + 1
    low <- floor(h)
    high <- pmin(low + 1, length(sorted))
    tibble::tibble(
      arm = arms$name[k],
      prob = probs,
      value = sorted[low] + (h - low) * (sorted[high] - sorted[low])
    )
  })
  dplyr::bind_rows(pieces)
}

# With covariates the model describes the outcome at the average covariates:
# its scales are residual scales. The sample and the quantiles a fit keeps are
# compared with the model by the charts and the assumption checks, so they
# hold the adjusted outcome.
store_adjusted_outcome <- function(fit, data) {
  values <- adjusted_values(fit, data)
  profiles <- lapply(fit$arms$name, function(a) {
    list(sorted = sort(values$value[values$arm == a]))
  })
  if (!is.null(fit$sample)) {
    fit$sample <- sample_values(profiles, fit$arms)
  }
  fit$quantiles <- arm_quantiles(profiles, fit$arms)
  fit
}

# Outcome minus the effect of the centred covariates, with the posterior
# median of each arm's slopes, or the least squares slopes of large fits.
adjusted_values <- function(fit, data) {
  arm <- as.character(data[[fit$names$group]])
  index <- match(arm, fit$arms$name)
  x <- suppressMessages(covariates_for(fit, data))
  effect <- rowSums(x * covariate_slopes(fit)[index, , drop = FALSE])
  tibble::tibble(
    arm = arm, value = as.numeric(data[[fit$names$outcome]]) - effect
  )
}

# Slopes in outcome units, one row per arm and one column per covariate.
covariate_slopes <- function(fit) {
  info <- fit$covariates
  k_arms <- nrow(fit$arms)
  if (info$method == "two_stage") {
    return(matrix(info$slopes$slope, k_arms, length(info$names)))
  }
  suffix <- variable_names(k_arms)$suffix
  slopes <- vapply(info$names, function(p) {
    vapply(suffix, function(s) {
      stats::median(fit$draws[[paste0("b_", p, s)]])
    }, numeric(1))
  }, numeric(k_arms))
  matrix(slopes, k_arms, length(info$names))
}

# Draws ------------------------------------------------------------------------

# Names of the variables in the draws. Two arms keep the names used across the
# documentation; more arms are indexed by arm number.
variable_names <- function(k_arms) {
  if (k_arms == 1) {
    list(mu = "mu", sigma = "sigma", difference = "difference", suffix = "")
  } else if (k_arms == 2) {
    list(
      mu = c("mu_reference", "mu_treatment"),
      sigma = c("sigma_reference", "sigma_treatment"),
      difference = "difference",
      suffix = c("_reference", "_treatment")
    )
  } else {
    arms <- seq_len(k_arms)
    list(
      mu = paste0("mu[", arms, "]"),
      sigma = paste0("sigma[", arms, "]"),
      difference = paste0("difference[", arms[-1], "]"),
      suffix = paste0("[", arms, "]")
    )
  }
}

#' Parameters with the names of their arms, for messages: "sigma of B"
#' @noRd
parameter_text <- function(fit, variables) {
  k <- nrow(fit$arms)
  names <- variable_names(k)
  arm <- if (k > 1) paste(" of", fit$arms$name) else ""
  difference <- if (k > 2) paste("", contrast_labels(fit)) else ""
  logs <- log_difference_names(fit)
  known <- c(
    stats::setNames(paste0("mu", arm), names$mu),
    stats::setNames(paste0("sigma", arm), names$sigma),
    stats::setNames(paste0("the difference", difference), names$difference),
    stats::setNames(
      paste0("the difference of the logs", difference)[seq_along(logs)], logs
    )
  )
  unname(ifelse(variables %in% names(known), known[variables], variables))
}

rescale_draws <- function(stanfit, prepared, priors, stan_data) {
  raw <- posterior::as_draws_df(as.array(stanfit))
  # Skewed values: see R/center-spread.R. With a prior chosen by the user the
  # model has the extra error of the centers.
  stretched <- NULL
  extra <- NULL
  skewed <- takes_stretch(priors, stan_data$prior_only == 1)
  if (skewed && is.null(priors$effect)) {
    stretched <- stretch_centers(raw, stan_data)
  }
  if (!is.null(stretched)) {
    raw <- apply_stretch(raw, stretched, stan_data)
    extra <- prepared$scaling$scale^2 *
      (stats::cov(stretched$new) - stats::cov(stretched$old))
  }
  k_arms <- nrow(prepared$arms)
  names <- variable_names(k_arms)
  center <- prepared$scaling$center
  scale <- prepared$scaling$scale
  variables <- list()
  for (k in seq_len(k_arms)) {
    variables[[names$mu[k]]] <- center + scale * raw[[paste0("mu[", k, "]")]]
  }
  for (k in seq_len(k_arms)) {
    variables[[names$sigma[k]]] <- scale * raw[[paste0("sigma[", k, "]")]]
  }
  for (k in seq_len(k_arms - 1)) {
    variables[[names$difference[k]]] <- scale * raw[[paste0("delta[", k, "]")]]
  }
  if (k_arms == 1) {
    variables$difference <- numeric(nrow(raw))
  }
  nu <- raw[["nu"]]
  if (identical(priors$nu$value, Inf)) {
    nu <- rep(Inf, length(nu))
  }
  variables$nu <- nu
  covariates <- prepared$covariates
  if (covariates$method == "model") {
    for (p in seq_along(covariates$names)) {
      for (k in seq_len(k_arms)) {
        name <- paste0("b_", covariates$names[p], names$suffix[k])
        variables[[name]] <- raw[[paste0("beta[", k, ",", p, "]")]] *
          scale / covariates$sd[p]
      }
    }
  }
  # A prior chosen by the user acts on the effect with all its errors, so there
  # the model has the moves, and its differences include them.
  moved <- if (stan_data$moves == 1) {
    vapply(seq_len(k_arms), function(k) {
      scale * raw[[paste0("move[", k, "]")]]
    }, numeric(length(nu)))
  }
  if (!is.null(moved)) {
    for (k in seq_len(k_arms)) {
      variables[[names$mu[k]]] <- variables[[names$mu[k]]] + moved[, k]
    }
  }
  if (k_arms == 1) {
    variables$difference <- variables$mu - prepared$arms$reference_value
  }
  adjusted <- covariates$method != "none" && stan_data$prior_only == 0
  to_population <- covariates$population
  if (adjusted && covariates$method == "two_stage") {
    errors <- slope_error_draws(
      covariates, length(nu), moved, left_out_errors(prepared)
    )
    variables <- c(variables, slope_draws(covariates, names, errors))
    leans <- lean_draws(covariates, errors)
    if (is.null(moved)) {
      variables <- move_centers(variables, names, leans)
    } else {
      moved <- moved - leans
      to_population <- to_population - lean_covariance(covariates)
    }
  }
  # The predictions take the moves to the population out of the centers.
  if (!adjusted) {
    moved <- NULL
  } else if (!is.null(moved) && !is.null(prepared$extra)) {
    moved <- part_of_moves(
      moved, to_population, to_population + prepared$extra
    )
  }
  shift <- if (adjusted && is.null(moved)) {
    population_shift(
      covariates$covariance, sum(prepared$arms$n), length(nu)
    )
  }
  population <- NULL
  if (!is.null(shift)) {
    moves <- population_moves(variables, covariates, names, shift)
    population <- stats::cov(moves)
    variables <- move_centers(variables, names, moves)
  }
  variables$lprior <- raw[["lprior"]]
  variables$log_lik <- raw[["log_lik"]]
  out <- rlang::inject(
    posterior::draws_df(!!!variables, .nchains = posterior::nchains(raw))
  )
  attr(out, "stretch") <- stretched$stretch
  attr(out, "noise") <- lapply(stretched$noise, `*`, scale^2)
  attr(out, "extra") <- extra
  attr(out, "population") <- population
  attr(out, "shift") <- shift
  attr(out, "moved") <- moved
  out
}

# The model centers the covariates at their mean over the units of the test, so
# its difference is the effect on those units. When the slopes differ between
# the arms, the effect on the population the units come from also depends on the
# mean of the covariates there, which the test only estimates. Lin (2013, p.
# 307, remark vi) notes that the variance of the adjusted estimate leaves this
# part out. With slopes of 0 and 2 the 95% interval held the population effect
# in 82% of 300 tests.
#
# Draws of the population means around the sample ones: normal, with the
# covariance of the covariates divided by the number of units.
population_shift <- function(covariance, n, draws) {
  exact_draws(covariance / n, draws, seed = 7)
}

# Normal draws around 0. Their sample mean and covariance are made exact, so
# they add no Monte Carlo error of their own.
exact_draws <- function(covariance, draws, seed) {
  p <- ncol(covariance)
  z <- with_package_seed(seed, matrix(stats::rnorm(draws * p), draws, p))
  z <- sweep(z, 2, colMeans(z))
  z <- z %*% solve(chol(stats::cov(z)))
  out <- z %*% matrix_root(covariance)
  colnames(out) <- colnames(covariance)
  out
}

# The symmetric square root of a covariance. An eigenvalue of 0 comes from a
# variable that repeats the others.
matrix_root <- function(covariance) {
  parts <- eigen(covariance, symmetric = TRUE)
  parts$vectors %*% (sqrt(pmax(parts$values, 0)) * t(parts$vectors))
}

# Covariance of the centers of the arms that comes from the sampling of the
# covariates: B S B' / N, with one row of slopes per arm in B and the
# covariance S of the covariates over the N units. The effects of the rows
# (effects_of_rows()) and the model with a prior chosen by the user add it.
population_covariance <- function(slopes, x) {
  slopes %*% stats::cov(x) %*% t(slopes) / nrow(x)
}

# The moves of the centers from the sample to the population means of the
# covariates, along the slopes of each arm: one column per arm.
population_moves <- function(variables, covariates, names, shift) {
  moves <- lapply(seq_along(names$mu), function(k) {
    slopes <- vapply(covariates$names, function(name) {
      variables[[paste0("b_", name, names$suffix[k])]]
    }, numeric(nrow(shift)))
    rowSums(slopes * shift)
  })
  do.call(cbind, moves)
}

# Adds `moves`, one column of draws per arm, to the centers and differences.
move_centers <- function(variables, names, moves) {
  for (k in seq_along(names$mu)) {
    variables[[names$mu[k]]] <- variables[[names$mu[k]]] + moves[, k]
  }
  for (k in seq_along(names$difference)) {
    variables[[names$difference[k]]] <- variables[[names$difference[k]]] +
      moves[, k + 1] - moves[, 1]
  }
  variables
}

# Diagnostics ------------------------------------------------------------------

diagnose_fit <- function(draws, stanfit, k_arms) {
  names <- variable_names(k_arms)
  checked <- c(names$mu, names$sigma, names$difference, "nu")
  varies <- vapply(
    checked,
    function(v) length(unique(utils::head(draws[[v]], 50))) > 1,
    logical(1)
  )
  table <- if (any(varies)) {
    quiet_capped_ess(
      draws |>
        posterior::subset_draws(variable = checked[varies]) |>
        posterior::summarise_draws("rhat", "ess_bulk", "ess_tail")
    )
  } else {
    tibble::tibble(
      variable = character(), rhat = numeric(), ess_bulk = numeric(),
      ess_tail = numeric()
    )
  }
  # Only a fixed nu may stay constant. Any other parameter that never moves
  # means chains that did not move, and its R-hat can't be computed, so it
  # counts as a failure instead of being left out.
  frozen <- setdiff(checked[!varies], "nu")
  if (length(frozen) > 0) {
    table <- dplyr::bind_rows(table, tibble::tibble(
      variable = frozen, rhat = NA_real_, ess_bulk = 0, ess_tail = 0
    ))
  }
  bad <- is.na(table$rhat) | table$rhat >= defaults$rhat_max |
    is.na(table$ess_bulk) | table$ess_bulk < defaults$ess_min |
    is.na(table$ess_tail) | table$ess_tail < defaults$ess_min
  failed <- table[bad, ]
  list(
    table = table,
    failed = failed,
    converged = nrow(failed) == 0,
    # Exact draws (independent Beta priors) come without a sampler.
    divergences = if (is.null(stanfit)) {
      0
    } else {
      rstan::get_num_divergent(stanfit)
    },
    # 0.99 when the first try had divergences; see sample_stan().
    adapt_delta = if (!is.null(stanfit)) {
      stanfit@stan_args[[1]]$control$adapt_delta
    },
    max_treedepth = if (is.null(stanfit)) {
      0
    } else {
      rstan::get_num_max_treedepth(stanfit)
    },
    bfmi = if (!is.null(stanfit)) rstan::get_bfmi(stanfit),
    seconds = if (is.null(stanfit)) {
      NULL
    } else {
      sum(rstan::get_elapsed_time(stanfit))
    }
  )
}

# A fit made of other fits keeps what went wrong in their samplers.
join_sampler_reports <- function(diagnostics, parts) {
  field <- function(name) {
    unlist(lapply(parts, function(p) p$diagnostics[[name]]))
  }
  diagnostics$divergences <- sum(field("divergences"))
  diagnostics$max_treedepth <- sum(field("max_treedepth"))
  diagnostics$bfmi <- field("bfmi")
  diagnostics$seconds <- sum(field("seconds"))
  diagnostics
}

warn_diagnostics <- function(fit) {
  diagnostics <- fit$diagnostics
  if (!diagnostics$converged) {
    failed <- diagnostics$failed
    worst <- failed[1, ]
    bullets <- c(
      if (is.na(worst$rhat)) {
        c("x" = "Its draws never change, so the chains did not move.")
      } else if (worst$rhat >= defaults$rhat_max) {
        c("x" = "R-hat is {round(worst$rhat, 3)} (must be below
                 {defaults$rhat_max}).")
      },
      if (!is.na(worst$rhat) && worst$ess_bulk < defaults$ess_min) {
        c("x" = "Bulk ESS is {round(worst$ess_bulk)} (must be at least
                 {defaults$ess_min}).")
      },
      if (!is.na(worst$rhat) && worst$ess_tail < defaults$ess_min) {
        c("x" = "Tail ESS is {round(worst$ess_tail)} (must be at least
                 {defaults$ess_min}).")
      }
    )
    others <- setdiff(failed$variable, worst$variable)
    advice <- refit_advice(fit)
    best2_warn(
      c(
        "The sampler did not converge for {.field {worst$variable}}.",
        bullets,
        if (length(others) > 0) c("i" = "Also failed: {.field {others}}."),
        "i" = "{advice}?"
      ),
      class = "best2_warning_not_converged"
    )
  }
  if (diagnostics$divergences > 0) {
    total <- fit$sampler$chains * (fit$sampler$iter - fit$sampler$warmup)
    advice <- refit_advice(fit, "divergences")
    best2_warn(
      c(
        "{diagnostics$divergences} of {total} transitions diverged.",
        "i" = "Estimates may be biased where the sampler failed.",
        "i" = "{advice}?"
      ),
      class = "best2_warning_divergences"
    )
  }
}

# Object -----------------------------------------------------------------------

fit_schema <- 1L

new_best2_fit <- function(draws, prepared, names, rope, better, priors,
                          sampler, prior_only, seed, diagnostics, stanfit,
                          call) {
  arms <- prepared$arms
  scale <- prepared$scaling$scale
  center <- prepared$scaling$center
  points <- prepared$points
  compression <- attr(points, "method")
  points$arm <- arms$name[points$arm]
  points$value <- center + scale * points$value
  points$ss <- points$ss * scale^2
  covariates <- prepared$covariates
  covariates$x <- NULL
  structure(
    list(
      schema = fit_schema,
      draws = draws,
      arms = arms,
      contrasts = if (nrow(arms) == 1) {
        tibble::tibble(
          variable = "difference",
          treatment = arms$name,
          reference = format(arms$reference_value)
        )
      } else {
        tibble::tibble(
          variable = variable_names(nrow(arms))$difference,
          treatment = arms$name[-1],
          reference = arms$name[1]
        )
      },
      points = points,
      compression = stats::setNames(compression, arms$name),
      sample = if (sampler$keep_sample) prepared$sample,
      quantiles = prepared$quantiles,
      names = names,
      covariates = covariates,
      scaling = prepared$scaling,
      rope = rope,
      better = better,
      allocation = prepared$allocation,
      srm_p = prepared$srm_p,
      priors = priors,
      sampler = sampler,
      prior_only = prior_only,
      seed = seed,
      diagnostics = diagnostics,
      stanfit = stanfit,
      version = fit_versions(),
      call = call
    ),
    class = "best2_fit"
  )
}

# Checks the invariants of a fit. Used by the tests and by methods that read
# fits saved by older versions.
validate_best2_fit <- function(fit, call = rlang::caller_env()) {
  if (!inherits(fit, "best2_fit")) {
    best2_abort(
      "{.arg fit} must be created with {.fn best_fit}.",
      class = "best2_error_bad_fit",
      call = call
    )
  }
  if (!identical(fit$schema, fit_schema)) {
    best2_abort(
      c(
        "This fit was made with another version of best2
         ({fit$version$best2 %||% 'unknown'}).",
        "i" = "Refit it with {.fn best_fit}?"
      ),
      class = "best2_error_old_fit",
      call = call
    )
  }
  k_arms <- nrow(fit$arms)
  needed <- unlist(variable_names(k_arms)[c("mu", "sigma", "difference")])
  missing <- setdiff(c(needed, "nu"), posterior::variables(fit$draws))
  if (length(missing) > 0) {
    best2_abort(
      "The draws of {.arg fit} lack {.field {missing}}.",
      class = "best2_error_bad_fit",
      call = call
    )
  }
  invisible(fit)
}

# Short alias used by functions that take a fit.
check_fit <- function(fit, call = rlang::caller_env()) {
  validate_best2_fit(fit, call = call)
}

# For functions that read the fit as the result of a test. The draws of a fit of
# the prior alone look like any others, and they hold nothing of the data.
check_result <- function(fit, call = rlang::caller_env()) {
  check_fit(fit, call = call)
  if (fit$prior_only) {
    best2_abort(
      c(
        "This fit sampled the prior alone, so it holds no result of the data.",
        "i" = "Fit again without {.code prior_only = TRUE}?"
      ),
      class = "best2_error_prior_only",
      call = call
    )
  }
  invisible(fit)
}

check_two_arms <- function(fit, call = rlang::caller_env()) {
  k_arms <- nrow(fit$arms)
  if (k_arms != 2) {
    # A frame holds its call; rlang::call_name() takes the call only.
    called <- if (is.environment(call)) rlang::frame_call(call) else call
    fun <- tryCatch(rlang::call_name(called), error = function(e) NULL) %||%
      "This function"
    best2_abort(
      c(
        "{.fn {fun}} compares two arms, and this fit has {k_arms}.",
        "i" = "Fit the two arms to compare on their own."
      ),
      class = "best2_error_two_arms_only",
      call = call
    )
  }
}

# One-group mode ---------------------------------------------------------------

check_reference_value <- function(reference, call = rlang::caller_env()) {
  reference <- reference %||% 0
  ok <- is.numeric(reference) && length(reference) == 1 &&
    is.finite(reference)
  if (!ok) {
    best2_abort(
      c(
        "Without {.arg group}, {.arg reference} must be one number.",
        "i" = "It is the value the center is compared with, for example
               {.code reference = 100}."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  reference
}

one_arm <- function(y, outcome, reference) {
  list(
    index = rep(1L, length(y)),
    arms = tibble::tibble(
      arm = 1L,
      name = outcome,
      n = length(y),
      role = "group",
      reference_value = reference
    )
  )
}

#' Rows repeated by a column of counts
#' @noRd
expand_weights <- function(data, quo, call = rlang::caller_env()) {
  if (rlang::quo_is_null(quo)) {
    return(data)
  }
  column <- select_column(data, quo, "weights", call = call)
  w <- data[[column]]
  ok <- is.numeric(w) && !anyNA(w) && all(w >= 0) &&
    all(abs(w - round(w)) < 1e-8)
  if (!ok) {
    best2_abort(
      c(
        "{.var {column}} must hold whole-number counts of zero or more.",
        "i" = "Each row stands for that many units."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  data[rep(seq_len(nrow(data)), times = round(w)), , drop = FALSE]
}

# References ----------------------------------------------------------------
#
# Freedman, D. A. (2008). On regression adjustments in experiments with
# several treatments. The Annals of Applied Statistics, 2(1), 176-196.
# https://doi.org/10.1214/07-AOAS143
