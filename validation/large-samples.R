# What happens to the intervals when the samples get large and very large?
#
# An interval must shrink with the square root of the number of rows: 100
# times the rows, a tenth of the width. Shrinking faster would be false
# certainty, and any error that does not shrink (the bins that stand for the
# rows, the sampler, a prior, the wrong shape) ends up larger than the interval
# itself. Three parts:
#
#   bins      the maximum of the t likelihood from the bins of best_fit() against
#             every row, up to 10 million: the error of the center in standard
#             errors
#   width     one fit per family from 100 rows per arm to 10 million: the width
#             of the 95% HDI over the width that theory gives, 2 * 1.96 standard
#             errors of the estimator for the distribution the data come from
#   coverage  repeated experiments with 100,000 and 1,000,000 rows per arm:
#             share of HDIs that hold the truth, mean posterior SD over the
#             real spread of the estimates, and bias over that spread
#
#   Rscript validation/large-samples.R [experiments] [parts...]
# The limits are in inst/validation/inference-tolerances.csv, scenario "large".
# Results: inst/validation/large-{bins,width,coverage}.csv
#
# Depends: fit binomial count lognormal survival

pkgload::load_all(quiet = TRUE, debug = FALSE)
arguments <- commandArgs(trailingOnly = TRUE)
experiments <- as.integer(c(arguments, 1000)[1])
parts <- if (length(arguments) > 1) {
  arguments[-1]
} else {
  c("bins", "width", "coverage")
}
cores <- max(1, parallel::detectCores() - 2)
quiet <- function(expr) suppressMessages(suppressWarnings(expr))
save_rows <- function(rows, name) {
  out <- do.call(rbind, rows)
  utils::write.csv(out, paste0("inst/validation/large-", name, ".csv"),
    row.names = FALSE
  )
  print(out, digits = 3, row.names = FALSE)
}

# Bins -------------------------------------------------------------------------

# Center that maximizes the t likelihood for a given nu and scale: the root of
# its derivative, searched for between two limits around the median. For a bin
# the derivative takes the second-order term of its sum of squares.
center_of <- function(points, nu, sigma, limits) {
  score <- function(z) (nu + 1) * z / (nu + z^2)
  bend <- function(z) 2 * (nu + 1) * z * (z^2 - 3 * nu) / (nu + z^2)^3
  gradient <- function(center) {
    z <- (points$value - center) / sigma
    sum(points$weight * score(z) + points$ss / sigma^2 * bend(z) / 2)
  }
  stats::uniroot(gradient, limits, tol = 1e-14)$root
}

if ("bins" %in% parts) {
  shapes <- list(
    "t, 2 df" = function(n) stats::rt(n, 2),
    "t, 4 df" = function(n) stats::rt(n, 4),
    "t, 30 df" = function(n) stats::rt(n, 30),
    lognormal = function(n) stats::rlnorm(n, 0, 0.5),
    "gamma, shape 0.5" = function(n) stats::rgamma(n, 0.5),
    uniform = function(n) stats::runif(n, -1, 1)
  )
  rows <- list()
  for (shape in names(shapes)) {
    for (n in 10^(4:7)) {
      set.seed(1)
      y <- sort(shapes[[shape]](n))
      nu <- if (grepl("^t", shape)) as.numeric(gsub("[^0-9]", "", shape)) else 4
      sigma <- stats::mad(y)
      limits <- stats::median(y) + c(-1, 1) * sigma
      exact <- center_of(
        list(value = y, weight = 1, ss = 0), nu, sigma, limits
      )
      z <- (y - exact) / sigma
      information <- sum((nu + 1) * (nu - z^2) / (nu + z^2)^2) / sigma^2
      bins <- bin_points(y, defaults$n_bins)
      error <- center_of(bins, nu, sigma, limits) - exact
      rows[[length(rows) + 1]] <- data.frame(
        shape = shape, rows = n, bins = nrow(bins),
        error_in_se = error * sqrt(information)
      )
    }
  }
  save_rows(rows, "bins")
}

# Families ---------------------------------------------------------------------

# Each family draws two arms of n rows with a known difference, and gives the
# SD of its estimator times the square root of n.
two <- function(n, y) {
  data.frame(g = rep(c("a", "b"), each = n), y = y)
}
# SD of the difference in centers of data from a t with nu df: the Fisher
# information of the location is (nu + 1) / (nu + 3).
families <- list(
  "t model, t data" = list(
    draw = function(n) two(n, stats::rt(2 * n, 4) + rep(c(0, 0.1), each = n)),
    truth = 0.1, sd = sqrt(2 * 7 / 5), call = list()
  ),
  "t model, normal data" = list(
    draw = function(n) two(n, stats::rnorm(2 * n) + rep(c(0, 0.1), each = n)),
    truth = 0.1, sd = sqrt(2), call = list()
  ),
  "t model, skewed data" = list(
    draw = function(n) {
      two(n, stats::rgamma(2 * n, 0.5) + rep(c(0, 0.1), each = n))
    },
    truth = 0.1, sd = NA, call = list()
  ),
  # What the original BEST does: the same model without a correction.
  "BEST's model, skewed data" = list(
    draw = function(n) {
      two(n, stats::rgamma(2 * n, 0.5) + rep(c(0, 0.1), each = n))
    },
    truth = 0.1, sd = NA, call = list(priors = best_priors("classic"))
  ),
  "mean, skewed data" = list(
    draw = function(n) {
      two(n, stats::rgamma(2 * n, 0.5) + rep(c(0, 0.1), each = n))
    },
    truth = 0.1, sd = 1, call = list(family = "mean")
  ),
  "covariate of correlation 0.8" = list(
    draw = function(n) {
      d <- two(n, stats::rnorm(2 * n))
      d$x <- 0.8 * d$y + 0.6 * stats::rnorm(2 * n)
      d$y <- d$y + rep(c(0, 0.1), each = n)
      d
    },
    truth = 0.1, sd = sqrt(2) * 0.6, call = list(covariates = quote(x))
  ),
  lognormal = list(
    draw = function(n) {
      two(n, stats::rlnorm(2 * n, rep(c(0, 0.1), each = n), 0.5))
    },
    truth = exp(0.225) - exp(0.125),
    sd = sqrt((0.25 + 0.5^4 / 2) * (exp(0.25) + exp(0.45))),
    call = list(family = "lognormal")
  ),
  conversions = list(
    draw = function(n) {
      data.frame(
        g = c("a", "b"), y = stats::rbinom(2, n, c(0.05, 0.051)), n = n
      )
    },
    truth = 0.001, sd = sqrt(0.05 * 0.95 + 0.051 * 0.949),
    call = list(family = "binomial", trials = quote(n)), largest = 1e9
  ),
  counts = list(
    draw = function(n) {
      two(n, stats::rnbinom(2 * n, mu = rep(c(2, 2.1), each = n), size = 1))
    },
    truth = 0.1, sd = sqrt(2 * 3 + 2.1 * 3.1), call = list(family = "count")
  ),
  survival = list(
    draw = function(n) {
      two(n, stats::rweibull(2 * n, 2, rep(c(30, 31), each = n)))
    },
    truth = NA, sd = NA, call = list(family = "survival", horizon = 30)
  )
)
restricted <- function(scale) {
  survival <- function(t) exp(-(t / scale)^2)
  area <- stats::integrate(survival, 0, 30, rel.tol = 1e-10)$value
  square <- 2 * stats::integrate(function(t) t * survival(t), 0, 30,
    rel.tol = 1e-10
  )$value
  c(mean = area, variance = square - area^2)
}
families$survival$truth <- restricted(31)[["mean"]] - restricted(30)[["mean"]]
families$survival$sd <- sqrt(
  restricted(31)[["variance"]] + restricted(30)[["variance"]]
)

fit_one <- function(family, n, seed) {
  set.seed(seed)
  f <- families[[family]]
  started <- Sys.time()
  data <- f$draw(n)
  drawn <- Sys.time()
  fit <- quiet(do.call(best_fit, c(
    list(data, quote(y), quote(g),
      reference = "a", seed = seed, sampler = best_sampler(cores = 1)
    ), f$call
  )))
  d <- fit$draws$difference
  hdi <- compute_interval(d, 0.95, "hdi")
  list(
    width = diff(hdi), held = hdi[1] <= f$truth && f$truth <= hdi[2],
    error = stats::median(d) - f$truth, sd = stats::sd(d),
    converged = fit$diagnostics$converged,
    seconds = as.numeric(Sys.time() - drawn, units = "secs")
  )
}

if ("width" %in% parts) {
  rows <- list()
  for (family in names(families)) {
    largest <- families[[family]]$largest %||% 1e7
    for (n in 10^(2:log10(largest))) {
      fit <- fit_one(family, n, 1)
      se <- families[[family]]$sd / sqrt(n)
      rows[[length(rows) + 1]] <- data.frame(
        family = family, rows = n, width = fit$width,
        over_theory = fit$width / (2 * stats::qnorm(0.975) * se),
        width_root_n = fit$width * sqrt(n), converged = fit$converged,
        seconds = fit$seconds
      )
    }
  }
  save_rows(rows, "width")
}

# Repeated experiments ---------------------------------------------------------

if ("coverage" %in% parts) {
  rows <- list()
  for (family in names(families)) {
    for (n in c(1e5, 1e6)) {
      # A million rows per arm take memory and time: fewer at once, and 40% of
      # the experiments.
      large <- n > 1e5 && is.null(families[[family]]$largest)
      count <- if (large) ceiling(0.4 * experiments) else experiments
      runs <- parallel::mclapply(seq_len(count), function(i) {
        unlist(fit_one(family, n, 1000 + i))
      }, mc.cores = if (large) max(1, cores %/% 2) else cores)
      failed <- vapply(runs, inherits, logical(1), "try-error")
      if (any(failed)) stop(runs[[which(failed)[1]]])
      runs <- as.data.frame(do.call(rbind, runs))
      spread <- stats::sd(runs$error)
      rows[[length(rows) + 1]] <- data.frame(
        family = family, rows = n, experiments = count,
        coverage = mean(runs$held), spread_ratio = mean(runs$sd) / spread,
        bias_ratio = mean(runs$error) / spread,
        converged = mean(runs$converged)
      )
      print(rows[[length(rows)]], digits = 3, row.names = FALSE)
    }
  }
  save_rows(rows, "coverage")
}
