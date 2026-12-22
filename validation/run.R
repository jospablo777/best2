# Runs the studies and writes down what produced each result.
#
#   Rscript validation/run.R stress.R 500   one study, with its arguments
#   Rscript validation/run.R --all          every study of validation/studies.csv
#   Rscript validation/run.R --stale        the studies that --all would run
#   Rscript validation/run.R --check sbc.R  run again and compare, store nothing
#   Rscript validation/run.R --try sbc.R    run 24 experiments, store nothing
#
# A run adds one row to validation/manifest.csv for every file it writes in
# inst/validation/: the command, the commit of the code, the date, the minutes,
# the versions of R, rstan and Stan, the system, the cores and the MD5 sum of
# the file. tests/testthat/test-validation.R checks that every result has one
# row, that its MD5 sum matches, and that no file it depends on has a newer
# commit.
#
# Each script names the files it depends on in lines that start with
# "# Depends:". The runner adds the script itself and validation/ademp.R when
# the script sources it. The code has to be in a commit, or the run could not be
# repeated. --all skips the results that are up to date, so it can be stopped
# and started again. See validation/README.md.

arguments <- commandArgs(trailingOnly = TRUE)
manifest <- "validation/manifest.csv"
folder <- "inst/validation"
source("validation/depends.R")

result_files <- function() {
  list.files(folder, "\\.csv$", full.names = TRUE)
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

# Are the results of `command` those of the code we have now?
is_current <- function(command, script) {
  old <- read_manifest()
  if (is.null(old)) {
    return(FALSE)
  }
  rows <- old[old$command == command, ]
  nrow(rows) > 0 && all(file.exists(rows$result)) &&
    all(vapply(rows$commit, function(commit) {
      length(newer_files(depends_on(script), commit)) == 0
    }, logical(1)))
}

# Files that the header of a script names after "# Results:".
named_results <- function(script) {
  lines <- readLines(script)
  header <- lines[seq_len(which(!startsWith(lines, "#"))[1] - 1)]
  header <- header[cumsum(startsWith(header, "# Results:")) > 0]
  files <- regmatches(header, gregexpr("inst/validation/[a-z-]+\\.csv", header))
  unique(unlist(files))
}

# Runs a study. Returns the files it wrote and the minutes it took.
run_study <- function(study, options) {
  script <- file.path("validation", study)
  stopifnot(file.exists(script))
  dirty <- git("status", "--porcelain", depends_on(script))
  if (length(dirty) > 0 && !nzchar(Sys.getenv("BEST2_TRY"))) {
    stop(
      "Commit these first, so the run can be repeated:\n",
      paste(dirty, collapse = "\n")
    )
  }
  # A study wrote the files whose time changed. Comparing with the start of the
  # run takes the files of a fresh checkout for its own.
  before <- file.mtime(result_files())
  names(before) <- result_files()
  started <- Sys.time()
  status <- system2("Rscript", c(script, shQuote(options)))
  if (status != 0) {
    stop("The study ", study, " failed.")
  }
  files <- result_files()
  old <- before[files]
  files <- files[is.na(old) | file.mtime(files) != old]
  if (length(files) == 0) {
    stop("The study ", study, " wrote no result.")
  }
  # validation/large-samples-best.R keeps its runs of BEST and adds only those
  # that are missing. A file that was complete already belongs to the run too,
  # so it is recorded again with the commit of this run.
  kept <- setdiff(intersect(named_results(script), result_files()), files)
  files <- c(files, kept)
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
  on.exit({
    file.copy(copies, stored, overwrite = TRUE, copy.date = TRUE)
    unlink(setdiff(result_files(), stored))
  })
  files <- run_study(study, options)$files
  # A trial says only whether the study works.
  if (nzchar(Sys.getenv("BEST2_TRY"))) {
    message("It works: ", toString(basename(files)))
    return(invisible())
  }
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

if (arguments[1] %in% c("--all", "--stale")) {
  studies <- utils::read.csv("validation/studies.csv", colClasses = "character")
  for (i in seq_len(nrow(studies))) {
    options <- split_options(studies$arguments[i])
    script <- file.path("validation", studies$study[i])
    command <- trimws(paste(c("Rscript", script, options), collapse = " "))
    if (is_current(command, script)) {
      message("Up to date: ", command)
      next
    }
    if (arguments[1] == "--stale") {
      message("Stale: ", command)
      next
    }
    message(format(Sys.time(), "%H:%M "), command)
    # A study that fails leaves no row, and the others still run.
    tryCatch(
      record(studies$study[i], options),
      error = function(e) message(conditionMessage(e))
    )
  }
} else if (identical(arguments[1], "--try")) {
  Sys.setenv(BEST2_TRY = "24")
  check(arguments[2], arguments[-(1:2)])
} else if (identical(arguments[1], "--check")) {
  check(arguments[2], arguments[-(1:2)])
} else {
  record(arguments[1], arguments[-1])
}
