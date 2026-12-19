# One run of the original BEST on simulated data, called by
# validation/large-samples-best.R inside the container of the Dockerfile here.
#
#   Rscript run.R <shape> <rows per group> <seed> <saved steps>
#
# Prints one line of csv: the posterior of the difference, and the checks
# that BEST reports.

suppressMessages(library(BEST))
source("/work/shapes.R")
arguments <- commandArgs(trailingOnly = TRUE)
shape <- arguments[1]
n <- as.numeric(arguments[2])
seed <- as.numeric(arguments[3])
steps <- as.numeric(arguments[4])
groups <- draw_groups(shape, n, seed)
started <- Sys.time()
fit <- BESTmcmc(groups$b, groups$a,
  numSavedSteps = steps, rnd.seed = seed, parallel = TRUE, verbose = FALSE
)
seconds <- as.numeric(Sys.time() - started, units = "secs")
difference <- fit$mu1 - fit$mu2
interval <- hdi(difference)
# The chains one after the other, to compare their means.
chain <- rep(1:3, each = length(difference) / 3)
means <- tapply(difference, chain, mean)
cat("RESULT,", paste(c(
  shape, n, seed, length(difference), mean(difference), stats::sd(difference),
  interval[1], interval[2], max(attr(fit, "Rhat")), min(attr(fit, "n.eff")[1:2]),
  attr(fit, "n.eff")[["nu"]], diff(range(means)) / stats::sd(difference),
  stats::median(fit$nu), length(unique(difference)) / length(difference),
  round(seconds, 1)
), collapse = ","), "\n", sep = "")
