test_that("a fit lists its assumptions with a status each", {
  fit <- local_example_fit()
  a <- best_assumptions(fit)
  expect_s3_class(a, "best2_assumptions")
  expect_named(a, c("assumption", "status", "detail", "fix", "see", "source"))
  expect_true(all(a$status %in% c("ok", "warning", "confirm")))
  expect_true(any(grepl("independent", a$assumption)))
  expect_equal(a$status[grepl("converged", a$assumption)], "ok")
  expect_snapshot(print(a[a$status == "confirm", ]))
})

test_that("quantile shape measures match known distributions", {
  q <- function(f) {
    tibble::tibble(prob = seq(0, 1, 0.01), value = f(seq(0, 1, 0.01)))
  }
  expect_equal(quantile_skewness(q(stats::qnorm)), 0)
  expect_equal(quantile_skewness(q(stats::qlnorm)), 0.676, tolerance = 1e-3)
  expect_equal(quantile_tail_ratio(q(stats::qnorm)), 2.44, tolerance = 1e-3)
})

test_that("skewed arms are flagged", {
  fit <- local_example_fit()
  fit$quantiles$value <- stats::qlnorm(fit$quantiles$prob)
  fit$arms$n <- c(500L, 500L)
  a <- best_assumptions(fit)
  expect_equal(a$status[grepl("symmetric", a$assumption)], "warning")
  # The value has a sign: "at most -0.68" until 0.3.2 (issue 25).
  fit$quantiles$value <- -stats::qlnorm(rev(fit$quantiles$prob))
  a <- best_assumptions(fit)
  expect_match(
    a$detail[grepl("symmetric", a$assumption)],
    "The largest quantile skewness (0 when symmetric) is -0.",
    fixed = TRUE
  )
  # One that rounds to zero has none.
  local_mocked_bindings(quantile_skewness = function(q) -0.001)
  expect_match(assumption_symmetry(fit)$detail, "is 0.00, in", fixed = TRUE)
})

test_that("a plan flags a prior that is strong at the first look", {
  plan <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 400,
    looks = best_looks(4), sd = 1
  )
  a <- best_assumptions(plan)
  expect_equal(a$status[grepl("prior is weak", a$assumption)], "ok")
  narrow <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 40,
    looks = best_looks(4), sd = 1,
    priors = best_priors(effect = prior_normal(0, 0.2))
  )
  a <- best_assumptions(narrow)
  expect_equal(a$status[grepl("prior is weak", a$assumption)], "warning")
})

test_that("plans with few rows between looks are flagged", {
  plan <- best_plan(y, g,
    reference = "a", rope = 0.2, n = 12,
    looks = best_looks(4), sd = 1
  )
  a <- best_assumptions(plan)
  expect_equal(a$status[grepl("close to normal", a$assumption)], "warning")
  expect_error(best_assumptions(1), class = "best2_error_bad_argument")
})

test_that("the information fraction follows the harmonic mean of the arms", {
  plan <- list(reference = "a", n = 100)
  expect_equal(information_fraction(c(a = 50, b = 50), plan), 0.5)
  # 25 and 75 rows carry the information of 37.5 rows per arm.
  expect_equal(information_fraction(c(a = 25, b = 75), plan), 0.375)
  expect_equal(information_fraction(c(a = 200, b = 200), plan), 1)
  expect_error(information_fraction(c(b = 10), plan),
    class = "best2_error_group_levels"
  )
})

test_that("assumption rows carry a fix and a pointer", {
  rows <- best2:::new_assumptions(list(
    best2:::assumption_row("A", "ok", "fine"),
    best2:::assumption_row("B", "warning", "bad", fix = "do this", see = "that")
  ))
  expect_named(
    rows,
    c("assumption", "status", "detail", "fix", "see", "source")
  )
  out <- paste(capture.output(print(rows)), collapse = "\n")
  expect_match(out, "1 hold, 1 needs attention, 0 for you to confirm")
  expect_match(out, "What to do: do this")
  expect_match(out, "See: that")
  # The warning is listed before what holds.
  expect_lt(regexpr("B", out), regexpr("A\n", out))
})

test_that("shrinkage checks flag effects that grow with the standard error", {
  withr::local_seed(3)
  se <- stats::runif(80, 0.05, 0.5)
  true <- 2 * se
  data <- data.frame(lift = true + stats::rnorm(80, 0, se), se = se)
  shrunk <- best_shrink(data, lift, se, effects = "nonparametric")
  checks <- best_assumptions(shrunk)
  row <- checks[grepl("standard errors", checks$assumption), ]
  expect_equal(row$status, "warning")
  expect_match(row$fix, "separately")
})

test_that("shrinkage checks describe how much true effects vary", {
  withr::local_seed(4)
  data <- data.frame(lift = stats::rnorm(60, 0, 0.1), se = 0.1)
  shrunk <- best_shrink(data, lift, se, effects = "nonparametric")
  checks <- best_assumptions(shrunk)
  row <- checks[grepl("spread of true effects", checks$assumption), ]
  expect_match(row$detail, "hardly be told apart")
})

test_that("the normal shape check flags skewed effects", {
  withr::local_seed(5)
  true <- stats::rexp(200, 2)
  shrink <- structure(list(
    experiments = tibble::tibble(
      estimate = true + stats::rnorm(200, 0, 0.05), std.error = 0.05
    ),
    distribution = tibble::tibble(median = c(0.5, 0.5, Inf)),
    effects = "normal"
  ), class = "best2_shrink")
  row <- best2:::shrink_shape_row(shrink)
  expect_equal(row$status, "warning")
  expect_null(best2:::shrink_shape_row(
    structure(list(effects = "t"), class = "best2_shrink")
  ))
})

test_that("decisions, power results and priors list their assumptions", {
  fit <- local_example_fit()
  decision <- best_decide(fit, rope = 1)
  expect_s3_class(best_assumptions(decision), "best2_assumptions")
  # The evidence is the one that the rule of this decision asks for.
  evidence <- function(...) {
    asked <- best_assumptions(best_decide(fit, rope = 1, ...))
    asked$detail[grepl("evidence", asked$assumption)]
  }
  expect_match(evidence(), "probability of more than 95%.", fixed = TRUE)
  two <- evidence(cost_ratio = c(19, 4))
  expect_match(two, "differ, .* more than 95%, .* equivalent, more than 80%\\.")
  expect_match(evidence(rule = "hdi_rope"), "the whole 95% HDI")
  power <- structure(
    tibble::tibble(
      decision = "better", probability = 0.5, lower = 0.3, upper = 0.7
    ),
    n_sims = 20, class = c("best2_power", "tbl_df", "tbl", "data.frame")
  )
  checks <- best_assumptions(power)
  expect_equal(
    checks$status[grepl("enough simulations", checks$assumption)],
    "warning"
  )
  plain <- best_assumptions(best_priors())
  expect_false(any(grepl("contradicts", plain$assumption)))
  informed <- best_assumptions(best_priors(effect = prior_normal(0.1, 0.05)))
  expect_equal(
    informed$status[grepl("contradicts", informed$assumption)],
    "warning"
  )
  mixed <- best_assumptions(best_priors(
    effect = prior_mixture(prior_normal(0.1, 0.05), weight = 0.8)
  ))
  expect_equal(mixed$status[grepl("contradicts", mixed$assumption)], "ok")
})

test_that("every kind of fit lists its assumptions", {
  skip_on_cran()
  for (kind in c(
    "binomial", "lognormal", "hurdle", "one_group", "covariates",
    "classic"
  )) {
    a <- best_assumptions(local_kind_fit(kind))
    expect_s3_class(a, "best2_assumptions")
    expect_true(all(a$status %in% c("ok", "warning", "confirm")), label = kind)
    expect_true(any(grepl("independent|counts once", a$assumption)),
      label = kind
    )
    expect_output(print(a), "hold")
  }
})

test_that("covariate fits ask to confirm covariates measured before", {
  skip_on_cran()
  fit <- local_kind_fit("covariates")
  a <- best_assumptions(fit)
  expect_true(any(grepl("before assignment", a$assumption)))
  expect_false(any(grepl("act alike", a$assumption)))
  # Arms that share their slopes add the assumption that the slopes agree.
  fit$covariates$common <- TRUE
  shared <- best_assumptions(fit)
  row <- shared[shared$assumption == "The covariates act alike in every arm.", ]
  expect_equal(nrow(row), 1)
  expect_equal(row$status, "confirm")
  expect_match(row$detail, "three quarters")
})

corpus <- function(n = 120, seed = 1, shift = 0) {
  withr::with_seed(seed, {
    se <- stats::runif(n, 0.05, 0.2)
    data.frame(
      estimate = stats::rnorm(n, 0.02 + shift, 0.1) + stats::rnorm(n, 0, se),
      std.error = se
    )
  })
}

shrink_of <- function(data) {
  best_shrink(data, estimate, std.error, effects = "nonparametric")
}

test_that("the ML normal fit recovers the spread of true effects", {
  data <- corpus(4000)
  fit <- normal_ml(data$estimate, data$std.error)
  expect_equal(fit$m, 0.02, tolerance = 0.2)
  expect_equal(sqrt(fit$v), 0.1, tolerance = 0.1)
})

test_that("a clean corpus passes the data checks", {
  data <- corpus()
  checks <- best_assumptions(shrink_of(data),
    shipped = rep(c(TRUE, FALSE), 60),
    time = seq_len(120),
    program = rep(c("a", "b"), each = 60),
    metric = rep("revenue", 120)
  )
  rows <- c(
    "The corpus was not filtered on significance.",
    "The corpus holds experiments that did not ship.",
    "One distribution of effects fits every program.",
    "Effects have not drifted over time.",
    "Every estimate is on one metric."
  )
  expect_true(all(checks$status[checks$assumption %in% rows] == "ok"))
})

test_that("each failure of the corpus is caught", {
  data <- corpus(400)
  significant <- data[abs(data$estimate / data$std.error) > 1.96, ]
  checks <- best_assumptions(shrink_of(significant))
  selection <- "The corpus was not filtered on significance."
  expect_equal(checks$status[checks$assumption == selection], "warning")
  base <- corpus(60)
  other <- corpus(60, seed = 2, shift = 0.5)
  both <- rbind(base, other)
  fitted <- shrink_of(both)
  checks <- best_assumptions(fitted,
    shipped = rep(TRUE, 120),
    time = seq_len(120),
    program = rep(c("a", "b"), each = 60),
    metric = rep(c("revenue", "clicks"), 60)
  )
  status_of <- function(text) checks$status[checks$assumption == text]
  expect_equal(
    status_of("The corpus holds experiments that did not ship."),
    "warning"
  )
  expect_equal(
    status_of("One distribution of effects fits every program."),
    "warning"
  )
  expect_equal(status_of("Effects have not drifted over time."), "warning")
  expect_equal(status_of("Every estimate is on one metric."), "warning")
  expect_error(
    best_assumptions(fitted, shipped = TRUE),
    class = "best2_error_bad_argument"
  )
})

test_that("small corpora are flagged", {
  checks <- best_assumptions(shrink_of(corpus(30)))
  size <- "The corpus is large enough for a calibrated prior."
  expect_equal(checks$status[checks$assumption == size], "warning")
})

test_that("a fit with planned shares reports the sample ratio", {
  skip_on_cran()
  fit <- suppressMessages(best_fit(checkout, minutes, arm,
    rope = 0.25, allocation = c(0.5, 0.5), seed = 1
  ))
  checks <- best_assumptions(fit)
  random <- "Units were assigned to the arms at random, in the planned shares."
  row <- checks[checks$assumption == random, ]
  expect_equal(row$status, "ok")
  expect_match(row$detail, "p = 1")
})

test_that("several guardrails in a plan are flagged", {
  plan <- best_plan(minutes, arm,
    reference = "old", rope = 0.25, n = 800, sd = 1,
    guardrails = list(
      best_guardrail(errors, harm = 0.1),
      best_guardrail(crashes, harm = 0.05)
    )
  )
  checks <- best_assumptions(plan)
  several <- "Several guardrails are checked at every look."
  expect_true(several %in% checks$assumption)
})

test_that("a t fit of few experiments says the tails rest on the prior", {
  skip_on_cran()
  past <- withr::with_seed(9, data.frame(
    lift = stats::rnorm(12, 0, 0.2), se = 0.1
  ))
  shrunk <- suppressWarnings(best_shrink(past, lift, se, effects = "t"))
  checks <- best_assumptions(shrunk)
  enough <- "There are enough experiments to fit the tails."
  tails <- checks[checks$assumption == enough, ]
  expect_equal(tails$status, "warning")
  expect_true(any(checks$assumption == "The sampler converged."))
})

test_that("every assumption that can fail says what to do", {
  # covr adds its counters to the code this test reads.
  skip_on_covr()
  # Finds the calls of assumption_row() in the package whose status can be
  # something other than "ok" or "confirm", and asks each for a fix.
  namespace <- environment(best_assumptions)
  lacking <- character()
  strings <- function(x) {
    if (is.character(x)) {
      x
    } else if (is.call(x)) {
      unlist(lapply(as.list(x), strings))
    }
  }
  walk <- function(x, name) {
    if (!is.call(x)) {
      return(invisible())
    }
    if (identical(x[[1]], quote(assumption_row))) {
      call <- match.call(assumption_row, x)
      possible <- strings(call$status)
      can_fail <- length(possible) == 0 ||
        !all(possible %in% c("ok", "confirm"))
      if (can_fail && is.null(call$fix)) {
        lacking <<- c(lacking, paste0(name, ": ", deparse1(call$assumption)))
      }
    }
    for (part in as.list(x)) {
      if (!missing(part)) walk(part, name)
    }
  }
  for (name in ls(namespace, all.names = TRUE)) {
    object <- get(name, envir = namespace)
    if (is.function(object) && !is.primitive(object)) {
      walk(body(object), name)
    }
  }
  expect_identical(lacking, character())
})

test_that("rows of one user that resemble each other are found", {
  skip_on_cran()
  data <- withr::with_seed(1, {
    user <- rep(1:200, each = 4)
    data.frame(
      user = user, page = c("new", "old")[user %% 2 + 1],
      alike = 10 + stats::rnorm(200)[user] + stats::rnorm(800),
      apart = 10 + stats::rnorm(800)
    )
  })
  status <- function(outcome) {
    # best_fit() warns too; that is tested in test-notes.R.
    fit <- suppressWarnings(
      best_fit(data, {{ outcome }}, page, reference = "old", seed = 1)
    )
    out <- best_assumptions(fit, data = data, cluster = user)
    out[grepl("independent", out$assumption), ]
  }
  alike <- status(alike)
  expect_equal(alike$status, "warning")
  expect_match(alike$detail, "times as wide")
  expect_match(alike$fix, "best_aggregate(data, user, page, alike)",
    fixed = TRUE
  )
  expect_equal(status(apart)$status, "ok")
  fit <- best_fit(data, apart, page, reference = "old", seed = 1)
  expect_error(best_assumptions(fit, cluster = user),
    class = "best2_error_bad_argument"
  )
})

test_that("the design effect is the ratio of the clustered variance", {
  y <- c(1, 2, 3, 4, 5, 9)
  arm <- rep(c("a", "b"), each = 3)
  cluster <- c(1, 1, 2, 3, 3, 4)
  out <- design_effect(y, arm, cluster)
  u <- c(y[1:3] - 2, y[4:6] - 6)
  expect_equal(
    out$effect,
    sum(c(u[1] + u[2], u[3], u[4] + u[5], u[6])^2) / sum(u^2)
  )
  alone <- design_effect(y, arm, 1:6)
  expect_equal(alone$effect, 1)
  expect_false(alone$repeated)
})

test_that("a covariate that the treatment moved is found with the data", {
  skip_on_cran()
  data <- withr::with_seed(2, {
    g <- rep(c("a", "b"), each = 400)
    data.frame(
      g = g, y = stats::rnorm(800), good = stats::rnorm(800),
      bad = stats::rnorm(800) + 0.4 * (g == "b")
    )
  })
  row <- function(covariate) {
    fit <- best_fit(data, y, g,
      reference = "a", covariates = {{ covariate }}, seed = 1
    )
    out <- best_assumptions(fit, data = data)
    out$status[grepl("before assignment", out$assumption)]
  }
  expect_equal(row(good), "ok")
  expect_equal(row(bad), "warning")
})

test_that("a value that repeats is found in small arms, rounding is not", {
  skip_on_cran()
  status <- function(y) {
    data <- data.frame(g = rep(c("a", "b"), each = 400), y = y)
    fit <- suppressMessages(best_fit(data, y, g, reference = "a", seed = 1))
    out <- best_assumptions(fit)
    out$status[grepl("single value", out$assumption)]
  }
  y <- withr::with_seed(3, stats::rnorm(800, 50, 10))
  zeros <- withr::with_seed(4, stats::rbinom(800, 1, 0.8))
  expect_equal(status(y * zeros), "warning")
  expect_equal(status(round(y)), "ok")
})

test_that("standard errors that are too large are found", {
  skip_on_cran()
  past <- withr::with_seed(6, {
    se <- stats::runif(60, 0.1, 0.3)
    data.frame(lift = stats::rnorm(60, 0, sqrt(0.1^2 + se^2)), se = se)
  })
  status <- function(se) {
    past$used <- se
    shrunk <- suppressMessages(suppressWarnings(best_shrink(
      past, lift, used,
      effects = "nonparametric"
    )))
    rows <- best_assumptions(shrunk)
    rows$status[grepl("not overstated", rows$assumption)]
  }
  expect_equal(status(past$se), "ok")
  # The SD of the outcome in place of the standard error.
  expect_equal(status(past$se * 20), "warning")
})

status_in <- function(rows, pattern) {
  rows$status[grepl(pattern, rows$assumption)]
}

test_that("each assumption of a fit can fail", {
  fit <- local_example_fit()
  # A prior worth more than a tenth of the smallest arm.
  small <- fit
  small$arms$n <- c(2L, 2L)
  expect_equal(assumption_prior_weight(small)$status, "warning")
  # Arm sizes far from the planned shares.
  skewed <- fit
  skewed$allocation <- c(0.5, 0.5)
  skewed$srm_p <- 1e-8
  expect_equal(assumption_allocation(skewed)$status, "warning")
  expect_match(assumption_allocation(skewed)$detail, "suspect")
  # A handful of whole values is a rating.
  rated <- fit
  rated$points$value <- rated$points$value %% 4 + 1
  rated$arms$n <- c(100L, 100L)
  expect_equal(assumption_metric(rated)$status, "warning")
  # Binned arms count as continuous.
  binned <- fit
  binned$compression <- list(placebo = "bins", drug = "bins")
  expect_true(all(is.infinite(distinct_values(binned))))
  # No exact points: no mass to find.
  inexact <- fit
  inexact$points$ss <- 1
  expect_equal(assumption_point_mass(inexact)$status, "ok")
  # No quantiles: symmetry is for the analyst to confirm.
  bare <- fit
  bare$quantiles <- NULL
  expect_equal(assumption_symmetry(bare)$status, "confirm")
  # Tails of very different weight.
  heavy <- fit
  heavy$arms$n <- c(200L, 200L)
  q <- heavy$quantiles
  first <- q$arm == fit$arms$name[1]
  q$value <- ifelse(first, stats::qnorm(q$prob), stats::qcauchy(q$prob))
  heavy$quantiles <- q
  expect_equal(assumption_tails(heavy)$status, "warning")
  # A sampler that did not converge.
  stuck <- fit
  stuck$diagnostics$converged <- FALSE
  expect_equal(assumption_convergence(stuck)$status, "warning")
})

test_that("the skewness of the difference in means is judged when stored", {
  fit <- local_example_fit()
  fit$mean_skewness <- c(placebo = 0.1, drug = 5)
  expect_equal(assumption_normal_means(fit)$status, "warning")
  fit$mean_skewness <- NULL
  expect_equal(assumption_normal_means(fit)$status, "confirm")
})

test_that("prior sensitivity maps to the status of the assumption", {
  skip_if_not_installed("priorsense")
  fit <- local_example_fit()
  for (status in c("warning", "skipped")) {
    local_mocked_bindings(check_prior_sensitivity = function(fit) {
      list(status = status, detail = "Prior sensitivity: made up.")
    })
    expected <- if (status == "warning") "warning" else "confirm"
    expect_equal(assumption_prior(fit)$status, expected)
  }
})

test_that("plans with a baseline, shares and other families", {
  with_all <- best_plan(y, g,
    reference = "a", rope = 0.1, n = 200, baseline = stats::rnorm(500),
    allocation = c(0.5, 0.5)
  )
  rows <- best_assumptions(with_all)
  expect_equal(status_in(rows, "scale of the priors"), "ok")
  expect_equal(status_in(rows, "planned shares"), "ok")
  bare <- best_plan(y, g, reference = "a", rope = 0.1, n = 200)
  expect_equal(status_in(best_assumptions(bare), "prior is weak"), "confirm")
  rates <- best_plan(y, g,
    reference = "a", rope = 0.01, n = 2000, family = "binomial", sd = 0.4
  )
  expect_length(status_in(best_assumptions(rates), "prior is weak"), 1)
  classic <- best_plan(y, g,
    reference = "a", rope = 0.1, n = 200, sd = 1,
    priors = best_priors("classic")
  )
  expect_equal(status_in(best_assumptions(classic), "prior is weak"), "ok")
})

test_that("a status with shares far from the plan is a warning", {
  status <- structure(
    list(srm_p = 1e-9, history = data.frame()),
    class = "best2_status"
  )
  rows <- best_assumptions(status)
  expect_equal(status_in(rows, "planned shares at this look"), "warning")
})

test_that("shrinkage checks say when there is too little to check", {
  few <- suppressWarnings(
    best_shrink(corpus(8), estimate, std.error, effects = "normal")
  )
  rows <- best_assumptions(few,
    time = seq_len(8),
    program = rep(c("a", "b"), c(6, 2))
  )
  expect_equal(status_in(rows, "every program"), "confirm")
  expect_equal(status_in(rows, "drifted"), "confirm")
  tails <- suppressWarnings(best_shrink(corpus(12), estimate, std.error))
  expect_equal(status_in(best_assumptions(tails), "fit the tails"), "warning")
  thin <- shrink_of(corpus(30))
  thin$converged <- FALSE
  expect_equal(shrink_convergence_row(thin)$status, "warning")
  expect_equal(shrink_size_row(thin, 30)$status, "warning")
  normal <- suppressWarnings(
    best_shrink(corpus(30), estimate, std.error, effects = "normal")
  )
  normal$converged <- FALSE
  expect_equal(shrink_convergence_row(normal)$status, "warning")
})

test_that("a table of assumptions without its columns prints as a tibble", {
  whole <- result_table(
    tibble::tibble(assumption = "A", status = "ok"), "best2_assumptions"
  )
  expect_output(print(whole[, "status"]), "A tibble: 1 x 1")
})

test_that("ratings and zeros are found under a covariate, however many rows", {
  skip_on_cran()
  # Above 1,000 rows per arm the fit keeps the adjusted outcome, where nothing
  # repeats, and until 0.3.2 both checks said "ok".
  quick <- best_sampler(chains = 2, iter = 1000, warmup = 500)
  data <- withr::with_seed(5, {
    n <- 1100
    x <- stats::rnorm(2 * n)
    noise <- stats::rnorm(2 * n)
    data.frame(
      g = rep(c("a", "b"), each = n), x,
      rating = findInterval(0.5 * x + noise, c(-1.5, -0.5, 0.5, 1.5)) + 1,
      spend = stats::rbinom(2 * n, 1, 0.7) * exp(2 + 0.4 * x + noise / 2)
    )
  })
  status <- function(pattern, ...) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      data, ...,
      group = g, reference = "a", covariates = x, seed = 1, sampler = quick
    )))
    expect_equal(fit$covariates$method, "two_stage")
    out <- best_assumptions(fit)
    out$status[grepl(pattern, out$assumption)]
  }
  expect_equal(status("ordinal rating", outcome = rating), "warning")
  expect_equal(status("single value", outcome = spend), "warning")
  expect_equal(status("ordinal rating", outcome = spend), "ok")
})

test_that("a heavy prior is told in every family", {
  skip_on_cran()
  data <- withr::with_seed(4, {
    n <- 200
    spend <- stats::rlnorm(2 * n, 3)
    data.frame(
      g = rep(c("a", "b"), each = n), spend,
      bought = stats::rbinom(2 * n, 1, 0.2),
      orders = stats::rnbinom(2 * n, mu = 2, size = 1),
      revenue = spend * stats::rbinom(2 * n, 1, 0.5)
    )
  })
  row <- function(effect, ...) {
    fit <- suppressMessages(suppressWarnings(best_fit(
      data, ...,
      group = g, reference = "a", seed = 1,
      sampler = best_sampler(chains = 2, iter = 1500, warmup = 500),
      priors = best_priors(effect = effect)
    )))
    out <- best_assumptions(fit)
    out[grepl("prior on the difference is light", out$assumption), ]
  }
  narrow <- prior_normal(0, 0.05)
  for (heavy in list(
    row(narrow, outcome = bought, family = "binomial"),
    row(narrow, outcome = orders, family = "count"),
    row(narrow, outcome = spend, family = "lognormal"),
    row(narrow, outcome = revenue, family = "hurdle")
  )) {
    # Until 0.3.2 this was a warning. The prior was chosen to have a say, so
    # it is something to confirm (issue 51).
    expect_equal(heavy$status, "confirm")
    expect_match(heavy$detail, "^Your prior counts as about")
    expect_no_match(heavy$detail, "package's study")
  }
  # A log rate ratio of 200 users with 2 orders each has a variance of 0.015,
  # so a prior with an SD of 1 counts as three of them. The number comes from
  # the variance of 2,000 draws: between 40 seeds it had an SD of 0.13.
  light <- row(prior_normal(0, 1), outcome = orders, family = "count")
  expect_equal(light$status, "ok")
  rows <- as.numeric(sub(".* about ([0-9.]+) rows.*", "\\1", light$detail))
  expect_lt(abs(rows - 3), 0.6)
  # The default priors of these families are not judged.
  expect_equal(nrow(row(NULL, outcome = orders, family = "count")), 0)
})
