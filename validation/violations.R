# Do the checks warn when an assumption breaks, and stay quiet when it
# holds?
#
# Aims. Measure the false alarms and the power of the checks of
#   best_assumptions() and best_check(), one assumption at a time.
# Data-generating mechanisms. For each assumption, data that meet it and
#   data that break it, described in the column `broken`, with 100 to 5,000
#   rows per arm.
# Target. Whether the check in charge of that assumption warns. Other checks
#   have their own studies: the shape of lognormal and unequal arms in
#   validation/mean-shape.R, and the assignment, drift, interference and
#   novelty in validation/inference-functions.R.
# Methods. best_fit() with defaults, then the check.
# Performance measures. `alarms`, the share of data sets that meet the
#   assumption with a warning, with the upper limit of its exact 95%
#   interval (`alarms_upper`), since an MCSE of 0 says nothing when no alarm
#   came; `detected`, the share of data sets that break it with a warning,
#   or that best_fit() refuses.
# Number of experiments. 1,000 data sets per side: a rate of 1% has an MCSE
#   of 0.3 points, and no alarm in 1,000 gives an upper limit of 0.4%.
#
#   Rscript validation/violations.R [data sets]
# Results: inst/validation/violations.csv
#
# Depends: fit binomial count lognormal survival R/assumptions.R R/check.R
# Depends: R/independence.R R/ratings.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
reps <- as.integer(c(commandArgs(trailingOnly = TRUE), 1000)[1])
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
quick <- best_sampler(cores = 1)

two <- function(n, y) {
  data.frame(g = factor(rep(c("a", "b"), each = n)), y = y)
}
fit_t <- function(data, ...) {
  best_fit(data, y, g, sampler = quick, seed = 1, ...)
}
# The status of the rows of best_assumptions() or best_check() that match.
warns <- function(table, pattern) {
  text <- if ("assumption" %in% names(table)) table$assumption else table$check
  any(table$status[grepl(pattern, text)] == "warning")
}

studies <- list(
  "Symmetric arms" = list(
    broken = "lognormal values, log SD 1", n = 500,
    draw = function(n, bad) {
      two(n, if (bad) stats::rlnorm(2 * n) else stats::rt(2 * n, 5))
    },
    ring = function(d) warns(best_assumptions(fit_t(d)), "is symmetric")
  ),
  "Tails of similar weight" = list(
    broken = "one arm normal, the other t with 1.5 df", n = 500,
    draw = function(n, bad) {
      two(n, c(
        stats::rnorm(n), if (bad) stats::rt(n, 1.5) else stats::rnorm(n)
      ))
    },
    ring = function(d) warns(best_assumptions(fit_t(d)), "tails of similar")
  ),
  "No value that repeats" = list(
    broken = "20% of zeros", n = 500,
    draw = function(n, bad) {
      keep <- if (bad) stats::rbinom(2 * n, 1, 0.8) else 1
      two(n, keep * stats::rnorm(2 * n, 5, 2))
    },
    ring = function(d) warns(best_assumptions(fit_t(d)), "single value")
  ),
  "A measurement, not a rating" = list(
    broken = "ratings from 1 to 5", n = 500,
    draw = function(n, bad) {
      y <- stats::rnorm(2 * n, 3, 1)
      two(n, if (bad) pmin(pmax(round(y), 1), 5) else y)
    },
    ring = function(d) warns(best_assumptions(fit_t(d)), "ordinal")
  ),
  "Independent rows" = list(
    broken = "5 rows per user, correlation 0.2", n = 500,
    draw = function(n, bad) {
      user <- rep(seq_len(2 * n / 5), each = 5)
      share <- if (bad) 0.2 else 0
      d <- two(n, sqrt(share) * stats::rnorm(2 * n / 5)[user] +
        sqrt(1 - share) * stats::rnorm(2 * n))
      d$user <- user
      d
    },
    ring = function(d) {
      warns(best_assumptions(fit_t(d), d, user), "independent")
    }
  ),
  "Assignment in the planned shares" = list(
    broken = "10% of one arm lost", n = 5000,
    draw = function(n, bad) {
      d <- two(n, stats::rnorm(2 * n))
      d <- d[stats::rbinom(2 * n, 1, 0.9) == 1, ]
      if (bad) d[!(d$g == "b" & stats::runif(nrow(d)) < 0.1), ] else d
    },
    ring = function(d) {
      warns(best_assumptions(fit_t(d, allocation = 0.5)), "at random")
    }
  ),
  "Covariates from before the test" = list(
    broken = "the treatment moves the covariate by 0.3 SD", n = 500,
    draw = function(n, bad) {
      d <- two(n, stats::rnorm(2 * n))
      d$x <- 0.5 * d$y + stats::rnorm(2 * n) + bad * 0.3 * (d$g == "b")
      d
    },
    ring = function(d) {
      warns(best_assumptions(fit_t(d, covariates = x), d), "before assignment")
    }
  ),
  "Predictions like the data" = list(
    broken = "two separate groups of values", n = 500,
    draw = function(n, bad) {
      y <- stats::rnorm(2 * n)
      two(n, if (bad) 0.5 * y + sample(c(-2, 4), 2 * n, TRUE, c(2, 1)) else y)
    },
    ring = function(d) warns(best_check(fit_t(d), d), "predictive")
  ),
  "No row decides the mean" = list(
    broken = "one value 100 SDs away", n = 500,
    draw = function(n, bad) {
      y <- stats::rnorm(2 * n)
      if (bad) y[1] <- 100
      two(n, y)
    },
    ring = function(d) {
      warns(best_check(fit_t(d, family = "mean"), d), "influence")
    }
  ),
  "A prior that the data don't contradict" = list(
    broken = "prior at 2 SDs give or take 0.3, true difference 0", n = 100,
    draw = function(n, bad) {
      d <- two(n, stats::rnorm(2 * n))
      attr(d, "center") <- if (bad) 2 else 0
      d
    },
    ring = function(d) {
      priors <- best_priors(effect = prior_normal(attr(d, "center"), 0.3))
      warns(best_check(fit_t(d, priors = priors), d), "prior_conflict")
    }
  ),
  "Counts like a negative binomial" = list(
    broken = "half of the units always at zero", n = 2000,
    draw = function(n, bad) {
      keep <- if (bad) stats::rbinom(2 * n, 1, 0.5) else 1
      two(n, keep * stats::rnbinom(2 * n, mu = 4, size = 5))
    },
    ring = function(d) {
      warns(best_check(fit_t(d, family = "count"), d), "^count")
    }
  ),
  "Censoring unrelated to the arm" = list(
    broken = "one arm loses units twice as fast", n = 1000,
    draw = function(n, bad) {
      event <- stats::rexp(2 * n, 1 / 30)
      pace <- if (bad) rep(c(1, 2), each = n) else 1
      lost <- stats::rexp(2 * n, pace / 60)
      followed <- pmin(lost, 30)
      d <- two(n, pmin(event, followed))
      d$event <- event <= followed
      d
    },
    ring = function(d) {
      fit <- fit_t(d, family = "survival", event = event, horizon = 25)
      warns(best_assumptions(fit), "Censoring")
    }
  )
)

rows <- lapply(seq_along(studies), function(j) {
  study <- studies[[j]]
  warned <- function(bad) {
    unlist(run_experiments(reps, seed = 7000 + 2 * j + bad, one = function(i) {
      d <- study$draw(study$n, bad)
      # A fit that is refused rings louder than a warning.
      quiet(tryCatch(
        study$ring(d),
        best2_error_point_mass = function(e) TRUE
      ))
    }))
  }
  quiet_side <- warned(FALSE)
  row <- data.frame(
    assumption = names(studies)[j], broken = study$broken,
    rows_per_arm = study$n, data_sets = reps,
    measure("alarms", share_mcse(quiet_side)),
    alarms_upper = share_interval(quiet_side)[2],
    measure("detected", share_mcse(warned(TRUE)))
  )
  print(row[, c("assumption", "alarms", "detected")], row.names = FALSE)
  row
})
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/violations.csv", row.names = FALSE)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
