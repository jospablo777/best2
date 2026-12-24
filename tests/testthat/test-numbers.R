test_that("numbers in text follow the decimal mark of the session", {
  expect_equal(brackets("-0.4", "3.4"), "[-0.4, 3.4]")
  expect_equal(commas(c(5, 12345)), c("5", "12,345"))
  expect_equal(number_text(1234.5678), "1230")
  expect_equal(number_text(0.012345, 2), "0.012")
  withr::local_options(OutDec = ",")
  expect_equal(brackets("-0,4", "3,4"), "[-0,4; 3,4]")
  expect_no_warning(sizes <- commas(c(5, 12345)))
  expect_equal(sizes, c("5", "12 345"))
  expect_equal(number_text(0.012345, 2), "0,012")
  # Four digits stay together (BIPM, 2019, sec. 5.4.4).
  expect_equal(format_number(1234.5, 1), "1234,5")
  expect_equal(format_number(12345.6, 1), "12 345,6")
  expect_equal(format_limit(1500), "1500")
})

test_that("a decimal comma leaves no warning and one reading", {
  skip_on_cran()
  withr::local_options(OutDec = ",")
  fit <- local_example_fit()
  text <- expect_no_warning(c(
    utils::capture.output(print(fit)),
    utils::capture.output(print(suppressMessages(best_decide(fit)))),
    utils::capture.output(print(best_effects(fit))),
    utils::capture.output(print(best_looks(4))),
    suppressMessages(best_report(fit)),
    autoplot(fit)$labels$title
  ))
  text <- paste(text, collapse = "\n")
  # "[-0,4, 3,4]": a comma after a number, inside brackets.
  expect_no_match(text, "\\[-?[0-9]+(,[0-9]+)?, ")
  expect_match(text, "\\[-?[0-9]+(,[0-9]+)?; ")
  # "1,000 draws".
  expect_no_match(text, "[0-9],[0-9]{3} draws")
})

test_that("a decimal comma changes no number", {
  baseline <- withr::with_seed(1, stats::rlnorm(300, 1, 0.8))
  numbers <- function() {
    list(
      rope = as.list(best_rope(baseline, cost = 0.25, margin = 0.05)[2:4]),
      aa = suppressMessages(best_aa(
        data.frame(y = baseline), y,
        method = "model", rope = 0.5, n_sims = 3, seed = 1
      ))$sims,
      dots = local_drawn_dots()
    )
  }
  local_drawn_dots <- function() {
    chart <- autoplot(local_example_fit(), type = "predictive")
    lapply(seq_along(chart$layers), function(i) ggplot2::layer_data(chart, i))
  }
  point <- numbers()
  withr::local_options(OutDec = ",")
  expect_no_warning(comma <- numbers())
  expect_false(anyNA(comma$rope$upper))
  expect_equal(comma, point)
})

test_that("every chart draws the same with a decimal comma", {
  skip_on_cran()
  fit <- local_example_fit()
  drawn <- function(type) {
    chart <- autoplot(fit, type = type, data = smart_drug)
    length(ggplot2::ggplot_build(chart)$data)
  }
  types <- c("effect", "dots", "exceedance", "groups", "centers", "rope")
  point <- vapply(types, drawn, 1)
  segments <- function() {
    chart <- autoplot(fit, type = "effect")
    layer <- which(vapply(chart$layers, function(l) {
      inherits(l$geom, "GeomSegment") && "linewidth" %in% names(l$mapping)
    }, TRUE))
    sort(ggplot2::layer_data(chart, layer)$linewidth)
  }
  widths <- segments()
  withr::local_options(OutDec = ",")
  expect_no_warning(comma <- vapply(types, drawn, 1))
  expect_equal(comma, point)
  # The three intervals were matched by the text of a number, and went away.
  expect_equal(segments(), widths)
  expect_length(widths, 3)
})

test_that("the texts of a decimal comma have no decimal point", {
  skip_on_cran()
  withr::local_options(OutDec = ",")
  three <- local_extra_fit("three")
  chosen <- local_extra_fit("chosen")
  shown <- function(x) {
    lines <- utils::capture.output(print(suppressMessages(x)))
    # Tibbles print their numbers with a point in every session.
    table <- grep("^# A tibble", lines)
    if (length(table) > 0) lines <- lines[seq_len(table[1] - 1)]
    # Pages, versions and code keep theirs.
    lines <- gsub("(p|pp|sec|Fig)[.] [0-9.]+", "", lines)
    gsub("[a-z_]+ = [0-9.]+|0[.]3[.][0-9]+|[0-9]+[.][0-9]+[.][0-9]+", "", lines)
  }
  for (fit in list(three, chosen, local_kind_fit("binomial"))) {
    text <- unlist(lapply(list(
      fit, best_decide(fit, rope = 0.25), best_check(fit),
      best_assumptions(fit), best_effects(fit), best_sensitivity(fit),
      best_bayes_factor(fit), best_diagnose(fit), best_quality(fit = fit),
      prior_summary(fit), if (nrow(fit$arms) > 2) best_rank(fit)
    ), shown))
    expect_no_match(text, "[0-9][.][0-9]")
    # A list with two readings, such as "Normal(0, 7,98)".
    expect_no_match(text, "[([]-?[0-9]+(,[0-9]+)?, -?[0-9]")
  }
  penguins <- palmer_penguins[!is.na(palmer_penguins$body_mass), ]
  classical <- shown(best_frequentist(three, penguins))
  expect_match(paste(classical, collapse = " "), "[[]-?[0-9]+; [0-9]+[]]")
  expect_no_match(classical, "[0-9][.][0-9]")
})

test_that("numbers with fixed decimals are those of sprintf()", {
  x <- c(-1.25, -0.04, 0, 0.5, 2.345, 1234.5, NA)
  expect_equal(fixed_text(x, 2), sprintf("%.2f", x))
  expect_equal(fixed_text(x, 1, sign = TRUE), sprintf("%+.1f", x))
  expect_equal(fixed_text(3L, 1), "3.0")
  expect_equal(fixed_text(numeric(), 1), character())
  expect_equal(decimal_text("below 1.01, sum 3."), "below 1.01, sum 3.")
  withr::local_options(OutDec = ",")
  expect_equal(fixed_text(x, 2), chartr(".", ",", sprintf("%.2f", x)))
  expect_equal(decimal_text("below 1.01, sum 3."), "below 1,01, sum 3.")
  expect_equal(format(prior_normal(0, 7.98)), "Normal(0; 7,98)")
  expect_equal(
    format(prior_student_t(0.5, 2, df = 4)), "Student-t(df 4; 0,5; 2)"
  )
})

# Levels, probabilities next to their limits and counted shares. Until 0.3.2
# all of them went to whole percents (issue 25).

test_that("a level is written as it was given", {
  expect_equal(
    format_level(c(0.95, 0.975, 0.995, 0.999, 0.9999, 0.05, 0.001)),
    c("95%", "97.5%", "99.5%", "99.9%", "99.99%", "5%", "0.1%")
  )
  expect_equal(format_level(c(1 / 3, 2 / 3, 10 / 11)), c(
    "33.3%", "66.7%", "90.91%"
  ))
  expect_equal(interval_label(0.975, "hdi"), "97.5% HDI")
  expect_equal(interval_label(0.995, "eti"), "99.5% ETI")
  withr::local_options(OutDec = ",")
  expect_equal(format_level(0.975), "97,5%")
})

test_that("a probability falls on its side of the limit next to it", {
  expect_equal(format_beside(0.946, 0.95), "94.6%")
  expect_equal(format_beside(0.94996, 0.95), "94.996%")
  expect_equal(format_beside(c(0.95, 0.017, 0.93), 0.95), c("95%", "2%", "93%"))
  expect_equal(format_beside(0.796, 0.8), "79.6%")
  # Beyond 1% and 99%, "<1%" is of no use when the limit is there too.
  expect_equal(format_beside(c(0.9967, 0.004), 0.995), c("99.7%", "<1%"))
  expect_equal(format_beside(c(0.0004, 0.0009), 0.001), c("<0.1%", "0.09%"))
  # On a grid, the text never contradicts the comparison.
  p <- seq(0.001, 0.999, by = 0.0007)
  for (limit in c(0.05, 0.8, 0.9, 0.95, 0.975, 10 / 11)) {
    text <- format_beside(p, limit)
    exact <- !grepl("[<>]", text)
    shown <- as.numeric(sub("%", "", text[exact], fixed = TRUE)) / 100
    expect_equal(sign(round(shown - limit, 9)), sign(p[exact] - limit))
  }
})

test_that("shares that were counted can be 0% and 100%", {
  expect_equal(
    format_share(c(0, 0.004, 0.5, 0.998, 1)),
    c("0%", "<1%", "50%", ">99%", "100%")
  )
  expect_equal(format_share(c(0, 0.046, 1), 0.05), c("0%", "4.6%", "100%"))
})

test_that("a probability on the scale from 0 to 1 never reaches the ends", {
  expect_equal(
    format_unit(c(9.3e-40, 0.0893, 0.5, 0.99996, 1)),
    c("<0.001", "0.0893", "0.5", ">0.999", ">0.999")
  )
})
