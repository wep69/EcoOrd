---
title: "EcoOrd cheatsheet 02 --- Non-metric multidimensional scaling (NMDS)"
subtitle: "EcoOrd 0.5.0 (working copy, 2026-12-09) --- `EO_nmds()`, `EO_nmds_stress()`, `EO_shepard()`"
date: "2026-12-09"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{02 --- NMDS}
---

## What it is

NMDS (Kruskal 1964; Legendre \& Legendre 2012, §9.4) places sites in
$k$ dimensions so that the **rank order** of the ordination distances
matches the rank order of the dissimilarities. It preserves order,
not magnitudes, so it accepts any dissimilarity, including semimetric
ones such as Bray-Curtis. Use it when the dissimilarities are not
Euclidean and their magnitudes are not to be trusted --- and when
PCoA leaves too much unexplained in two axes.

NMDS has **no eigenvalues and no % inertia**: axes carry no
variance-explained numbers. The quality measure is the **stress**.

## Minimal example

```r
library(EcoOrd)
data(dune, package = "vegan")
eo <- EO_nmds(dune, distance = "bray",
              k = 2, nstarts = 20, seed = 1)
eo$stress_table
EO_shepard(eo)
```

Engines: `vegan::metaMDS()` for the reported solution,
`vegan::monoMDS()` for the stress distribution over random starts.

## Main arguments

* `EO_nmds(d, k = 2, nstarts = 20, seed = NULL, distance = NULL,
  ...)` --- `d` is a community matrix or a `dist` object; `k` the
  number of dimensions; `nstarts` the number of random starts
  (`metaMDS` tries `trymax = nstarts` and keeps the best).
* `EO_nmds_stress(d, k = 2, nstarts = 20, seed = NULL, distance =
  NULL, ...)` --- the stress distribution alone: minimum, quartiles,
  maximum and number of converged starts at fixed `k`.
* `EO_shepard(object, ...)` --- Shepard diagram of an `EO_nmds`
  object: observed dissimilarities vs ordination distances, with the
  fitted monotone regression (`dhat`) as a step line.

## Stress --- the rules of thumb (Kruskal 1964)

* below 0.05: excellent; 0.05--0.10: good; 0.10--0.20: usable with
  caution; above 0.20: the configuration may be a poor
  representation. `EO_nmds()` warns when the final stress exceeds
  0.20.
* Shepard diagram: the non-metric fit is $R^2 = 1 - \mathrm{stress}^2$
  (Kruskal's stress-1 is the square root of the residual sum of
  squares of the monotone regression).
* A start counts as converged when `monoMDS()` terminates by a stress
  criterion (`icause != 1`); `icause == 1` means the maximum number
  of iterations was reached.

## Frozen example --- dune meadow, Bray-Curtis

`vegan::dune`, 20 sites x 30 species. Executed in R 4.6.2.

* Final stress at $k = 2$: **0.1183** (usable with caution);
  Shepard $R^2 = 1 - 0.1183^2 =$ **0.986**.
* Stress table (`EO_nmds`, `nstarts = 20`): $k = 1$: min 0.2936 /
  median 0.4798; $k = 2$: min 0.1183 / median 0.1183; $k = 3$: min
  0.0764 / median 0.0851.
* Heavy run (`nstarts = 50`, `seed = 1`, in `\dontrun{}` in the
  manual): $k = 1$: 0.2804 / 0.5163 / 0.5468 (50/50 converged);
  $k = 2$: 0.1183 / 0.1188 / 0.1922 (49/50); $k = 3$: 0.0723 /
  0.0764 / 0.0945 (11/12).
* 3D is justified for this NMDS (cheatsheet 08): median stress at
  $k = 3$ is 0.0851 < 0.10 and more than 25% below the $k = 2$
  median.

## How to choose $k$

* Read the **stress distribution over random starts**, not a single
  run: `EO_nmds()` records min / median / max and convergences for
  $k = 1, 2, 3$ in `stress_table`. The minimum stress over the starts
  is the best solution found.
* When the minimum is reached by only one start and the median is far
  above it, the solution is a **local optimum** that other starts
  miss; reconsider $k$ or the dissimilarity.
* More dimensions always lower the stress. The choice of $k$ trades
  stress against interpretability; the table, not the single value,
  is the evidence. `EO_table(eo)` returns the stress-by-$k$ table as
  the accessible textual version of the Shepard diagram.

## Common errors

* **Reading % inertia from NMDS axes.** There is none; `EO_scree()`
  refuses NMDS objects (use `EO_shepard()`).
* **Choosing $k$ from one start.** NMDS depends on the random
  starts; a single run can land in a local optimum. Set `seed` and
  use `nstarts` large enough that the minimum is reached by several
  starts.
* **Comparing stress across different dissimilarities or $k$.**
  Stress is only comparable within the same dissimilarity and the
  same $k$; it is not a model-selection statistic across distances.
* **Treating the bootstrap stress distribution as the same evidence.**
  `EO_bootstrap()` reports stress over bootstrap replicates
  (sampling uncertainty); `EO_nmds_stress()` reports stress over
  random starts (multiplicity of local optima). They answer different
  questions.
* **Ignoring the warning above 0.20.** A stress above 0.20 means the
  $k$-dimensional configuration does not represent the
  dissimilarities; add a dimension or change the dissimilarity.

## See also

`EO_preflight()` (gradient length helps decide NMDS vs CA/DCA);
`EO_plot()` for the 2D figure (NMDS axes carry no inertia; the
stress goes in the caption); `EO_plot_3d()` (3D only when the
$k = 3$ criterion holds); `EO_bootstrap()` (cheatsheet 07).

**References:** Kruskal (1964a) *Psychometrika* 29: 1--27,
doi:10.1007/BF02289565; Kruskal (1964b) *Psychometrika* 29: 115--129,
doi:10.1007/BF02289694; Legendre \& Legendre (2012) *Numerical
Ecology*, 3rd ed., Elsevier, ISBN 978-0-444-53868-0. Manual pages:
`?EO_nmds`, `?EO_nmds_stress`, `?EO_shepard`, `?EO_table`.
