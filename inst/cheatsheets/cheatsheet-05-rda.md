---
title: "EcoOrd cheatsheet 05 --- Redundancy analysis on transformed data, environmental fitting and forward selection (RDA)"
subtitle: "EcoOrd 0.5.0 (working copy, 2026-12-09) --- `EO_rda()`, `EO_envfit()`, `EO_forward_sel()`"
date: "2026-12-09"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{05 --- RDA}
---

## What it is

**RDA** (Legendre \& Legendre 2012, ch. 11) is the constrained
linear ordination: it regresses the community table on environmental
predictors. Raw community data must not be analysed by RDA on the
Euclidean distance, because of the double-zero problem (Legendre \&
Legendre 2012, §7.2): two sites sharing the absence of a species are
not necessarily similar. `EO_rda()` therefore transforms the data
first, as in Legendre \& Gallagher (2001), so that the Euclidean
distance on the transformed data equals an ecologically meaningful
distance.

## Minimal example

```r
library(EcoOrd)
data(dune, package = "vegan")
data(dune.env, package = "vegan")
eo <- EO_rda(dune, ~ A1 + Moisture,
             data = dune.env,
             transform = "hellinger")
EO_table(eo, what = "species")
EO_envfit(eo, dune.env[, c("A1", "Moisture")])
```

Engine: `vegan::rda()` on data transformed with
`vegan::decostand()`.

## Main arguments

* `EO_rda(x, formula, data, transform = c("hellinger", "chord",
  "none"), permutations = 999, seed = NULL, ...)` --- `x` is the
  community matrix; `formula` e.g. `~ A1 + Moisture`.
* `EO_envfit(object, env, permutations = 999, seed = NULL, choices =
  1:2, p.adjust.method = "holm", ...)` --- fits vectors (continuous)
  and factors onto any EcoOrd object, any vegan ordination object,
  or a numeric matrix of site scores.
* `EO_forward_sel(object, scope, alpha = 0.05, permutations = 999,
  seed = NULL, trace = TRUE, ...)` --- forward selection for RDA or
  dbRDA objects, with the double stopping criterion of Blanchet et
  al. (2008).

## Transformations (Legendre \& Gallagher 2001)

* `"hellinger"` (default): the Euclidean distance on the transformed
  data is the Hellinger distance.
* `"chord"`: the Euclidean distance on the transformed data is the
  chord distance. Implemented here as row normalisation to unit
  Euclidean length (`vegan::decostand(x, "normalize")`), because
  `vegan::decostand()` has no `"chord"` method in vegan 2.7-8; the
  equivalence with `vegan::vegdist(x, "chord")` was verified to
  4.4e-16 on `vegan::dune`.
* `"none"`: keeps the raw data; only appropriate when the user has
  already transformed them or has a specific reason to use raw
  abundances.

Species scores are returned in both scalings, with the scale
documented, plus the correlation of each species with each
constrained axis.

## Environmental fitting --- `EO_envfit()`

* For a **continuous** variable, `envfit()` finds the direction in
  the ordination space that maximises the correlation with the
  variable; the goodness of fit is the squared correlation $r^2$
  and the fitted direction is returned as an arrow (one coordinate
  per axis).
* For a **factor**, the centroids of the levels are fitted and the
  goodness of fit is the squared correlation ratio $r^2$.
* **Multiplicity.** One permutation test is run per variable, so with
  many variables some small p-values are expected by chance.
  `EO_envfit()` adjusts the p-values with `stats::p.adjust()`
  within each type (vectors and factors separately), using Holm's
  method by default (`p.adjust.method = "holm"`); `"none"` disables
  the adjustment. Report the adjusted p-values, not the raw ones.

## Forward selection --- the double stopping criterion

Blanchet et al. (2008): selection stops when the permutation
p-value of the best candidate exceeds `alpha`, **or** when the
adjusted $R^2$ of the model with that candidate would exceed the
adjusted $R^2$ of the global model (all candidate variables). The
stopping reason is recorded explicitly (`"p_exceeds_alpha"`,
`"R2adj_exceeds_global"` or `"all_selected"`), so the user can see
which of the two criteria stopped the selection. Every step records
the candidate's permutation p-value **and** its Monte Carlo standard
error. The loop is implemented explicitly over `vegan::rda()` /
`vegan::dbrda()` (not `vegan::ordiR2step()`); the two agree on the
selected variables whenever the same permutation draws are used.

## Frozen example --- dune meadow

`vegan::dune` + `dune.env`, 999 permutations, seed 1. Executed in
R 4.6.2.

* RDA (Hellinger): constrained eigenvalues 0.097 / 0.073 / 0.027 /
  0.017; total inertia 0.556.
* Envfit on the PCoA of dune (A1, Moisture; 99 permutations, seed
  1): A1 $r^2$ = 0.384, $p$ = 0.02, $p_{adj}$ = 0.02 (Moisture is a
  factor, so it is fitted as centroids, not as a vector).
* Envfit on the RDA of dune: A1 $r^2$ = 0.418, $p$ = 0.01.
* Forward selection on the dune RDA: step 1, best candidate
  Irrigation, $p$ = 0.0100, $R^2_{adj}$ = 0.1934 (global
  $R^2_{adj}$ = 0.4810).

## Common errors

* **RDA on raw abundances.** Without a transformation the analysis
  uses Euclidean distance on counts, and the double-zero problem
  applies; use `"hellinger"` (default) or `"chord"`.
* **Reporting raw envfit p-values with many variables.** Use the
  Holm-adjusted p-values; the raw ones are in the table for
  inspection, not for claims.
* **Reading envfit arrows as causal effects.** A fitted vector shows
  the direction of maximum correlation in the ordination space; it
  does not show that the variable caused the pattern.
* **Forward selection without the second criterion.** Selecting by
  p-value alone inflates the adjusted $R^2$; the double criterion
  exists to prevent that --- report which criterion stopped the
  selection.
* **Forgetting that sequential sums of squares depend on term
  order** (as in dbRDA, cheatsheet 04); the same applies to the
  by-terms ANOVA of `EO_rda()`.

## See also

`EO_dbrda()` (cheatsheet 04, the distance-based counterpart);
`EO_varpart()` (cheatsheet 06); `EO_plot()` / `EO_biplot()` for
biplots and triplots (cheatsheet 08).

**References:** Legendre \& Gallagher (2001) *Oecologia* 129:
271--280, doi:10.1007/s004420100716; Blanchet, Legendre \& Borcard
(2008) *Ecology* 89: 2623--2632, doi:10.1890/07-0986.1; Legendre \&
Legendre (2012) *Numerical Ecology*, 3rd ed., Elsevier,
ISBN 978-0-444-53868-0. Manual pages: `?EO_rda`, `?EO_envfit`,
`?EO_forward_sel`.
