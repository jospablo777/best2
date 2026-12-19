# The original BEST 0.5.4 (Kruschke & Meredith), archived on CRAN in 2023, with
# JAGS 4.3.2 and the last rjags that works with it. The image is pinned by its
# digest, so the same R and the same system come back.
#
#   docker build --load -t best-original validation/original-best
#
# See validation/large-samples-best.R, which uses it.
FROM rocker/r-ver:4.6@sha256:bb60d7b0725fd528a847fc8d5193c8c6c215e7b453cd6d5440627d6ee21984a4
RUN apt-get update \
  && apt-get install -y --no-install-recommends jags pkg-config \
  && rm -rf /var/lib/apt/lists/*
RUN R -q -e 'install.packages(c("coda", "HDInterval"))'
RUN R -q -e 'archive <- "https://cran.r-project.org/src/contrib/Archive/"; \
  install.packages(paste0(archive, "rjags/rjags_4-17.tar.gz"), repos = NULL); \
  install.packages(paste0(archive, "BEST/BEST_0.5.4.tar.gz"), repos = NULL)'
RUN R -q -e 'stopifnot(packageVersion("BEST") == "0.5.4")'
