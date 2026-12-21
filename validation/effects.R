# Every metric of best_effects() against its truth.
#
# Aims. Check the metrics that validation/inference.R leaves out: lift,
#   effect sizes, ratio of scales, probability of superiority, overlap, odds
#   and rate ratios, and survival at the horizon.
# Data-generating mechanisms. Eight cases, at least one per family, with two
#   arms of 200 to 5,000 rows.
# Estimands. The metrics. The truths of superiority and overlap come from
#   two million raw values of each arm and from no formula of the package,
#   so an error in a formula would show.
# Methods. best_fit() with the family of the data and best_effects() with
#   both kinds of interval.
# Performance measures. Coverage of the 95% HDI and of the equal-tailed
#   interval, the mean error of the median as a share of the truth, and the
#   share of undefined values. The limits are those of
#   inference-tolerances.csv, 92.5% to 97.5%.
# Number of experiments. 1,000 per case: the MCSE of a coverage of 95% is
#   0.7 points, a third of the distance to the limits.
#
#   Rscript validation/effects.R [experiments]
# Results: inst/validation/effects.csv
#
# Depends: fit binomial count lognormal survival R/metrics.R

pkgload::load_all(quiet = TRUE, debug = FALSE)
source("validation/ademp.R")
experiments <- as.integer(c(commandArgs(trailingOnly = TRUE), 1000)[1])
quiet <- function(expr) suppressMessages(suppressWarnings(expr))

# Superiority with ties counted half, and the area shared by two samples.
superiority_of <- function(a, b) {
  values <- sort(unique(c(a, b)))
  if (length(values) < 5000) {
    p <- tabulate(match(a, values), length(values)) / length(a)
    q <- tabulate(match(b, values), length(values)) / length(b)
    below <- cumsum(p) - p / 2
    return(c(sum(q * below), sum(pmin(p, q))))
  }
  ranks <- rank(c(b, a))
  n <- length(b)
  u <- sum(ranks[seq_len(n)]) - n * (n + 1) / 2
  range <- stats::quantile(c(a, b), c(0, 0.0005, 0.9995, 1))
  breaks <- c(range[1], seq(range[2], range[3], length.out = 400), range[4])
  shared <- pmin(
    graphics::hist(a, unique(breaks), plot = FALSE)$counts / length(a),
    graphics::hist(b, unique(breaks), plot = FALSE)$counts / length(b)
  )
  c(u / n / length(a), sum(shared))
}

cases <- list(
  normal = list(
    n = 200, draw = function(n, arm) {
      if (arm == 1) stats::rnorm(n, 10, 2) else stats::rnorm(n, 11, 3)
    },
    truth = c(
      lift_pct = 10, d_scale = 1 / sqrt(6.5), d_sd = 1 / sqrt(6.5),
      scale_ratio = 1.5
    )
  ),
  heavy_tails = list(
    n = 200, draw = function(n, arm) {
      if (arm == 1) 10 + 2 * stats::rt(n, 4) else 11 + 3 * stats::rt(n, 4)
    },
    truth = c(
      lift_pct = 10, d_scale = 1 / sqrt(6.5), d_sd = 1 / sqrt(6.5 * 2),
      scale_ratio = 1.5
    )
  ),
  conversions = list(
    n = 2000, family = "binomial",
    draw = function(n, arm) stats::rbinom(n, 1, c(0.1, 0.13)[arm]),
    truth = c(
      lift_pct = 30, odds_ratio = (0.13 / 0.87) / (0.1 / 0.9)
    )
  ),
  rare_conversions = list(
    n = 5000, family = "binomial",
    draw = function(n, arm) stats::rbinom(n, 1, c(0.004, 0.006)[arm]),
    truth = c(
      lift_pct = 50, odds_ratio = (0.006 / 0.994) / (0.004 / 0.996)
    )
  ),
  counts = list(
    n = 500, family = "count",
    draw = function(n, arm) {
      stats::rnbinom(n, mu = c(2, 2.5)[arm], size = 1.5)
    },
    truth = c(lift_pct = 25, rate_ratio = 1.25)
  ),
  lognormal = list(
    n = 300, family = "lognormal",
    draw = function(n, arm) {
      draw_lognormal(n, c(20, 24)[arm], c(0.8, 1)[arm])
    },
    truth = c(lift_pct = 20)
  ),
  revenue = list(
    n = 3000, family = "hurdle",
    draw = function(n, arm) {
      draw_lognormal(n, c(50, 55)[arm], 0.8) *
        stats::rbinom(n, 1, c(0.1, 0.12)[arm])
    },
    truth = c(lift_pct = 100 * (0.12 * 55 / 5 - 1))
  ),
  retention = list(
    n = 800, family = "survival",
    draw = function(n, arm) {
      as.data.frame(simulation_scenarios$retention$draw(
        n, c(0, 0.3)[arm], simulation_scenarios$retention$settings
      ))
    },
    truth = local({
      s <- simulation_scenarios$retention
      m <- vapply(c(0, 0.3), function(l) {
        s$moments(l, s$settings)[["mean"]]
      }, numeric(1))
      stays <- stats::pweibull(30, 0.8, weibull_scale(c(0, 0.3), s$settings),
        lower.tail = FALSE
      )
      c(
        lift_pct = 100 * (m[2] / m[1] - 1),
        survival_difference = stays[2] - stays[1]
      )
    })
  )
)

rows <- lapply(names(cases), function(name) {
  case <- cases[[name]]
  truth <- case$truth
  survival <- identical(case$family, "survival")
  if (!survival) {
    set.seed(99)
    shared <- superiority_of(case$draw(2e6, 1), case$draw(2e6, 2))
    truth <- c(truth, superiority = shared[1])
    if (name != "revenue") truth <- c(truth, overlap = shared[2])
  }
  runs <- run_experiments(experiments, seed = 1500, one = function(i) {
    parts <- lapply(1:2, function(arm) case$draw(case$n, arm))
    data <- if (survival) do.call(rbind, parts) else data.frame(y = unlist(parts))
    names(data)[1] <- "y"
    data$g <- factor(rep(c("a", "b"), each = case$n))
    arguments <- list(data, quote(y), quote(g),
      family = case$family %||% "student", seed = 1,
      sampler = best_sampler(cores = 1)
    )
    if (survival) {
      arguments <- c(arguments, list(event = quote(event), horizon = 30))
    }
    fit <- quiet(do.call(best_fit, arguments))
    one <- function(interval) {
      e <- quiet(best_effects(fit,
        interval = interval, metrics = names(truth)
      ))
      e[match(names(truth), e$metric), ]
    }
    hdi <- one("hdi")
    eti <- one("eti")
    cbind(
      hdi$lower <= truth & truth <= hdi$upper,
      eti$lower <= truth & truth <= eti$upper, hdi$median
    )
  })
  each <- simplify2array(runs)
  do.call(rbind, lapply(seq_along(truth), function(m) {
    values <- each[m, , ]
    known <- values[, !is.na(values[3, ]), drop = FALSE]
    data.frame(
      case = name, metric = names(truth)[m], experiments = experiments,
      truth = truth[[m]], measure("hdi", share_mcse(known[1, ])),
      measure("eti", share_mcse(known[2, ])),
      measure("error", mean_mcse(known[3, ] / truth[[m]] - 1)),
      undefined = mean(is.na(values[3, ]))
    )
  }))
})
summary <- do.call(rbind, rows)
utils::write.csv(summary, "inst/validation/effects.csv", row.names = FALSE)
print(summary, row.names = FALSE, digits = 3)

# References -------------------------------------------------------------------
#
# Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation
# studies to evaluate statistical methods. Statistics in Medicine, 38(11),
# 2074-2102. https://doi.org/10.1002/sim.8086
