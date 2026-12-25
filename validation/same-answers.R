# Do two versions of best2 give the same answers?
#
# Fits data of every kind with both versions and the same seeds, and compares
# everything that a study reads: the draws, the refusals, the classes of the
# warnings, the effects, the decisions, the checks and the assumptions. It takes
# the place of running the studies again when a release is meant to change texts
# and warnings and no number. The changes accepted this way are in
# validation/accepted-changes.csv.
#
#   Rscript validation/same-answers.R <library of old> <library of new>
#
# It stores nothing, lists every difference, and stops when one is not among
# those of version 0.3.2, in `announced` below. Numbers that agree to five digits
# are the same: version 0.3.2 adds the scores of the rows in another order, which
# moves the estimates of skewed values by up to 2e-7 of their size, and an R-hat,
# which reads the ranks of the draws, by 2e-6. The studies of the parts that a
# version changes on purpose have to run again.

arguments <- commandArgs(trailingOnly = TRUE)

data_sets <- function() {
  set.seed(1)
  two <- function(n, y) data.frame(g = rep(c("a", "b"), each = n), y = y)
  shift <- function(n, by) rep(c(0, by), each = n)
  sets <- list()
  shapes <- list(
    normal = stats::rnorm, t3 = function(n) stats::rt(n, 3),
    lognormal = stats::rlnorm, rounded = function(n) round(stats::rnorm(n), 1),
    outliers = function(n) stats::rnorm(n) + 10 * stats::rbinom(n, 1, 0.05)
  )
  for (shape in names(shapes)) {
    for (n in c(3, 10, 60, 3000)) {
      y <- shapes[[shape]](2 * n) + shift(n, 0.4)
      sets[[paste(shape, n)]] <- list(data = two(n, y))
    }
  }
  adjusted <- two(80, 0)
  adjusted$x <- stats::rnorm(160)
  adjusted$y <- adjusted$x * rep(1:2, each = 80) + stats::rnorm(160)
  pairs <- two(25, stats::rnorm(50) + rep(stats::rnorm(25, 0, 2), 2))
  pairs$id <- rep(1:25, 2)
  arms <- data.frame(g = rep(letters[1:4], each = 40), y = stats::rnorm(160))
  amounts <- two(400, stats::rlnorm(800) * stats::rbinom(800, 1, 0.3))
  counts <- two(200, stats::rnbinom(400, mu = 3, size = 2))
  rates <- two(300, stats::rbinom(600, 1, rep(c(0.1, 0.15), each = 300)))
  times <- two(150, stats::rexp(300, 0.05))
  times$event <- stats::rbinom(300, 1, 0.8)
  own <- function(sd) list(effect = c(0, sd))
  c(sets, list(
    covariate = list(data = adjusted, covariates = quote(x)),
    pairs = list(data = pairs, pair = quote(id)),
    arms = list(data = arms),
    stars = list(data = two(50, sample(1:5, 100, TRUE))),
    classic = list(data = two(30, stats::rnorm(60)), preset = "classic"),
    own_wide = list(data = two(30, stats::rnorm(60)), own = 5),
    own_right = list(data = two(30, stats::rnorm(60)), own = 0.5),
    own_wrong = list(data = two(30, stats::rnorm(60) + shift(30, 9)), own = 1),
    means = list(data = amounts, family = "mean"),
    hurdle = list(data = amounts, family = "hurdle"),
    refused = list(data = amounts),
    counts = list(data = counts, family = "count"),
    rates = list(data = rates, family = "binomial"),
    times = list(
      data = times, family = "survival", event = quote(event), horizon = 20
    ),
    one = list(data = data.frame(y = stats::rnorm(20, 3)), one = TRUE)
  ))
}

# Everything that a study could read of one data set.
answer <- function(set) {
  said <- character()
  collect <- function(expr) {
    withCallingHandlers(
      tryCatch(expr, error = function(e) {
        list(error = grep("^best2_", class(e), value = TRUE)[1])
      }),
      warning = function(w) {
        said <<- c(said, class(w)[1])
        invokeRestart("muffleWarning")
      },
      message = function(m) {
        said <<- c(said, class(m)[1])
        invokeRestart("muffleMessage")
      }
    )
  }
  call <- list(
    data = set$data, outcome = quote(y), rope = 0.1, seed = 1,
    sampler = best2::best_sampler(cores = 1)
  )
  if (is.null(set$one)) {
    call <- c(call, list(group = quote(g), reference = "a"))
  }
  named <- c("family", "covariates", "pair", "event", "horizon")
  call <- c(call, set[intersect(named, names(set))])
  if (!is.null(set$own)) {
    call$priors <- best2::best_priors(effect = best2::prior_normal(0, set$own))
  } else if (!is.null(set$preset)) {
    call$priors <- best2::best_priors(set$preset)
  }
  fit <- collect(do.call(best2::best_fit, call))
  if (!inherits(fit, "best2_fit")) {
    return(list(refusal = fit$error, `warnings of the fit` = said))
  }
  of_fit <- said
  table <- function(x, drop = character()) {
    x <- as.list(unclass(as.data.frame(x)))
    x[setdiff(names(x), drop)]
  }
  # The texts go apart: no study reads them.
  texts <- c("statement", "detail", "fix", "see", "source")
  decision <- table(collect(best2::best_decide(fit)))
  checks <- table(collect(best2::best_check(fit, set$data)))
  assumptions <- table(collect(best2::best_assumptions(fit)))
  words <- function(x) x[intersect(names(x), texts)]
  results <- function(x) x[setdiff(names(x), texts)]
  pick <- function(x, rows) lapply(x, `[`, rows)
  changed <- checks$check %in% changed_checks
  zeros <- grepl("^Zeros|horizon|hazard", assumptions$assumption)
  list(
    draws = as.list(unclass(fit$draws)),
    `warnings of the fit` = of_fit,
    effects = table(collect(best2::best_effects(fit))),
    decision = results(decision),
    summary = table(collect(best2::best_summarise(fit)), "best2"),
    checks = pick(results(checks), !changed),
    `changed checks` = pick(results(checks), changed),
    assumptions = pick(results(assumptions), !zeros),
    `changed assumptions` = pick(results(assumptions), zeros),
    texts = list(words(decision), words(checks), words(assumptions))
  )
}

# What version 0.3.2 announces: other rules for the zeros of counts, for the
# superiority and for the comparison with the classical answers; the row about
# the horizon of survival; the warning about a value that repeats; texts; and
# everything in the sets `own_*`, whose prior is one of the user.
changed_checks <- c("count_zeros", "superiority", "frequentist_agreement")
announced <- function(set, part, old, new) {
  if (startsWith(set, "own_")) {
    return(TRUE)
  }
  switch(part,
    `warnings of the fit` = length(setdiff(
      c(setdiff(old, new), setdiff(new, old)),
      c("best2_warning_large_mass", "best2_message_point_mass")
    )) == 0,
    `changed checks` = ,
    `changed assumptions` = ,
    texts = TRUE,
    FALSE
  )
}

# The checks whose verdict changed, for the list of differences.
verdicts <- function(old, new) {
  if (!is.list(old)) {
    return(paste0(
      " (gone: ", toString(setdiff(old, new)), "; new: ",
      toString(setdiff(new, old)), ")"
    ))
  }
  name <- if (is.null(old$check)) old$assumption else old$check
  if (is.null(name) || length(old$status) != length(new$status)) {
    return("")
  }
  other <- which(old$status != new$status)
  if (length(other) == 0) {
    return(" (the same verdicts)")
  }
  paste0(" (", paste0(name[other], ": ", old$status[other], " to ",
    new$status[other],
    collapse = "; "
  ), ")")
}

if (identical(arguments[1], "--answers")) {
  sets <- readRDS(arguments[2])
  answers <- parallel::mclapply(
    sets, answer,
    mc.cores = max(1, parallel::detectCores() - 4), mc.preschedule = FALSE
  )
  saveRDS(answers, arguments[3])
} else {
  stopifnot(length(arguments) == 2, dir.exists(arguments))
  folder <- tempfile()
  dir.create(folder)
  file <- function(name) file.path(folder, name)
  saveRDS(data_sets(), file("sets.rds"))
  run <- function(library, result) {
    path <- paste(c(library, .libPaths()), collapse = .Platform$path.sep)
    status <- withr::with_envvar(c(R_LIBS = path), system2("Rscript", c(
      "validation/same-answers.R", "--answers",
      shQuote(c(file("sets.rds"), file(result)))
    )))
    stopifnot(status == 0)
    readRDS(file(result))
  }
  old <- run(arguments[1], "old.rds")
  new <- run(arguments[2], "new.rds")
  versions <- vapply(arguments, function(library) {
    as.character(utils::packageVersion("best2", library))
  }, character(1))
  parts <- 0
  surprises <- 0
  for (set in names(old)) {
    stopifnot(is.list(old[[set]]), names(old[[set]]) == names(new[[set]]))
    for (part in names(old[[set]])) {
      parts <- parts + 1
      before <- old[[set]][[part]]
      after <- new[[set]][[part]]
      # A column that only the new version has changes no answer.
      if (length(setdiff(names(after), names(before))) > 0) {
        after <- after[names(before)]
      }
      if (!isTRUE(all.equal(before, after, tolerance = 1e-5))) {
        expected <- isTRUE(announced(set, part, before, after))
        surprises <- surprises + !expected
        cat(if (expected) "announced: " else "NOT ANNOUNCED: ", set, ", ", part,
          verdicts(before, after), "\n",
          sep = ""
        )
      }
    }
  }
  cat(
    parts, "parts of", length(old), "data sets compared between",
    versions[1], "and", versions[2], "\n"
  )
  if (surprises > 0) {
    stop(surprises, " differences that the new version doesn't announce.")
  }
}
