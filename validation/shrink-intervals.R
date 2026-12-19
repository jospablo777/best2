# Coverage of the 95% intervals of best_shrink() for different shapes of the
# distribution of true effects. Standard errors are uniform between 0.3 and
# 0.9; the effects are normal, a t with 3 degrees of freedom, a gamma
# (skewed), two points (80% at 0, 20% at 2), a spike at 0 with 10% wide
# normal, or all 0. The nonparametric fit is studied for 60 and 400
# experiments (200 data sets each) and the default t fit for 60 (50 data
# sets). Coverage is the share of true effects inside their interval, averaged
# over experiments and data sets.
#
#   Rscript validation/shrink-intervals.R
# Results: inst/validation/shrink-intervals.csv
#
# Depends: fit shrink

pkgload::load_all(quiet = TRUE, debug = FALSE)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

shapes <- list(
  normal = function(n) stats::rnorm(n, 0.1, 0.5),
  t3 = function(n) 0.4 * stats::rt(n, 3),
  gamma = function(n) stats::rgamma(n, 1, 2),
  two_points = function(n) ifelse(stats::runif(n) < 0.8, 0, 2),
  spike = function(n) {
    ifelse(stats::runif(n) < 0.9, 0, stats::rnorm(n, 0, 2))
  },
  zero = function(n) rep(0, n)
)

one <- function(seed, shape, experiments, effects) {
  set.seed(seed)
  true <- shapes[[shape]](experiments)
  se <- stats::runif(experiments, 0.3, 0.9)
  data <- data.frame(x = true + stats::rnorm(experiments, 0, se), se = se)
  e <- quiet(best_shrink(data, x, se, effects = effects))$experiments
  # The grid of the nonparametric fit can miss an effect at an end point by
  # rounding.
  covered <- e$lower <= true + 1e-9 & e$upper >= true - 1e-9
  c(
    coverage = mean(covered), width = mean(e$upper - e$lower),
    raw_width = mean(2 * stats::qnorm(0.975) * se)
  )
}

cores <- max(1, parallel::detectCores() - 2)
design <- rbind(
  expand.grid(
    shape = names(shapes), experiments = c(60, 400),
    effects = "nonparametric", sets = 200
  ),
  expand.grid(shape = names(shapes), experiments = 60, effects = "t", sets = 50)
)
rows <- lapply(seq_len(nrow(design)), function(i) {
  d <- design[i, ]
  runs <- parallel::mclapply(seq_len(d$sets), function(s) {
    one(s, as.character(d$shape), d$experiments, as.character(d$effects))
  }, mc.cores = cores)
  runs <- do.call(rbind, runs)
  data.frame(
    d,
    coverage = mean(runs[, "coverage"]),
    mc_se = stats::sd(runs[, "coverage"]) / sqrt(nrow(runs)),
    width_vs_raw = mean(runs[, "width"]) / mean(runs[, "raw_width"])
  )
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/shrink-intervals.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE, digits = 3)
