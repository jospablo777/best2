# Are the decisions of two versions of best2 the same?
#
# Fits models of every kind and makes posteriors around the limits of the ROPE,
# then calls best_decide() on the same fits with both versions, with the arguments
# that both have, and compares the values, the decisions and the classes of the
# messages and warnings. The texts, which no study reads, are counted apart. It
# takes the place of running the studies again when a change of R/decide.R adds
# something and is meant to leave the rest as it was. The changes accepted this
# way are in validation/accepted-changes.csv.
#
#   Rscript validation/same-decisions.R <library of old> <library of new>
#
# It stores nothing, and stops when a decision differs.

arguments <- commandArgs(trailingOnly = TRUE)

quiet <- function(expr) suppressWarnings(suppressMessages(expr))

make_fits <- function() {
  set.seed(1)
  arms <- function(n, k = 2) rep(letters[seq_len(k)], each = n)
  three <- data.frame(
    g = arms(60, 3), y = stats::rnorm(180, rep(c(0, 0.3, 0.8), each = 60)),
    x = stats::rnorm(180)
  )
  rates <- data.frame(
    g = arms(2000), y = stats::rbinom(4000, 1, rep(c(0.05, 0.065), each = 2000))
  )
  counts <- data.frame(
    g = arms(500), y = stats::rpois(1000, rep(c(2, 2.3), each = 500))
  )
  large <- data.frame(
    g = arms(1e5), y = stats::rnorm(2e5, rep(c(0, 0.11), each = 1e5))
  )
  fit <- function(data, ...) {
    quiet(best2::best_fit(data, y, g, reference = "a", seed = 1, ...))
  }
  fits <- list(
    drug = quiet(
      best2::best_fit(best2::smart_drug, iq, group, rope = 0.5, seed = 1)
    ),
    three = fit(three, rope = 0.2),
    covariate = fit(three, covariates = x, rope = 0.2),
    rates = fit(rates, family = "binomial", rope = 0.005),
    counts = fit(counts, family = "count", rope = 0.1),
    large = fit(large, rope = 0.1),
    checkout = quiet(best2::best_fit(best2::checkout, minutes, arm,
      reference = "old", rope = 0.25, better = "lower", seed = 1
    )),
    one = quiet(best2::best_fit(data.frame(y = stats::rnorm(20, 1)), y,
      reference = 0, rope = 0.3, seed = 1
    ))
  )
  fits$broken <- fits$drug
  fits$broken$srm_p <- 1e-6
  for (mean in c(-2, -0.6, -0.5, -0.1, 0, 0.3, 0.5, 0.55, 1, 3)) {
    for (sd in c(0.01, 0.1, 0.3, 1)) {
      for (better in c("higher", "lower")) {
        made <- fits$drug
        made$draws$difference <- stats::qnorm(
          sample(stats::ppoints(4000)), mean, sd
        )
        made$better <- better
        fits[[paste(mean, sd, better)]] <- made
      }
    }
  }
  fits
}

decide_all <- function(fits) {
  options(best2.peeking = FALSE)
  settings <- list(
    default = list(), hdi = list(rule = "hdi_rope"),
    threshold = list(threshold = 0.8), costs = list(cost_ratio = c(19, 4)),
    wide = list(rope = c(-0.1, 1)), srm = list(ignore_srm = TRUE),
    planned = list(planned_n = 1e6)
  )
  shared <- c(
    "contrast", "rule", "rope_lower", "rope_upper", "p_lower", "p_inside",
    "p_higher", "decision", "loss_treatment", "loss_reference", "skeptical"
  )
  out <- list()
  for (fit in names(fits)) {
    for (setting in names(settings)) {
      said <- character()
      kinds <- character()
      keep <- function(condition, restart) {
        said <<- c(said, conditionMessage(condition))
        kinds <<- c(kinds, class(condition)[1])
        invokeRestart(restart)
      }
      decision <- withCallingHandlers(
        tryCatch(
          do.call(best2::best_decide, c(fits[fit], settings[[setting]]) |>
            unname_first()),
          error = conditionMessage
        ),
        message = function(m) keep(m, "muffleMessage"),
        warning = function(w) keep(w, "muffleWarning")
      )
      if (is.data.frame(decision)) {
        said <- c(said, decision$statement)
        decision <- as.list(unclass(decision))[shared]
      }
      out[[paste(fit, setting, sep = ", ")]] <- list(
        result = list(decision, kinds), text = said
      )
    }
  }
  out
}

# The fit goes by position; the settings, by name.
unname_first <- function(arguments) {
  names(arguments)[1] <- ""
  arguments
}

if (identical(arguments[1], "--fits")) {
  saveRDS(make_fits(), arguments[2])
} else if (identical(arguments[1], "--decide")) {
  saveRDS(decide_all(readRDS(arguments[2])), arguments[3])
} else {
  stopifnot(length(arguments) == 2, dir.exists(arguments))
  script <- "validation/same-decisions.R"
  folder <- tempfile()
  dir.create(folder)
  run <- function(library, ...) {
    path <- paste(c(library, .libPaths()), collapse = .Platform$path.sep)
    status <- withr::with_envvar(
      c(R_LIBS = path), system2("Rscript", c(script, shQuote(c(...))))
    )
    stopifnot(status == 0)
  }
  file <- function(name) file.path(folder, name)
  run(arguments[1], "--fits", file("fits.rds"))
  run(arguments[1], "--decide", file("fits.rds"), file("old.rds"))
  run(arguments[2], "--decide", file("fits.rds"), file("new.rds"))
  old <- readRDS(file("old.rds"))
  new <- readRDS(file("new.rds"))
  part <- function(x, name) lapply(x, `[[`, name)
  same <- mapply(identical, part(old, "result"), part(new, "result"))
  words <- mapply(identical, part(old, "text"), part(new, "text"))
  versions <- vapply(arguments, function(library) {
    as.character(utils::packageVersion("best2", library))
  }, character(1))
  message(
    sum(same), " of ", length(same), " decisions of ",
    paste(versions, collapse = " and "), " are the same, and ", sum(words),
    " of their texts."
  )
  if (!all(same)) stop("They differ in: ", toString(names(which(!same))))
}
