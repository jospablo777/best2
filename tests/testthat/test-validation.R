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

test_that("the tolerances were written before the results they judge", {
  skip_if(Sys.which("git") == "", "git is not available")
  withr::local_dir(root)
  path <- file.path("inst", "validation", tolerance_file)
  tolerances <- utils::read.csv(path)
  # A limit changed after its result needs the old value, the new one and the
  # reason in the column `changed`.
  expect_true("changed" %in% names(tolerances))
  judged <- c(
    "inference.csv", "inference-functions.csv", "large-coverage.csv"
  )
  rows <- manifest[basename(manifest$result) %in% judged, ]
  explained <- any(nzchar(tolerances$changed) & !is.na(tolerances$changed))
  for (i in seq_len(nrow(rows))) {
    newer <- newer_files(path, rows$commit[i])
    if (!explained) {
      expect_equal(newer, character(), label = paste(
        "tolerances newer than", rows$result[i]
      ))
    }
  }
})
