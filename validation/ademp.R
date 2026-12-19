# Shared by the validation scripts: performance measures with their Monte Carlo
# standard errors (MCSE), and independent random streams.
#
# The header of each script states its design in the order of Morris, White &
# Crowther (2019, sec. 3): Aims, Data-generating mechanisms, Estimands, Methods
# and Performance measures, followed by the number of experiments and the files
# that the result depends on. The line "# Depends:" is read by
# validation/run.R and by tests/testthat/test-validation.R.

# Performance measures ---------------------------------------------------------

# Each function returns the estimate and its MCSE (Morris et al., 2019, Table 6,
# p. 2086).

mean_mcse <- function(x) {
  c(value = mean(x), mcse = stats::sd(x) / sqrt(length(x)))
}

# Shares: coverage, error rates, power.
share_mcse <- function(x) {
  p <- mean(x)
  c(value = p, mcse = sqrt(p * (1 - p) / length(x)))
}

# The MCSE of a share is 0 when every experiment agrees. The exact binomial
# interval (Clopper & Pearson) stays informative there.
share_interval <- function(x, level = 0.95) {
  as.numeric(stats::binom.test(sum(x), length(x), conf.level = level)$conf.int)
}

bias_mcse <- function(estimate, truth) {
  mean_mcse(estimate - truth)
}

empirical_se <- function(estimate) {
  se <- stats::sd(estimate)
  c(value = se, mcse = se / sqrt(2 * (length(estimate) - 1)))
}

rmse_mcse <- function(estimate, truth) {
  square <- (estimate - truth)^2
  mse <- mean(square)
  # Delta method from the MCSE of the MSE.
  c(
    value = sqrt(mse),
    mcse = stats::sd(square) / sqrt(length(square)) / (2 * sqrt(mse))
  )
}

# Bias over the empirical SE. The MCSE is that of a mean over an SD, for normal
# estimates.
standard_bias <- function(error) {
  n <- length(error)
  ratio <- mean(error) / stats::sd(error)
  c(value = ratio, mcse = sqrt(1 / n + ratio^2 / (2 * (n - 1))))
}

# Average posterior SD over the empirical SE, 1 when the model states its own
# uncertainty correctly.
spread_ratio <- function(estimate, sd) {
  n <- length(estimate)
  model <- sqrt(mean(sd^2))
  ratio <- model / stats::sd(estimate)
  c(
    value = ratio,
    mcse = ratio * sqrt(
      stats::var(sd^2) / (4 * n * model^4) + 1 / (2 * (n - 1))
    )
  )
}

# Coverage of the mean of the estimates: what is left of a poor coverage once
# the bias is taken away (Morris et al., 2019, p. 2087).
unbiased_coverage <- function(estimate, lower, upper) {
  centre <- mean(estimate)
  share_mcse(lower <= centre & centre <= upper)
}

# Ratio of two means over the same experiments, by the delta method.
ratio_mcse <- function(x, y) {
  ratio <- mean(x) / mean(y)
  c(
    value = ratio,
    mcse = stats::sd(x - ratio * y) / sqrt(length(x)) / abs(mean(y))
  )
}

# A quantile. Its rank among n values has an SE of sqrt(n p (1 - p)), and the
# values one SE to each side give the MCSE.
quantile_mcse <- function(x, p = 0.5) {
  n <- length(x)
  se <- sqrt(p * (1 - p) / n)
  sides <- stats::quantile(x, pmin(pmax(p + c(-se, se), 0), 1), names = FALSE)
  c(value = stats::quantile(x, p, names = FALSE), mcse = diff(sides) / 2)
}

# Experiments needed for a share p with a given MCSE (Morris et al., 2019,
# eq. 1, p. 2089).
experiments_for <- function(p, mcse) {
  # Rounded first: 0.95 * 0.05 / 0.005^2 is 1900 plus an error of the computer.
  ceiling(round(p * (1 - p) / mcse^2, 6))
}

# One row of results: measure("coverage", share_mcse(x)) gives the columns
# `coverage` and `coverage_mcse`.
measure <- function(name, value) {
  stats::setNames(
    data.frame(value[["value"]], value[["mcse"]]), c(name, paste0(name, "_mcse"))
  )
}

# The mean and the MCSE of each column of `runs`, which has one row per
# experiment. Missing values are left out.
measure_columns <- function(runs) {
  runs <- as.data.frame(runs)
  do.call(cbind, unname(lapply(names(runs), function(name) {
    x <- runs[[name]][!is.na(runs[[name]])]
    measure(name, if (is.logical(x)) share_mcse(x) else mean_mcse(x))
  })))
}

# Random numbers ---------------------------------------------------------------

# Runs one(i) for each experiment on several cores. Each experiment has its own
# L'Ecuyer stream, so no two overlap (Morris et al., 2019, sec. 4.1.1, p. 2083)
# and the results do not depend on the number of cores. With the environment
# variable BEST2_TRY (validation/run.R --try) a study runs only that many, to see
# that it works.
run_experiments <- function(experiments, one, seed, ...,
                            cores = max(1, parallel::detectCores() - 2)) {
  experiments <- min(experiments, as.numeric(Sys.getenv("BEST2_TRY", "Inf")))
  kind <- RNGkind("L'Ecuyer-CMRG")
  on.exit(RNGkind(kind[1], kind[2], kind[3]))
  set.seed(seed)
  streams <- vector("list", experiments)
  streams[[1]] <- .Random.seed
  for (i in seq_len(experiments)[-1]) {
    streams[[i]] <- parallel::nextRNGStream(streams[[i - 1]])
  }
  runs <- parallel::mclapply(seq_len(experiments), function(i) {
    assign(".Random.seed", streams[[i]], envir = globalenv())
    one(i, ...)
  }, mc.cores = cores)
  failed <- vapply(runs, inherits, logical(1), "try-error")
  if (any(failed)) {
    stop("Experiment ", which(failed)[1], ": ", runs[[which(failed)[1]]])
  }
  runs
}

# References -------------------------------------------------------------------
#
# Clopper, C. J., & Pearson, E. S. (1934). The use of confidence or fiducial
# limits illustrated in the case of the binomial. Biometrika, 26(4), 404-413.
# https://doi.org/10.1093/biomet/26.4.404
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
