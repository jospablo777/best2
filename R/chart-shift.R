# Shift: the difference between the arms at each decile of the data, next to
# the difference the model implies (Rousselet et al., 2017). The t model
# implies (mu_t - mu_r) + (sigma_t - sigma_r) * qt(p, nu), so a curved
# empirical line outside the band shows a difference in shape the model can't
# represent.
#
# Deciles come from Harrell-Davis estimates with percentile bootstrap (Efron,
# 1979) intervals, which allow ties (Rousselet et al., 2017, pp. 10, 23). Above
# 5,000 rows per arm, or without data, sample quantiles with order-statistic
# intervals replace them. Deciles 1 and 9 are dropped below 30 rows per arm.

harrell_davis_weights <- function(n, probs) {
  i <- seq_len(n)
  t(vapply(probs, function(p) {
    a <- p * (n + 1)
    b <- (1 - p) * (n + 1)
    stats::pbeta(i / n, a, b) - stats::pbeta((i - 1) / n, a, b)
  }, numeric(n)))
}

shift_harrell_davis <- function(treatment, reference, probs, n_boot = 200) {
  w_t <- harrell_davis_weights(length(treatment), probs)
  w_r <- harrell_davis_weights(length(reference), probs)
  estimate <- function(t, r) {
    as.vector(w_t %*% sort(t)) - as.vector(w_r %*% sort(r))
  }
  boot <- with_package_seed(8, vapply(seq_len(n_boot), function(b) {
    estimate(
      sample(treatment, replace = TRUE),
      sample(reference, replace = TRUE)
    )
  }, numeric(length(probs))))
  boot <- matrix(boot, nrow = length(probs))
  difference <- estimate(treatment, reference)
  # Simultaneous band: the 95th percentile over bootstrap draws of the
  # largest standardized gap across the deciles (the sup-t band of Montiel
  # Olea & Plagborg-Moller, 2019).
  se <- apply(boot, 1, stats::sd)
  se[se == 0] <- min(se[se > 0], 1)
  worst <- apply(abs(boot - difference) / se, 2, max)
  critical <- stats::quantile(worst, 0.95, names = FALSE)
  tibble::tibble(
    prob = probs,
    x = as.vector(w_r %*% sort(reference)),
    difference = difference,
    lower = apply(boot, 1, stats::quantile, 0.025, names = FALSE),
    upper = apply(boot, 1, stats::quantile, 0.975, names = FALSE),
    band_lower = difference - critical * se,
    band_upper = difference + critical * se
  )
}

# Quantile and the standard error read from its 95% order-statistic interval,
# from a quantile function over probabilities.
order_statistic <- function(quantile_at, n, probs) {
  lower <- stats::qbinom(0.025, n, probs) / n
  upper <- pmin(stats::qbinom(0.975, n, probs) + 1, n) / n
  list(
    value = quantile_at(probs),
    se = (quantile_at(upper) - quantile_at(lower)) / (2 * stats::qnorm(0.975))
  )
}

shift_order_statistics <- function(quantile_t, quantile_r, n_t, n_r, probs) {
  t <- order_statistic(quantile_t, n_t, probs)
  r <- order_statistic(quantile_r, n_r, probs)
  difference <- t$value - r$value
  se <- sqrt(t$se^2 + r$se^2)
  half <- stats::qnorm(0.975) * se
  # Simultaneous band by Bonferroni over the deciles.
  band <- stats::qnorm(1 - 0.025 / length(probs)) * se
  tibble::tibble(
    prob = probs, x = r$value, difference = difference,
    lower = difference - half, upper = difference + half,
    band_lower = difference - band, band_upper = difference + band
  )
}

compute_shift <- function(ctx) {
  fit <- ctx$fit
  k <- ctx$contrast
  arms <- fit$arms
  names <- variable_names(nrow(arms))
  n <- arms$n[c(k + 1, 1)]
  probs <- if (min(n) < 30) 2:8 / 10 else 1:9 / 10
  method <- "harrell_davis"
  empirical <- if (!is.null(ctx$data) && max(n) <= 5000) {
    values <- observed_values(fit, ctx$data)
    shift_harrell_davis(
      values$value[values$arm == arms$name[k + 1]],
      values$value[values$arm == arms$name[1]],
      probs
    )
  } else {
    method <- "order_statistics"
    quantile_of <- if (is.null(ctx$data)) {
      function(a) {
        q <- fit$quantiles[fit$quantiles$arm == a, ]
        function(p) stats::approx(q$prob, q$value, xout = p, ties = "ordered")$y
      }
    } else {
      values <- observed_values(fit, ctx$data)
      function(a) {
        v <- values$value[values$arm == a]
        function(p) stats::quantile(v, p, names = FALSE, type = 7)
      }
    }
    shift_order_statistics(
      quantile_of(arms$name[k + 1]), quantile_of(arms$name[1]),
      n[1], n[2], probs
    )
  }
  draws <- fit$draws
  rows <- round(seq(1, posterior::ndraws(draws), length.out = 1000))
  mu_t <- draws[[names$mu[k + 1]]][rows]
  mu_r <- draws[[names$mu[1]]][rows]
  sigma_t <- draws[[names$sigma[k + 1]]][rows]
  sigma_r <- draws[[names$sigma[1]]][rows]
  nu <- draws$nu[rows]
  model <- vapply(probs, function(p) {
    z <- ifelse(is.infinite(nu), stats::qnorm(p), stats::qt(p, pmax(nu, 1)))
    stats::quantile((mu_t - mu_r) + (sigma_t - sigma_r) * z,
      c(0.025, 0.5, 0.975),
      names = FALSE
    )
  }, numeric(3))
  empirical$model_lower <- model[1, ]
  empirical$model <- model[2, ]
  empirical$model_upper <- model[3, ]
  # A decile departs from the model when the gap exceeds the combined
  # uncertainty, at a level split over the deciles (Bonferroni).
  z95 <- stats::qnorm(0.975)
  se_data <- (empirical$upper - empirical$lower) / (2 * z95)
  se_model <- (empirical$model_upper - empirical$model_lower) / (2 * z95)
  se <- sqrt(se_data^2 + se_model^2)
  empirical$disagree <- abs(empirical$difference - empirical$model) >
    stats::qnorm(1 - 0.025 / length(probs)) * se
  list(table = empirical, method = method)
}

draw_shift <- function(ctx) {
  if (length(ctx$fit$names$covariates) > 0) {
    best2_abort(
      c(
        "Chart {.val shift} compares the outcome distributions of the arms,
         which a fit with covariates doesn't describe.",
        "i" = "Fit the same data without {.arg covariates} to draw it."
      ),
      class = "best2_error_unsupported"
    )
  }
  data <- compute_shift(ctx)
  table <- data$table
  style <- ctx$style
  deciles <- round(10 * table$prob[table$disagree])
  deciles <- if (length(deciles) == 1) {
    paste("decile", deciles)
  } else {
    paste(
      "deciles", paste(deciles[-length(deciles)], collapse = ", "), "and",
      deciles[length(deciles)]
    )
  }
  title <- if (any(table$disagree)) {
    "The arms differ in shape as well as in center"
  } else {
    "The deciles agree with the model within their uncertainty"
  }
  subtitle <- paste0(
    "Difference between ", ctx$treatment, " and ", ctx$reference,
    " at each decile of the data (points with 95% confidence intervals) and ",
    "as the t model implies (blue band: 95% equal-tailed credible ",
    "interval). ",
    if (!is.null(ctx$rope)) {
      paste0(
        "Grey band: too small to matter (the ROPE, ",
        format_limit(ctx$rope[1]), " to ", format_limit(ctx$rope[2]), "). "
      )
    },
    if (any(table$disagree)) {
      paste0("The data depart from the model at ", deciles, ". ")
    } else {
      ""
    },
    if (data$method == "harrell_davis") {
      "Harrell-Davis deciles, bootstrap intervals."
    } else {
      "Sample deciles, order-statistic intervals."
    }
  )
  plot <- ggplot2::ggplot(table, ggplot2::aes(x = .data$x))
  if (!is.null(ctx$rope)) {
    plot <- plot + ggplot2::annotate(
      "rect",
      xmin = -Inf, xmax = Inf, ymin = ctx$rope[1], ymax = ctx$rope[2],
      fill = style$rope, alpha = 0.15
    )
  }
  plot +
    ggplot2::geom_hline(yintercept = 0, color = style$muted, linewidth = 0.4) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = .data$model_lower, ymax = .data$model_upper),
      fill = style$treatment, alpha = 0.18
    ) +
    ggplot2::geom_line(ggplot2::aes(y = .data$model),
      color = style$treatment,
      linewidth = 0.8
    ) +
    ggplot2::geom_linerange(
      ggplot2::aes(ymin = .data$lower, ymax = .data$upper),
      color = style$ink, linewidth = 0.7
    ) +
    ggplot2::geom_point(ggplot2::aes(y = .data$difference),
      shape = 21, size = 2.6, fill = style$paper,
      color = style$ink, stroke = 1
    ) +
    ggplot2::scale_x_continuous(labels = axis_number) +
    ggplot2::scale_y_continuous(labels = axis_number) +
    ggplot2::labs(
      title = title,
      subtitle = wrap_text(subtitle),
      x = paste("Deciles of", ctx$outcome, "in", ctx$reference),
      y = paste0("Difference (", ctx$treatment, " minus ", ctx$reference, ")"),
      alt = paste(
        "Difference between", ctx$treatment, "and", ctx$reference, "at",
        nrow(table), "deciles, with the difference the t model implies.",
        title
      )
    ) +
    theme_best(style)
}

# References ----------------------------------------------------------------
#
# Efron, B. (1979). Bootstrap methods: Another look at the jackknife. The
# Annals of Statistics, 7(1), 1-26. https://doi.org/10.1214/aos/1176344552
#
# Montiel Olea, J. L., & Plagborg-Moller, M. (2019). Simultaneous confidence
# bands: Theory, implementation, and an application to SVARs. Journal of
# Applied Econometrics, 34(1), 1-17. https://doi.org/10.1002/jae.2656
#
# Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond differences
# in means: Robust graphical methods to compare two groups in neuroscience.
# European Journal of Neuroscience, 46(2), 1738-1748.
# https://doi.org/10.1111/ejn.13610
