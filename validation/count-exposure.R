# Counts of units with different exposures, such as days or sessions.
#
# Aims. Check the intervals of family = "count" with `exposure` when the rate of
#   a unit is the same at every exposure, and the warning of best_fit() when the
#   rate falls with the exposure. Two uneven things meet here: the model weighs
#   the units by exposure and dispersion, and a few heavy users decide the
#   spread.
# Data-generating mechanisms. Two arms of 50, 200 or 1,000 units with 0.5 and
#   0.6 events per unit of exposure. Exposures: days, from 1 to 14 with the same
#   chance, or sessions, lognormal with a log SD of 1 and rounded up. Counts:
#   negative binomial with dispersion 0.5, or one unit in ten with fifteen times
#   the rate of the others. The rate is the same at every exposure, or falls as
#   the inverse of its square root.
# Estimands. The difference in total count over total exposure, as expected in
#   the population, and the ratio of the rates, 1.2.
# Methods. best_fit() with defaults, and best_ratio() on the same data.
# Performance measures. Coverage of the 95% intervals of the difference and of
#   the ratio of rates of best_fit() and of the difference of best_ratio();
#   median of the rate of the model over the true one; share of the arms with
#   the warning that the rate changes with the exposure.
# Number of experiments. 500 per design: the MCSE of a coverage of 95% is 1
#   point, less than half of the distance to the limit of 92.5% of
#   inference-tolerances.csv, and the one of a share of 5% of 1,000 arms is 0.7
#   points.
#
#   Rscript validation/count-exposure.R
# Results: inst/validation/count-exposure.csv, one row per design.
#
# Depends: fit count R/ratio.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

exposures <- list(
  days = data.frame(size = 1:14, share = 1 / 14),
  sessions = data.frame(
    size = 1:20000, share = diff(stats::plnorm(0:20000, 1.5, 1))
  )
)
rates <- c(control = 0.5, new = 0.6)

# The rate of a unit over the one of a unit with the average exposure.
relative_rate <- function(x, size, fall) (size / sum(x$share * x$size))^-fall

# Total count over total exposure expected in the population.
true_rates <- function(x, fall) {
  events <- sum(x$share * x$size * relative_rate(x, x$size, fall))
  rates * events / sum(x$share * x$size)
}

sampler <- best_sampler(cores = 1)

one <- function(rep, design) {
  x <- exposures[[design$exposure]]
  arm <- rep(names(rates), each = design$units)
  size <- sample(x$size, length(arm), replace = TRUE, prob = x$share)
  mean <- rates[arm] * size * relative_rate(x, size, design$fall)
  y <- if (design$counts == "heavy users") {
    heavy <- stats::runif(length(arm)) < 0.1
    # 90% of units with 1 and 10% with 15 have an average of 2.4.
    stats::rnbinom(length(arm),
      mu = mean * ifelse(heavy, 15, 1) / 2.4,
      size = 1.5
    )
  } else {
    stats::rnbinom(length(arm), mu = mean, size = 0.5)
  }
  data <- data.frame(arm, y, size)
  started <- Sys.time()
  fit <- quiet(best_fit(data, y, arm,
    reference = "control", family = "count", exposure = size, seed = rep,
    sampler = sampler
  ))
  seconds <- as.numeric(Sys.time() - started, units = "secs")
  totals <- quiet(best_ratio(data, y, size, arm, reference = "control"))
  truth <- true_rates(x, design$fall)
  difference <- truth[["new"]] - truth[["control"]]
  holds <- function(limits, value) limits[1] <= value && value <= limits[2]
  middle <- c(0.025, 0.975)
  data.frame(
    covered = holds(stats::quantile(fit$draws$difference, middle), difference),
    ratio_covered = holds(stats::quantile(fit$draws$rate_ratio, middle), 1.2),
    totals_covered = holds(c(totals$lower, totals$upper), difference),
    rate_over_truth = mean(fit$draws$mu_reference) / truth[["control"]],
    warned = nrow(wrong_exposure_rates(fit$rate_test)) / 2,
    converged = isTRUE(fit$diagnostics$converged),
    seconds = seconds
  )
}

designs <- expand.grid(
  units = c(50, 200, 1000), counts = c("negative binomial", "heavy users"),
  exposure = names(exposures), fall = c(0, 0.5),
  stringsAsFactors = FALSE
)
summary <- do.call(rbind, lapply(seq_len(nrow(designs)), function(j) {
  design <- designs[j, ]
  r <- do.call(rbind, run_experiments(500, one, 9200 + j, design = design))
  data.frame(
    design[c("exposure", "counts", "fall", "units")],
    tests = nrow(r),
    measure("coverage", share_mcse(r$covered)),
    measure("ratio_coverage", share_mcse(r$ratio_covered)),
    measure("totals_coverage", share_mcse(r$totals_covered)),
    measure("rate_over_truth", quantile_mcse(r$rate_over_truth)),
    measure("warned", mean_mcse(r$warned)),
    measure("converged", share_mcse(r$converged)),
    median_seconds = stats::median(r$seconds)
  )
}))
utils::write.csv(summary, "inst/validation/count-exposure.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
