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
#' @importFrom rstan sampling
#' @importFrom rstantools rstan_config
#' @useDynLib best2, .registration = TRUE
## usethis namespace: end
NULL

# Computed variable of ggplot2::after_stat(), not a global object.
utils::globalVariables("density")
