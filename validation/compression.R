# Accuracy study of weighted points (vignette("model")).
#
# For each scenario, fit the same data with every row and with compression,
# and compare the posterior mean and the 2.5% and 97.5% quantiles of the
# difference, the two scales and nu. A comparison passes when the gap is
# below 5% of the posterior SD of the full fit, or within z_limit combined
# Monte Carlo standard errors. With 384 comparisons a limit of 3 fails about
# once per run by chance (it did, twice, at z = 3.1; refits of those data with
# 20,000 draws and three seeds agreed to 0.012 SD), so the limit is the
# Bonferroni value for all comparisons, about 3.66.
#
# Run from the package root:
#   Rscript validation/compression.R
# Results: validation/scratch/compression.csv (every comparison) and
# inst/validation/compression.csv
#
# Depends: fit

pkgload::load_all(quiet = TRUE, debug = FALSE)

n_comparisons <- 32 * 4 * 3
z_limit <- stats::qnorm(1 - 0.025 / n_comparisons)

scenarios <- function() {
  grid <- expand.grid(
    nu = c(1.2, 2, 4, 30),
    ratio = c(1, 3, 10),
    n = c(2000, 10000),
    shape = "t",
    stringsAsFactors = FALSE
  )
  special <- expand.grid(
    nu = NA,
    ratio = 1,
    n = c(2000, 10000),
    shape = c("skewed", "clusters", "zeros", "outliers"),
    stringsAsFactors = FALSE
  )
  rbind(grid, special)
}

simulate <- function(nu, ratio, n, shape) {
  arm <- function(shift, scale) {
    switch(shape,
      t = shift + scale * stats::rt(n, nu),
      skewed = shift + scale * stats::rlnorm(n, 0, 1),
      clusters = shift + scale * c(
        stats::rnorm(n / 2, -2), stats::rnorm(n / 2, 2)
      ),
      # best_fit() refuses 45% or more at one value (see check_point_mass()),
      # so the zeros take 30%.
      zeros = ifelse(
        stats::runif(n) < 0.3, 0, shift + scale * stats::rlnorm(n, 2, 0.8)
      ),
      outliers = shift + scale * c(
        stats::rnorm(n - n / 100), 100 * stats::rnorm(n / 100)
      )
    )
  }
  tibble::tibble(
    g = rep(c("a", "b"), each = n),
    y = c(arm(0, 1), arm(0.1, ratio))
  )
}

compare <- function(full, compressed, variable) {
  a <- full$draws[[variable]]
  b <- compressed$draws[[variable]]
  posterior_sd <- stats::sd(a)
  stats <- list(
    mean = list(f = mean, mcse = posterior::mcse_mean),
    q025 = list(
      f = function(x) stats::quantile(x, 0.025, names = FALSE),
      mcse = function(x) posterior::mcse_quantile(x, 0.025)
    ),
    q975 = list(
      f = function(x) stats::quantile(x, 0.975, names = FALSE),
      mcse = function(x) posterior::mcse_quantile(x, 0.975)
    )
  )
  do.call(rbind, lapply(names(stats), function(s) {
    difference <- stats[[s]]$f(b) - stats[[s]]$f(a)
    mcse <- sqrt(stats[[s]]$mcse(a)^2 + stats[[s]]$mcse(b)^2)
    data.frame(
      variable = variable,
      statistic = s,
      difference = difference,
      relative = difference / posterior_sd,
      z = difference / mcse,
      pass = abs(difference) < 0.05 * posterior_sd | abs(difference) < z_limit * mcse
    )
  }))
}

run <- function() {
  cases <- scenarios()
  set.seed(2026)
  results <- list()
  sampler <- best_sampler(iter = 3500, warmup = 1000)
  for (i in seq_len(nrow(cases))) {
    case <- cases[i, ]
    data <- simulate(case$nu, case$ratio, case$n, case$shape)
    quiet <- function(expr) suppressMessages(suppressWarnings(expr))
    start <- Sys.time()
    compressed <- quiet(best_fit(data, y, g,
      reference = "a", seed = i,
      sampler = sampler
    ))
    time_compressed <- as.numeric(Sys.time() - start, units = "secs")
    start <- Sys.time()
    full <- quiet(best_fit(
      data, y, g,
      reference = "a", seed = i,
      sampler = best_sampler(iter = 3500, warmup = 1000, max_points = Inf)
    ))
    time_full <- as.numeric(Sys.time() - start, units = "secs")
    table <- do.call(rbind, lapply(
      c("difference", "sigma_reference", "sigma_treatment", "nu"),
      function(v) compare(full, compressed, v)
    ))
    table <- cbind(case[rep(1, nrow(table)), ], table,
      method = paste(unique(compressed$compression), collapse = "/"),
      points = nrow(compressed$points),
      time_compressed = time_compressed,
      time_full = time_full
    )
    results[[i]] <- table
    cat(sprintf(
      "%-9s nu=%-4s ratio=%-3s n=%-6s pass=%s worst=%.3f sd  (%.1fs vs %.1fs)\n",
      case$shape, case$nu, case$ratio, case$n, all(table$pass),
      max(abs(table$relative)), time_compressed, time_full
    ))
  }
  results <- do.call(rbind, results)
  dir.create("validation/scratch", showWarnings = FALSE, recursive = TRUE)
  utils::write.csv(results, "validation/scratch/compression.csv",
    row.names = FALSE
  )
  invisible(results)
}

results <- run()
cat("\nAll comparisons pass:", all(results$pass), "\n")

# One row per scenario, shipped with the package for vignette("model").
keys <- c(
  "shape", "nu", "ratio", "n", "method", "points", "time_compressed",
  "time_full"
)
summary <- do.call(rbind, lapply(
  split(results, interaction(results$shape, results$nu, results$ratio,
    results$n,
    drop = TRUE
  )),
  function(r) {
    cbind(r[1, keys],
      worst_relative = max(abs(r$relative)),
      failed = sum(!r$pass),
      comparisons = nrow(r)
    )
  }
))
summary <- summary[order(
  summary$shape, summary$n, summary$ratio,
  summary$nu
), ]
dir.create("inst/validation", showWarnings = FALSE, recursive = TRUE)
utils::write.csv(summary, "inst/validation/compression.csv", row.names = FALSE)
