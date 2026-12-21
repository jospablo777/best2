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
`styler::style_pkg(exclude_dirs = "rv", exclude_files = "R/stanmodels.R")`
(without the exclusions, styler rewrites files inside the rv library)
and check with
[`lintr::lint_package()`](https://lintr.r-lib.org/reference/lint.html).

## Validation studies

`validation/` holds the studies behind the documented accuracy and error
rates. `validation/studies.csv` lists them, and one command runs a study
and records what produced it:

``` sh
Rscript validation/run.R --stale        # the studies whose code changed
Rscript validation/run.R sbc.R 1000     # one study, with its arguments
Rscript validation/run.R --try sbc.R    # 24 experiments, stores nothing
```

Results go to `inst/validation/`, and `validation/manifest.csv` keeps
the commit, the versions and the MD5 sum of each one. The runner asks
for a clean commit. A test fails when a file that a study depends on is
newer than its result.

Limits are in `validation/inference-tolerances.R`. Commit a new limit
before the run that it judges, and give the reason of a change in the
column `changed`.

## Versions

Every pull request that changes the package changes `Version` in
`DESCRIPTION` and the heading of `NEWS.md`. Versions are 0.x.y: x grows
with major new features, and y with patches and bug fixes.

A release is a tag on `main`, once its checks are green. The workflow
`release.yaml` takes the notes from the section of that version in
`NEWS.md`:

``` sh
git tag -a v0.1.0 -m "best2 0.1.0"
git push origin v0.1.0
```

## Code conventions

- Tidyverse style, native pipe, snake_case, exported functions start
  with `best_`.
- User-facing conditions go through `best2_abort()`, `best2_warn()` and
  `best2_inform()` in `R/conditions.R`, with a class registered in its
  table.
- Thresholds live in `R/defaults.R` with their sources.
- Every bug fix gets a regression test.
