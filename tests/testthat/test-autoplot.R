chart_types <- c(
  "effect", "dots", "exceedance", "estimation", "groups", "predictive",
  "rope", "overview", "prior_predictive", "shift"
)

test_that("every chart builds and carries alternative text", {
  fit <- local_example_fit()
  for (type in chart_types) {
    plot <- suppressMessages(autoplot(fit, type = type))
    expect_true(inherits(plot, c("ggplot", "patchwork")), label = type)
    if (inherits(plot, "patchwork")) {
      expect_no_error(patchwork::patchworkGrob(plot))
    } else {
      expect_no_error(ggplot2::ggplot_build(plot))
    }
    alt <- ggplot2::get_alt_text(
      if (inherits(plot, "patchwork")) plot[[1]] else plot
    )
    expect_true(nzchar(alt), label = paste("alt text of", type))
  }
})

test_that("the Kruschke style covers its charts and refuses the others", {
  fit <- local_example_fit()
  for (type in c("effect", "exceedance", "predictive", "overview")) {
    expect_no_error(autoplot(fit, type = type, style = "kruschke"))
  }
  expect_error(autoplot(fit, type = "dots", style = "kruschke"),
    class = "best2_error_unsupported"
  )
})

test_that("chart arguments are checked", {
  fit <- local_example_fit()
  expect_error(autoplot(fit, type = "other"))
  expect_error(autoplot(fit, dots = 37), class = "best2_error_bad_dots")
  expect_error(autoplot(fit, type = "groups", metric = "lift_pct"),
    class = "best2_error_unsupported"
  )
  expect_error(autoplot(fit, contrast = 2), class = "best2_error_bad_argument")
  expect_error(autoplot(fit, style = "other"),
    class = "best2_error_bad_argument"
  )
})

test_that("the title states the estimate and its interval", {
  fit <- local_example_fit()
  plot <- autoplot(fit)
  expect_match(plot$labels$title, "^drug minus placebo: .*, 95% HDI")
})

test_that("the dots never mix zones within a column", {
  fit <- new_test_fit(
    difference = rnorm(4000, 0.4, 0.4), n_draws = 4000,
    rope = c(-0.5, 0.5)
  )
  for (rope in list(c(-0.5, 0.5), c(-0.13, 0.27), c(-1, 0.05))) {
    fit$rope <- rope
    ctx <- chart_context(fit, "difference", NULL, 1, best_style())
    ctx$dots <- 20
    dots <- compute_dots(ctx)$dots
    mixed <- tapply(dots$zone, dots$bin, function(z) length(unique(z)) > 1)
    expect_false(any(mixed))
    expect_equal(nrow(dots), 20)
  }
})

test_that("dot positions are quantiles of the draws", {
  withr::local_seed(1)
  draws <- rnorm(4000)
  fit <- new_test_fit(difference = draws, n_draws = 4000, rope = c(-1, 1))
  ctx <- chart_context(fit, "difference", NULL, 1, best_style())
  ctx$dots <- 20
  dots <- compute_dots(ctx)$dots
  expect_equal(sort(dots$value), quantile(draws, (1:20 - 0.5) / 20,
    names = FALSE
  ))
})

test_that("the axis drops zero when the effect is far from it", {
  fit <- new_test_fit(difference = rnorm(4000, 100, 1), n_draws = 4000)
  ctx <- chart_context(fit, "difference", NULL, 1, best_style())
  view <- effect_view(ctx, c(96, 104))
  expect_equal(view$limits, c(96, 104))
  expect_match(view$arrow, "0 is to the left")
})

test_that("zones swap colours when lower is better", {
  fit <- new_test_fit(better = "lower")
  ctx <- chart_context(fit, "difference", NULL, 1, best_style())
  expect_equal(zone_colors(ctx)[["lower"]], best_style()$treatment)
})

test_that("failed convergence adds a caption", {
  fit <- local_example_fit()
  fit$diagnostics$converged <- FALSE
  expect_match(autoplot(fit)$labels$caption, "Convergence checks failed")
})

test_that("charts keep their approved appearance", {
  skip_on_cran()
  skip_if_not_installed("vdiffr")
  # The snapshots are recorded with the current R and graphics packages; the
  # older versions installed with R 4.2 write different SVG for the same
  # chart.
  skip_if(getRversion() < "4.3", "SVG snapshots need R 4.3 or later")
  fit <- local_snapshot_fit()
  for (type in c("effect", "dots", "exceedance", "groups", "rope")) {
    vdiffr::expect_doppelganger(
      paste("chart", type),
      autoplot(fit, type = type),
      writer = write_chart_svg
    )
  }
  vdiffr::expect_doppelganger(
    "chart kruschke effect",
    autoplot(fit, style = "kruschke"),
    writer = write_chart_svg
  )
})

test_that("the predicted heights are the ones of the fitted model", {
  fit <- local_example_fit()
  ctx <- chart_context(fit, "difference", NULL, 1, best_style("modern"))
  drawn <- compute_predictive(ctx)
  # The dots that the median draw of the first arm puts in each column.
  names <- variable_names(2)
  row <- drawn$predicted[drawn$predicted$arm == fit$arms$name[1], ]
  half <- drawn$width / 2
  center <- stats::median(fit$draws[[names$mu[1]]])
  scale <- stats::median(fit$draws[[names$sigma[1]]])
  nu <- stats::median(fit$draws$nu)
  share <- stats::pt((row$x + half - center) / scale, nu) -
    stats::pt((row$x - half - center) / scale, nu)
  expect_gt(max(row$mid), 4)
  expect_lt(max(abs(row$mid - 100 * share)), 2)
  expect_true(all(row$low <= row$mid & row$mid <= row$high))
})

test_that("the PIT chart needs data and draws a band per arm", {
  skip_if_not_installed("loo")
  fit <- local_example_fit()
  expect_error(autoplot(fit, type = "pit"), class = "best2_error_bad_argument")
  plot <- autoplot(fit, type = "pit", data = smart_drug)
  expect_s3_class(plot, "ggplot")
  expect_no_error(ggplot2::ggplot_build(plot))
  expect_true(nzchar(ggplot2::get_alt_text(plot)))
})

test_that("the shift chart refuses fits it can't describe", {
  skip_on_cran()
  fit <- local_example_fit()
  one <- suppressMessages(suppressWarnings(best_fit(
    smart_drug[smart_drug$group == "drug", ], iq,
    reference = 100, seed = 1,
    sampler = best_sampler(chains = 2, iter = 500, warmup = 250)
  )))
  expect_error(autoplot(one, type = "shift"), class = "best2_error_unsupported")
  adjusted <- fit
  adjusted$names$covariates <- "age"
  expect_error(autoplot(adjusted, type = "shift"),
    class = "best2_error_unsupported"
  )
})

test_that("Harrell-Davis weights and order-statistic intervals are sound", {
  w <- harrell_davis_weights(50, c(0.1, 0.5, 0.9))
  expect_equal(rowSums(w), rep(1, 3))
  x <- withr::with_seed(1, stats::runif(4000))
  estimate <- as.vector(harrell_davis_weights(4000, 0.5) %*% sort(x))
  expect_equal(estimate, stats::median(x), tolerance = 0.01)
  # For uniform data the 95% interval of the median has half-width near
  # 1.96 * sqrt(0.25 / n).
  quantile_at <- function(p) p
  os <- order_statistic(quantile_at, 4000, 0.5)
  expect_equal(os$se, sqrt(0.25 / 4000), tolerance = 0.05)
})

test_that("the PIT band holds 95% of uniform samples", {
  at <- seq(0.05, 0.95, by = 0.05)
  band <- pit_band(200, at)
  inside <- withr::with_seed(2, vapply(1:1000, function(i) {
    d <- findInterval(at, sort(stats::runif(200))) / 200 - at
    all(d >= band$lower & d <= band$upper)
  }, logical(1)))
  expect_gt(mean(inside), 0.93)
  expect_lt(mean(inside), 0.98)
})

test_that("prior draws respect the classic bounds", {
  fit <- local_example_fit()
  fit$priors <- best_priors("classic")
  draws <- withr::with_seed(1, prior_draws(fit, 500))
  scale <- fit$scaling$scale
  expect_true(all(draws$sigma >= scale / 1000 & draws$sigma <= 1000 * scale))
  expect_true(all(draws$nu >= 1))
})

test_that("the chart font follows the option and draws on PDF devices", {
  fonts <- grDevices::ps.options()$fonts
  withr::defer(grDevices::ps.options(fonts = fonts))
  withr::local_options(best2.font = "")
  expect_equal(best_style()$base_family, "")
  withr::local_options(best2.font = "Best2 Test Sans")
  style <- best_style()
  expect_equal(style$base_family, "Best2 Test Sans")
  expect_true("Best2 Test Sans" %in% names(grDevices::pdfFonts()))
  file <- withr::local_tempfile(fileext = ".pdf")
  plot <- autoplot(local_snapshot_fit(), style = style)
  expect_no_error(ggplot2::ggsave(file, plot,
    device = grDevices::pdf,
    width = 6, height = 4
  ))
  expect_error(best_style(base_family = 1), class = "best2_error_bad_argument")
})

test_that("the default font is installed or the device font", {
  family <- default_font()
  expect_true(family == "" || family %in% modern_fonts)
})

test_that("other families draw their charts and explain the refused ones", {
  skip_on_cran()
  for (kind in c("binomial", "lognormal", "hurdle")) {
    fit <- local_kind_fit(kind)
    for (type in c("effect", "dots", "exceedance", "rope")) {
      expect_s3_class(autoplot(fit, type = type), "ggplot")
    }
    expect_error(autoplot(fit, type = "groups"),
      class = "best2_error_unsupported"
    )
  }
  odds <- autoplot(local_kind_fit("binomial"),
    type = "effect",
    metric = "odds_ratio"
  )
  expect_s3_class(odds, "ggplot")
})

test_that("the label of a ROPE near the edge stays inside the chart", {
  style <- best_style()
  right <- rope_label(list(chosen = 2, upper = 2.1), 0.98, style)
  left <- rope_label(list(chosen = 0.5, upper = 2.1), 0.2, style)
  expect_gt(right$aes_params$hjust, 1)
  expect_equal(right$data$y, 0)
  expect_lt(left$aes_params$hjust, 0)
  expect_equal(left$data$y, 0.2)
})

test_that("labels of the exceedance marks never overlap", {
  # Boxes of the labels in inches, in a panel 0.6 inches narrower than the
  # figure and 1.7 inches high, with lines of 0.15 inches.
  boxes <- function(x, y, rising, width) {
    marks <- tibble::tibble(x = x, y = y, label = c("94% below -0.25", "x"))
    marks$label[2] <- ">99% below 0"
    m <- exceedance_labels(marks, rising, c(0, 1), width)
    lines <- strsplit(m$label, "\n", fixed = TRUE)
    wide <- vapply(lines, function(l) max(nchar(l)), numeric(1)) * 0.07
    high <- lengths(lines) * 0.15
    left <- m$x * (width - 0.6) - m$hjust * wide
    bottom <- m$y * 1.7 - m$vjust * high
    data.frame(left = left, right = left + wide, bottom, top = bottom + high)
  }
  overlap <- function(b) {
    b$left[1] < b$right[2] && b$left[2] < b$right[1] &&
      b$bottom[1] < b$top[2] - 0.02 && b$bottom[2] < b$top[1] - 0.02
  }
  for (width in c(3.5, 7)) {
    for (low in seq(0.02, 0.98, by = 0.04)) {
      for (gap in c(0.005, 0.05, 0.11)) {
        y <- c(low, min(low + gap, 1))
        expect_false(overlap(boxes(c(0.4, 0.65), y, TRUE, width)))
        expect_false(overlap(boxes(c(0.4, 0.65), rev(y), FALSE, width)))
      }
    }
  }
})

# Until 0.3.2 the labels sat on the curve, and those of a curve that starts near
# 0% fell under the panel.
test_that("labels of the exceedance marks keep clear of the curve", {
  x <- seq(-2, 2.6, length.out = 400)
  for (height in c(1, 1.7)) {
    for (width in c(3.5, 7)) {
      for (rising in c(TRUE, FALSE)) {
        side <- function(v) stats::pnorm(v, 1, 0.43, lower.tail = rising)
        at <- if (rising) c(-2, 0) else c(0, 2)
        marks <- tibble::tibble(x = at, y = side(at), label = "99% above 0")
        m <- exceedance_labels(marks, rising, c(-2, 2.6), width)
        m <- clear_labels(
          m, tibble::tibble(x = x, y = side(x)), c(-2, 2.6), 0, width, height
        )
        w <- width - 0.6
        across <- function(v) (v + 2 + 0.23) / 5.06 * w
        up <- function(v) (v + 0.0525) / 1.155 * height
        lines <- strsplit(m$label, "\n", fixed = TRUE)
        wide <- 0.07 * vapply(lines, function(l) max(nchar(l)), numeric(1))
        high <- 0.15 * lengths(lines)
        left <- across(m$x) - m$hjust * wide
        bottom <- up(m$y) - m$vjust * high
        expect_true(all(left >= 0 & left + wide <= w))
        expect_true(all(bottom >= 0 & bottom + high <= height))
        for (i in 1:2) {
          expect_false(any(
            across(x) > left[i] & across(x) < left[i] + wide[i] &
              up(side(x)) > bottom[i] & up(side(x)) < bottom[i] + high[i]
          ))
        }
      }
    }
  }
})

test_that("dots shrink with the width of the chart", {
  skip_on_cran()
  fit <- local_example_fit()
  dot_size <- function(style) {
    plot <- autoplot(fit, type = "dots", style = style)
    points <- vapply(
      plot$layers, function(l) inherits(l$geom, "GeomPoint"), logical(1)
    )
    plot$layers[[which(points)]]$aes_params$size
  }
  expect_lt(dot_size(best_style(width = 3)), dot_size(best_style()))
})

test_that("captions name the colour the chart is drawn in", {
  skip_on_cran()
  fit <- local_example_fit()
  caption <- function(type, mode) {
    plot <- autoplot(fit, type = type, style = best_style(mode = mode))
    gsub("\n", " ", plot$labels$subtitle)
  }
  expect_match(caption("effect", "light"), "Black line")
  expect_match(caption("effect", "dark"), "White line")
  expect_match(caption("predictive", "light"), "Black ticks")
  expect_match(caption("predictive", "dark"), "White ticks")
  for (type in c("effect", "dots", "exceedance", "predictive", "groups")) {
    expect_no_match(caption(type, "dark"), "Black|black")
  }
})

test_that("every metric gets an axis, a title and a subtitle", {
  skip_on_cran()
  fit <- local_snapshot_fit()
  for (metric in c("lift_pct", "d_scale", "scale_ratio", "superiority")) {
    plot <- autoplot(fit, metric = metric)
    expect_no_error(ggplot2::ggplot_build(plot))
  }
  expect_no_error(ggplot2::ggplot_build(autoplot(fit, rope = c(-1, 1))))
  expect_error(
    autoplot(local_example_fit(), metric = "d_sd"),
    class = "best2_error_unsupported"
  )
  one <- local_kind_fit("one_group")
  for (metric in c("difference", "superiority")) {
    expect_no_error(ggplot2::ggplot_build(autoplot(one, metric = metric)))
  }
  open <- local_example_fit()
  open$rope <- NULL
  expect_no_error(ggplot2::ggplot_build(autoplot(open)))
  rates <- local_kind_fit("binomial")
  expect_no_error(
    ggplot2::ggplot_build(autoplot(rates, metric = "odds_ratio"))
  )
  counts <- local_extra_fit("exposure")
  expect_no_error(
    ggplot2::ggplot_build(autoplot(counts, metric = "rate_ratio"))
  )
  # A difference far from zero: the axis points to zero with an arrow.
  three <- local_extra_fit("three")
  expect_no_error(ggplot2::ggplot_build(autoplot(three, contrast = 2)))
  # With several comparisons the chart of the ROPE names its own.
  rope <- autoplot(three, type = "rope", contrast = 2)
  expect_match(rope$labels$subtitle, paste(
    three$contrasts$treatment[2], "minus", three$contrasts$reference[2]
  ), fixed = TRUE)
  withr::local_pdf(NULL)
  expect_invisible(plot(fit))
})

test_that("effect charts draw equal-tailed intervals and far comparisons", {
  withr::local_options(best2.interval = "eti")
  plot <- autoplot(local_snapshot_fit())
  expect_no_error(ggplot2::ggplot_build(plot))
})

test_that("prior predictive charts take every kind of prior", {
  skip_on_cran()
  fit <- local_example_fit()
  draw <- function(fit, data) {
    plot <- autoplot(fit, type = "prior_predictive", data = data)
    expect_no_error(ggplot2::ggplot_build(plot))
  }
  draw(fit, smart_drug)
  for (prior in list(
    prior_student_t(0, 1, 3),
    prior_mixture(prior_normal(0, 0.5), weight = 0.5)
  )) {
    with_prior <- fit
    with_prior$priors <- best_priors(effect = prior)
    draw(with_prior, smart_drug)
  }
  for (nu in list(prior_fixed(Inf), prior_gamma(2, 0.1))) {
    with_nu <- fit
    with_nu$priors$nu <- nu
    draw(with_nu, smart_drug)
  }
  draw(local_kind_fit("one_group"), fit_cache$data_one_group)
  draw(local_extra_fit("binned"), fit_cache$data_binned)
})

test_that("PIT and shift charts draw for other fits", {
  skip_on_cran()
  skip_if_not_installed("loo")
  pit <- function(fit, data) {
    plot <- suppressWarnings(autoplot(fit, type = "pit", data = data))
    expect_no_error(ggplot2::ggplot_build(plot))
  }
  pit(local_extra_fit("gaussian_two"), fit_cache$data_gaussian_two)
  pit(local_kind_fit("one_group"), fit_cache$data_one_group)
  big <- local_extra_fit("binned")
  big$arms$n <- c(6000L, 6000L)
  expect_error(
    autoplot(big, type = "pit", data = fit_cache$data_binned),
    class = "best2_error_unsupported"
  )
  small <- local_extra_fit("gaussian_two")
  small$arms$n <- c(20L, 20L)
  shift <- autoplot(small, type = "shift", data = fit_cache$data_gaussian_two)
  expect_no_error(ggplot2::ggplot_build(shift))
  binned <- autoplot(local_extra_fit("binned"), type = "shift")
  expect_no_error(ggplot2::ggplot_build(binned))
})

test_that("Kruschke's style draws one group, normal tails and other metrics", {
  skip_on_cran()
  build <- function(...) {
    expect_no_error(ggplot2::ggplot_build(autoplot(..., style = "kruschke")))
  }
  build(local_kind_fit("one_group"))
  build(local_snapshot_fit(), metric = "scale_ratio")
  gaussian <- local_extra_fit("gaussian_two")
  build(gaussian, type = "overview")
  bare <- gaussian
  bare["sample"] <- list(NULL)
  build(bare, type = "overview")
})

test_that("plan charts need looks and draw one-sided rules", {
  one <- best_plan(y, g, reference = "a", rope = 0.1, n = 100)
  expect_error(autoplot(one), class = "best2_error_unsupported")
  sided <- best_plan(y, g,
    reference = "a", rope = 0.1, n = 100,
    looks = best_looks(3, sided = "one")
  )
  expect_no_error(ggplot2::ggplot_build(autoplot(sided)))
})

test_that("the adjustment chart draws without a ROPE", {
  fit <- local_kind_fit("covariates")
  expect_no_error(ggplot2::ggplot_build(autoplot(fit, type = "adjustment")))
  fit$rope <- NULL
  expect_no_error(ggplot2::ggplot_build(autoplot(fit, type = "adjustment")))
  expect_error(
    autoplot(local_example_fit(), type = "adjustment"),
    class = "best2_error_unsupported"
  )
})

test_that("arm charts draw lower-is-better fits, means and many points", {
  skip_on_cran()
  three <- local_extra_fit("three")
  three$better <- "lower"
  expect_no_error(ggplot2::ggplot_build(autoplot(three, type = "arms")))
  means <- local_extra_fit("mean_two")
  expect_no_error(ggplot2::ggplot_build(autoplot(means, type = "arms")))
  long <- local_extra_fit("binned")
  expect_no_error(ggplot2::ggplot_build(autoplot(long, type = "groups")))
  narrow <- autoplot(local_snapshot_fit(),
    type = "overview", style = best_style(width = 6)
  )
  expect_no_error(ggplot2::ggplot_build(narrow))
})

test_that("two exceedance marks at the same height share one text", {
  marks <- data.frame(x = c(0, 5), y = c(0.9995, 0.9991))
  expect_equal(exceedance_texts(marks, "above"), c(">99% above 0 and 5", ""))
  marks$y <- c(0.99, 0.6)
  expect_equal(
    exceedance_texts(marks, "above"), c("99% above 0", "60% above 5")
  )
})

test_that("the axes of the charts have no exponents", {
  fit <- new_test_fit(
    difference = rnorm(400, 1.3e5, 1e4), mu = 3e5, sigma = c(1e5, 1e5),
    n_draws = 400
  )
  for (type in c("effect", "exceedance")) {
    built <- ggplot2::ggplot_build(autoplot(fit, type = type))
    labels <- built$layout$panel_params[[1]]$x$get_labels()
    expect_no_match(labels[!is.na(labels)], "e+", fixed = TRUE)
  }
})
