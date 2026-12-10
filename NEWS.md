# EcoOrd NEWS

## EcoOrd 0.5.0 (2026-12-09)

* Fifth release: report bundle and validation executor (Phase 6C). One
  new exported function; the API change is the reason for the
  minor-version bump from 0.4.0.
* `EO_report_bundle()`: self-contained HTML report for an ordination
  (PCoA, NMDS, CA, DCA, dbRDA, CAP or RDA) with the method,
  dissimilarity and negative-eigenvalue correction, the consolidated
  `EO_table()`, the `EO_plot()` and `EO_scree()` figures embedded as
  base64 PNG data URIs, the permutation tests, the bootstrap intervals
  (computed with `B`, `type`, `level` and `seed`, reused from a supplied
  `EO_bootstrap()` object, or skipped with `bootstrap = FALSE`), the
  environmental fit, the pre-flight diagnostic, `sessionInfo()` and
  reproducibility metadata. Raw data are never embedded by default
  (only with `include.raw = TRUE` and `raw.data`); an existing output
  file is refused unless `overwrite = TRUE`. Computational failures are
  recorded in the report instead of aborting it. Modelled on
  `SK_report_bundle()` of ScottKnottX.
* New validation executor `inst/validation/run_validation.R` with
  `static`, `smoke` and `full` profiles, 20 release criteria in
  `inst/validation/criteria.csv` (+ `criteria.md`), and a Windows 11
  validation guide (`inst/validation/windows-11-validation-guide.md`
  and `.pdf`).

## EcoOrd 0.4.0 (2026-12-09)

* Fourth release: publication graphics (Phase 5). Nine new exported
  functions; the API change is the reason for the minor-version bump
  from 0.3.0.
* `EO_plot()`: editable `ggplot2` ordination plot for `EO_pcoa()`,
  `EO_nmds()`, `EO_ca()`, `EO_dca()`, `EO_dbrda()`, `EO_cap()` and
  `EO_rda()` objects, with the Okabe-Ito colourblind-safe palette,
  a consolidated publication theme (fixed point sizes, identical at
  300 dpi, 600 dpi and in PDF/SVG), site points coloured and shaped
  by group, faceting, species as points with selective labelling
  (highest contributions first, de-overlapped), environmental arrows
  with a documented scale (envfit arrows are direction cosines times
  `sqrt(R^2)`, rescaled so the longest arrow spans 60% of the smaller
  plot range; dbRDA biplot scores are drawn as stored), and bootstrap
  confidence ellipses from `EO_bootstrap()` (per-site covariance of
  the aligned replicate scores, `qchisq(level, 2)`). Axes are labelled
  with their percentage of inertia from `EO_table()`; NMDS axes carry
  the stress in the caption instead.
* `EO_plot_alt_text()` and `EO_save_plot(alt.text = TRUE)`: alt text
  generated from the data the figure draws, stored in the ggplot
  labels and as the `eo_alt_text` attribute, and written to a
  `.alt.txt` sidecar next to the figure (modelled on
  `SK_plot_alt_text()`/`SK_save_plot()` of ScottKnottX). Vector
  formats do not embed alt text in the file itself; the sidecar is
  the accessible copy. `EO_table()` is documented as the accessible
  textual version of the figures.
* Standard plots: `EO_scree()` (scree with the broken-stick
  criterion, numbers identical to `EO_table()`), `EO_shepard()`
  (Shepard diagram of the NMDS solution, with `R^2 = 1 - stress^2`),
  `EO_biplot()` (biplot and triplot), `EO_dist_heatmap()` (ordered
  dissimilarity heatmap), `EO_contrib_plot()` (species contributions
  per axis, for CA, DCA and RDA).
* `EO_plot_3d()`: interactive `plotly` 3D plot of the first three
  axes with a static `ggplot2` fallback (point size = rescaled
  third-axis score). 3D is justified only: eigenvalue methods need
  third-axis inertia >= 5% or retention by broken-stick, CAP needs a
  third-axis share of the squared canonical correlations >= 5%, and
  NMDS needs median stress at k = 3 below 0.10 and at least 25% below
  the median stress at k = 2. Otherwise the function refuses with a
  structured error of class `"EO_plot3d_not_justified"` (or warns with
  `require_justification = FALSE`).
* Every figure in the examples and in the plot tests was generated at
  300 dpi and inspected visually before release; the audit register
  is in `working/figuras-fase5/` (see the Phase 5 report).
* `plotly` (>= 4.10.0) is a new `Suggests` package (interactive 3D);
  the static fallback needs no extra package.

## EcoOrd 0.3.0 (2026-12-09)

* Third release: bootstrap uncertainty (Phase 4). Three new exported
  functions; the API change is the reason for the minor-version bump
  from 0.2.0.
* `EO_bootstrap()`: bootstrap confidence intervals for eigenvalues
  and site scores in five contexts -- `"sites"`, `"species"`,
  `"strata"` (resampling within strata, never mixing environments),
  `"residuals"` (residual bootstrap of the constrained model, only
  for `EO_dbrda()` and `EO_rda()`; for dbRDA the residuals are taken
  in principal-coordinate space, since dbRDA has no residuals in
  distance space) and `"null"` (parametric bootstrap under the
  permutation null, with `p_null` per axis). Every replicate is
  aligned to the reference solution by Procrustes
  (`vegan::procrustes()`, rotation and reflection); per-replicate
  sums of squares and correlations and per-axis alignment flags are
  recorded. Intervals are percentile, normal and BCa (BCa via a
  leave-one-unit-out jackknife, as in `SK_bootstrap_ci()`), with
  `B.used`, `B.failed`, seed and method recorded. Each context
  documents its resampling unit, what it measures and what it does
  NOT measure.
* `EO_stability()`: per-axis stability from bootstrap replicates --
  mean/minimum/maximum Procrustes sum of squares and mean/minimum/
  maximum absolute correlation of the aligned scores, with a
  documented unstable-axis criterion (mean correlation < 0.9 or
  mean Procrustes sum of squares > 0.1).
* `EO_nmds_stress()`: distribution of NMDS stress over random
  starts (minimum, quartiles, maximum, number of convergences) as a
  standalone function; `EO_bootstrap()` on NMDS objects also reports
  the distribution of stress over bootstrap replicates.
* Ordination objects now keep the inputs needed for refitting
  (`x` community matrix, `distance_method`/`dist`, `formula`),
  with no change to the values they report.
* Simulation coverage of the 95% bootstrap intervals (see
  `working/sim-coverage-fase4.R`): the Spearman correlation of the
  first axis with the known gradient, against its population value
  on the noiseless expected matrix (values in the Phase 4 report).
* The two Suggests that were missing in Phase 3 (`adespatial`,
  `BiodiversityR`) could not be installed in this environment:
  `adespatial` is blocked by the `units` package, which needs the
  system library libudunits2 (not installed), and `BiodiversityR`
  is blocked by `Rcmdr`, which needs Tcl/Tk (`tcltk` is not
  available in this R build). The two tests that compare against
  them therefore still skip; this is recorded as a limitation, not
  as a failure of EcoOrd.

## EcoOrd 0.2.0 (2026-12-09)

* Second release: constrained ordination and permutation tests
  (Phase 3). Seven new exported functions; the API change is the
  reason for the minor-version bump from 0.1.0.
* `EO_dbrda()`: distance-based redundancy analysis via
  `vegan::dbrda()`, with R-squared / adjusted R-squared,
  per-axis and per-predictor contributions, global and by-term
  permutation tests, and a structured Cailliez warning (risk R5).
* `EO_cap()`: the original canonical analysis of principal
  coordinates of Anderson & Willis (2003) -- PCoA followed by
  `MASS::lda()` on the first `m` axes, `m` chosen by leave-one-out
  classification success -- with confusion matrix, canonical
  scores and correlations, and permutation tests of the
  classification success and of the trace statistic. Explicitly
  documented as different from dbRDA / `vegan::capscale()`.
* `EO_rda()`: redundancy analysis on Hellinger- or
  chord-transformed data (Legendre & Gallagher 2001), with
  species scores in both scalings and species-axis correlations.
* `EO_varpart()`: variation partitioning via `vegan::varpart()`
  for 2-4 tables, with adjusted R-squared fractions and
  permutation tests of the testable (pure) fractions.
* `EO_test()`: dispatch for PERMANOVA (`vegan::adonis2()`),
  ANOSIM (`vegan::anosim()`), Mantel and partial Mantel
  (`vegan::mantel()`).
* `EO_envfit()`: environmental vectors and factors via
  `vegan::envfit()`, with raw and multiplicity-adjusted p-values.
* `EO_forward_sel()`: forward selection with the double stopping
  criterion of Blanchet et al. (2008), implemented as an explicit
  loop over `vegan::rda()` / `vegan::dbrda()`.
* Every permutation p-value is reported with its Monte Carlo
  standard error `sqrt(p * (1 - p) / nperm)`.
* `EO_table()` gains methods for `EO_dbrda`, `EO_rda`, `EO_cap`,
  `EO_varpart` and `EO_forward_sel`.
* Two new internal simulators with known truth:
  `eo_sim_factorial()` (2 x 2 factorial) and `eo_sim_varpart()`
  (gradient vs zone).

## EcoOrd 0.1.0 (2026-12-09)

* First release: unconstrained ordination core (Phase 2).
* `EO_preflight()`: pre-flight diagnostic of a community matrix
  (zeros, rare species, gradient length, Bray-Curtis semimetricity).
* `EO_pcoa()`: principal coordinates analysis via `ape::pcoa()`,
  with Lingoes/Cailliez corrections and a report of the correction
  effect on site scores (maximum absolute difference per axis and
  Procrustes correlation); structured warning for Cailliez.
* `EO_nmds()`: non-metric multidimensional scaling via
  `vegan::metaMDS()`, with the distribution of stress over random
  starts (`vegan::monoMDS()`), a stress-by-k table and Shepard data.
* `EO_ca()`: correspondence analysis via `vegan::cca()`, with row
  and column weights, absolute and relative contributions and
  quality of representation (cos2).
* `EO_dca()`: detrended correspondence analysis via
  `vegan::decorana()`, with exposed detrending parameters.
* `EO_table()`: consolidated interpretation table (eigenvalues,
  inertia, broken-stick and Kaiser-Guttman criteria, species
  contributions, stress by k).
