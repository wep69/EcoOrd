---
title: "EcoOrd cheatsheet 06 --- Variation partitioning"
subtitle: "EcoOrd 0.5.0 (working copy, 2026-12-09) --- `EO_varpart()`"
date: "2026-12-09"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{06 --- Variation partitioning}
---

## What it is

Variation partitioning (Borcard, Legendre \& Drapeau 1992; Peres-Neto
et al. 2006) splits the variation of a community matrix among 2 to 4
explanatory tables --- environment, space, time, management --- into
pure fractions, shared fractions and a residual. Question: "how much
of the community variation is explained by each table alone, how much
is shared, and how much is left unexplained?"

## Minimal example

```r
library(EcoOrd)
data(dune, package = "vegan")
data(dune.env, package = "vegan")
vp <- EO_varpart(dune, dune.env["Management"],
                 dune.env["A1"])
vp
```

Engine: `vegan::varpart()`, with permutation tests of the testable
(pure) fractions following Peres-Neto et al. (2006).

## Main arguments

`EO_varpart(Y, ..., data, permutations = 999, seed = NULL)` ---
`Y` is the community matrix; each further argument is one
explanatory table (a data frame, a formula, or a matrix), 2 to 4
tables in total. `permutations` and `seed` control the permutation
tests of the pure fractions.

## Fractions --- two tables

* `[a]` = pure fraction of the first table: `X1 | X2`.
* `[b]` = pure fraction of the second table: `X2 | X1`.
* `[c]` = shared fraction (explained jointly, cannot be attributed).
* `[d]` = residual (unexplained).

With three or four tables the letters follow `vegan::varpart()` (see
its `indfract` table). All fractions are reported as **adjusted
$R^2$**, as recommended by Peres-Neto et al. (2006), because
unadjusted $R^2$ is biased when tables have different numbers of
predictors; the unadjusted values of the combined tables are also
returned.

## Which fractions can be tested

A pure fraction `[a] = X1 | X2 (+ X3, X4)` is tested by the partial
RDA `Y ~ X1 + Condition(X2 + X3 + X4)` with a permutation test of the
model. The **shared fractions cannot be tested** (there is no null
model that isolates them), and neither can the residual; their
p-values are `NA` with `testable = FALSE`. Every permutation
p-value is reported with its Monte Carlo standard error
$\sqrt{p(1-p)/n_{perm}}$.

## Frozen example --- dune meadow, Management vs A1

`vegan::dune` + `dune.env`, 99 permutations, seed 1. Executed in
R 4.6.2. Fractions are adjusted $R^2$.

* `[a] = Management | A1`: 0.193, $p$ = 0.01, Monte Carlo SE 0.01,
  testable.
* `[b] = A1 | Management`: 0.014, $p$ = 0.18, Monte Carlo SE 0.039,
  testable.
* `[c]` shared: 0.032, not testable.
* `[d]` residual: 0.761, not testable.

Reading: management alone explains ~19% once A1 is accounted for;
A1 alone ~1%; 3% is shared; 76% is residual. Only the pure
management fraction has permutation support.

## Common errors

* **Testing the shared fraction.** There is no valid test for it;
  a p-value on `[c]` is a category error, not a result.
* **Reporting unadjusted $R^2$ fractions.** Tables with more
  predictors mechanically explain more; adjusted $R^2$ is the
  comparable quantity (Peres-Neto et al. 2006).
* **Reading a negative fraction as an error.** Adjusted $R^2$
  fractions can be negative when a table explains less than expected
  by chance; read them as approximately zero, not as a bug.
* **Interpreting the shared fraction as an interaction.** `[c]` is
  variation explained jointly by the tables --- usually because the
  tables are correlated (e.g. management covaries with soil
  moisture) --- not an interaction effect in the ANOVA sense.
* **Forgetting the residual.** A large `[d]` is a result: it says
  how much the tables do not explain; report it alongside the
  fractions.

## See also

`EO_rda()` (cheatsheet 05); `EO_dbrda()` (cheatsheet 04);
`EO_forward_sel()` (cheatsheet 05).

**References:** Borcard, Legendre \& Drapeau (1992) *Ecology* 73:
1045--1055, doi:10.2307/1940179; Peres-Neto, Legendre, Dray \&
Borcard (2006) *Ecology* 87: 2614--2625,
doi:10.1890/0012-9658(2006)87[2614:VPOSDM]2.0.CO;2; Legendre \&
Legendre (2012) *Numerical Ecology*, 3rd ed., Elsevier,
ISBN 978-0-444-53868-0. Manual page: `?EO_varpart`.
