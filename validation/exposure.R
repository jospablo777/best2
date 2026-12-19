# What stays of an effect once the novelty has gone? best_exposure() gives two
# numbers: the mean of the days that look settled, and the lasting effect of a
# model in which the first impression fades. Both are compared with the truth
# in tests of 15 days with 1,000 units per arm, whose days correlate 0.5. The
# lasting effect is 0.1 and the first impression halves every 1, 2, 3 or 5
# days. The daily differences are drawn from their normal distribution, which
# is what the means of that many units have.
#
#   settled, lasting   share of 95% intervals that hold the lasting effect
#   *_width            their median width
#   *_error            mean error of the estimate
#   withheld           share of tests where the fit check, at the 1% level,
#                      leaves the lasting effect out
#
#   Rscript validation/exposure.R [tests]
# Results: inst/validation/exposure.csv
#
# Depends: R/defaults.R R/exposure.R R/check-stability.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
tests <- as.integer(c(commandArgs(trailingOnly = TRUE), 2000)[1])
cores <- max(1, parallel::detectCores() - 2)
days <- 0:14
covariance <- (0.5 + 0.5 * diag(length(days))) * 2 * 2 / 1000
root <- chol(covariance)
truth <- 0.1

one <- function(seed, half, first) {
  set.seed(seed)
  estimate <- drop(
    truth + first * 0.5^(days / half) + stats::rnorm(length(days)) %*% root
  )
  from <- settling_day(estimate, covariance, seq_along(days))
  span <- if (is.na(from)) NULL else from:length(days)
  settled <- if (is.null(span)) {
    c(NA, NA, NA)
  } else {
    center <- mean(estimate[span])
    half_width <- stats::qnorm(0.975) *
      sqrt(sum(covariance[span, span])) / length(span)
    c(abs(center - truth) < half_width, 2 * half_width, center - truth)
  }
  stays <- lasting_effect(estimate, covariance, days)$effect
  if (is.null(stays)) {
    return(c(settled, NA, NA, NA))
  }
  c(
    settled,
    stays$lower <= truth && truth <= stays$upper, stays$upper - stays$lower,
    stays$estimate - truth
  )
}

settings <- rbind(
  data.frame(first = 0, half_life = 1),
  expand.grid(first = c(0.3, 0.9, -0.5), half_life = c(1, 2, 3, 5))
)
rows <- lapply(seq_len(nrow(settings)), function(i) {
  runs <- do.call(rbind, parallel::mclapply(seq_len(tests), one,
    half = settings$half_life[i], first = settings$first[i], mc.cores = cores
  ))
  data.frame(
    first_impression = settings$first[i],
    half_life = if (settings$first[i] == 0) NA else settings$half_life[i],
    tests = tests, settled = mean(runs[, 1], na.rm = TRUE),
    lasting = mean(runs[, 4], na.rm = TRUE),
    withheld = mean(is.na(runs[, 4])),
    settled_width = stats::median(runs[, 2], na.rm = TRUE),
    lasting_width = stats::median(runs[, 5], na.rm = TRUE),
    settled_error = mean(runs[, 3], na.rm = TRUE),
    lasting_error = mean(runs[, 6], na.rm = TRUE)
  )
})
results <- do.call(rbind, rows)
utils::write.csv(results, "inst/validation/exposure.csv", row.names = FALSE)
print(results, digits = 2, row.names = FALSE)
