---
title: "EcoOrd cheatsheet 03 --- Correspondence analysis and detrended correspondence analysis (CA / DCA)"
subtitle: "EcoOrd 0.5.0 (working copy, 2026-12-09) --- `EO_ca()`, `EO_dca()`, `EO_table()`, `EO_contrib_plot()`"
date: "2026-12-09"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{03 --- CA / DCA}
---

## What they are

**CA** (Legendre \& Legendre 2012, §9.2) ordinates sites and species
jointly from the sites x species table, using chi-square distances.
It suits short to medium gradients with unimodal species responses.
**DCA** (Hill \& Gauch 1980) is CA with detrending by segments: it
removes the arch effect that CA produces on long gradients. Use CA
for short/medium gradients, DCA when the gradient is long --- decide
from `EO_preflight()`, not from habit.

## Minimal examples

```r
library(EcoOrd)
data(dune, package = "vegan")
ca  <- EO_ca(dune)
dca <- EO_dca(dune)
EO_table(ca, what = "species")
EO_contrib_plot(ca, axes = 1:2)
```

Engines: `vegan::cca()` without constraints (CA) and
`vegan::decorana()` (DCA).

## Main arguments

* `EO_ca(x, ...)` --- `x` is the community matrix.
* `EO_dca(x, segments = 26, rescaling = 4, iweigh = 0, ...)` ---
  `segments` is the number of detrending segments, `rescaling` the
  rescaling choice, `iweigh` the downweighting of rare species.
  The parameters are exposed on purpose: detrending is sensitive to
  them (see below).
* `EO_table(object, what = c("eigenvalues", "species"), axes = 1:2,
  ...)` --- the eigenvalues table, or the species table (weights,
  contributions, quality of representation).
* `EO_contrib_plot(object, axes = 1:2, top_n = 10, ...)` --- bars of
  the absolute contributions (`ctr`) of the top species per axis.
  Available for CA, DCA and RDA only.

## Contributions, quality, rare species (CA)

With scaling-1 scores, the absolute contribution of species $j$ to
axis $k$ is $w_j u_{jk}^2 / \sum_j w_j u_{jk}^2$, where $w$ are the
column weights (column sums / grand total) and $u$ the species
scores; the same formula with row weights and site scores gives the
site contributions. The quality of representation ($\cos^2$) of
entity $j$ on axis $k$ is $u_{jk}^2 / \sum_k u_{jk}^2$ over all axes.
Contributions are proportions (they sum to 1 per axis); multiply by
the eigenvalue for the contribution to the axis inertia.

**Rare species.** A classical problem of CA is that rare species can
dominate axes. `EO_ca()` flags, for each axis, the species whose
absolute contribution exceeds twice the mean contribution on that
axis ($2 / n_{species}$). A species is *rare* in `EO_preflight()` if
it occurs in fewer than 5% of the sites.

## Gradient length --- which method (from `EO_preflight()`)

The length of the first DCA axis, in standard deviation units:
gradients shorter than about 3 SD are short (species respond
approximately linearly); longer than about 4 SD are long (unimodal
responses, DCA appropriate); 3--4 SD is intermediate. DCA axis
lengths are the ranges of the rescaled site scores, in SD units.

**The detrending controversy.** Detrending by segments removes the
arch, but the procedure is controversial and sensitive to its
parameters: different numbers of segments or rescaling choices can
change the solution, and detrending can distort the distances
between sites. Check the sensitivity of the axis lengths and
eigenvalues to `segments` / `rescaling` before reporting a DCA, and
do not use DCA by default.

## Frozen example --- dune meadow

`vegan::dune`, 20 sites x 30 species. Executed in R 4.6.2.

* CA: total inertia **2.1153**; eigenvalues 0.5360, 0.4001, 0.2598,
  0.1760; axis 1: **25.3%**, axes 1--2: **44.3%**; axis 3: 12.28%.
* CA axis 1 dominated by rare species: Agrostol, Eleopalu,
  Juncarti, Ranuflam, Callcusp.
* DCA dune: axis 3 carries 5.73% (descriptive percentages ---
  DCA scores are rescaled).
* Species contributions for DCA are computed with the same
  weighted-sum-of-squares formula as for CA, but because DCA
  scores are rescaled they are **descriptive, not CA
  contributions**.

## Common errors

* **Reporting DCA contributions as CA contributions.** They use the
  same formula on rescaled scores; the manual says descriptive, and
  the cheatsheet repeats it.
* **Using DCA on a short gradient.** DCA is for long gradients;
  on a short gradient it can manufacture structure. Read the
  gradient length from `EO_preflight()` first.
* **Ignoring the rare-species flags.** When a rare species dominates
  an axis, the axis describes that species, not the community;
  consider downweighting (`iweigh`) or removing it, and say so.
* **Reading the arch as ecological structure.** The arch (horseshoe)
  in a CA plot is a mathematical artefact of long gradients, not a
  gradient with a bend; that is what DCA detrends away.
* **`EO_contrib_plot()` on PCoA / NMDS / dbRDA / CAP.** Those
  methods have no species contributions and are refused with a
  message; use `EO_table(what = "species")` for CA/DCA/RDA.

## See also

`EO_preflight()` (zeros, rare species, gradient length);
`EO_scree()` (broken-stick for CA/DCA); `EO_plot()` / `EO_biplot()`
(cheatsheet 08); `EO_bootstrap()` (cheatsheet 07).

**References:** Hill \& Gauch (1980) *Vegetatio* 42: 47--58,
doi:10.1007/BF00048870; Legendre \& Legendre (2012) *Numerical
Ecology*, 3rd ed., Elsevier, ISBN 978-0-444-53868-0; Frontier (1976)
*J. Exp. Mar. Biol. Ecol.* 25: 67--75,
doi:10.1016/0022-0981(76)90076-9. Manual pages: `?EO_ca`, `?EO_dca`,
`?EO_table`, `?EO_contrib_plot`.
