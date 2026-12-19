# Runs a study and writes down what produced its results.
#
#   Rscript validation/run.R stress.R 500
#
# is the same as `Rscript validation/stress.R 500`, and adds one row to
# validation/manifest.csv for every file of inst/validation/ that changed: the
# command, the commit of the code, the versions of R, best2, rstan and Stan,
# the system, the cores, the minutes it took and the MD5 sum of the file. A test
# (tests/testthat/test-inference.R) checks that every stored result is the one
# of its row, so a result can't be edited by hand or left behind.
#
# A study that was run in another way is recorded with
#
#   Rscript validation/run.R --record <commit> <minutes> <file.csv> <command>

arguments <- commandArgs(trailingOnly = TRUE)
manifest <- "validation/manifest.csv"
folder <- "inst/validation"

sums <- function() {
  files <- list.files(folder, "\\.csv$", full.names = TRUE)
  tools::md5sum(files)
}
git <- function(...) {
  system2("git", c(...), stdout = TRUE)
}
record <- function(files, command, commit, minutes, when = Sys.time()) {
  rows <- data.frame(
    result = basename(files), command = command, commit = commit,
    date = format(when, "%Y-%m-%d"), minutes = minutes,
    r = paste(R.version$major, R.version$minor, sep = "."),
    rstan = as.character(utils::packageVersion("rstan")),
    stan = rstan::stan_version(),
    system = paste(Sys.info()[["sysname"]], R.version$arch),
    cores = parallel::detectCores(),
    md5 = unname(tools::md5sum(files))
  )
  old <- if (file.exists(manifest)) {
    utils::read.csv(manifest, colClasses = "character")
  }
  all <- rbind(old[!old$result %in% rows$result, ], rows)
  all <- all[order(all$result), ]
  utils::write.csv(all, manifest, row.names = FALSE)
}

if (identical(arguments[1], "--record")) {
  record(
    file.path(folder, arguments[4]),
    paste(arguments[-(1:4)], collapse = " "), arguments[2],
    as.numeric(arguments[3])
  )
} else {
  script <- file.path("validation", arguments[1])
  stopifnot(file.exists(script))
  commit <- git("rev-parse", "--short", "HEAD")
  # Results of code that is not in a commit can't be repeated by anybody.
  dirty <- git("status", "--porcelain", "R", "inst/stan", script)
  if (length(dirty) > 0) {
    stop(
      "Commit these first, so the run can be repeated:\n",
      paste(dirty, collapse = "\n")
    )
  }
  before <- sums()
  started <- Sys.time()
  status <- system2("Rscript", c(script, shQuote(arguments[-1])))
  if (status != 0) stop("The study failed.")
  after <- sums()
  changed <- names(after)[is.na(match(names(after), names(before))) |
    after != before[names(after)]]
  # A study that gives the same file again keeps its row, with the new date.
  same <- names(after)[file.mtime(names(after)) >= started]
  files <- union(changed, same)
  if (length(files) == 0) stop("The study wrote no result.")
  record(
    files, paste("Rscript", paste(c(script, arguments[-1]), collapse = " ")),
    commit, round(as.numeric(Sys.time() - started, units = "mins"), 1)
  )
  message("Recorded: ", paste(basename(files), collapse = ", "))
}
