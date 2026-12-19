# Counts: coverage of the 95% interval of the difference in mean counts, for
# data the negative binomial describes and for data it does not, next to the
# Welch interval on the same data. Also the width of the Bayesian interval
# over the Welch one, how often the shape checks of best_check() flag the
# fit, and how often an arm's interval was widened to the observed variance
# by more than 10% of its variance. 200 tests per scenario.
#
#   Rscript validation/count-family.R
# Results: validation/scratch/count-family.csv (one row per test) and
# inst/validation/count-family.csv (one row per scenario).
#
# Depends: fit count R/check.R R/frequentist.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

# Each scenario draws the counts of one arm with mean `m` and returns them;
# `truth` is the difference in means of the arms.
scenarios <- list(
  nb_small = list(
    n = 30, m = c(1.5, 1.5), truth = 0,
    draw = function(n, m) stats::rnbinom(n, mu = m, size = 0.8)
  ),
  nb_large = list(
    n = 2000, m = c(1.2, 1.32), truth = 0.12,
    draw = function(n, m) stats::rnbinom(n, mu = m, size = 0.8)
  ),
  poisson = list(
    n = 500, m = c(3, 3.3), truth = 0.3,
    draw = function(n, m) stats::rpois(n, m)
  ),
  # 40% of units never buy; the rest are negative binomial with mean m.
  extra_zeros = list(
    n = 1000, m = c(4, 4.4), truth = 0.6 * 0.4,
    draw = function(n, m) {
      stats::rnbinom(n, mu = m, size = 3) * (stats::runif(n) > 0.4)
    }
  ),
  # 10% heavy users with fifteen times the mean of the others.
  heavy_mixture = list(
    n = 1000, m = c(1, 1.1), truth = 0.1 * (0.9 + 0.1 * 15),
    draw = function(n, m) {
      heavy <- stats::runif(n) < 0.1
      stats::rnbinom(n, mu = m * ifelse(heavy, 15, 1), size = 1.5)
    }
  ),
  exposure = list(
    n = 800, m = c(0.1, 0.11), truth = 0.01, exposure = TRUE,
    draw = function(n, m) NULL
  )
)

one <- function(name, rep) {
  s <- scenarios[[name]]
  set.seed(9000 + rep)
  arm <- rep(c("control", "new"), each = s$n)
  if (isTRUE(s$exposure)) {
    days <- sample(1:14, 2 * s$n, replace = TRUE)
    rate <- ifelse(arm == "control", s$m[1], s$m[2])
    y <- stats::rnbinom(2 * s$n, mu = rate * days, size = 2)
    data <- data.frame(arm, y, days)
    started <- Sys.time()
    fit <- quiet(best_fit(data, y, arm,
      reference = "control", family = "count", exposure = days, seed = rep
    ))
  } else {
    y <- c(s$draw(s$n, s$m[1]), s$draw(s$n, s$m[2]))
    data <- data.frame(arm, y)
    started <- Sys.time()
    fit <- quiet(best_fit(data, y, arm,
      reference = "control", family = "count", seed = rep
    ))
  }
  seconds <- as.numeric(Sys.time() - started, units = "secs")
  limits <- stats::quantile(fit$draws$difference, c(0.025, 0.975))
  classical <- quiet(best_frequentist(fit, data))
  classical <- classical[classical$method %in% c(
    "Welch t", "Delta method ratio"
  ), ]
  checks <- quiet(best_check(fit))
  widened <- any(fit$variance_ratio > 1.1)
  shape <- checks$status[checks$check %in% c("count_dispersion", "count_zeros")]
  data.frame(
    scenario = name, rep = rep,
    covered = limits[1] <= s$truth && s$truth <= limits[2],
    classical_covered = classical$lower <= s$truth &&
      s$truth <= classical$upper,
    width_ratio = unname(diff(limits)) / (classical$upper - classical$lower),
    flagged = any(shape == "warning"),
    widened = widened,
    converged = isTRUE(fit$diagnostics$converged),
    seconds = seconds
  )
}

reps <- 200
results <- do.call(rbind, lapply(names(scenarios), function(name) {
  do.call(rbind, lapply(seq_len(reps), function(rep) one(name, rep)))
}))
dir.create("validation/scratch", showWarnings = FALSE)
utils::write.csv(results, "validation/scratch/count-family.csv",
  row.names = FALSE
)
summary <- do.call(rbind, lapply(split(results, results$scenario), function(r) {
  data.frame(
    scenario = r$scenario[1],
    tests = nrow(r),
    coverage = mean(r$covered),
    classical_coverage = mean(r$classical_covered),
    mc_se = sqrt(0.95 * 0.05 / nrow(r)),
    median_width_ratio = stats::median(r$width_ratio),
    flagged = mean(r$flagged),
    widened = mean(r$widened),
    converged = mean(r$converged),
    median_seconds = stats::median(r$seconds)
  )
}))
summary <- summary[match(names(scenarios), summary$scenario), ]
utils::write.csv(summary, "inst/validation/count-family.csv", row.names = FALSE)
print(summary, row.names = FALSE)
