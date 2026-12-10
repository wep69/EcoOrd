---
title: "EcoOrd cheatsheet 08 --- Publication graphics and justified-only 3D"
subtitle: "EcoOrd 0.5.0 (working copy, 2026-12-09) --- `EO_plot()`, `EO_biplot()`, `EO_scree()`, `EO_shepard()`, `EO_dist_heatmap()`, `EO_contrib_plot()`, `EO_plot_3d()`, `EO_plot_alt_text()`, `EO_save_plot()`, `EO_report_bundle()`"
date: "2026-12-09"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{08 --- Graphics and 3D}
---

## What it is

Publication-ready 2D figures in editable `ggplot2`, with a
colourblind-safe palette, a fixed publication theme, documented
arrow scales and alternative text for every figure --- plus
interactive 3D only when the third axis earns it. `EO_table()` is
the accessible textual version of every figure: every number a
figure draws appears in the table.

## Minimal example

```r
library(EcoOrd)
data(dune, package = "vegan")
data(dune.env, package = "vegan")
eo <- EO_pcoa(dune, distance = "bray",
              correction = "lingoes")
p <- EO_plot(eo, group = dune.env$Management)
EO_save_plot(p, "pcoa-dune.png")
EO_plot_alt_text(p)
```

## `EO_plot()` --- the 2D ordination plot

`EO_plot(object, axes = c(1, 2), display = c("sites", "species"),
group = NULL, facet = NULL, envfit = NULL, bootstrap = NULL,
scaling = 1, species_labels = c("selective", "all", "none"),
max_labels = 10, ellipse_level = 0.95, envfit_significant = TRUE,
point_size = 2.5, ...)`

* **Palette and theme.** Groups use the Okabe-Ito colourblind-safe
  palette (more than eight groups fall back to evenly spaced hues
  with a warning). Consolidated publication theme: base `theme_bw()`
  at 11 pt, grid lines on the y axis only, bold axis and strip
  titles, panel border 0.6 pt; sizes are fixed in points, so the
  figure is identical at 300 dpi, 600 dpi and in PDF/SVG.
  Recommended widths: 3.5 in (89 mm, single column) or 7 in
  (178 mm, double column).
* **Axes.** Labels carry the % inertia from `EO_table()` (over
  positive eigenvalues for PCoA). NMDS axes carry no inertia: the
  label is the dimension and the stress goes in the caption. CAP
  axes carry the share of the squared canonical correlations. DCA
  percentages are descriptive (rescaled scores).
* **Species.** `display = "species"` draws species scores; selective
  labelling shows at most 10, ranked by contribution (from
  `EO_table(what = "species")`) or by distance from the origin.
  PCoA, dbRDA and CAP have no species scores: `display = "species"`
  alone warns and draws sites only.
* **Environmental arrows.** Envfit arrows are direction cosines
  times $\sqrt{R^2}$, rescaled so the longest arrow spans 60% of the
  smaller plot range; only $p_{adj} < 0.05$ arrows are drawn by
  default. Use `scaling = 2` for species correlations.
* **Ellipses.** Bootstrap confidence ellipses come from
  `EO_bootstrap()` (covariance of the aligned scores,
  `qchisq(level, 2)`).

## The standard figures

* `EO_biplot(object, axes = c(1, 2), scaling = 1, envfit = NULL,
  ...)` --- `EO_plot()` with sites + species; with `envfit` it is a
  triplot. For dbRDA without envfit, the predictor biplot scores
  stored in the object are drawn as stored.
* `EO_scree(object, max_axes = 10, ...)` --- bars of % inertia per
  axis + the broken-stick expectation as a line; retained axes
  highlighted. Refuses NMDS (use `EO_shepard()`) and CAP.
* `EO_shepard(object, ...)` --- Shepard diagram; subtitle reports
  the stress and $R^2 = 1 - \mathrm{stress}^2$.
* `EO_dist_heatmap(object, group = NULL, ...)` --- the dissimilarity
  matrix ordered by the first-axis scores (or by group, then by the
  first axis); white-to-blue gradient (Okabe-Ito blue `#0072B2`);
  above 30 sites the site names are dropped.
* `EO_contrib_plot(object, axes = 1:2, top_n = 10, ...)` ---
  contributions per axis (CA, DCA, RDA only; cheatsheet 03).

## Saving and alt text

* `EO_save_plot(plot, filename, width = 7, height = 5, units = "in",
  dpi = 600, alt.text = TRUE, ...)` --- PDF/SVG are vector (the
  `dpi` argument is ignored for them); raster formats default to
  600 dpi and the resolution is written into the file metadata.
  Prefer PNG or TIFF when the journal checks dpi from the file
  (JPEG carries no dpi metadata).
* `EO_plot_alt_text(plot)` --- the alt text generated from the data
  the figure draws, stored in the ggplot labels and as the
  `eo_alt_text` attribute, so it survives adding layers with `+`.
  With `alt.text = TRUE` (default), `EO_save_plot()` writes it to a
  sidecar file next to the figure (`figure.png` ->
  `figure.alt.txt`). Vector formats do not embed alt text; the
  sidecar is the accessible copy. A plotly object from
  `EO_plot_3d()` is saved as a self-contained `.html` file with the
  same `.alt.txt` sidecar.

## 3D --- justified only

`EO_plot_3d(object, axes = 1:3, group = NULL, interactive = TRUE,
require_justification = TRUE, ...)` draws an interactive 3D scatter
with `plotly` (rotation, zoom, site identification on hover). With
`interactive = FALSE`, or when `plotly` is not installed, a static
`ggplot2` fallback is returned: axes 1 and 2, with the point size
proportional to the (rescaled) third-axis score, so the third
dimension stays visible in print.

**Justification criterion (registered).** Eigenvalue methods (PCoA,
CA, DCA, dbRDA, RDA): the third axis is justified when its % inertia
is at least 5% **or** the axis is retained by broken-stick. CAP: the
third canonical axis is justified when its share of the squared
canonical correlations is at least 5%. NMDS: the median stress at
$k = 3$ is below 0.10 **and** at least 25% below the median at
$k = 2$. When the criterion fails, the function stops with a
structured error of class `EO_plot3d_not_justified` (or warns with
the same class when `require_justification = FALSE`).

**Frozen cases (dune, executed in R 4.6.2).** PCoA: axis 3 = 9.10%
--- 3D **justified**. dbRDA (`~ Management + A1`): axis 3 = 4.27%
--- 3D **refused**. NMDS: median stress $k = 3$ is 0.0851 < 0.10 and
more than 25% below the $k = 2$ median 0.1183 --- 3D **justified**.

## The report bundle

`EO_report_bundle(object, ...)` writes a single self-contained HTML
file with everything needed to read, check and reproduce an
ordination: the method, dissimilarity and negative-eigenvalue
correction, the consolidated `EO_table()`, the `EO_plot()` and
`EO_scree()` figures embedded as base64 PNG data URIs, the
permutation tests, the bootstrap intervals, the environmental fit,
the pre-flight diagnostic, `sessionInfo()` and reproducibility
metadata (package version, seed, `B.used`). Raw data are never
embedded by default (only with `include.raw = TRUE` **and**
`raw.data`); an existing output file is refused unless
`overwrite = TRUE`. Computational failures are recorded in the
report instead of aborting it.

## Common errors

* **Decorative 3D.** A third axis below the criterion is not a
  reason for a 3D plot; the refusal is the feature. NMDS with
  $k = 2$ refuses and asks for a refit with $k = 3$.
* **Expecting alt text inside a PDF or SVG.** Vector formats do not
  embed it; submit the `.alt.txt` sidecar alongside the figure.
* **More than eight groups without noticing the palette fallback.**
  The fallback to `hcl()` hues warns; with many groups, facet or
  regroup instead.
* **Species labels on PCoA / dbRDA / CAP.** There are no species
  scores there; the warning is correct, and the sites-only plot is
  the answer.
* **Reading a figure without its table.** `EO_table()` is the
  authoritative source for the numbers; in dense areas a label can
  sit away from its point, and the table (and the alt text) stay
  exact.

## See also

`EO_table()` (the textual version of every figure, cheatsheets
01--07); `EO_bootstrap()` for ellipses (cheatsheet 07).

**References:** Legendre \& Legendre (2012) *Numerical Ecology*,
3rd ed., Elsevier, ISBN 978-0-444-53868-0. Manual pages: `?EO_plot`,
`?EO_biplot`, `?EO_scree`, `?EO_shepard`, `?EO_dist_heatmap`,
`?EO_contrib_plot`, `?EO_plot_3d`, `?EO_plot_alt_text`,
`?EO_save_plot`, `?EO_report_bundle`.
