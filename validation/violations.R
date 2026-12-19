# Do the checks ring when an assumption is broken, and stay quiet when it
# holds? For each assumption, data that meet it and data that break it are
# drawn many times, fitted and checked with best_assumptions() and
# best_check(), and the warnings of the check in charge are counted.
#
#   alarms     share of data sets that meet the assumption with a warning
#   detected   share of data sets that break it with a warning, or that
#              best_fit() refuses
#
# The other checks have their own studies: the shape of lognormal and unequal
# arms in validation/mean-shape.R, and the assignment, drift, interference and
# novelty in validation/inference-functions.R.
#
#   Rscript validation/violations.R [data sets]
# Results: inst/validation/violations.csv
#
# Depends: fit binomial count lognormal survival R/assumptions.R R/check.R
# Depends: R/independence.R R/ratings.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
reps <- as.integer(c(commandArgs(trailingOnly = TRUE), 300)[1])
cores <- max(1, parallel::detectCores() - 2)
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

rows <- lapply(names(studies), function(name) {
  study <- studies[[name]]
  share <- function(bad) {
    out <- parallel::mclapply(seq_len(reps), function(i) {
      set.seed(7000 + i)
      d <- study$draw(study$n, bad)
      # A fit that is refused rings louder than a warning.
      quiet(tryCatch(
        study$ring(d),
        best2_error_point_mass = function(e) TRUE
      ))
    }, mc.cores = cores)
    failed <- vapply(out, inherits, logical(1), "try-error")
    if (any(failed)) stop(name, ": ", out[[which(failed)[1]]])
    mean(unlist(out))
  }
  row <- data.frame(
    assumption = name, broken = study$broken, rows_per_arm = study$n,
    data_sets = reps, alarms = share(FALSE), detected = share(TRUE)
  )
  print(row[, c("assumption", "alarms", "detected")], row.names = FALSE)
  row
})
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/violations.csv", row.names = FALSE)
