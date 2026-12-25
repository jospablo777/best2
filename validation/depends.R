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
    "R/slope-errors.R", "R/mean-shape.R", "R/effects.R", "inst/stan"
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

# Paths with a commit newer than `commit` that changed what a result can see.
# An R file whose code is the same once comments and layout are dropped did not
# change, nor did R/defaults.R when the entries that changed are read by none of
# `paths`: the sizes from which best_fit() prints a message are set from the
# results, and the results don't read them.
newer_files <- function(paths, commit) {
  limit <- commit_time(commit = commit)
  if (length(limit) == 0) {
    return("the commit of the result, which is not in this repository")
  }
  newer <- vapply(paths, function(path) {
    time <- commit_time(path)
    if (length(time) != 1 || time <= limit) {
      return(FALSE)
    }
    old <- if (grepl("[.]R$", path) && file.exists(path)) {
      suppressWarnings(system2(
        "git", c("show", paste0(commit, ":", path)),
        stdout = TRUE, stderr = FALSE
      ))
    }
    if (accepted_change(path, commit)) {
      return(FALSE)
    }
    if (is.null(old) || !is.null(attr(old, "status"))) {
      return(TRUE)
    }
    !same_code(old, readLines(path), if (path == "R/defaults.R") {
      read_defaults(setdiff(paths, path))
    })
  }, logical(1))
  paths[newer]
}

# Whether validation/accepted-changes.csv accepts the change of `path` between
# `commit` and now. A row holds for two exact versions of the file, named by the
# hashes of git, so the next change of the file ends it. A file that did not
# exist at `commit` has the hash of zeros, as in the output of git, and a folder
# has the one of its tree.
accepted_change <- function(path, commit) {
  accepted <- "validation/accepted-changes.csv"
  if (!file.exists(accepted)) {
    return(FALSE)
  }
  accepted <- utils::read.csv(accepted, colClasses = "character")
  versions <- file_versions(path, commit)
  any(
    accepted$file == path & accepted$old == versions[["old"]] &
      accepted$new == versions[["new"]]
  )
}

# The hashes of `path` at `commit` and now.
file_versions <- function(path, commit) {
  hash <- function(...) {
    found <- suppressWarnings(
      system2("git", c(...), stdout = TRUE, stderr = FALSE)
    )
    if (is.null(attr(found, "status"))) found else NA_character_
  }
  old <- hash("rev-parse", paste0(commit, ":", path))
  new <- if (dir.exists(path)) {
    hash("rev-parse", paste0("HEAD:", path))
  } else {
    hash("hash-object", path)
  }
  if (is.na(new)) {
    stop("git has no hash of ", path)
  }
  c(old = if (is.na(old)) strrep("0", 40) else old, new = new)
}

# Whether two versions of an R file have the same code. With `read`, the names
# of the entries of `defaults` that the other files use, the file is the list
# of R/defaults.R and only those entries count.
same_code <- function(old, new, read = NULL) {
  code <- function(lines) parse(text = lines, keep.source = FALSE)
  if (identical(code(old), code(new))) {
    return(TRUE)
  }
  if (is.null(read)) {
    return(FALSE)
  }
  objects <- function(lines) {
    env <- new.env(parent = baseenv())
    eval(code(lines), env)
    as.list(env)
  }
  before <- objects(old)
  after <- objects(new)
  if (!setequal(names(before), "defaults") ||
    !setequal(names(after), "defaults")) {
    return(FALSE)
  }
  # An entry that is new can only be read by code that is new too, and that code
  # is compared on its own.
  entries <- names(before$defaults)
  changed <- entries[!vapply(entries, function(name) {
    identical(before$defaults[[name]], after$defaults[[name]])
  }, logical(1))]
  !any(changed %in% read)
}

# Names of the entries of `defaults` that the files in `paths` use, folders
# included.
read_defaults <- function(paths) {
  files <- unlist(lapply(paths, function(path) {
    if (dir.exists(path)) list.files(path, recursive = TRUE, full.names = TRUE) else path
  }))
  text <- unlist(lapply(files, readLines, warn = FALSE))
  found <- regmatches(text, gregexpr("defaults[$][A-Za-z_.0-9]+", text))
  unique(sub("^defaults[$]", "", unlist(found)))
}
