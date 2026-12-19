# Validation studies

Every statistical claim of best2 was tested with experiments whose truth is
known. The scripts of those experiments are here. Their results are in
[`inst/validation/`](../inst/validation), so they travel with the package and
the articles read their numbers from them; `results/` keeps the raw rows of a
few studies. What we learned is told in the articles
[Inference tests](https://jospablo777.github.io/best2/articles/inference-tests.html)
and
[When to trust](https://jospablo777.github.io/best2/articles/when-to-trust.html).

| File | What it is |
|---|---|
| [`studies.csv`](studies.csv) | The list: each study, its arguments, and the question it answers |
| [`../inst/validation/manifest.csv`](../inst/validation/manifest.csv) | What produced each result: command, commit, date, minutes, versions, system, cores and MD5 sum |
| [`run.R`](run.R) | Runs the studies and writes that manifest |
| [`inference-tolerances.R`](inference-tolerances.R) | The limits that the main results must respect, with the reason of each one |
| [`original-best/`](original-best) | A container with BEST 0.5.4 and JAGS, to compare with the original |

## Repeat a result

Find the result in the manifest, go to its commit, and run its command from the
root of the repository:

```sh
git checkout <commit>
Rscript validation/effects.R 1000
```

To compare the new numbers with the stored ones, without touching them:

```sh
Rscript validation/run.R --check effects.R 1000
```

Each experiment sets its own seed, so the number of cores doesn't change the
results. On the system of the manifest, with the same versions of R and rstan,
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
skips a study when neither the package nor its script changed since the commit
of its results, so it can be stopped and started again. The minutes of each study are in the manifest.

`large-samples-best.R` needs Docker, and its image:

```sh
docker build --load -t best-original validation/original-best
```

## The rules

1. The limits are written and committed before the first run. We change one only
   with a reason that doesn't come from a result, and the commit says which.
2. Every result is stored, also the ones that went against us. A claim outside
   its limit is either fixed or documented.
3. The main study has a negative control, a wrong model, which must fail.
4. `tests/testthat/test-inference.R` reads the stored results in each check of
   the package: they must be inside the limits, have the MD5 sum of the
   manifest, and agree with new fits of the current code. A model can't change
   and keep old results.
