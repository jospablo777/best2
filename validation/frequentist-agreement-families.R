# The agreement check of best_check() for the other models.
#
# Aims. Measure the false alarms of the check where the model is not the plain t
#   model, see that the limits of R/check.R give a verdict only where the
#   classical interval can judge, and see that the check names a prior of the
#   user when that is what sets our answer apart.
# Data-generating mechanisms. In each kind of data the model is right. Means of
#   normal values; a covariate that explains half of the variance, with the t
#   model and with means; lognormal data with a log SD of 0.3, 0.6 and 1, and
#   the same with 40% of zeros for the hurdle model; conversions of 2%, 10% and
#   50%; conversions of the same units, where 10% of them change; counts with a
#   mean of 0.3 and of 2, and uneven ones, with a dispersion of 0.5; counts per
#   day of exposure, and uneven ones per session, with a lognormal number of
#   sessions; and times until an event with 71% of events by the horizon. 5 to
#   2,000 rows in the smallest arm; means and covariates also with 10 times the
#   rows in the other arm.
#   With covariates best_fit() has a normal model for conversions and counts,
#   and family = "mean" has it for values of any shape. Three more kinds of data
#   have such outcomes: 22% of conversions and counts with a dispersion of 0.7,
#   from 8 rows on, and lognormal values with a log SD of 1, from 20 rows on.
#   With fewer, one large value makes the spread of a small arm many times that
#   of the other, which a normal model doesn't expect.
#   The kinds whose arms of 200 rows get a verdict are also fitted with two
#   priors of the user on the scale of the model: a right one, the true effect
#   give or take 0.1, and a wrong one, -1 give or take 0.1. The effect is 0.1 to
#   0.3, and 0.02 for the conversions with a covariate, whose model compares
#   rates.
# Target. The verdict of the check.
# Methods. best_fit() with the model of the data, against the classical answer
#   that best_check() uses for it.
# Performance measures. `alarms`, the share of fits with the warning, which is
#   about the model and the sampler, and both are right here; `explained`, the
#   share where the check says that the prior of the user sets our answer apart;
#   `verdicts`, the share with a verdict; `beyond`, the share outside the limits
#   whatever the size; the median and the 99% quantile of the gap to the nearest
#   classical estimate, in standard errors. With a prior of the user, `alarms`,
#   `beyond` and the gap are those of the answer without it.
# Number of experiments. 400 per cell: a share of 1% has an MCSE of 0.5 points,
#   and one of 95% of 1.1 points.
#
#   Rscript validation/frequentist-agreement-families.R
# Results: inst/validation/frequentist-agreement-families.csv, one row per cell.
#
# Depends: fit binomial lognormal count survival R/check.R R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
sampler <- best_sampler(cores = 1)

# The verdict of the check, and what its limits alone would say.
judge <- function(fit, data) {
  row <- check_frequentist(fit, data)
  classical <- quiet(best_frequentist(fit, data))
  bare <- agreement_row(
    attr(classical, "bayesian"), agreement_answers(fit, 1, data, classical),
    free = answer_without_prior(fit, 1)
  )
  data.frame(
    verdict = row$status != "skipped", warned = row$status == "warning",
    explained = grepl("Your prior is what sets", row$detail, fixed = TRUE),
    beyond = bare$status == "warning", gap = abs(bare$value)
  )
}

# Each kind draws the data of an arm of n rows with (1) or without (0) the
# effect, and names the arguments of best_fit().
plain <- function(draw, ...) list(draw = draw, arguments = list(...))
values <- function(draw) function(n, treated) data.frame(y = draw(n, treated))
with_covariate <- function(n, treated) {
  x <- stats::rnorm(n)
  data.frame(x = x, y = 0.3 * treated + x + stats::rnorm(n))
}
skewed <- function(sigma, zeros = 0) {
  values(function(n, treated) {
    stats::rlnorm(n, 3 + 0.1 * treated, sigma) * (stats::runif(n) >= zeros)
  })
}
converted <- function(rate) {
  values(function(n, treated) stats::runif(n) < rate * (1 + 0.1 * treated))
}
counted <- function(mean, size = 2) {
  values(function(n, treated) {
    stats::rnbinom(n, mu = mean * (1 + 0.1 * treated), size = size)
  })
}
per_unit <- function(units, size) {
  function(n, treated) {
    exposure <- units(n)
    mean <- 0.5 * exposure * (1 + 0.1 * treated)
    data.frame(exposure, y = stats::rnbinom(n, mu = mean, size = size))
  }
}
days <- function(n) sample(1:10, n, replace = TRUE)
sessions <- function(n) ceiling(stats::rlnorm(n, 1.5, 1))
# An outcome whose mean depends on a covariate, and that no normal model draws.
related <- function(draw) {
  function(n, treated) {
    x <- stats::rnorm(n)
    data.frame(x = x, y = draw(n, x, treated))
  }
}
lasted <- function(n, treated) {
  time <- stats::rexp(n, 0.05 / (1 + 0.1 * treated))
  data.frame(y = pmin(time, 30), seen = time < 30)
}
kinds <- list(
  means = plain(
    values(function(n, treated) stats::rnorm(n, 0.3 * treated)),
    family = "mean"
  ),
  covariate = plain(with_covariate, covariates = quote(x)),
  `covariate, means` = plain(
    with_covariate,
    covariates = quote(x), family = "mean"
  ),
  `lognormal, log SD 0.3` = plain(skewed(0.3), family = "lognormal"),
  `lognormal, log SD 0.6` = plain(skewed(0.6), family = "lognormal"),
  `lognormal, log SD 1` = plain(skewed(1), family = "lognormal"),
  `hurdle, log SD 0.6` = plain(skewed(0.6, 0.4), family = "hurdle"),
  `hurdle, log SD 1` = plain(skewed(1, 0.4), family = "hurdle"),
  `conversions, 2%` = plain(converted(0.02), family = "binomial"),
  `conversions, 10%` = plain(converted(0.1), family = "binomial"),
  `conversions, 50%` = plain(converted(0.5), family = "binomial"),
  `conversions, same units` = plain(
    NULL,
    family = "binomial", pair = quote(unit)
  ),
  `counts, mean 0.3` = plain(counted(0.3), family = "count"),
  `counts, mean 2` = plain(counted(2), family = "count"),
  `counts, uneven` = plain(counted(2, 0.5), family = "count"),
  `counts per day` = plain(
    per_unit(days, 2),
    family = "count", exposure = quote(exposure)
  ),
  `counts per session, uneven` = plain(
    per_unit(sessions, 0.5),
    family = "count", exposure = quote(exposure)
  ),
  survival = plain(
    lasted,
    family = "survival", event = quote(seen), horizon = 25
  ),
  `covariate, conversions` = plain(
    related(function(n, x, treated) {
      stats::runif(n) < stats::plogis(-1.4 + 0.8 * x + 0.1 * treated)
    }),
    family = "binomial", covariates = quote(x)
  ),
  `covariate, counts` = plain(
    related(function(n, x, treated) {
      stats::rnbinom(n, mu = 2 * exp(0.4 * x + 0.1 * treated), size = 0.7)
    }),
    family = "count", covariates = quote(x)
  ),
  `covariate, skewed means` = plain(
    related(function(n, x, treated) {
      stats::rlnorm(n, 3 + 0.5 * x + 0.1 * treated, 1)
    }),
    family = "mean", covariates = quote(x)
  )
)

# The effect of each kind on the scale of its prior: the difference for means,
# the difference of the logs, the log odds ratio or the log rate ratio. With a
# covariate, conversions and counts have the normal model of the outcome, so
# there it is the difference of the means over the covariate.
over_x <- function(difference) {
  stats::integrate(function(x) difference(x) * stats::dnorm(x), -8, 8)$value
}
effects <- c(
  means = 0.3, covariate = 0.3, `covariate, means` = 0.3,
  `lognormal, log SD 0.3` = 0.1, `lognormal, log SD 0.6` = 0.1,
  `hurdle, log SD 0.6` = 0.1,
  `conversions, 10%` = stats::qlogis(0.11) - stats::qlogis(0.1),
  `conversions, 50%` = stats::qlogis(0.55),
  `counts, mean 0.3` = log(1.1), `counts, mean 2` = log(1.1),
  `counts, uneven` = log(1.1), `counts per day` = log(1.1),
  `covariate, conversions` = over_x(function(x) {
    stats::plogis(-1.3 + 0.8 * x) - stats::plogis(-1.4 + 0.8 * x)
  }),
  `covariate, counts` = over_x(function(x) {
    2 * exp(0.4 * x) * (exp(0.1) - 1)
  })
)
priors_of <- function(prior, kind) {
  switch(prior,
    default = best_priors(),
    right = best_priors(effect = prior_normal(effects[[kind]], 0.1)),
    wrong = best_priors(effect = prior_normal(-1, 0.1))
  )
}

one <- function(i) {
  s <- settings[i, ]
  kind <- kinds[[s$kind]]
  if (is.null(kind$draw)) {
    first <- stats::runif(s$n) < 0.5
    second <- xor(first, stats::runif(s$n) < 0.1)
    data <- data.frame(
      unit = rep(seq_len(s$n), 2), g = rep(c("a", "b"), each = s$n),
      y = c(first, second)
    )
  } else {
    other <- s$n * s$times
    data <- rbind(
      cbind(g = "a", kind$draw(s$n, 0)), cbind(g = "b", kind$draw(other, 1))
    )
  }
  # A sample that best_fit() refuses, such as an arm without events, is drawn
  # again.
  fit <- tryCatch(
    quiet(do.call(best_fit, c(
      list(
        data = data, outcome = quote(y), group = quote(g), reference = "a",
        priors = priors_of(s$prior, s$kind), seed = i, sampler = sampler
      ),
      kind$arguments
    ))),
    best2_error_input = function(e) NULL
  )
  if (is.null(fit)) {
    return(one(i))
  }
  cbind(s, judge(fit, data))
}

sizes <- c(5, 8, 10, 20, 50, 200, 2000)
cells <- function(kind, n, times = 1, prior = "default") {
  expand.grid(
    kind = kind, n = n, times = times, prior = prior, stringsAsFactors = FALSE
  )
}
others <- c("covariate, conversions", "covariate, counts")
skewed_means <- "covariate, skewed means"
healthy <- rbind(
  cells(setdiff(names(kinds), c(others, skewed_means)), sizes),
  cells(c("means", "covariate", "covariate, means"), sizes, 10),
  cells(others, c(8, 10, 20, 50, 200), c(1, 10)),
  cells(skewed_means, c(20, 50, 200), c(1, 10))
)
# Without a prior on the effect, or without a verdict with 200 rows.
left_out <- c(
  "survival", "conversions, same units", "conversions, 2%",
  "lognormal, log SD 1", "hurdle, log SD 1", "counts per session, uneven",
  skewed_means
)
stopifnot(setequal(names(effects), setdiff(names(kinds), left_out)))
own <- cells(names(effects), 200, prior = c("right", "wrong"))
all <- rbind(healthy, own)
settings <- all[rep(seq_len(nrow(all)), 400), ]
runs <- do.call(rbind, run_experiments(nrow(settings), one, 52))

results <- do.call(rbind, lapply(
  split(runs, runs[c("n", "times", "kind", "prior")], drop = TRUE),
  function(x) {
    none <- c(value = NA, mcse = NA)
    own <- x$prior[1] != "default"
    data.frame(
      kind = x$kind[1], n = x$n[1], times = x$times[1], prior = x$prior[1],
      experiments = nrow(x), verdicts = mean(x$verdict),
      measure("alarms", share_mcse(x$warned)),
      measure("explained", if (own) share_mcse(x$explained) else none),
      beyond = mean(x$beyond),
      gap_median = stats::median(x$gap, na.rm = TRUE),
      gap_99 = stats::quantile(x$gap, 0.99, na.rm = TRUE, names = FALSE)
    )
  }
))
utils::write.csv(results, "inst/validation/frequentist-agreement-families.csv",
  row.names = FALSE
)
print(results, row.names = FALSE, digits = 2)
