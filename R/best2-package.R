#' @section Options:
#' Set them with [options()], in a script or in your `.Rprofile`:
#'
#' * `best2.interval`: `"hdi"` (default) or `"eti"`, the kind of interval in
#'   prints, charts and reports.
#' * `best2.style`: the style of the charts, a preset name or the result of
#'   [best_style()].
#' * `best2.progress`: `FALSE` hides the progress bars of long runs, which show
#'   only in a live console.
#' * `best2.font`: the font family of the charts.
#' * `best2.quiet`: `TRUE` silences the messages of the package. Warnings and
#'   errors stay, and [best_notes()] still has the messages of a fit.
#' * `best2.peeking`: `FALSE` turns off the warning of [best_decide()] when an
#'   experiment is decided again with more rows.
#'
#' The prints, reports and charts follow the decimal mark of R. After
#' `options(OutDec = ",")` an interval reads `[-0,4; 3,4]`.
#'
#' @section Platforms:
#' best2 runs on Linux, macOS and Windows, and R CMD check runs on all three
#' (Linux on x86-64 and ARM64) on every change. Installing it from source
#' compiles its Stan models, which needs a C++ compiler and GNU make (Rtools
#' on Windows, the Xcode command line tools on macOS) and up to about 5 GB of
#' memory.
#'
#' webR runs R in a web browser and has no rstan, the package that fits our
#' models. best2 loads there, and the functions that need no fit work, such as
#' [best_design()] and [best_ratio()]. [best_fit()] and all that calls it end in
#' an error that says so.
#'
#' @references
#' Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
#' *Journal of Experimental Psychology: General, 142*(2), 573-603.
#' \doi{10.1037/a0029146}
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @import methods
#' @import Rcpp
#' @importFrom generics glance
#' @importFrom generics tidy
#' @importFrom ggplot2 autoplot
#' @importFrom posterior as_draws_df
#' @importFrom RcppParallel RcppParallelLibs
#' @importFrom rlang %||%
#' @importFrom rlang .data
#' @importFrom rstantools rstan_config
#' @useDynLib best2, .registration = TRUE
## usethis namespace: end
NULL

# Computed variable of ggplot2::after_stat(), not a global object.
utils::globalVariables("density")
