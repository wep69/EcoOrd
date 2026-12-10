---
title: "EcoOrd cheatsheet 04 --- Distance-based redundancy analysis and canonical analysis of principal coordinates (dbRDA / CAP)"
subtitle: "EcoOrd 0.5.0 (working copy, 2026-12-09) --- `EO_dbrda()`, `EO_cap()`, `EO_test()`"
date: "2026-12-09"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{04 --- dbRDA / CAP}
---

## What they are --- and why they are not the same method

**dbRDA** (Legendre \& Anderson 1999) is a constrained ordination:
it regresses the principal coordinates of a dissimilarity on
environmental predictors and tests the regression. Question: "does
the environment explain the community, and how much?"

**CAP** (Anderson \& Willis 2003) is a discriminant analysis: PCoA
followed by linear discriminant analysis (`MASS::lda()`) on the
first $m$ principal coordinate axes, with $m$ chosen by
leave-one-out cross-validated classification success. Question: "do
*a priori* groups differ, and can new sites be classified?"

`vegan::capscale()` is dbRDA, **not** CAP --- the two methods answer
different questions, use different test statistics and must not be
confused. `EO_cap()` is the CAP of Anderson \& Willis (2003), as in
`BiodiversityR::CAPdiscrim()`; `EO_dbrda()` is dbRDA.

## Minimal examples

```r
library(EcoOrd)
data(dune, package = "vegan")
data(dune.env, package = "vegan")
db <- EO_dbrda(dune, ~ Management + A1,
               data = dune.env, distance = "bray")
cap <- EO_cap(dune, dune.env$Management,
              distance = "bray")
EO_test("permanova", dune ~ Management,
        data = dune.env)
```

Engines: `vegan::dbrda()` (dbRDA); PCoA + `MASS::lda()` with
`CV = TRUE` per $m$ (CAP); `vegan::adonis2()` / `anosim()` /
`mantel()` (tests).

## Main arguments

* `EO_dbrda(d, formula, data, distance = "bray", correction =
  c("lingoes", "none", "cailliez"), permutations = 999, seed = NULL,
  ...)` --- `formula` is e.g. `~ Management + A1`; `distance` is the
  dissimilarity; `correction` is the negative-eigenvalue correction
  (Lingoes by default).
* `EO_cap(d, grouping, m = NULL, m_max = NULL, correction =
  c("lingoes", "none", "cailliez"), distance = NULL, permutations =
  999, seed = NULL)` --- `grouping` is the *a priori* factor; `m`
  fixes the number of PCoA axes (otherwise chosen by classification
  success, smallest $m$ on ties); `m_max` caps the search.
* `EO_test(test = c("permanova", "anosim", "mantel",
  "mantel_partial"), x = NULL, y = NULL, z = NULL, grouping = NULL,
  formula = NULL, data = NULL, distance = "bray", method =
  c("pearson", "spearman", "kendall"), permutations = 999, seed =
  NULL, strata = NULL, by = NULL, ...)` --- one dispatch point for
  the four permutation tests. Every p-value is reported with its
  Monte Carlo standard error $\sqrt{p(1-p)/n_{perm}}$.

## dbRDA --- contributions and the Cailliez warning

* The contribution of constrained axis $k$ is its eigenvalue divided
  by the total inertia, and also divided by the constrained inertia.
  The contribution of a predictor is its sum of squares from the
  sequential (by-terms) ANOVA divided by the constrained sum of
  squares. **Sequential sums of squares depend on the order of the
  terms in `formula`;** report the order.
* A semimetric dissimilarity such as Bray-Curtis produces negative
  eigenvalues; `EO_dbrda()` corrects them with Lingoes by default.
  Choosing `correction = "cailliez"` raises the structured warning
  `EO_cailliez_warning`: Legendre \& Anderson (1999) show it can
  inflate type I error in distance-based tests.

## CAP --- choosing $m$

$m$ is chosen by the highest leave-one-out classification success
(smallest $m$ on ties), and a permutation test of the classification
success is reported. Report the accuracy-by-$m$ table
(`EO_table(cap)`), not only the chosen $m$: a flat table means the
groups are barely separable at any $m$.

## Which test --- `EO_test()`

* **PERMANOVA** (Anderson 2001): do the centroids of *a priori*
  groups differ, on a dissimilarity, by partitioning sums of squares?
  Sensitive to differences in dispersion as well as in location.
* **ANOSIM:** are the between-group dissimilarities larger than the
  within-group ones, on the ranks of the dissimilarities?
* **Mantel / partial Mantel:** is there a correlation between two
  dissimilarity matrices (partial: controlling for a third)?
* The three answer different questions and are not interchangeable.
  `test = "permanova"` needs `formula` + `data`, or `x` with
  `grouping`; `"anosim"` needs `x` + `grouping`; `"mantel"` needs
  `x` + `y`.

## Frozen example --- dune meadow

`vegan::dune` + `dune.env`, 999 permutations, seed 1. Executed in
R 4.6.2.

* dbRDA (`~ Management + A1`, Bray-Curtis): constrained eigenvalues
  1.062 / 0.774 / 0.262 / 0.199; total inertia 6.138; axis 3 =
  **4.27%** --- 3D is **not** justified (cheatsheet 08).
* CAP (`Management`): canonical axes LD1--LD4; squared canonical
  correlations 0.997 / 0.972 / 0.925; `variance_explained_m` 86.50%.
  Leave-one-out accuracy by $m$: 40, 60, 60, 50, 50, 60, 60, 60,
  80, 70% for $m = 1, \ldots, 10$ (best: 80% at $m = 9$).
* PERMANOVA (`dune ~ Management`): $R^2$ = 0.3416, $F$ = 2.767,
  $p$ = 0.01, Monte Carlo SE 0.01.

## Common errors

* **Calling `capscale()` CAP.** It is dbRDA. If the question is
  group separation and classification, use `EO_cap()`.
* **Using Cailliez in a testing context.** Same warning as in
  cheatsheet 01; Lingoes is the default.
* **Reporting a predictor contribution without the term order.**
  Sequential sums of squares change with the order in `formula`.
* **Interpreting PERMANOVA as a pure location test.** It is also
  sensitive to dispersion differences; check dispersion before
  claiming the centroids differ.
* **Choosing $m$ by eye.** Use the accuracy-by-$m$ table and the
  permutation test of the classification success; a single $m$ with
  no table is not evidence.

## See also

`EO_pcoa()` (cheatsheet 01); `EO_plot()` / `EO_biplot()` for the
constrained axes (cheatsheet 08); `EO_varpart()` (cheatsheet 06);
`EO_bootstrap()` (cheatsheet 07).

**References:** Legendre \& Anderson (1999) *Ecol. Monogr.* 69:
1--24, doi:10.1890/0012-9615(1999)069[0001:DBRATM]2.0.CO;2; Anderson
\& Willis (2003) *Ecology* 84: 511--525,
doi:10.1890/0012-9658(2003)084[0511:CAOPCA]2.0.CO;2; Anderson (2001)
*Austral Ecol.* 26: 32--46, doi:10.1111/j.1442-9993.2001.01070.pp.x;
McArdle \& Anderson (2001) *Ecology* 82: 290--297,
doi:10.1890/0012-9658(2001)082[0290:FMMTCD]2.0.CO;2; Legendre \&
Legendre (2012) *Numerical Ecology*, 3rd ed., Elsevier,
ISBN 978-0-444-53868-0. Manual pages: `?EO_dbrda`, `?EO_cap`,
`?EO_test`.
