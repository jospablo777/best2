# The stored results of the validation studies belong to the code in the
# repository. validation/manifest.csv says what produced each one; these tests
# read it. They need the source repository: the built package has no validation/
# folder.

root <- test_path("..", "..")
skip_if(
  !file.exists(file.path(root, "validation", "manifest.csv")),
  "validation/manifest.csv is not in the built package"
)
source(file.path(root, "validation", "depends.R"), local = TRUE)
manifest <- utils::read.csv(
  file.path(root, "validation", "manifest.csv"),
  colClasses = "character"
)
results <- list.files(file.path(root, "inst", "validation"), "\\.csv$")
tolerance_file <- "inference-tolerances.csv"
script_of <- function(command) {
  regmatches(command, regexpr("validation/[^ ]+\\.R", command))
}

test_that("every stored result has one row in the manifest", {
  expect_equal(anyDuplicated(manifest$result), 0)
  expect_setequal(basename(manifest$result), results)
})

test_that("every stored result is the file that its run wrote", {
  # Git can change the ends of the lines on Windows, so they are put back.
  sums <- vapply(manifest$result, function(result) {
    copy <- withr::local_tempfile()
    lines <- readLines(file.path(root, result), encoding = "bytes")
    writeBin(charToRaw(paste0(lines, "\n", collapse = "")), copy)
    unname(tools::md5sum(copy))
  }, character(1))
  expect_equal(unname(sums), manifest$md5)
})

test_that("comments and unread defaults don't make a result old", {
  old <- c("# A size.", "f <- function(x) {", "  x + 1", "}")
  expect_true(same_code(old, c("# Another comment.", "f <- function(x) {x+1}")))
  expect_false(same_code(old, c("f <- function(x) {x + 2}")))
  defaults <- function(a, b) {
    c("defaults <- list(", paste0("  a = ", a, ","), paste0("  b = ", b), ")")
  }
  expect_true(same_code(defaults(1, 2), defaults(1, 3), read = "a"))
  expect_false(same_code(defaults(1, 2), defaults(1, 3), read = c("a", "b")))
  expect_false(same_code(
    defaults(1, 2), c(defaults(1, 3), "g <- 1"),
    read = "a"
  ))
  # A new entry changes nothing by itself.
  more <- c("defaults <- list(a = 1, b = 2, c = 3)")
  expect_true(same_code(defaults(1, 2), more, read = c("a", "b", "c")))
  expect_false(same_code(more, defaults(1, 2), read = c("a", "b", "c")))
  folder <- withr::local_tempdir()
  writeLines("y <- defaults$a + defaults$b_c", file.path(folder, "f.R"))
  expect_setequal(read_defaults(folder), c("a", "b_c"))
})

test_that("no file that a result depends on is newer than the result", {
  skip_if(Sys.which("git") == "", "git is not available")
  withr::local_dir(root)
  inside <- suppressWarnings(
    system2("git", "rev-parse", stdout = FALSE, stderr = FALSE)
  )
  skip_if(inside != 0, "not a git repository")
  shallow <- system2("git", "rev-parse --is-shallow-repository", stdout = TRUE)
  skip_if(shallow == "true", "the history of the repository is cut")
  for (i in seq_len(nrow(manifest))) {
    newer <- newer_files(
      depends_on(script_of(manifest$command[i])), manifest$commit[i]
    )
    expect_equal(newer, character(), label = paste(
      "files newer than", manifest$result[i],
      "(run: Rscript validation/run.R --all)"
    ))
  }
})

test_that("an accepted change holds for two exact versions of a file", {
  accepted <- utils::read.csv(
    file.path(root, "validation", "accepted-changes.csv"),
    colClasses = "character"
  )
  expect_true(all(nzchar(as.matrix(accepted))))
  expect_true(all(grepl("^[0-9a-f]{40}$", c(accepted$old, accepted$new))))
  expect_equal(anyDuplicated(accepted[c("file", "old", "new")]), 0)
})

test_that("a file that is new can be accepted, until it changes", {
  skip_if(Sys.which("git") == "", "git is not available")
  withr::local_dir(withr::local_tempdir())
  git <- function(...) {
    system2("git", c(
      "-c user.name=a", "-c user.email=a@example.com",
      "-c commit.gpgsign=false", ...
    ), stdout = TRUE)
  }
  commit <- function(path, code, day) {
    writeLines(code, path)
    git("add", path)
    withr::local_envvar(GIT_COMMITTER_DATE = paste0("2026-01-0", day, "T12:00"))
    git("commit -q -m x")
    git("rev-parse HEAD")
  }
  git("init -q")
  first <- commit("a.R", "f <- 1", 1)
  commit("b.R", "g <- 1", 2)
  expect_equal(unname(newer_files(c("a.R", "b.R"), first)), "b.R")
  dir.create("validation")
  utils::write.csv(data.frame(
    file = "b.R", old = strrep("0", 40), new = git("hash-object b.R")
  ), "validation/accepted-changes.csv", row.names = FALSE)
  expect_equal(unname(newer_files(c("a.R", "b.R"), first)), character())
  commit("b.R", "g <- 2", 3)
  expect_equal(unname(newer_files(c("a.R", "b.R"), first)), "b.R")
  # A folder, such as the one of the models, has its own hash.
  dir.create("models")
  second <- commit("models/a.stan", "one", 4)
  commit("models/a.stan", "two", 5)
  expect_equal(unname(newer_files("models", second)), "models")
  versions <- file_versions("models", second)
  expect_false(any(versions == strrep("0", 40)))
  utils::write.csv(
    data.frame(file = "models", t(versions)),
    "validation/accepted-changes.csv",
    row.names = FALSE
  )
  expect_equal(unname(newer_files("models", second)), character())
  commit("models/a.stan", "three", 6)
  expect_equal(unname(newer_files("models", second)), "models")
})

# The scenario of the tolerances that judge each result.
judges <- list(
  "inference.csv" = c(
    "all", "small", "wrong_model"
  ),
  "count-family.csv" = "all", "survival-family.csv" = "all",
  "effects.csv" = "all",
  "inference-functions.csv" = "functions",
  "large-coverage.csv" = "large", "large-width.csv" = "large",
  "large-bins.csv" = "large",
  "adjustment.csv" = "adjustment",
  "sbc.csv" = c("sbc", "sbc_control"), "sbc-repeat.csv" = "sbc",
  "small-samples.csv" = "small_samples", "one-group.csv" = "one_group",
  "population.csv" = "population",
  "zeros.csv" = "zeros",
  "monitoring.csv" = "monitoring", "rope.csv" = "rope",
  "stability.csv" = "stability", "multiplicity.csv" = "multiplicity",
  "dependence.csv" = "dependence", "group-sizes.csv" = "group_sizes",
  "sampler.csv" = "sampler",
  "matched-rates.csv" = c("matched", "matched_few"),
  "bias.csv" = "bias", "expected-value.csv" = "expected_value",
  "prior-conflict.csv" = "prior_conflict",
  "frequentist-agreement.csv" = "agreement",
  "frequentist-agreement-families.csv" = c("agreement", "agreement_families"),
  "count-exposure.csv" = "count_exposure",
  "prior-removed.csv" = "prior_removed",
  "large-covariates.csv" = "large_covariates",
  "time-order.csv" = "time_order", "paired-lift.csv" = "paired_lift"
)

test_that("the tolerances were written before the results they judge", {
  skip_if(Sys.which("git") == "", "git is not available")
  withr::local_dir(root)
  path <- file.path("inst", "validation", tolerance_file)
  tolerances <- utils::read.csv(path)
  written <- row_times(path)
  skip_if(length(written) != nrow(tolerances), "the history is not available")
  expect_setequal(unlist(judges), tolerances$scenario)
  # A limit changed after its result needs the old value, the new one and the
  # reason in the column `changed`.
  explained <- nzchar(tolerances$changed) & !is.na(tolerances$changed)
  for (result in names(judges)) {
    run <- manifest$commit[basename(manifest$result) == result]
    if (length(run) == 0) next
    late <- tolerances$scenario %in% judges[[result]] & !explained &
      written > commit_time(commit = run)
    expect_equal(tolerances$quantity[late], character(), label = paste(
      "tolerances written after", result
    ))
  }
})
