# Shrinkage of small tests, whose standard errors come from few rows. Each of
# 400 tests compares two arms of 3 to 30 rows with unit noise; true effects
# are normal with SD 0.5. The nonparametric fit takes the standard errors as
# known, gives them the t likelihood (df), or pools them (df, pool_se), and
# is compared with a fit that knows the true standard errors. 100 data sets
# per size. The error is the mean squared error of the shrunken estimates
# over that of the fit with the true standard errors.
#
#   Rscript validation/small-tests.R
# Results: inst/validation/small-tests.csv
#
# Depends: shrink

pkgload::load_all(quiet = TRUE, debug = FALSE)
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

one <- function(seed, rows) {
  set.seed(seed)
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

cores <- max(1, parallel::detectCores() - 2)
rows <- lapply(c(3, 5, 10, 30), function(n) {
  runs <- simplify2array(
    parallel::mclapply(1:100, one, rows = n, mc.cores = cores)
  )
  error <- rowMeans(runs["error", , ])
  data.frame(
    rows_per_arm = n, standard_errors = names(error),
    relative_error = unname(error / error["truth"]),
    coverage = unname(rowMeans(runs["coverage", , ])),
    beats_known = unname(
      rowMeans(runs["error", , ] < rep(1, 4) %o% runs["error", "known", ])
    )
  )
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/small-tests.csv",
  row.names = FALSE
)
print(summary, row.names = FALSE, digits = 3)
