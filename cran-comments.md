## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new release.

## Test environments

* macOS (local), R 4.6.1
* GitHub Actions: macOS, Windows and Ubuntu with R release; Ubuntu with R
  devel, oldrel-1 and 4.2
* win-builder: R devel

## Notes for the reviewers

* The package compiles a Stan model through 'rstan' and 'rstantools'.
* Examples that sample are wrapped in `\donttest{}`. Sampling in tests and
  examples uses at most 2 cores under `_R_CHECK_LIMIT_CORES_`.
