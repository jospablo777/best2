# What does a covariate do to the estimate and its interval?
#
# Aims. Show that the adjusted interval of best_fit(covariates = ) holds the
#   effect on the population, and measure the precision that a covariate buys or
#   costs: for each family, with arms of different size, with slopes that differ
#   between the arms, with covariates that say nothing, and with few rows per
#   covariate. The last part sets defaults$rows_per_covariate.
# Data-generating mechanisms. Two arms from one population, with a standard
#   normal covariate x.
#     families     the outcome of each family with a correlation of 0 or about
#                  0.6 with x, and 50% or 80% of the units treated; 1,000 units
#                  (8,000 for conversions and revenue). No effect.
#     slopes       y = b_k x + noise, with slopes 0 and 2 and 50, 200 or 2,000
#                  units per arm. Population effect 0.
#     lin          the design of Lin (2013, sec. 4.2.3, pp. 304-305): potential
#                  outcomes exp(z) + exp(z / 2) and -exp(z) + exp(z / 2) over 4,
#                  z uniform on (-4, 4), 1,000 units. Lin keeps the units fixed;
#                  here they are drawn again in each experiment, since the
#                  estimand is the population effect.
#     many         5 covariates that say nothing, 2 to 20 rows per covariate in
#                  each arm. Normal outcome.
# Estimands. The difference in population means (the centers for the Student-t
#   family, equal to the means here). Lin's is the integral of exp(z) / 2 over
#   the uniform distribution.
# Methods. best_fit() with and without the covariates; least squares with one
#   common slope and with a slope per arm (Lin, 2013, sec. 2.2).
# Performance measures (Morris et al., 2019, Table 6). Coverage of the 95% HDI,
#   bias over the empirical SE, empirical SE, mean width over that of the
#   unadjusted fit, and the empirical SE of both least squares estimates.
# Number of experiments. A coverage of 95% with an MCSE of 0.7 points, a third
#   of the distance to the limit of 92.5%, needs 0.95 * 0.05 / 0.007^2 = 970:
#   1,000 per cell, and half of them (MCSE 1.0) for the 24 cells of `families`,
#   which take most of the time. The limits are in
#   inst/validation/inference-tolerances.csv, scenario "adjustment".
#
#   Rscript validation/adjustment.R [experiments]
# Results: inst/validation/adjustment.csv, one row per cell
#
# Depends: fit binomial count lognormal

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 1000)[1])
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

assign_arms <- function(n, treated) {
  arm <- rep(c("a", "b"), c(n - round(n * treated), round(n * treated)))
  sample(arm)
}

# Outcomes without an effect whose correlation with x is 0, or near 0.6.
outcomes <- list(
  student = function(x, strong) {
    noise <- stats::rnorm(length(x))
    if (strong) 0.6 * x + 0.8 * noise else noise
  },
  mean = function(x, strong) {
    stats::rgamma(length(x), 2, 2 / exp(if (strong) 0.6 * x else 0 * x))
  },
  lognormal = function(x, strong) {
    exp(3 + (if (strong) 0.6 else 0) * x + stats::rnorm(length(x), 0, 0.7))
  },
  binomial = function(x, strong) {
    stats::rbinom(
      length(x), 1, stats::plogis(-1.5 + (if (strong) 2 else 0) * x)
    )
  },
  count = function(x, strong) {
    stats::rnbinom(
      length(x),
      mu = exp(0.7 + (if (strong) 0.6 else 0) * x), size = 2
    )
  },
  hurdle = function(x, strong) {
    b <- if (strong) 1.2 else 0
    stats::rbinom(length(x), 1, stats::plogis(-1.5 + b * x)) *
      stats::rlnorm(length(x), 1 + b / 2 * x, 0.6)
  }
)

cells <- list()
for (family in names(outcomes)) {
  for (strong in c(FALSE, TRUE)) {
    for (treated in c(0.5, 0.8)) {
      cells[[length(cells) + 1]] <- list(
        part = "families", family = family,
        covariate = if (strong) "correlated" else "useless", treated = treated,
        n = if (family %in% c("binomial", "hurdle")) 8000 else 1000,
        truth = 0, strong = strong,
        draw = function(cell) {
          x <- stats::rnorm(cell$n)
          data.frame(
            g = assign_arms(cell$n, cell$treated), x1 = x,
            y = outcomes[[cell$family]](x, cell$strong)
          )
        }
      )
    }
  }
}
for (n in c(100, 400, 4000)) {
  for (family in c("student", "mean")) {
    cells[[length(cells) + 1]] <- list(
      part = "slopes", family = family, covariate = "slopes 0 and 2",
      treated = 0.5, n = n, truth = 0,
      draw = function(cell) {
        x <- stats::rnorm(cell$n)
        g <- assign_arms(cell$n, cell$treated)
        data.frame(
          g = g, x1 = x, y = 2 * (g == "b") * x + stats::rnorm(cell$n)
        )
      }
    )
  }
}
lin_effect <- stats::integrate(function(z) exp(z) / 2 / 8, -4, 4)$value
for (treated in c(0.25, 0.5, 0.75)) {
  cells[[length(cells) + 1]] <- list(
    part = "lin", family = "mean", covariate = "opposite slopes, curved",
    treated = treated, n = 1000, truth = lin_effect,
    draw = function(cell) {
      z <- stats::runif(cell$n, -4, 4)
      g <- assign_arms(cell$n, cell$treated)
      sign <- ifelse(g == "b", 1, -1)
      data.frame(
        g = g, x1 = z,
        y = (sign * exp(z) + exp(z / 2)) / 4 + stats::rnorm(cell$n)
      )
    }
  )
}
for (rows in c(2, 3, 5, 10, 20)) {
  cells[[length(cells) + 1]] <- list(
    part = "many", family = "student",
    covariate = paste(rows, "rows per covariate"), treated = 0.5,
    n = 2 * 5 * rows, truth = 0,
    draw = function(cell) {
      x <- matrix(stats::rnorm(5 * cell$n), cell$n)
      colnames(x) <- paste0("x", 1:5)
      data.frame(
        g = assign_arms(cell$n, 0.5), x, y = stats::rnorm(cell$n)
      )
    }
  )
}

one <- function(i, cell) {
  data <- cell$draw(cell)
  names <- grep("^x", names(data), value = TRUE)
  fit <- quiet(best_fit(data, y, g,
    reference = "a", family = cell$family,
    covariates = tidyselect::all_of(names), seed = 1,
    sampler = best_sampler(cores = 1)
  ))
  # The lognormal fit keeps no unadjusted one.
  plain <- if (is.null(fit$unadjusted) || cell$family != "student") {
    quiet(best_fit(data, y, g,
      reference = "a", family = cell$family, seed = 1,
      sampler = best_sampler(cores = 1)
    ))$draws$difference
  } else {
    fit$unadjusted[[1]]
  }
  draws <- fit$draws$difference
  hdi <- compute_interval(draws, 0.95, "hdi")
  plain_hdi <- compute_interval(plain, 0.95, "hdi")
  treated <- as.numeric(data$g == "b")
  x <- scale(as.matrix(data[names]), scale = FALSE)
  c(
    estimate = stats::median(draws), covered = hdi[1] <= cell$truth &&
      cell$truth <= hdi[2], width = diff(hdi),
    plain_estimate = stats::median(plain),
    plain_covered = plain_hdi[1] <= cell$truth && cell$truth <= plain_hdi[2],
    plain_width = diff(plain_hdi),
    common = unname(stats::lm.fit(cbind(1, treated, x), data$y)$coef[2]),
    interacted = unname(
      stats::lm.fit(cbind(1, treated, x, treated * x), data$y)$coef[2]
    ),
    converged = fit$diagnostics$converged
  )
}

rows <- lapply(seq_along(cells), function(j) {
  cell <- cells[[j]]
  experiments <- if (cell$part == "families") experiments / 2 else experiments
  runs <- do.call(rbind, run_experiments(
    experiments, one, 7000 + j,
    cell = cell
  ))
  spread <- stats::sd(runs[, "estimate"])
  bias <- bias_mcse(runs[, "estimate"], cell$truth) / spread
  width <- mean_mcse(runs[, "width"] / mean(runs[, "plain_width"]))
  out <- data.frame(
    part = cell$part, family = cell$family, covariate = cell$covariate,
    treated = cell$treated, units = cell$n, experiments = experiments,
    measure("coverage", share_mcse(runs[, "covered"])),
    measure("plain_coverage", share_mcse(runs[, "plain_covered"])),
    measure("bias_ratio", bias),
    measure("width_ratio", width),
    measure("se", empirical_se(runs[, "estimate"])),
    measure("plain_se", empirical_se(runs[, "plain_estimate"])),
    measure("common_slope_se", empirical_se(runs[, "common"])),
    measure("interacted_se", empirical_se(runs[, "interacted"])),
    converged = mean(runs[, "converged"])
  )
  print(out[c(
    "part", "family", "covariate", "treated", "units", "coverage",
    "plain_coverage", "bias_ratio", "width_ratio"
  )], digits = 3, row.names = FALSE)
  out
})
utils::write.csv(
  do.call(rbind, rows), "inst/validation/adjustment.csv",
  row.names = FALSE
)

# References -------------------------------------------------------------------
#
# Freedman, D. A. (2008). On regression adjustments to experimental data.
# Advances in Applied Mathematics, 40(2), 180-193.
# https://doi.org/10.1016/j.aam.2006.12.003
#
# Lin, W. (2013). Agnostic notes on regression adjustments to experimental
# data: Reexamining Freedman's critique. The Annals of Applied Statistics, 7(1),
# 295-318. https://doi.org/10.1214/12-AOAS583
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
