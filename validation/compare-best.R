# best2 against BEST 0.5.4: agreement of the posteriors, speed and memory.
#
# Agreement. The four data sets of tests/testthat/fixtures/best_reference.rds
# (posterior summaries from BEST with its default priors, made by
# data-raw/best_reference.R) are fitted with best_priors("classic") and the
# precise sampler, 16 seeds each. The table gives, for the mean and the 2.5%
# and 97.5% quantiles of the difference, the two scales and nu, the gap in
# posterior SDs, and the largest and the root mean square gap in Monte Carlo
# standard errors, which come from the spread between seeds.
#
# Speed and memory. best2 with its defaults on the smart drug data and on two
# arms of t-distributed data from 100 to 10^6 rows per arm: elapsed time,
# memory allocated by R (Stan's own C++ memory is not counted), and the size
# of the fit object. BEST is timed only when it and JAGS are installed;
# otherwise the table keeps the BEST times measured when the package was
# planned (BEST 0.5.4, 100,000 saved draws, one core).
#
# Run from the package root with an installed build:
#   Rscript validation/compare-best.R
# Results: validation/results/compare-best-*.csv and inst/validation/.

library(best2)

quiet <- function(expr) suppressMessages(suppressWarnings(expr))

# Agreement --------------------------------------------------------------------

cases <- readRDS("tests/testthat/fixtures/best_reference.rds")
statistics <- function(x) {
  c(
    mean = mean(x), q025 = stats::quantile(x, 0.025, names = FALSE),
    q975 = stats::quantile(x, 0.975, names = FALSE), sd = stats::sd(x)
  )
}
seeds <- 1:16
agreement <- do.call(rbind, lapply(names(cases), function(name) {
  case <- cases[[name]]
  variables <- case$summary$variable
  data <- data.frame(
    g = rep(c("a", "b"), c(length(case$reference), length(case$treatment))),
    y = c(case$reference, case$treatment)
  )
  runs <- simplify2array(lapply(seeds, function(seed) {
    fit <- quiet(best_fit(data, y, g,
      reference = "a",
      priors = best_priors("classic"),
      sampler = best_sampler("precise"), seed = seed
    ))
    vapply(variables, function(v) statistics(fit$draws[[v]]), numeric(4))
  }))
  center <- apply(runs, 1:2, mean)
  error <- apply(runs, 1:2, stats::sd) / sqrt(length(seeds))
  sd <- center["sd", ]
  columns <- c("mean", "q025", "q975")
  best <- t(as.matrix(case$summary[columns]))
  best_error <- t(as.matrix(case$summary[paste0(columns, "_se")]))
  gap <- center[columns, ] - best
  z <- gap / sqrt(error[columns, ]^2 + best_error^2)
  data.frame(
    data = name, variable = variables,
    best = best["mean", ], best2 = center["mean", ],
    gap_mean = gap["mean", ] / sd, gap_q025 = gap["q025", ] / sd,
    gap_q975 = gap["q975", ] / sd,
    max_abs_z = apply(abs(z), 2, max), rms_z = sqrt(colMeans(z^2)),
    row.names = NULL
  )
}))
cat(
  "Agreement with BEST, largest gap in posterior SDs:",
  signif(max(abs(agreement[, c("gap_mean", "gap_q025", "gap_q975")])), 2),
  "largest |z|:", signif(max(agreement$max_abs_z), 3),
  "root mean square z:", signif(sqrt(mean(agreement$rms_z^2)), 3), "\n"
)

# Speed and memory ---------------------------------------------------------------

simulate <- function(n) {
  set.seed(n)
  data.frame(
    g = rep(c("a", "b"), each = n),
    y = c(stats::rt(n, 4), 0.2 + stats::rt(n, 4))
  )
}
smart <- data.frame(
  g = ifelse(smart_drug$group == "placebo", "a", "b"),
  y = smart_drug$iq
)
cases <- list(
  list(label = "smart drug (42 and 47)", data = smart, best = 24.7),
  list(label = "100 per arm", data = simulate(100), best = 62.3),
  list(label = "1,000 per arm", data = simulate(1000), best = NA),
  list(label = "5,000 per arm", data = simulate(5000), best = NA),
  list(label = "100,000 per arm", data = simulate(1e5), best = NA),
  list(label = "1,000,000 per arm", data = simulate(1e6), best = NA)
)
speed <- do.call(rbind, lapply(cases, function(case) {
  data <- case$data
  invisible(gc(verbose = FALSE))
  # Memory profiling can't follow forked chains, so memory is measured with
  # one core; every allocation by R happens in the main process anyway.
  memory <- bench::bench_memory(quiet(best_fit(
    data, y, g,
    reference = "a", seed = 1,
    sampler = best_sampler(cores = 1)
  )))
  start <- Sys.time()
  fit <- quiet(best_fit(data, y, g, reference = "a", seed = 1))
  seconds <- as.numeric(Sys.time() - start, units = "secs")
  best_seconds <- case$best
  if (requireNamespace("BEST", quietly = TRUE) &&
    requireNamespace("rjags", quietly = TRUE) && nrow(data) <= 2000) {
    start <- Sys.time()
    quiet(BEST::BESTmcmc(data$y[data$g == "b"], data$y[data$g == "a"],
      parallel = FALSE, verbose = FALSE
    ))
    best_seconds <- as.numeric(Sys.time() - start, units = "secs")
  }
  row <- data.frame(
    data = case$label,
    rows = nrow(data),
    best2_seconds = seconds,
    best2_mem_mb = as.numeric(memory$mem_alloc) / 2^20,
    fit_size_mb = as.numeric(utils::object.size(fit)) / 2^20,
    points = nrow(fit$points),
    best_seconds = best_seconds
  )
  cat(sprintf(
    "%-24s %5.2f s, %7.1f MB allocated, fit %4.2f MB\n",
    case$label, row$best2_seconds, row$best2_mem_mb, row$fit_size_mb
  ))
  row
}))

dir.create("validation/results", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(agreement, "validation/results/compare-best-agreement.csv",
  row.names = FALSE
)
utils::write.csv(speed, "validation/results/compare-best-speed.csv",
  row.names = FALSE
)
dir.create("inst/validation", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(agreement, "inst/validation/compare-best-agreement.csv",
  row.names = FALSE
)
utils::write.csv(speed, "inst/validation/compare-best-speed.csv",
  row.names = FALSE
)
