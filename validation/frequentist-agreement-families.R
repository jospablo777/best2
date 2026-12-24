# The agreement check of best_check() for the other models.
#
# Aims. Measure the false alarms of the check where the model is not the plain t
#   model, and see that the sizes of R/check.R give a verdict only where the
#   classical interval can judge.
# Data-generating mechanisms. In each kind of data the model is right. Means of
#   normal values; a covariate that explains half of the variance, with the t
#   model and with means; lognormal data with a log SD of 0.3, 0.6 and 1, and
#   the same with 40% of zeros for the hurdle model; conversions of 2%, 10% and
#   50%; conversions of the same units, where 10% of them change; counts with a
#   mean of 0.3 and of 2, and counts per day of exposure; and times until an
#   event with 71% of events by the horizon. 5 to 2,000 rows in the smallest
#   arm; means and covariates also with 10 times the rows in the other arm.
# Target. The verdict of the check.
# Methods. best_fit() with the model of the data, against the classical answer
#   that best_check() uses for it.
# Performance measures. `alarms`, the share of fits with the warning, all of
#   them false; `verdicts`, the share with a verdict; `beyond`, the share
#   outside the limits whatever the size; the median and the 99% quantile of the
#   gap to the nearest classical estimate, in standard errors.
# Number of experiments. 400 per cell: a share of 1% has an MCSE of 0.5 points.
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
    attr(classical, "bayesian"),
    classical[match(agreement_methods(fit), classical$method), ]
  )
  data.frame(
    verdict = row$status != "skipped", warned = row$status == "warning",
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
counted <- function(mean) {
  values(function(n, treated) {
    stats::rnbinom(n, mu = mean * (1 + 0.1 * treated), size = 2)
  })
}
per_day <- function(n, treated) {
  days <- sample(1:10, n, replace = TRUE)
  mean <- 0.5 * days * (1 + 0.1 * treated)
  data.frame(days = days, y = stats::rnbinom(n, mu = mean, size = 2))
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
  `counts per day` = plain(per_day, family = "count", exposure = quote(days)),
  survival = plain(
    lasted,
    family = "survival", event = quote(seen), horizon = 25
  )
)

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
        seed = i, sampler = sampler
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
cells <- rbind(
  expand.grid(
    kind = names(kinds), n = sizes, times = 1, stringsAsFactors = FALSE
  ),
  expand.grid(
    kind = c("means", "covariate", "covariate, means"), n = sizes, times = 10,
    stringsAsFactors = FALSE
  )
)
settings <- cells[rep(seq_len(nrow(cells)), 400), ]
runs <- do.call(rbind, run_experiments(nrow(settings), one, 52))

results <- do.call(rbind, lapply(
  split(runs, runs[c("n", "times", "kind")], drop = TRUE),
  function(x) {
    data.frame(
      kind = x$kind[1], n = x$n[1], times = x$times[1], experiments = nrow(x),
      verdicts = mean(x$verdict), measure("alarms", share_mcse(x$warned)),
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
