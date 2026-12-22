# Rates of several arms measured on the same units: the binomial family of
# best_fit() with `pair`. Two models answer the same questions, two raters
# judge the same items, two tests are run on the same patients.
#
# Each unit has one 0/1 value per arm, so its answers form one of 2^K patterns
# for K arms. The counts of the patterns are multinomial, and a Dirichlet prior
# on the probabilities of the patterns gives a Dirichlet posterior with exact
# draws (Gelman et al., 2013, sec. 3.4). The rate of an arm is the sum of the
# probabilities of the patterns in which that arm has a 1, so the rates keep
# the dependence that the units give them: for two arms the difference is the
# share of units that only the treatment gets right minus the share that only
# the reference gets right.
#
# Each pattern has a prior weight of 2^-(K - 1), two units in all. The rate of
# each arm is then the sum of 2^(K - 1) components and has a Beta(1, 1) prior,
# the prior of best_priors("independent") for the rates of separate arms.

# More arms make 2^K patterns: 1,024 for 10.
matched_max_arms <- 10

fit_matched_rates <- function(data, outcome, group, pair, reference, rope,
                              better, priors, sampler, prior_only, seed,
                              call, error_call = rlang::caller_env()) {
  started <- Sys.time()
  chosen <- !is.null(priors$effect) || !is.null(priors$center)
  if (chosen || priors$preset == "classic") {
    best2_abort(
      c(
        "Paired rates take no prior on the difference or the center.",
        "i" = "Each rate has a uniform prior; use {.code best_priors()} or
               {.code best_priors(\"independent\")}."
      ),
      class = "best2_error_unsupported",
      call = error_call
    )
  }
  table <- matched_table(data, outcome, group, pair, reference,
    call = error_call
  )
  if (table$dropped > 0) {
    best2_inform(
      "{table$dropped} unit{?s} without a value in every arm {?is/are} left
       out.",
      class = "best2_message_pairs_dropped"
    )
  }
  arms <- table$arms
  k <- nrow(arms)
  inform_few_discordant(table$discordant, arms)
  n_draws <- sampler$chains * (sampler$iter - sampler$warmup)
  counts <- if (prior_only) 0 * table$counts else table$counts
  draws <- matched_draws(counts, k, n_draws, sampler$chains, seed)
  diagnostics <- diagnose_fit(draws, NULL, k)
  diagnostics$seconds <- as.numeric(Sys.time() - started, units = "secs")
  names <- variable_names(k)
  fit <- structure(
    list(
      schema = fit_schema,
      family = "binomial",
      draws = draws,
      arms = arms,
      contrasts = tibble::tibble(
        variable = names$difference,
        treatment = arms$name[-1],
        reference = arms$name[1]
      ),
      points = NULL,
      compression = stats::setNames(rep("patterns", k), arms$name),
      sample = NULL,
      quantiles = NULL,
      names = list(
        outcome = outcome, group = group, covariates = character()
      ),
      covariates = list(method = "none"),
      scaling = list(center = 0, scale = 1),
      rope = rope,
      better = better,
      allocation = NULL,
      srm_p = NA_real_,
      priors = best_priors("independent"),
      sampler = sampler,
      prior_only = prior_only,
      seed = seed,
      diagnostics = diagnostics,
      matched = list(
        column = pair, units = table$units, dropped = table$dropped,
        patterns = table$counts
      ),
      version = fit_versions(),
      call = call
    ),
    class = "best2_fit"
  )
  fit
}

# Counts of the 2^K patterns over the units with a value in every arm.
matched_table <- function(data, outcome, group, pair, reference,
                          call = rlang::caller_env()) {
  y <- data[[outcome]]
  if (is.logical(y)) {
    y <- as.numeric(y)
  }
  if (!is.numeric(y) || anyNA(y) || !all(y %in% c(0, 1))) {
    best2_abort(
      c(
        "{.var {outcome}} must be 0/1 or logical in every row for paired
         rates.",
        "i" = "Each row is one answer of one arm for one unit."
      ),
      class = "best2_error_outcome_type",
      call = call
    )
  }
  id <- data[[pair]]
  if (anyNA(id)) {
    best2_abort(
      "{.var {pair}} has {sum(is.na(id))} missing value{?s}.",
      class = "best2_error_missing_values",
      call = call
    )
  }
  coded <- code_arms(data[[group]], group, reference, call = call)
  arms <- coded$arms
  k <- nrow(arms)
  if (k > matched_max_arms) {
    best2_abort(
      c(
        "Paired rates take at most {matched_max_arms} arms; there are {k}.",
        "i" = "Compare the arms in smaller sets, or each with the reference."
      ),
      class = "best2_error_unsupported",
      call = call
    )
  }
  key <- match(id, unique(id))
  twice <- duplicated(cbind(key, coded$index))
  if (any(twice)) {
    best2_abort(
      c(
        "Each unit must have one row per arm.",
        "x" = "{.var {pair}} {.val {id[which(twice)[1]]}} has two rows in
               one arm."
      ),
      class = "best2_error_bad_argument",
      call = call
    )
  }
  values <- matrix(NA_real_, max(key), k)
  values[cbind(key, coded$index)] <- y
  complete <- stats::complete.cases(values)
  if (sum(complete) < 2) {
    best2_abort(
      "Fewer than 2 units have a value in every arm.",
      class = "best2_error_too_few_rows",
      call = call
    )
  }
  values <- values[complete, , drop = FALSE]
  pattern <- drop(values %*% 2^(seq_len(k) - 1)) + 1
  counts <- tabulate(pattern, nbins = 2^k)
  arms$successes <- colSums(values)
  arms$n <- rep(nrow(values), k)
  list(
    arms = arms, counts = counts, units = nrow(values),
    dropped = max(key) - nrow(values),
    discordant = colSums(values[, -1, drop = FALSE] != values[, 1])
  )
}

# Only the units on which two arms differ inform their difference. With fewer
# than 7 of them on average the 95% interval held the truth in up to 99.9% of
# the tests and its spread was up to 2.1 times that of the estimates; from 7
# on, every coverage lay between 93.6% and 95.9% (validation/matched-rates.R).
few_discordant <- 10

inform_few_discordant <- function(discordant, arms) {
  few <- which(discordant < few_discordant)
  if (length(few) == 0) {
    return(invisible())
  }
  j <- few[which.min(discordant[few])]
  best2_inform(
    c(
      "Only {discordant[j]} unit{?s} {?has/have} different values in
       {arms$name[j + 1]} and {arms$name[1]}, and the difference rests on
       them.",
      "i" = "The interval leans on the prior and is wider than these units
             alone would make it: it errs on the safe side."
    ),
    class = "best2_message_few_discordant"
  )
}

# Exact draws of the rates from the Dirichlet posterior of the patterns.
matched_draws <- function(counts, k, n_draws, chains, seed, weight = 2) {
  cells <- length(counts)
  # `weight` units of prior spread evenly over the patterns.
  alpha <- counts + weight / cells
  bits <- vapply(seq_len(k), function(j) {
    as.numeric(bitwAnd(seq_len(cells) - 1, 2^(j - 1)) > 0)
  }, numeric(cells))
  theta <- with_package_seed(seed, {
    g <- matrix(
      stats::rgamma(n_draws * cells, shape = rep(alpha, each = n_draws)),
      n_draws, cells
    )
    g / rowSums(g)
  })
  p <- theta %*% bits
  # The multinomial log likelihood of the counts, without its constant.
  log_lik <- drop(log(pmax(theta, .Machine$double.xmin)) %*% counts)
  binomial_named_draws(p, chains, lprior = rep(0, n_draws), log_lik = log_lik)
}

# The paired rates under priors of other weights, for best_sensitivity(): half
# a unit, the default 2 units, and 8 units spread over the patterns.
matched_sensitivity <- function(fit, contrast) {
  k <- nrow(fit$arms)
  n_draws <- posterior::ndraws(fit$draws)
  chains <- posterior::nchains(fit$draws)
  weights <- c(
    "default (2 units of prior)" = 2, "half a unit of prior" = 0.5,
    "8 units of prior" = 8
  )
  rope <- fit$rope
  rows <- lapply(names(weights), function(label) {
    draws <- matched_draws(
      if (fit$prior_only) 0 * fit$matched$patterns else fit$matched$patterns,
      k, n_draws, chains, fit$seed %||% 1,
      weight = weights[[label]]
    )
    difference <- draws[[variable_names(k)$difference[contrast]]]
    limits <- posterior_interval(difference)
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
      converged = TRUE
    )
  })
  dplyr::bind_rows(rows)
}

# References -------------------------------------------------------------------
#
# Gelman, A., Carlin, J. B., Stern, H. S., Dunson, D. B., Vehtari, A., &
# Rubin, D. B. (2013). Bayesian data analysis (3rd ed.). CRC Press.
