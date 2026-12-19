# Runs the studies and writes down what produced each result.
#
#   Rscript validation/run.R stress.R 500   one study, with its arguments
#   Rscript validation/run.R --all          every study of validation/studies.csv
#   Rscript validation/run.R --check sbc.R  run again and compare, store nothing
#
# A run adds one row to inst/validation/manifest.csv for every file it writes:
# the command, the commit of the code, the date, the minutes, the versions of R,
# rstan and Stan, the system, the cores and the MD5 sum of the file. A test
# (tests/testthat/test-inference.R) compares the sums, so a result can't be
# edited by hand or left behind.
#
# The code has to be in a commit, or the run could not be repeated. `--all`
# skips a study when neither the package nor its script changed since the commit
# of its results, so it can be stopped and started again. See
# validation/README.md.

arguments <- commandArgs(trailingOnly = TRUE)
manifest <- "inst/validation/manifest.csv"
folders <- c("inst/validation", "validation/results")

result_files <- function() {
  files <- list.files(folders, "\\.csv$", full.names = TRUE)
  setdiff(files, manifest)
}
git <- function(...) {
  system2("git", c(...), stdout = TRUE)
}
read_manifest <- function() {
  if (file.exists(manifest)) {
    utils::read.csv(manifest, colClasses = "character")
  }
}
head_commit <- git("rev-parse", "--short=10", "HEAD")
package_code <- c("R", "src", "inst/stan")

# Are the results of `command` those of the code we have now?
is_current <- function(command, script) {
  old <- read_manifest()
  commits <- unique(old$commit[old$command == command])
  length(commits) == 1 && system2(
    "git", c("diff", "--quiet", commits, "HEAD", "--", package_code, script),
    stderr = FALSE
  ) == 0
}

# Runs a study. Returns the files it wrote and the minutes it took.
run_study <- function(study, options) {
  script <- file.path("validation", study)
  stopifnot(file.exists(script))
  dirty <- git("status", "--porcelain", package_code, script)
  if (length(dirty) > 0) {
    stop(
      "Commit these first, so the run can be repeated:\n",
      paste(dirty, collapse = "\n")
    )
  }
  started <- Sys.time()
  status <- system2("Rscript", c(script, shQuote(options)))
  if (status != 0) {
    stop("The study ", study, " failed.")
  }
  files <- result_files()
  # File systems keep times with different precision: allow one second.
  files <- files[file.mtime(files) >= started - 1]
  if (length(files) == 0) {
    stop("The study ", study, " wrote no result.")
  }
  list(
    files = files,
    minutes = round(as.numeric(Sys.time() - started, units = "mins"), 1)
  )
}

record <- function(study, options) {
  run <- run_study(study, options)
  rows <- data.frame(
    result = run$files,
    command = trimws(paste(c("Rscript", file.path("validation", study), options),
      collapse = " "
    )),
    commit = head_commit, date = format(Sys.Date()), minutes = run$minutes,
    r = paste(R.version$major, R.version$minor, sep = "."),
    rstan = as.character(utils::packageVersion("rstan")),
    stan = rstan::stan_version(),
    system = paste(Sys.info()[["sysname"]], R.version$arch),
    cores = parallel::detectCores(),
    md5 = unname(tools::md5sum(run$files))
  )
  old <- read_manifest()
  all <- rbind(old[!old$result %in% rows$result, ], rows)
  utils::write.csv(all[order(all$result), ], manifest, row.names = FALSE)
  message("Recorded: ", paste(basename(run$files), collapse = ", "))
}

# Runs a study again, compares every number with the stored ones and puts the
# stored files back. Columns of seconds are left out: no run repeats them.
check <- function(study, options) {
  backup <- tempfile()
  dir.create(backup)
  stored <- result_files()
  copies <- file.path(backup, gsub("/", "_", stored))
  file.copy(stored, copies, copy.date = TRUE)
  on.exit(file.copy(copies, stored, overwrite = TRUE, copy.date = TRUE))
  files <- run_study(study, options)$files
  for (file in intersect(files, stored)) {
    read <- function(path) {
      table <- utils::read.csv(path)
      table[!grepl("second|speed|times", names(table))]
    }
    same <- all.equal(read(copies[stored == file]), read(file))
    message(
      basename(file), ": ",
      if (isTRUE(same)) "the same numbers" else paste(same, collapse = "; ")
    )
  }
}

split_options <- function(x) strsplit(trimws(x), " +")[[1]]

if (identical(arguments[1], "--all")) {
  studies <- utils::read.csv("validation/studies.csv", colClasses = "character")
  for (i in seq_len(nrow(studies))) {
    options <- split_options(studies$arguments[i])
    script <- file.path("validation", studies$study[i])
    command <- trimws(paste(c("Rscript", script, options), collapse = " "))
    if (is_current(command, script)) {
      message("Up to date: ", command)
      next
    }
    message(format(Sys.time(), "%H:%M "), command)
    # A study that fails leaves no row, and the others still run.
    tryCatch(
      record(studies$study[i], options),
      error = function(e) message(conditionMessage(e))
    )
  }
} else if (identical(arguments[1], "--check")) {
  check(arguments[2], arguments[-(1:2)])
} else {
  record(arguments[1], arguments[-1])
}
