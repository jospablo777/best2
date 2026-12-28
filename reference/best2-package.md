# best2: Bayesian Estimation for Two-Group Comparisons and A/B Tests

Compares groups, from studies and experiments to A/B tests, as an
alternative to hypothesis tests based on p-values. Estimates the size of
the difference between two or more groups with the Student-t model of
Kruschke (2013) [doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)
, fitted with 'Stan', and with models for conversions, counts, skewed
outcomes and times to an event. Takes a data frame and returns tidy
summaries of the effect in outcome units, with covariate adjustment,
effect-size metrics, checks and plots of the effect and its uncertainty.
Plans and monitors A/B tests, decides them against a region of practical
equivalence, and learns what effects to expect from past tests.
Reproduces the posterior of the archived 'BEST' package when its priors
are requested.

## Options

Set them with [`options()`](https://rdrr.io/r/base/options.html), in a
script or in your `.Rprofile`:

- `best2.interval`: `"hdi"` (default) or `"eti"`, the kind of interval
  in prints, charts and reports.

- `best2.style`: the style of the charts, a preset name or the result of
  [`best_style()`](https://jospablo777.github.io/best2/reference/best_style.md).

- `best2.progress`: `FALSE` hides the progress bars of long runs, which
  show only in a live console.

- `best2.font`: the font family of the charts.

- `best2.quiet`: `TRUE` silences the messages of the package. Warnings
  and errors stay, and
  [`best_notes()`](https://jospablo777.github.io/best2/reference/best_notes.md)
  still has the messages of a fit.

- `best2.peeking`: `FALSE` turns off the warning of
  [`best_decide()`](https://jospablo777.github.io/best2/reference/best_decide.md)
  when an experiment is decided again with more rows.

The prints, reports and charts follow the decimal mark of R. After
`options(OutDec = ",")` an interval reads `[-0,4; 3,4]`.

## Platforms

best2 runs on Linux, macOS and Windows, and R CMD check runs on all
three (Linux on x86-64 and ARM64) on every change. Installing it from
source compiles its Stan models, which needs a C++ compiler and GNU make
(Rtools on Windows, the Xcode command line tools on macOS) and up to
about 5 GB of memory.

webR runs R in a web browser and has no rstan, the package that fits our
models. best2 loads there, and the functions that need no fit work, such
as
[`best_design()`](https://jospablo777.github.io/best2/reference/best_design.md)
and
[`best_ratio()`](https://jospablo777.github.io/best2/reference/best_ratio.md).
[`best_fit()`](https://jospablo777.github.io/best2/reference/best_fit.md)
and all that calls it end in an error that says so.

## References

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
[doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)

## See also

Useful links:

- <https://github.com/jospablo777/best2>

- <https://jospablo777.github.io/best2/>

- Report bugs at <https://github.com/jospablo777/best2/issues>

## Author

**Maintainer**: José Pablo Barrantes <jospablo777@gmail.com>

Authors:

- José Pablo Barrantes <jospablo777@gmail.com>
