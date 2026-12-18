# Contributing to best2

## Set up

The development library is managed with
[rv](https://github.com/A2-ai/rv). `rproject.toml` lists the tools, and
`rv.lock` pins every version to a dated snapshot of CRAN.

``` sh
rv activate   # writes .Rprofile and rv/scripts (both ignored by git)
rv sync       # installs the locked versions into rv/library
```

Without rv, install the dependencies with pak:

``` r

pak::local_install_dev_deps()
```

## Build and test

The Stan model is compiled C++. `devtools::load_all()` compiles it
without optimisation, which makes sampling 30 to 50 times slower. Set
this before loading:

``` r

Sys.setenv(PKG_BUILD_EXTRA_FLAGS = "false")
devtools::load_all()
devtools::test()
```

After changing a file in `inst/stan/`, run
[`rstantools::rstan_config()`](https://mc-stan.org/rstantools/reference/rstan_config.html)
before rebuilding.

Before a pull request, run `devtools::check()`. It must end with 0
errors, 0 warnings and 0 notes. Format with
`styler::style_pkg(exclude_dirs = c("rv", "do_not_commit"), exclude_files = "R/stanmodels.R")`
(without the exclusions, styler rewrites files inside the rv library)
and check with
[`lintr::lint_package()`](https://lintr.r-lib.org/reference/lint.html).

## Validation studies

`validation/` holds the studies behind the documented accuracy and error
rates. They run against an installed build, for example:

``` sh
R CMD INSTALL .
Rscript validation/compression.R
```

Summaries are written to `validation/results/` and committed; caches in
`validation/cache/` are not.

## Code conventions

- Tidyverse style, native pipe, snake_case, exported functions start
  with `best_`.
- User-facing conditions go through `best2_abort()`, `best2_warn()` and
  `best2_inform()` in `R/conditions.R`, with a class registered in its
  table.
- Thresholds live in `R/defaults.R` with their sources.
- Every bug fix gets a regression test.
