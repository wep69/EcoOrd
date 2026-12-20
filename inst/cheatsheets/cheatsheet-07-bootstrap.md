---
title: "EcoOrd cheatsheet 07 --- Bootstrap uncertainty and stability"
subtitle: "EcoOrd 0.5.0 (working copy, 2026-12-09) --- `EO_bootstrap()`, `EO_stability()`, `EO_table()`"
date: "2026-12-09"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{07 --- Bootstrap}
---

## What it is

`EO_bootstrap()` quantifies the uncertainty of an ordination by
refitting it on bootstrap resamples of the data, and returns
bootstrap confidence intervals for the eigenvalues and for the
(Procrustes-aligned) site scores. The design follows
`SK_bootstrap_ci()` (ScottKnottX): percentile, normal and BCa
intervals, with `B.used`, `B.failed`, seed and method recorded.
`EO_stability()` summarises, per axis, how stable the ordination is
across the replicates.

Ordination axes are only defined up to sign and rotation, so every
replicate is aligned to the reference solution with a Procrustes
fit (`vegan::procrustes()`) before intervals are computed. Without
that alignment the intervals would be meaningless.

## Minimal example

```r
library(EcoOrd)
data(dune, package = "vegan")
eo <- EO_pcoa(dune, distance = "bray",
              correction = "lingoes")
bt <- EO_bootstrap(eo, context = "sites",
                   B = 999, seed = 1)
EO_stability(bt)
```

## Main arguments

* `EO_bootstrap(object, context = c("sites", "species", "strata",
  "residuals", "null"), B = 999, type = c("percentile", "normal",
  "bca"), level = 0.95, seed = NULL, strata = NULL, axes = NULL,
  nstarts = NULL, ...)` --- `axes = NULL` means the first
  $\min(4, \mathrm{available})$ axes.
* `EO_stability(object, cor_threshold = 0.9, ss_threshold = 0.1,
  ...)` --- takes an `"EO_bootstrap"` object, or an ordination
  object (then it runs `EO_bootstrap()` first with the arguments in
  `...`).

## The five contexts --- what each measures

Each context resamples a different unit, and therefore measures a
different source of uncertainty. Choose the context that matches the
question; the report records which was used and why.

* `"sites"` --- sites resampled with replacement. Measures the
  sampling uncertainty due to which sites were observed. It does NOT
  measure uncertainty about species identities or about the choice
  of dissimilarity.
* `"species"` --- species (columns) resampled with replacement;
  sites stay fixed. Measures how much the ordination depends on
  which species were recorded. It does NOT measure site-sampling
  uncertainty, and it requires the original community matrix:
  ordinations fitted from a dissimilarity object alone cannot be
  bootstrapped in this context.
* `"strata"` --- sites resampled with replacement *within* each
  stratum (no mixing of environments). Measures site-sampling
  uncertainty while respecting the design (blocks, strata).
* `"residuals"` --- residuals of the restricted model resampled.
  Measures uncertainty of the constrained fit given the model.
* `"null"` --- parametric bootstrap under the permutation null.
  Measures what the ordination looks like when there is no
  structure to find; a reference distribution for testing, not a
  confidence interval for the observed scores.

## Stability --- the per-axis criterion

For each replicate and axis, the normalized residual (one minus squared
Pearson correlation) is computed between aligned and reference scores.
The raw alignment residual is separately recorded in the bootstrap object. An axis is flagged **unstable** when its mean absolute
correlation with the reference is below `cor_threshold` (default
0.9) **or** its mean Procrustes sum of squares exceeds
`ss_threshold` (default 0.1). The thresholds are arguments, not
hidden constants; axes near the thresholds should be interpreted
with the full distribution (minimum and maximum are reported).
Unstable axes are flagged, never hidden.

## Frozen example --- dune meadow, PCoA, sites, B = 19

`vegan::dune`, Bray-Curtis, Lingoes, seed 1. Historical example executed in R 4.6.2 before the 01F geometry corrections.
Recompute all numerical results in the development version.
(B = 19 is the fast example size; use B = 999 for reporting.)

* Site 1, axis 1: estimate $-$0.3646, bootstrap SE 0.0617, 95%
  percentile interval [$-$0.4199, $-$0.2275].
* BCa intervals are `NA` at B = 19: BCa needs enough replicates to
  estimate the acceleration; with small B use the percentile or
  normal interval and say so.
* Stability: axis 1, mean correlation 0.996 (stable); axis 3, mean
  correlation 0.898 --- flagged **unstable** (below 0.9); axis 4,
  mean correlation 0.796 --- flagged **unstable**.
* Coverage simulation (Phase 4, 100 replicates, nominal 95%):
  coverage **1.000 in 100/100** for both PCoA and RDA --- the
  intervals are conservative, above the nominal level.

## Common errors

* **BCa with tiny B.** BCa returns `NA` when there are too few
  replicates; that is the honest answer, not a bug. Increase B.
* **Bootstrapping NMDS stress at face value.** In the NMDS
  bootstrap, duplicated sites reduce the stress of the replicates,
  so the stress distribution is optimistic; documented, not
  corrected.
* **Confusing the contexts.** A `"sites"` interval does not say
  anything about species sampling, and a `"species"` interval does
  not say anything about site sampling. Name the context when
  reporting.
* **Reporting an interval without B, seed and context.** The
  interval is not reproducible without them; `EO_bootstrap()`
  records `B.used`, `B.failed` and the seed in the object ---
  quote them.
* **Hiding unstable axes.** An axis flagged by `EO_stability()` is
  evidence about the ordination, not a failed run; report the flag
  and interpret the axis with caution.

## See also

`EO_nmds_stress()` (cheatsheet 02: stress over random starts is a
different distribution from stress over bootstrap replicates);
`EO_plot()` with `bootstrap` for confidence ellipses (cheatsheet
08); `EO_table()` as the textual version of every figure.

**References:** Efron \& Tibshirani (1993) *An Introduction to the
Bootstrap*, Chapman \& Hall, ISBN 978-0-412-04231-7,
doi:10.1007/978-1-4899-4541-9; Legendre \& Legendre (2012)
*Numerical Ecology*, 3rd ed., Elsevier, ISBN 978-0-444-53868-0.
Manual pages: `?EO_bootstrap`, `?EO_stability`.
