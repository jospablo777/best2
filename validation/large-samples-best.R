# Does the original BEST shrink its intervals too much in large samples?
#
# BEST 0.5.4 and best2 with BEST's priors, best_priors("classic"), analyse the
# same data: two groups from 100 to 100,000 rows each whose centers differ by
# 0.1. Their model and their priors are the same, so a gap in the width of the
# 95% HDI comes from the sampler. The width times the square root of the rows
# says whether an interval shrinks as it must.
#
# BEST runs in a container, see validation/original-best/Dockerfile:
#
#   docker build --load -t best-original validation/original-best
#   Rscript validation/large-samples-best.R
#
# The widths of best2 are empty where it refuses the data.
#
# Each finished run of BEST is added to inst/validation/large-best-runs.csv,
# and a run that is there is not repeated. Delete the file to start again.
# BEST keeps 10,000 steps (3,000 with 100,000 rows) instead of its default of
# 100,000, which would take a day; the effective sample sizes are in the table.
# Results: inst/validation/large-best.csv, one row per data set.
#
# Depends: fit validation/original-best

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/original-best/shapes.R")

shapes <- c(
  "normal", "t4", "skewed", "long_tail", "outliers", "rounded",
  "zeros_30", "zeros_45", "zeros_60"
)
runs <- rbind(
  expand.grid(
    shape = shapes, n = c(100, 1000),
    seed = 1:5, steps = 10000, stringsAsFactors = FALSE
  ),
  expand.grid(
    shape = shapes, n = 10000, seed = 1:3,
    steps = 10000, stringsAsFactors = FALSE
  ),
  expand.grid(
    shape = shapes, n = 1e5, seed = 1,
    steps = 3000, stringsAsFactors = FALSE
  )
)
path <- "inst/validation/large-best-runs.csv"
columns <- c(
  "shape", "n", "seed", "draws", "mean", "sd", "lower", "upper", "rhat",
  "ess_centers", "ess_nu", "chain_gap", "nu", "distinct", "seconds"
)
done <- if (file.exists(path)) utils::read.csv(path)
key <- function(x) paste(x$shape, x$n, x$seed)
runs <- runs[!key(runs) %in% key(done), ]

folder <- normalizePath("validation/original-best")
run_original <- function(i) {
  r <- runs[i, ]
  out <- system2("docker", c(
    "run", "--rm", "--cpu-shares=256", "-v", shQuote(paste0(folder, ":/work:ro")),
    "best-original", "Rscript", "/work/run.R", r$shape, format(r$n,
      scientific = FALSE
    ), r$seed, r$steps
  ), stdout = TRUE, stderr = TRUE)
  line <- grep("^RESULT", out, value = TRUE)
  if (length(line) != 1) {
    message("failed: ", key(r), "\n", paste(utils::tail(out, 5), collapse = "\n"))
    return(NULL)
  }
  values <- strsplit(sub("^RESULT,", "", line), ",", fixed = TRUE)[[1]]
  row <- as.data.frame(as.list(stats::setNames(values, columns)))
  utils::write.table(row, path,
    sep = ",", row.names = FALSE, col.names = !file.exists(path),
    append = file.exists(path)
  )
  message(line)
}
# Two at once: each one uses three cores, one per chain.
invisible(parallel::mclapply(seq_len(nrow(runs)), run_original,
  mc.cores = 2, mc.preschedule = FALSE
))

# The same data with best2 -----------------------------------------------------

best <- utils::read.csv(path)
best <- best[order(best$n, best$shape, best$seed), ]
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
ours <- do.call(rbind, lapply(seq_len(nrow(best)), function(i) {
  groups <- draw_groups(best$shape[i], best$n[i], best$seed[i])
  data <- data.frame(
    g = rep(c("a", "b"), each = best$n[i]), y = c(groups$a, groups$b)
  )
  summary_of <- function(priors) {
    # best2 refuses data with nearly half of a group on one value.
    fit <- tryCatch(
      quiet(best_fit(data, y, g,
        reference = "a", priors = priors, sampler = best_sampler("precise"),
        seed = best$seed[i]
      )),
      best2_error_point_mass = function(e) NULL
    )
    if (is.null(fit)) {
      return(c(NA, NA))
    }
    d <- fit$draws$difference
    c(mean(d), diff(compute_interval(d, 0.95, "hdi")))
  }
  same <- summary_of(best_priors("classic"))
  default <- summary_of(best_priors())
  data.frame(
    best2_mean = same[1], best2_width = same[2], default_width = default[2]
  )
}))
results <- data.frame(
  data = best$shape, rows = best$n, seed = best$seed,
  best_width = best$upper - best$lower, best2_width = ours$best2_width,
  width_ratio = (best$upper - best$lower) / ours$best2_width,
  center_gap = (best$mean - ours$best2_mean) / best$sd,
  default_width = ours$default_width, rhat = best$rhat,
  ess_centers = best$ess_centers, ess_nu = best$ess_nu, draws = best$draws,
  chain_gap = best$chain_gap, seconds = best$seconds
)
utils::write.csv(results, "inst/validation/large-best.csv", row.names = FALSE)
print(results, digits = 3, row.names = FALSE)
