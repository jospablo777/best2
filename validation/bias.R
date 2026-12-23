# Intervals of tests that have a bias of their own.
#
# Aims. Check that best_decide(bias = ) with best_bias() gives intervals that
#   hold the truth when every test has a bias that more rows don't remove, and
#   show what happens without it as the rows grow.
# Data-generating mechanisms. Normal outcomes with an SD of 1. The estimate of a
#   test is the true effect, 0.1, plus a bias from N(0, sd^2) with sd 0, 0.02 or
#   0.1, plus sampling error for 1,000, 100,000 or 1,000,000 rows per arm. The
#   bias is learnt from 5, 10 or 30 A/A tests of 10,000 rows per arm with
#   biases from the same distribution, or from 10 tests that ran twice.
# Estimand. The true effect.
# Methods. The 95% HDI of best_decide() from draws of the normal posterior, which
#   is what best_fit() gives with these sizes: `ignored`, no bias; `known`, the
#   true SD in best_decide(bias = ); `learnt`, the result of best_bias();
#   `repeated`, best_bias(repeated = TRUE); `learnt, fits`, the same as `learnt`
#   from the data to the decision, with best_fit() and its defaults.
# Performance measures. Coverage and mean width of the interval.
# Number of experiments. 2,000 per cell: the MCSE is 0.5 points for a coverage
#   of 95%, against a limit of 92.5% (scenario "bias" of
#   inference-tolerances.csv, committed before the run). 1,000 with fits (MCSE
#   0.7 points).
#
#   Rscript validation/bias.R [experiments]
# Results: inst/validation/bias.csv
#
# Depends: fit R/bias.R R/decide.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

arguments <- commandArgs(trailingOnly = TRUE)
experiments <- as.integer(c(arguments, 2000)[1])
effect <- 0.1
error_of <- function(rows) sqrt(2 / rows)
past_error <- error_of(10000)

quiet <- function(expr) suppressMessages(suppressWarnings(expr))

one <- function(cell) {
  noise <- function(k, runs) {
    stats::rnorm(k, 0, sqrt(runs * (past_error^2 + cell$bias_sd^2)))
  }
  bias <- switch(cell$method,
    ignored = NULL,
    known = cell$bias_sd,
    learnt = ,
    "learnt, fits" = best_bias(
      data.frame(x = noise(cell$tests, 1), se = past_error), x, se
    ),
    repeated = best_bias(
      data.frame(x = noise(cell$tests, 2), se = sqrt(2) * past_error), x, se,
      repeated = TRUE
    )
  )
  error <- error_of(cell$rows)
  if (cell$method == "learnt, fits") {
    seen <- effect + stats::rnorm(1, 0, cell$bias_sd)
    data <- data.frame(
      g = rep(c("a", "b"), each = cell$rows),
      y = stats::rnorm(2 * cell$rows, rep(c(0, seen), each = cell$rows))
    )
    fit <- quiet(best_fit(data, y, g,
      reference = "a", rope = 0.05, seed = 1, sampler = best_sampler(cores = 1)
    ))
    decision <- quiet(best_decide(fit, bias = bias))
    return(c(
      covers = decision$lower <= effect && effect <= decision$upper,
      width = decision$upper - decision$lower
    ))
  }
  estimate <- stats::rnorm(1, effect, sqrt(error^2 + cell$bias_sd^2))
  draws <- stats::rnorm(4000, estimate, error)
  interval <- compute_interval(add_bias(draws, check_bias(bias)), 0.95, "hdi")
  c(
    covers = interval[[1]] <= effect && effect <= interval[[2]],
    width = interval[[2]] - interval[[1]]
  )
}

methods <- rbind(
  data.frame(method = c("ignored", "known"), tests = NA),
  data.frame(method = "learnt", tests = c(5, 10, 30)),
  data.frame(method = "repeated", tests = 10)
)
cells <- merge(
  expand.grid(bias_sd = c(0, 0.02, 0.1), rows = c(1e3, 1e5, 1e6)), methods
)
cells <- cells[!(cells$method == "known" & cells$bias_sd == 0), ]
cells <- rbind(cells, data.frame(
  bias_sd = 0.1, rows = 1e3, method = "learnt, fits", tests = 10
))
cells <- cells[order(cells$bias_sd, cells$rows, cells$method, cells$tests), ]

# The cell with fits is slow, so its experiments are shared out in pieces.
fits <- cells$method == "learnt, fits"
pieces <- data.frame(
  cell = c(which(!fits), rep(which(fits), each = 20)),
  size = c(rep(experiments, sum(!fits)), rep(experiments / 40, 20 * sum(fits)))
)
runs <- parallel::mclapply(seq_len(nrow(pieces)), function(i) {
  set.seed(5000 + i)
  t(replicate(pieces$size[i], one(cells[pieces$cell[i], ])))
}, mc.cores = max(1, parallel::detectCores() - 2), mc.preschedule = FALSE)

results <- do.call(rbind, lapply(seq_len(nrow(cells)), function(cell) {
  runs <- do.call(rbind, runs[pieces$cell == cell])
  coverage <- share_mcse(runs[, "covers"])
  width <- mean_mcse(runs[, "width"])
  data.frame(
    cells[cell, ],
    experiments = nrow(runs),
    coverage = coverage[["value"]], coverage_mcse = coverage[["mcse"]],
    width = width[["value"]], width_mcse = width[["mcse"]]
  )
}))
print(results, row.names = FALSE, digits = 3)
utils::write.csv(results, "inst/validation/bias.csv", row.names = FALSE)
