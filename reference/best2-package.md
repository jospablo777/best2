# best2: Bayesian Estimation for Two-Group Comparisons and A/B Tests

Estimates the difference between two groups with the Student-t model of
Kruschke (2013) [doi:10.1037/a0029146](https://doi.org/10.1037/a0029146)
, fitted with 'Stan'. Takes a data frame and returns tidy summaries of
the effect in outcome units, with covariate adjustment, effect-size
metrics and plots. Reproduces the posterior of the archived 'BEST'
package when its priors are requested.

## Platforms

best2 runs on Linux, macOS and Windows, and R CMD check runs on all
three (Linux on x86-64 and ARM64) on every change. Installing it from
source compiles its Stan models, which needs a C++ compiler and GNU make
(Rtools on Windows, the Xcode command line tools on macOS) and up to
about 5 GB of memory.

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

**Maintainer**: José Pablo Barrantes-Villalobos <jospablo777@gmail.com>

Authors:

- José Pablo Barrantes-Villalobos <jospablo777@gmail.com>
