# Where does each family stop being right?
#
# Aims. Map every family over its range, since validation/inference.R uses
#   comfortable sizes and rates.
# Data-generating mechanisms. About 180 conditions: 5 to 20,000 rows, rare
#   and common events, strong skew, unequal arms and spreads, other priors,
#   and data of a shape that the model does not have.
# Estimand. The true difference in means, or in centers for the Student-t
#   model; for shifted skewed shapes, the shift.
# Methods. best_fit() with the defaults, except where the name of the
#   condition says otherwise.
# Performance measures. `hdi` and `eti`, the coverage of the 95% highest
#   density and equal-tailed intervals; `wrong_ship` and `wrong_stop`, the
#   shares with P(difference > truth) and P(difference < truth) above 0.95,
#   5% each; `bias`, the mean error of the median over its spread; `spread`,
#   the mean posterior SD over the empirical SE; `arm_error`, the mean
#   relative error of the reference arm; `lift`, the coverage of the
#   relative lift; `width`, the median width of the HDI over that of the
#   interval of Welch; `converged`; and `refused`, the experiments that
#   best_fit() did not accept.
# Flags. A condition is flagged when an interval or an error rate leaves the
#   liberal limits of Bradley (1978) by more than two MCSEs, an arm is off
#   by more than 5%, or more than 1% of the fits fail to converge. Flags are
#   findings to explain, fix or document; they are not all defects.
# Number of experiments. 500 per condition: the MCSE of a coverage of 95% is
#   1 point. With two MCSEs of margin a condition whose true coverage is
#   92.5% is flagged in 2.5% of the runs, about five of the 180 at worst.
#
#   Rscript validation/stress.R [experiments] [pattern]
# Results: inst/validation/stress.csv
#
# Depends: fit binomial count lognormal survival

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")

arguments <- commandArgs(trailingOnly = TRUE)
experiments <- as.integer(c(arguments, 500)[1])
pattern <- if (length(arguments) > 1) arguments[2] else "."
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

cells <- list()
# `draw(seed)` returns data with columns g and y; `truth` holds the true mean
# or center of each arm.
add <- function(name, draw, truth, ...) {
  cells[[name]] <<- list(draw = draw, truth = truth, arguments = list(...))
}
arms <- function(n, values) {
  n <- rep_len(n, length(values))
  data.frame(
    g = factor(rep(letters[seq_along(values)], n)), y = unlist(values)
  )
}

# Student-t --------------------------------------------------------------------

for (n in c(5, 10, 20, 50, 200)) {
  for (d in c(0, 0.5, 2)) {
    local({
      n <- n
      d <- d
      draw <- function() arms(n, list(stats::rnorm(n), stats::rnorm(n, d)))
      add(paste0("t normal n", n, " d", d), draw, c(0, d))
      if (n <= 20) {
        add(paste0("t normal n", n, " d", d, " classic"), draw, c(0, d),
          priors = best_priors("classic")
        )
      }
    })
  }
}
add("t unequal sd3 n20", function() {
  arms(20, list(stats::rnorm(20), stats::rnorm(20, 1, 3)))
}, c(0, 1))
add("t unequal sd3 small wide arm", function() {
  arms(c(100, 10), list(stats::rnorm(100), stats::rnorm(10, 1, 3)))
}, c(0, 1))
add("t unequal sd3 small narrow arm", function() {
  arms(c(10, 100), list(stats::rnorm(10), stats::rnorm(100, 1, 3)))
}, c(0, 1))
shapes <- list(
  t2 = function(n) stats::rt(n, 2.2),
  cauchy = function(n) stats::rcauchy(n),
  outliers_1pc = function(n) {
    stats::rnorm(n) * ifelse(stats::runif(n) < 0.01, 50, 1)
  },
  one_sided_outliers = function(n) {
    stats::rnorm(n) + ifelse(stats::runif(n) < 0.05, 20, 0)
  },
  uniform = function(n) stats::runif(n, -1, 1),
  two_peaks = function(n) {
    stats::rnorm(n, sample(c(-2, 2), n, TRUE), 0.7)
  },
  skewed_shift = function(n) stats::rlnorm(n, 0, 0.8),
  gamma_shift = function(n) stats::rgamma(n, 0.5),
  strong_skew_shift = function(n) stats::rlnorm(n, 0, 1.5),
  rounded = function(n) round(stats::rnorm(n, 0, 0.8))
)
for (shape in names(shapes)) {
  for (n in c(30, 300)) {
    local({
      n <- n
      one <- shapes[[shape]]
      shift <- if (shape == "rounded") 1 else 0.3
      add(
        paste0("t shape ", shape, " n", n),
        function() arms(n, list(one(n), one(n) + shift)), c(NA, shift)
      )
    })
  }
}
add("t large n20000", function() {
  arms(20000, list(stats::rt(20000, 4), 0.03 + stats::rt(20000, 4)))
}, c(0, 0.03))
add("t far from zero", function() {
  arms(100, list(stats::rnorm(100, 1e6), stats::rnorm(100, 1e6 + 0.3)))
}, c(1e6, 1e6 + 0.3))
add("t six arms n30", function() {
  arms(30, lapply(c(0, 0, 0, 0.3, 0.6, 1), function(m) stats::rnorm(30, m)))
}, c(0, 0, 0, 0.3, 0.6, 1))

# Conversions ------------------------------------------------------------------

for (rate in c(0.0005, 0.002, 0.01, 0.1, 0.5, 0.9, 0.995)) {
  for (n in c(50, 1000, 20000)) {
    for (lift in c(0, 0.3)) {
      events <- rate * n
      odd <- rate / (1 - rate) * (1 + lift)
      other <- if (lift == 0) rate else odd / (1 + odd)
      if (events < 1) next
      local({
        n <- n
        p <- c(rate, other)
        draw <- function() {
          arms(n, lapply(p, function(q) stats::rbinom(n, 1, q)))
        }
        name <- paste0("conv rate", rate, " n", n, " lift", lift)
        add(name, draw, p, family = "binomial")
        if (n <= 1000) {
          add(paste(name, "independent"), draw, p,
            family = "binomial", priors = best_priors("independent")
          )
        }
      })
    }
  }
}

# Counts -----------------------------------------------------------------------

for (mean in c(0.05, 1, 30)) {
  for (phi in c(0.2, 2, Inf)) {
    for (n in c(50, 1000)) {
      if (mean * n < 5) next
      local({
        n <- n
        m <- c(mean, 1.3 * mean)
        phi <- phi
        draw <- function() {
          arms(n, lapply(m, function(v) {
            if (is.infinite(phi)) {
              stats::rpois(n, v)
            } else {
              stats::rnbinom(n, mu = v, size = phi)
            }
          }))
        }
        add(paste0("count mean", mean, " phi", phi, " n", n), draw, m,
          family = "count"
        )
      })
    }
  }
}
add("count shape extra zeros n500", function() {
  one <- function(m) stats::rpois(500, m) * stats::rbinom(500, 1, 0.5)
  arms(500, list(one(4), one(5)))
}, c(2, 2.5), family = "count")

# Lognormal and revenue --------------------------------------------------------

for (sd in c(0.5, 1, 2)) {
  for (n in c(20, 200, 2000)) {
    local({
      n <- n
      sd <- sd
      m <- c(10, 12)
      add(paste0("lognormal sd", sd, " n", n), function() {
        arms(n, lapply(m, function(v) draw_lognormal(n, v, sd)))
      }, m, family = "lognormal")
    })
  }
}
positive <- list(
  gamma_half = function(n) stats::rgamma(n, 0.5) / 0.5,
  gamma2 = function(n) stats::rgamma(n, 2) / 2,
  weibull = function(n) stats::rweibull(n, 0.7) / gamma(1 + 1 / 0.7),
  two_groups = function(n) {
    draw_lognormal(n, 1, 0.5) * ifelse(stats::runif(n) < 0.1, 6, 1) / 1.5
  }
)
for (shape in names(positive)) {
  for (n in c(100, 2000)) {
    local({
      n <- n
      one <- positive[[shape]]
      m <- c(10, 12)
      draw <- function() arms(n, lapply(m, function(v) v * one(n)))
      add(paste0("lognormal shape ", shape, " n", n), draw, m,
        family = "lognormal"
      )
      add(paste0("revenue shape ", shape, " n", 10 * n), function() {
        arms(10 * n, lapply(m, function(v) {
          v * one(10 * n) * stats::rbinom(10 * n, 1, 0.1)
        }))
      }, m / 10, family = "hurdle")
    })
  }
}
for (buyers in c(0.01, 0.05, 0.5)) {
  for (n in c(500, 5000)) {
    for (sd in c(0.8, 1.6)) {
      if (buyers * n < 10) next
      local({
        n <- n
        buyers <- buyers
        sd <- sd
        m <- c(50, 60)
        add(paste0("revenue buyers", buyers, " sd", sd, " n", n), function() {
          arms(n, lapply(m, function(v) {
            draw_lognormal(n, v, sd) * stats::rbinom(n, 1, buyers)
          }))
        }, m * buyers, family = "hurdle")
      })
    }
  }
}

# Means of any shape -----------------------------------------------------------

# The same data with family = "mean", and with arms of unequal size.
for (shape in names(positive)) {
  for (n in c(100, 2000)) {
    local({
      n <- n
      one <- positive[[shape]]
      m <- c(10, 12)
      add(paste0("mean shape ", shape, " n", n), function() {
        arms(n, lapply(m, function(v) v * one(n)))
      }, m, family = "mean")
      add(paste0("mean revenue ", shape, " n", 10 * n), function() {
        arms(10 * n, lapply(m, function(v) {
          v * one(10 * n) * stats::rbinom(10 * n, 1, 0.1)
        }))
      }, m / 10, family = "mean")
    })
  }
}
for (sizes in list(c(2000, 2000), c(5000, 500), c(45000, 5000))) {
  local({
    sizes <- sizes
    m <- c(10, 12)
    add(paste0("mean revenue sizes ", sizes[1], " ", sizes[2]), function() {
      arms(sizes, lapply(1:2, function(k) {
        draw_lognormal(sizes[k], m[k], 1) * stats::rbinom(sizes[k], 1, 0.05)
      }))
    }, m * 0.05, family = "mean")
  })
}

# Survival ---------------------------------------------------------------------

for (shape in c(0.5, 1, 2)) {
  for (n in c(50, 500)) {
    for (follow in list(c(10, 60), c(5, 25))) {
      local({
        n <- n
        settings <- list(
          mean = 40, shape = shape, follow = follow, horizon = 30
        )
        one <- simulation_scenarios$retention
        add(
          paste0(
            "survival shape", shape, " n", n, " followed ", follow[1], "-",
            follow[2]
          ),
          function() {
            parts <- lapply(c(0, 0.3), function(l) {
              as.data.frame(one$draw(n, l, settings))
            })
            data <- do.call(rbind, parts)
            data.frame(
              g = factor(rep(c("a", "b"), each = n)), y = data$time,
              event = data$event
            )
          },
          vapply(c(0, 0.3), function(l) {
            one$moments(l, settings)[["mean"]]
          }, numeric(1)),
          family = "survival", event = quote(event), horizon = 30
        )
      })
    }
  }
}

# Covariates -------------------------------------------------------------------

with_covariates <- function(n, rho, extra = 0, effect = 0.3, twin = FALSE,
                            heavy = FALSE) {
  # Without force() every function made in the loop would use its last values.
  force(list(n, rho, extra, effect, twin, heavy))
  function() {
    x <- if (heavy) stats::rt(2 * n, 3) / sqrt(3) else stats::rnorm(2 * n)
    data <- data.frame(g = factor(rep(c("a", "b"), each = n)), x = x)
    data$y <- rho * x + sqrt(1 - rho^2) * stats::rnorm(2 * n) +
      effect * (data$g == "b")
    if (twin) data$x2 <- x + stats::rnorm(2 * n, 0, 0.01)
    for (j in seq_len(extra)) data[[paste0("z", j)]] <- stats::rnorm(2 * n)
    data
  }
}
for (rho in c(0.3, 0.9, 0.99)) {
  for (n in c(15, 100, 3000)) {
    add(paste0("covariate rho", rho, " n", n), with_covariates(n, rho),
      c(0, 0.3),
      covariates = quote(x)
    )
  }
}
add("covariate five useless n30", with_covariates(30, 0.5, extra = 5),
  c(0, 0.3),
  covariates = quote(c(x, z1, z2, z3, z4, z5))
)
add("covariate twins n100", with_covariates(100, 0.8, twin = TRUE),
  c(0, 0.3),
  covariates = quote(c(x, x2))
)
add("covariate heavy tails n100", with_covariates(100, 0.8, heavy = TRUE),
  c(0, 0.3),
  covariates = quote(x)
)
for (rate in c(0.01, 0.2)) {
  local({
    rate <- rate
    add(paste0("covariate conversions rate", rate, " n3000"), function() {
      x <- stats::rnorm(6000)
      g <- factor(rep(c("a", "b"), each = 3000))
      p <- pmin(rate * exp(0.5 * x - 0.125) * ifelse(g == "b", 1.2, 1), 1)
      data.frame(g = g, x = x, y = stats::rbinom(6000, 1, p))
    }, if (rate == 0.01) rate * c(1, 1.2) else c(NA, NA),
    family = "binomial", covariates = quote(x)
    )
  })
}
cells <- cells[!vapply(cells, function(c) all(is.na(c$truth)), logical(1))]

# Runs -------------------------------------------------------------------------

one <- function(seed, cell) {
  data <- cell$draw()
  fit <- tryCatch(
    quiet(do.call(best_fit, c(
      list(data, quote(y), quote(g),
        seed = seed, sampler = best_sampler(cores = 1)
      ), cell$arguments
    ))),
    best2_error = function(e) NULL, rlang_error = function(e) NULL
  )
  if (is.null(fit)) {
    return(NULL)
  }
  truth <- cell$truth
  base <- if (is.na(truth[1])) 0 else truth[1]
  last <- length(truth)
  draws <- contrast_draws(fit, last - 1)
  d <- draws$difference
  true <- truth[last] - base
  hdi <- compute_interval(d, 0.95, "hdi")
  below <- mean(d < true)
  welch <- if (identical(cell$arguments$family, "survival")) {
    c(NA, NA)
  } else {
    tryCatch(
      stats::t.test(
        data$y[data$g == levels(data$g)[last]], data$y[data$g == "a"]
      )$conf.int,
      error = function(e) c(NA, NA)
    )
  }
  relative <- !is.na(truth[1]) && truth[1] > 0
  lift <- if (relative) d / draws$mu_reference else NA
  held <- if (relative && !anyNA(lift)) {
    q <- stats::quantile(lift, c(0.025, 0.975))
    q[[1]] <= true / truth[1] && true / truth[1] <= q[[2]]
  } else {
    NA
  }
  c(
    hdi = hdi[1] <= true && true <= hdi[2],
    eti = below > 0.025 && below < 0.975,
    wrong_ship = below < 0.05, wrong_stop = below > 0.95,
    error = stats::median(d) - true, sd = stats::sd(d),
    arm_error = if (relative) {
      stats::median(draws$mu_reference) / truth[1] - 1
    } else {
      NA
    },
    lift = held, width = diff(hdi) / diff(welch),
    converged = fit$diagnostics$converged
  )
}

path <- "inst/validation/stress.csv"
results <- if (file.exists(path)) utils::read.csv(path)
if (!"hdi_mcse" %in% names(results)) results <- NULL
wanted <- grep(pattern, names(cells), value = TRUE)
for (name in wanted) {
  runs <- run_experiments(
    experiments, one, match(name, names(cells)),
    cell = cells[[name]]
  )
  fitted <- do.call(rbind, runs)
  if (is.null(fitted)) next
  known <- function(column) fitted[!is.na(fitted[, column]), column]
  share_of <- function(column) measure(column, share_mcse(known(column)))
  row <- data.frame(
    condition = name, experiments = nrow(fitted),
    refused = experiments - nrow(fitted),
    share_of("hdi"), share_of("eti"),
    share_of("wrong_ship"), share_of("wrong_stop"),
    measure("bias", standard_bias(fitted[, "error"])),
    measure("spread", spread_ratio(fitted[, "error"], fitted[, "sd"])),
    measure("arm_error", mean_mcse(known("arm_error"))), share_of("lift"),
    measure("width", quantile_mcse(known("width"))), share_of("converged")
  )
  noise <- function(p) 2 * sqrt(p * (1 - p) / nrow(fitted))
  low <- noise(0.925)
  high <- noise(0.075)
  flags <- c(
    if (row$hdi < 0.925 - low) "hdi low",
    if (row$eti < 0.925 - low) "eti low",
    if (row$hdi > 0.975 + noise(0.975)) "hdi wide",
    if (row$wrong_ship > 0.075 + high) "wrong ships",
    if (row$wrong_stop > 0.075 + high) "wrong stops",
    if (!is.na(row$arm_error) && abs(row$arm_error) > 0.05) "arm off",
    if (!is.na(row$lift) && row$lift < 0.925 - low) "lift low",
    if (row$converged < 0.99 - noise(0.99)) "sampler",
    if (row$refused > 0) "refused"
  )
  row$flags <- paste(flags, collapse = ", ")
  results <- rbind(results[results$condition != name, ], row)
  # In the order of the list, without conditions that are not in it any more.
  results <- results[results$condition %in% names(cells), ]
  results <- results[order(match(results$condition, names(cells))), ]
  utils::write.csv(results, path, row.names = FALSE)
  cat(sprintf(
    paste(
      "%-46s hdi %.3f eti %.3f ship %.3f stop %.3f bias %+.2f spread %.2f",
      "arm %+.2f lift %.2f width %.2f conv %.2f %s\n"
    ),
    name, row$hdi, row$eti, row$wrong_ship, row$wrong_stop, row$bias,
    row$spread, row$arm_error, row$lift, row$width, row$converged, row$flags
  ))
}

# References -------------------------------------------------------------------
#
# Bradley, J. V. (1978). Robustness? British Journal of Mathematical and
# Statistical Psychology, 31(2), 144-152.
# https://doi.org/10.1111/j.2044-8317.1978.tb00581.x
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
