---
title: "EcoOrd cheatsheet 01 --- Principal coordinates analysis (PCoA)"
subtitle: "EcoOrd 0.5.0 (working copy, 2026-12-09) --- `EO_pcoa()`, `EO_table()`, `EO_scree()`"
date: "2026-12-09"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{01 --- PCoA}
---

## What it is

PCoA (Gower 1966; Legendre \& Legendre 2012, §9.3) places sites in a
low-dimensional Euclidean space that preserves a chosen dissimilarity
as well as possible. It accepts **any** dissimilarity --- Bray-Curtis,
Jaccard, Hellinger --- including semimetric ones. Use it when the
question is "how do sites differ in composition", with no
environmental predictors in the model.

**Not in EcoOrd:** PCA and CCA are excluded by design (see the
proposal); use PCoA for unconstrained ordination and `EO_rda()` on
transformed data for the linear constrained case.

## Minimal example

```r
library(EcoOrd)
data(dune, package = "vegan")
eo <- EO_pcoa(dune, distance = "bray",
              correction = "lingoes")
eo
EO_table(eo)
```

Engine: `ape::pcoa()`. The object keeps the dissimilarity, the
eigenvalues, the site scores and a report of the correction.

## Main arguments --- `EO_pcoa(d, correction, distance)`

* `d` --- community matrix (sites x species) or a `dist` object.
* `distance` (default `NULL`) --- dissimilarity for a community
  matrix, e.g. `"bray"`; ignored if `d` is already a distance.
* `correction` (default `"none"`) --- `"lingoes"`, `"cailliez"` or
  `"none"` for negative eigenvalues.

`EO_table(eo, what = "eigenvalues", axes = 1:2)` returns eigenvalues,
% inertia, cumulative %, broken-stick expectation and the
broken-stick / Kaiser-Guttman retention flags. `EO_table(eo, what =
"species")` adds the species scores as supplementary variables
(correlation of each species with each axis, Legendre \& Gallagher
2001, eq. 14).

## Negative eigenvalues --- the correction report

A dissimilarity that is not Euclidean (e.g. Bray-Curtis, which is
semimetric) produces negative eigenvalues, i.e. imaginary axes.
`EO_pcoa()` reports, per run: how many eigenvalues were negative
before the correction, the correction constant, and what the
correction changed in the site scores (per-axis maximum absolute
difference after sign alignment, and the Procrustes correlation
between corrected and uncorrected configurations).

* **Lingoes (1971)** --- adds a constant to the squared
  dissimilarities. It preserves the eigenvectors: per-axis
  correlations between uncorrected and corrected scores are 1 (up to
  numerical error). **Default choice.**
* **Cailliez (1983)** --- adds a constant to the dissimilarities.
  It changes the eigenvectors. Legendre \& Anderson (1999) show it
  can inflate type I error in distance-based tests, so `EO_pcoa()`
  raises a structured warning of class `EO_cailliez_warning` when
  it is chosen. Do not use it in a testing context without a
  specific reason.

## Frozen example --- dune meadow, Bray-Curtis, Lingoes

`vegan::dune`, 20 sites x 30 species. Executed in R 4.6.2; the
numbers below are the executed values, not illustrations.

* Eigenvalues 1--4: 1.8131, 1.1192, 0.5582, 0.4790.
* % inertia axes 1 / 2 / 3: 29.54 / 18.23 / 9.10; cumulative
  axes 1--2: 47.77%.
* Broken-stick axis 3: 10.49% (axis 3 not retained).
* Negative eigenvalues before correction: 5.
* Lingoes constant `c1`: 0.09678567.
* Procrustes correlation (corrected vs uncorrected): 0.9161 (historical unnormalized result, superseded in 01F).
* Cailliez constant `c2` (for comparison): 0.286338.

## How to read the output

* **% inertia** is computed over the **positive eigenvalues only**;
  negative eigenvalues carry no inertia in the Euclidean
  representation.
* **Broken-stick (Frontier 1976):** axis $k$ of $p$ axes is retained
  when its observed % exceeds $100 \times (1/p) \sum_{i=k}^{p} 1/i$.
  Note that `ape::pcoa()` reports a different internal variant in
  its `Broken_stick` column; `EO_table()` uses the textbook
  definition.
* **Kaiser-Guttman:** an axis is retained when its eigenvalue
  exceeds the mean eigenvalue.
* **Species as supplementary variables:** a species far from the
  origin on an axis is correlated with that axis; the scale is a
  correlation, documented in `EO_table()`. PCoA has no species
  scores of its own, so `EO_plot(display = "species")` warns and
  draws sites only.

## Common errors

* **Reading % inertia over all eigenvalues.** Percentages use
  positive eigenvalues only; including the negatives understates
  every axis.
* **Using Cailliez by default.** Lingoes is the default for a
  reason; Cailliez changes the eigenvectors and carries the
  type-I-error warning above.
* **Interpreting axes beyond the broken-stick retention as if they
  carried signal.** Axes 3+ in the dune example are below their
  broken-stick expectation; report them as such.
* **Feeding a community matrix with `distance = NULL`.** With no
  distance and no `dist` object there is nothing to ordinate; pass
  `distance = "bray"` (or another dissimilarity).
* **Confusing PCoA with dbRDA/CAP.** PCoA is unconstrained: it does
  not use predictors. `EO_dbrda()` and `EO_cap()` are the
  constrained counterparts (cheatsheet 04).

## See also

`EO_preflight()` before any ordination (cheatsheet 01 is the entry
point, but run it first); `EO_scree()` for the scree plot with the
broken-stick line; `EO_plot()` for the 2D figure (cheatsheet 08);
`EO_bootstrap()` for score intervals (cheatsheet 07).

**References:** Gower (1966) *Biometrika* 53: 325--338,
doi:10.1093/biomet/53.3-4.325; Lingoes (1971) *Psychometrika* 36:
195--203, doi:10.1007/BF02291398; Cailliez (1983) *Psychometrika* 48:
305--308, doi:10.1007/BF02294026; Legendre \& Anderson (1999)
*Ecol. Monogr.* 69: 1--24, doi:10.1890/0012-9615(1999)069[0001:DBRATM]2.0.CO;2;
Frontier (1976) *J. Exp. Mar. Biol. Ecol.* 25: 67--75,
doi:10.1016/0022-0981(76)90076-9; Legendre \& Legendre (2012)
*Numerical Ecology*, 3rd ed., Elsevier, ISBN 978-0-444-53868-0.
Manual pages: `?EO_pcoa`, `?EO_table`, `?EO_scree`.
