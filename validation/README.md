# Validation studies

Every statistical claim of best2 was tested with experiments whose truth is
known. The scripts of those experiments are here. Their results are in
[`inst/validation/`](../inst/validation), the only place where results are
stored, so they travel with the package and the articles read their numbers from
them. Some scripts also write one row per experiment to `validation/scratch/`,
which git ignores. What we learned is told in the articles
[For statisticians](https://jospablo777.github.io/best2/articles/for-statisticians.html),
[Inference tests](https://jospablo777.github.io/best2/articles/inference-tests.html)
and [When to trust](https://jospablo777.github.io/best2/articles/when-to-trust.html).

| File | What it is |
|---|---|
| [`studies.csv`](studies.csv) | The list: each study, its arguments, and the question it answers |
| [`manifest.csv`](manifest.csv) | What produced each result: command, commit, date, minutes, versions, system, cores and MD5 sum |
| [`run.R`](run.R) | Runs the studies and writes that manifest |
| [`depends.R`](depends.R) | Reads the `# Depends:` lines of a script and finds which of those files changed after a result |
| [`ademp.R`](ademp.R) | Performance measures with their Monte Carlo standard errors (Morris et al., 2019, Table 6), and one random stream per experiment |
| [`inference-tolerances.R`](inference-tolerances.R) | The limits that the main results must respect, with the reason of each one |
| [`original-best/`](original-best) | A container with BEST 0.5.4 and JAGS, to compare with the original |

## Repeat a result

Find the result in the manifest, go to its commit, and run its command from the
root of the repository:

```sh
git checkout <commit>
Rscript validation/effects.R 1000
```

To see if a study works, with 24 experiments and without storing anything:

```sh
Rscript validation/run.R --try effects.R
```

To compare the new numbers with the stored ones, without touching them:

```sh
Rscript validation/run.R --check effects.R 1000
```

Each experiment has its own random stream, so the number of cores doesn't change
the results. On the system of the manifest, with the same versions of R and rstan,
we get the same digits. Another system or another compiler rounds in another
way and the chains drift apart: there the numbers agree within their simulation
error, which is 0.5 points for a coverage measured with 2,000 experiments. Only
the columns of seconds change every time.

## Run a study and store it

```sh
Rscript validation/run.R effects.R 1000   # one study
Rscript validation/run.R --all            # every study of the list
```

The code has to be in a commit first; the runner refuses otherwise. `--all`
skips a study when none of the files it depends on has a commit newer than its
result, so it can be stopped and started again. `--stale` lists what it would
run. The minutes of each study are in the manifest.

A change that only adds something doesn't need every study again when we can
show that the rest is the same. `same-decisions.R` compares the decisions of two
installed versions on the same fits, and `same-answers.R` the draws, effects,
checks and refusals of fits of every kind. `accepted-changes.csv` keeps the
change of file that we accepted, with its evidence. A row holds for two exact
versions of the file, so the next change ends it. The manifest keeps the commit
that really produced each result.

```sh
Rscript validation/same-decisions.R <library of old> <library of new>
Rscript validation/same-answers.R <library of old> <library of new>
```

`tools.R` needs the package brms. When it is in another library, name its folder
in the variable `BRMS_LIB`. `large-samples-best.R` needs Docker, and its image:

```sh
docker build --load -t best-original validation/original-best
```

## The rules

1. The limits are written and committed before the first run. We change one only
   with a reason that doesn't come from a result, and the commit says which.
2. Every result is stored, also the ones that went against us. A claim outside
   its limit is either fixed or documented.
3. The main study has a negative control, a wrong model, which must fail.
4. `tests/testthat/test-validation.R` fails when a result has no row in the
   manifest, when its file is not the one that its run wrote, when a file it
   depends on has a newer commit, or when the limits were written after the
   result.
5. `tests/testthat/test-inference.R` fails when a result is outside its limits,
   and when a new fit of the current code gives another answer than the stored
   one.
6. Every rate, coverage, bias and error is stored with its Monte Carlo standard
   error, and the header of each script says how many experiments it needs and
   why.

## References

Morris, T. P., White, I. R., & Crowther, M. J. (2019). Using simulation studies
to evaluate statistical methods. *Statistics in Medicine, 38*(11), 2074-2102.
https://doi.org/10.1002/sim.8086
