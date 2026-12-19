# Posterior summaries from BEST 0.5.4 with its default priors. They are stored
# so that the tests do not need JAGS. Each data set is fitted with 16 seeds of
# 60,000 saved draws; the summaries are means over the seeds, and their
# standard errors come from the spread between seeds. One run is too noisy a
# reference: its 97.5% quantile of a scale moves by up to 0.06 posterior SDs
# from seed to seed.
#
# Requires JAGS 4, rjags 4 and BEST 0.5.4 (CRAN archive), and runs in a
# container with the repository mounted at /best2:
#   docker run --rm -v "$PWD":/best2 -w /best2 rocker/r-ver:4.6 bash -c '
#     apt-get update && apt-get install -y jags pkg-config
#     Rscript data-raw/best_reference.R'

archive <- "https://cran.r-project.org/src/contrib/Archive/"
for (package in c("coda", "HDInterval")) {
  if (!requireNamespace(package, quietly = TRUE)) install.packages(package)
}
if (!requireNamespace("BEST", quietly = TRUE)) {
  install.packages(paste0(archive, "rjags/rjags_4-17.tar.gz"), repos = NULL)
  install.packages(paste0(archive, "BEST/BEST_0.5.4.tar.gz"), repos = NULL)
}

load("data/smart_drug.rda")
set.seed(20261217)
outliers <- function(n) rnorm(n, 40, 8) + rbinom(n, 1, 0.05) * rnorm(n, 0, 40)

datasets <- list(
  smart_drug = split(smart_drug$iq, smart_drug$group),
  outliers_100 = list(outliers(100), outliers(100) + 3),
  normal_8 = list(rnorm(8, 10, 1), rnorm(8, 11.5, 2)),
  unequal_20_60 = list(rnorm(20, 0, 1), rt(60, 3) * 2 + 1)
)

statistics <- function(x) {
  c(
    mean = mean(x), q025 = quantile(x, 0.025, names = FALSE),
    q975 = quantile(x, 0.975, names = FALSE)
  )
}

# One run: a matrix of statistics by variable.
run_best <- function(seed, values) {
  fit <- BEST::BESTmcmc(
    values[[1]], values[[2]],
    numSavedSteps = 60000, rnd.seed = seed, parallel = FALSE, verbose = FALSE
  )
  vapply(list(
    difference = fit$mu2 - fit$mu1,
    sigma_reference = fit$sigma1,
    sigma_treatment = fit$sigma2,
    nu = fit$nu
  ), statistics, numeric(3))
}

# BEST writes its model to the temporary directory of the session, which
# forked processes share, so the runs use separate sessions.
seeds <- 1:16
cluster <- parallel::makeCluster(min(6, parallel::detectCores()))
parallel::clusterExport(cluster, "statistics")
summarize_best <- function(values) {
  runs <- simplify2array(parallel::parLapplyLB(
    cluster, seeds, run_best,
    values = values
  ))
  center <- apply(runs, 1:2, mean)
  error <- apply(runs, 1:2, sd) / sqrt(length(seeds))
  summary <- data.frame(
    variable = colnames(center),
    mean = center["mean", ], mean_se = error["mean", ],
    q025 = center["q025", ], q025_se = error["q025", ],
    q975 = center["q975", ], q975_se = error["q975", ],
    row.names = NULL
  )
  list(reference = values[[1]], treatment = values[[2]], summary = summary)
}

saveRDS(
  lapply(datasets, summarize_best),
  "tests/testthat/fixtures/best_reference.rds",
  version = 2
)
parallel::stopCluster(cluster)
