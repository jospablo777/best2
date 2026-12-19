`%||%` <- function(x, y) if (is.null(x)) y else x

# What a result depends on, and whether any of it changed since the result was
# computed. Used by validation/run.R and tests/testthat/test-validation.R.

# Names that stand for the files behind a fit of one family, so the scripts
# don't repeat them.
dependency_groups <- list(
  # The Student-t and normal models: best_fit() with "student" and "mean".
  fit = c(
    "R/defaults.R", "R/priors.R", "R/prior-elicit.R", "R/fit.R", "R/stan.R",
    "R/sampler.R", "R/compress.R", "R/validate.R", "R/center-spread.R",
    "R/mean-shape.R", "R/effects.R", "inst/stan"
  ),
  binomial = "R/family-binomial.R",
  count = "R/family-count.R",
  lognormal = "R/family-lognormal.R",
  survival = "R/family-survival.R",
  shrink = c("R/shrink.R", "R/npmle.R", "R/ebci.R", "R/pool-se.R")
)

# Files and folders named in the "# Depends:" lines of a script, with the script
# itself and validation/ademp.R when it is sourced.
depends_on <- function(script) {
  lines <- readLines(script)
  named <- sub("^# Depends: *", "", grep("^# Depends:", lines, value = TRUE))
  named <- unlist(strsplit(named, "[ ,]+"))
  if (length(named) == 0) {
    stop(script, " has no line \"# Depends:\".")
  }
  named <- unlist(lapply(named, function(name) {
    dependency_groups[[name]] %||% name
  }))
  missing <- named[!file.exists(named)]
  if (length(missing) > 0) {
    stop(script, " depends on files that do not exist: ", toString(missing))
  }
  shared <- "validation/ademp.R"
  c(named, script, if (any(grepl(shared, lines, fixed = TRUE))) shared)
}

# Time of the last commit that touched `paths`, or of `commit`.
commit_time <- function(paths = NULL, commit = NULL) {
  arguments <- c("log", "-1", "--format=%ct", commit)
  if (!is.null(paths)) arguments <- c(arguments, "--", paths)
  as.numeric(suppressWarnings(
    system2("git", arguments, stdout = TRUE, stderr = FALSE)
  ))
}

# Time of the commit that wrote each row of a CSV file without line breaks inside
# its fields. Rows that are not committed have the present time.
row_times <- function(path) {
  blame <- system2("git", c("blame", "--line-porcelain", path), stdout = TRUE)
  times <- grep("^committer-time ", blame, value = TRUE, useBytes = TRUE)
  as.numeric(sub("^committer-time ", "", times))[-1]
}

# Paths with a commit newer than `commit`.
newer_files <- function(paths, commit) {
  limit <- commit_time(commit = commit)
  if (length(limit) == 0) {
    return("the commit of the result, which is not in this repository")
  }
  newer <- vapply(paths, function(path) {
    time <- commit_time(path)
    length(time) == 1 && time > limit
  }, logical(1))
  paths[newer]
}
