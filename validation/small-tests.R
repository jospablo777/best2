# How should tests with few rows be shrunk?
#
# Aims. Measure the cost of taking the standard errors of small tests as
#   known, and what the t likelihood and the pooling of the standard errors
#   (Smyth, 2004) win back.
# Data-generating mechanisms. 400 tests with 3, 5, 10 or 30 rows per arm,
#   unit noise, and normal true effects with SD 0.5.
# Estimand. The true effect of each test.
# Methods. The nonparametric fit of best_shrink() with the standard errors
#   taken as known, with the t likelihood (df), with pooled standard errors
#   (df, pool_se), and with the true standard errors.
# Performance measures. Mean squared error of the shrunken estimates over
#   that of the fit with the true standard errors, coverage of the 95%
#   intervals, and `beats_known`, the share of data sets with a smaller
#   error than the first fit.
# Number of experiments. 200 data sets per size, 80,000 tests. The ratio of
#   errors compares fits of the same data, which gives an MCSE near 0.01.
#
#   Rscript validation/small-tests.R
# Results: inst/validation/small-tests.csv
#
# Depends: shrink

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

small_tests <- function(rows, experiments = 400) {
  true <- stats::rnorm(experiments, 0.1, 0.5)
  noise <- function() {
    matrix(stats::rnorm(experiments * rows), experiments)
  }
  old <- noise()
  new <- noise() + true
  s2 <- (apply(old, 1, stats::var) + apply(new, 1, stats::var)) / 2
  data.frame(
    true = true, lift = rowMeans(new) - rowMeans(old),
    se = sqrt(s2 * 2 / rows), df = 2 * rows - 2, true_se = sqrt(2 / rows)
  )
}

one <- function(i, rows) {
  data <- small_tests(rows)
  fits <- quiet(list(
    known = best_shrink(data, lift, se, effects = "nonparametric"),
    t = best_shrink(data, lift, se, df = df, effects = "nonparametric"),
    pooled = best_shrink(data, lift, se,
      df = df, pool_se = TRUE, effects = "nonparametric"
    ),
    truth = best_shrink(data, lift, true_se, effects = "nonparametric")
  ))
  vapply(fits, function(fit) {
    e <- fit$experiments
    c(
      error = mean((e$mean - data$true)^2),
      coverage = mean(e$lower <= data$true & e$upper >= data$true)
    )
  }, numeric(2))
}

rows <- lapply(c(3, 5, 10, 30), function(n) {
  runs <- simplify2array(run_experiments(200, one, 1300 + n, rows = n))
  do.call(rbind, lapply(dimnames(runs)[[2]], function(name) {
    error <- runs["error", name, ]
    data.frame(
      rows_per_arm = n, standard_errors = name,
      measure("relative_error", ratio_mcse(error, runs["error", "truth", ])),
      measure("coverage", mean_mcse(runs["coverage", name, ])),
      measure("beats_known", share_mcse(error < runs["error", "known", ]))
    )
  }))
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/small-tests.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Smyth, G. K. (2004). Linear models and empirical Bayes methods for
# assessing differential expression in microarray experiments. Statistical
# Applications in Genetics and Molecular Biology, 3(1), Article 3.
# https://doi.org/10.2202/1544-6115.1027
