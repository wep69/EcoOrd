# EcoOrd NEWS

## EcoOrd 0.6.0.9064 (final development candidate)

* Fixed Word export with flextable >= 0.9.8: `set_table_properties()` now receives `word_description` together with `word_title`, and the DOCX regression test checks both alternative-text fields. No statistical API changes.
* SVG export now probes the Cairo device at run time: `capabilities("cairo")` is compile-time only and on macOS CRAN builds without XQuartz `svg()` fails. `EO_save_plot()` and the SVG tests use the actual device availability. No statistical API changes.
* Added a verified local validation and evidence-bound review entry point for the final development candidate. Native R, Windows and CRAN validation remain pending. No automatic publication or statistical API changes.

## EcoOrd 0.6.0.9063 (development candidate)

* Added deterministic source ZIP packaging, independent external SHA-256 manifests, strict archive and extracted-source verification, and distribution instructions. No native build or automatic publication. No statistical API changes.

## EcoOrd 0.6.0.9062 (development candidate)

* Consolidated the technical manual, source documentation catalog, prospective article outline and documentation map (v64). Historical assets remain unchanged and native validation is pending. No statistical API changes.

## EcoOrd 0.6.0.9061 (development candidate)

* Added a staged Windows-friendly validation launcher with fresh output directories, fail-closed gate inspection, per-stage logs, source identity and dossier orchestration. No automatic release. Native Windows and R validation pending.

## EcoOrd 0.6.0.9060 (development candidate)

* Added Windows source portability and metadata checks, R/Rscript identity comparison, explicit pre-provisioned library selection, and native dependency inventories. No change to the statistical API or declared minimum R version; compatibility and CRAN checks remain pending.

## EcoOrd 0.6.0.9059 (development candidate)

* Added a prospective full-suite release dossier, independent source/evidence integrity audit, cross-environment review and evidence-bound manual checklist. No automatic approval; native validation pending. No production API changes.

## EcoOrd 0.6.0.9058 (development candidate)

* Added editorial source audit and prospective bilingual publication fixture, cross-format manifest checks and manual rendering checklist. Fixed the missing EcoOrd library call in v45 and labelled historical cookbook and infographic indexes. Native execution pending. No production API changes.

## EcoOrd 0.6.0.9057 (development candidate)

* Added prospective numerical reference checks with fixed positive and sparse fixtures, exhaustive paired permutations, independent matrix checks and vegan agreement, dependency inventories, and a cross-environment comparison auditor. Native results pending. No production API changes.

## EcoOrd 0.6.0.9056 (development candidate)

* Added prospective fresh-process benchmarks across ten workloads, paired dimensions and effort levels, per-attempt timeouts, R managed heap maxima, object sizes and conditional scaling summaries. Native measurements remain pending. No production API changes.

## EcoOrd 0.6.0.9055 (development candidate)

* Consolidated the five prospective calibration studies in the local driver, with source hashes, elapsed timings, independent endpoint integrity audit and descriptive scientific screening. Native execution and scientific review pending.

## EcoOrd 0.6.0.9054 (development candidate)

* Added prospective paired geometry sensitivity calibration for Bray-Curtis and binary Jaccard, raw, square-root, Lingoes and Cailliez, with independent Gram, PCoA, centroid and permutation references. Native checks and empirical rejection rates pending.

## EcoOrd 0.6.0.9053 (development candidate)

* Added prospective joint PERMANOVA/PERMDISP calibration for independent Euclidean Gaussian samples, crossed location and dispersion effects, imbalance direction, centroid/median and bias correction. Independent residual-permutation F references and unresolved endpoint accounting. Native calibration pending.

## EcoOrd 0.6.0.9052 (development candidate)

* Added prospective global permutation-test calibration for PERMANOVA, ANOSIM, Hellinger RDA, CCA and Euclidean dbRDA under independent, blocked and whole-cluster randomization. Includes negative controls, independent statistic and p-value references, and unresolved-attempt bounds. Native size and power remain pending.

## EcoOrd 0.6.0.9051 (development candidate)

* Added prospective finite-population calibration for CA, CCA, Hellinger RDA and Euclidean dbRDA ordered spectra, including independent and clustered designs, row negative control and sample normalization identities. No new exported API. Native coverage and runtime pending.

## EcoOrd 0.6.0.9050 (development candidate)

* Added a local prospective calibration protocol for Euclidean PCoA ordered covariance eigenvalues with known population spectra, tied eigenvalues, independent and clustered sampling, and a row-resampling negative control. No new exported API. Runtime and empirical EcoOrd coverage pending.

## EcoOrd 0.6.0.9049 (development candidate)

* Added joint bootstrap geometry summaries, all-pairs sensitivity of fitted configurations, descriptive third-axis support, bilingual stability plots and optional report sections. No new sampling or automatic method selection. Runtime validation pending.

## EcoOrd 0.6.0.9048 (development candidate)

* Added stored metric stability: conditional intervals, complete-competitor rank distributions, Top N frequencies, Spearman and Kendall concordance, signed profile agreement and direction angles. No refit or automatic BCa. Runtime validation pending.

## EcoOrd 0.6.0.9047 (development candidate)

* Added calibration diagnostics for stored bootstrap statistics, basic and bias-corrected normal intervals, complete declared deletion jackknife for BCa, conditional binomial quantile rank bounds and optional Bonferroni families. Legacy normal remains uncorrected. Legacy BCa no longer silently drops missing deletion estimates. Runtime validation pending.

## EcoOrd 0.6.0.9046 (development candidate)

* Added pre-rotation axis correspondence, spectral-gap and matched-row rank diagnostics, principal angles and optional ordered score masking. Legacy Procrustes score geometry and accepted eigenvalue draws remain available. Corrected CA replay to request all axes and added metric-bootstrap rank diagnostics. Runtime validation pending.

## EcoOrd 0.6.0.9045 (development candidate)

* Added declared-design pairs bootstrap for independent sites, fixed blocks and whole independent clusters through the shared metric bootstrap sampler. Added attempted-draw audit, effective eigenvalue counts, conditional valid-draw Monte Carlo precision and seeded RNG restoration. Corrected species-index bookkeeping after failed draws. Explicit BCa, spatial and parametric bootstrap remain unavailable. Runtime validation pending.

## EcoOrd 0.6.0.9044 (development candidate)

* Added editorial consistency checks before export, explicit grouping-free numeric formatting, additional CSV formula-prefix protection, and single visible numbering for LaTeX collections. Added cross-format regression tests and local audit guidance. Runtime validation pending.

## EcoOrd 0.6.0.9043 (development candidate)

* Added explicit publication table sections in HTML reports and staged multi-format table collections, numbered captions, relative-file integrity manifest and session metadata. No new inference or automatic cross-object matching. Runtime validation pending.

## EcoOrd 0.6.0.9042 (development candidate)

* Added XLSX export with separate numeric and editorial sheets, dictionary, metadata, row IDs and exceptions through optional openxlsx. Added UTF-8 CSV with 17 significant digits, international and Brazilian locales, and rejection of potentially formula-like text. Runtime and Excel inspection pending.

## EcoOrd 0.6.0.9041 (development candidate)

* Added editable DOCX table export with optional officer and flextable, booktabs styling, repeated headers, superscript scientific notation, page orientation, explicit numbering and append-to-template support. Runtime and visual validation pending.

## EcoOrd 0.6.0.9040 (development candidate)

* Added UTF-8 HTML and LaTeX export of prepared publication tables, with escaped literal text, accessible headers, booktabs, repeated longtable headers, scientific notation and explicit overwrite protection. Runtime and export rendering validation pending.

## EcoOrd 0.6.0.9039 (development candidate)

* Added a bilingual publication catalog and method-specific titles, headers and cautions. Original constrained tests and explicitly computed diagnostic families have separate stored views; historical fraction counts remain labelled requested. No new inference or export backends. Runtime validation pending.

## EcoOrd 0.6.0.9038 (development candidate)

* Added bilingual publication table objects with unchanged source values, editorial display strings, column metadata and provenance. Explicit table, interpretation and stored bootstrap views; tiny nonzero values use scientific notation where necessary. Export backends and runtime validation pending.

## EcoOrd 0.6.0.9037 (development candidate)

* Added static publication panels with independent scales, external numeric tags, alternative text and original plot objects. Extended export and report integration with optional stored display tables. Widgets remain separate HTML files. Runtime, device and visual validation pending.

## EcoOrd 0.6.0.9036 (development candidate)

* Added auditable diagnostic graphics and explicit shape sensitivity comparisons. Signed spectra, eligible retention references, Shepard residuals, stress screens, VIF, matched Procrustes residuals, explicit omissions and bootstrap stability. No refit or automatic selection. Runtime validation pending.

## EcoOrd 0.6.0.9035 (development candidate)

* Added auditable complementary graphics for twelve classes, including signed adjusted fractions, descriptive spatial diagnostics, PRC and RLQ spectra, fourth-corner panels, indicator components, SIMPER cumulative shares and model diagnostics. Central theme and decimal labels; explicit unadjusted p-value labels when adjustment is none; no refit or test. Runtime validation pending.

## EcoOrd 0.6.0.9034 (development candidate)

* Added auditable three-dimensional ordination, orthographic/perspective Plotly views and equal-unit planar projections, explicit arrow scaling, conditional ellipsoid regions, projected hulls, selective labels and optional intrinsic hover metrics. Preserves legacy graphics. Runtime and device validation pending.

## EcoOrd 0.6.0.9033 (development candidate)

* Added auditable constrained 2D biplots and triplots with LC/WA pairs, matched native scaling, explicit arrow multiplier, supplementary species, factor centroids, descriptive rankings and stored global inference. Unsigned NCCA strategy 2 magnitudes are retained but not drawn as directional vectors. CAP uses its own discriminant coordinates. Runtime validation pending.

## EcoOrd 0.6.0.9032 (development candidate)

* Added auditable unconstrained 2D graphics with explicit native/supplementary scores, fixed aspect ratio, unweighted group centroids, convex hulls, descriptive dispersion regions, conditional Hotelling mean regions, ordered trajectories and selective labels. Legacy plot API unchanged. Runtime validation pending.

## EcoOrd 0.6.0.9031 (development candidate)

* Central publication theme, qualitative and continuous palettes, decimal labels, plotmath statistical expressions and export profiles. Optional decimal separators on core ordination plots. Correct CAP axis shares and guard Shepard nonmetric R-squared by verified stress definition. Runtime, device and visual validation pending.

## EcoOrd 0.6.0.9030 (development candidate)

* Integrated explicit metric tables, ranking settings, table-driven graphics and stored metric bootstrap summaries/audits into HTML reports. Added metric capability registry to EO_capabilities and aligned bootstrap plot selection with the stored signed or magnitude ranking rule. No new resampling in the added report sections. Runtime validation pending.

## EcoOrd 0.6.0.9029 (development candidate)

* Added explicit unit-level metric bootstrap, ordered spectral sign matching, NMDS orthogonal alignment, effective draw counts, conditional percentile intervals, Top N frequency and interval graphics. No change to legacy bootstrap. Runtime and coverage calibration pending.

## EcoOrd 0.6.0.9028 (development candidate)

* Added table-driven metric graphics, guarded Pareto and weighted LC correlation circles, bilingual labels and audit data. Cairo SVG export avoids an implicit device dependency when available. Runtime validation pending.

## EcoOrd 0.6.0.9027 (development candidate)

* Added explicit metric table views, bilingual metric dictionary and axis-wise rankings with tie policies and display-only filters. Original denominators and legacy tables are retained. Runtime validation pending.

## EcoOrd 0.6.0.9026 (development candidate)

* Added environmental geometry and conditional term effect tables for RDA, dbRDA and CCA. Weighted LC/WA correlations, conditional correlations, native scores, VIF and explicitly requested marginal tests remain separate. Runtime validation pending.

## EcoOrd 0.6.0.9025 (development candidate)

* Added supplementary species projections for PCoA, NMDS, dbRDA and CAP, unexpanded centroids, Pearson correlations, selected/full descriptive OLS fit and rarity flags. Extended intrinsic contributions to nonlinear CCA fitted SVD scores. Runtime validation pending.

## EcoOrd 0.6.0.9024 (development candidate)

* Added explicit contribution geometry for CA, PCoA, RDA, CCA, dbRDA and descriptive DCA. Legacy tables preserved. Runtime validation pending.

## EcoOrd 0.6.0.9023 (development candidate)

* Integrated bilingual scientific readings, explicit method guidance, interpretation-only supplementary objects, count provenance and display limits in the HTML report. Original and auxiliary test sources remain distinct. Preserved existing bootstrap defaults and primary report scope. Added UTF-8 output and local smoke checks. Runtime validation pending.

## EcoOrd 0.6.0.9022 (development candidate)

* Added bilingual conditional method guidance, explicit measurement and design declarations, candidate prerequisites and distance alternatives. No automatic fitting or selection. Runtime validation pending.

## EcoOrd 0.6.0.9021 (development candidate)

* Expanded bilingual interpretation for PRC, dbMEM, spatial RDA, RLQ, fourth-corner, IndVal, SIMPER, GLLVM and manyglm. Added complementary structured diagnostics and corrected global PIT-trap hypothesis labels. No refitting; runtime validation pending.

## EcoOrd 0.6.0.9020 (development candidate)

* Detailed bilingual CAP, nonlinear CCA, PERMANOVA, PERMDISP, ANOSIM, Mantel, envfit and forward selection interpretation. Preserve term-level PERMANOVA results and distinguish computational precision, design assumptions and descriptive fit. Runtime validation pending.

## EcoOrd 0.6.0.9019 (development candidate)

* Bilingual constrained ordination interpretation, semipartial inertia partition, explicit additional inference and CCA adjusted R-squared, VIF and constrained-spectrum retention criteria. 3D screening now requires real constrained axes for RDA, dbRDA and CCA. Runtime validation pending.

## EcoOrd 0.6.0.9018 (development candidate)

* Expanded bilingual interpretation of CA, DCA, PCoA and NMDS. DCA percentages now use additive eigenvalues, with retention criteria unavailable for the truncated spectrum and legacy values preserved. NMDS stress thresholds and 3D screening require verified scale and comparable geometry. Historical outputs may differ; refit and validate locally.

## EcoOrd 0.6.0.9017 (development candidate)

* Added bilingual EO_interpret for 22 table-bearing classes and three auxiliary inferential classes. Stored metrics and raw/adjusted p-values remain separate; unavailable precision and conditional counts are flagged. No refit or automatic selection. Runtime validation pending.

## EcoOrd 0.6.0.9016 (development candidate)

* Consolidated method capability registry, language metadata, help examples, candidate validation inventory and documentation. No numerical engines changed. Runtime and scientific gates pending.

## EcoOrd 0.6.0.9015 (development candidate)

* Added optional independent-site GLLVM and manyglm pilot adapters for count and binary data, latent score and residual panels, descriptive Procrustes agreement, a joint PIT-trap nested-model test, and explicit resampling and multiplicity diagnostics. Runtime validation pending.

## EcoOrd 0.6.0.9014 (development candidate)

* Added optional indicator species analysis and vegan SIMPER, explicit permutation rationale, multiplicity families, raw Monte Carlo error, bilingual cautions, tables and species association graphics. Runtime validation pending.

## EcoOrd 0.6.0.9013 (development candidate)

* Added weighted three-table RLQ and fourthcorner2 model 6 with strict identifiers, explicit unrestricted exchangeability, component and combined Monte Carlo uncertainty, pair-family multiplicity adjustment, score panels and heatmap. Runtime validation pending.

## EcoOrd 0.6.0.9012 (development candidate)

* Added optional dbMEM workflows, explicit Cartesian coordinate and site identity checks, descriptive Moran I, exploratory marginal screening, user-selected environmental and spatial RDA partitioning, observed-site maps and bilingual interpretation. No spatial permutation inference or automatic selection. Runtime validation pending.

## EcoOrd 0.6.0.9011 (development candidate)

* Added principal response curves using vegan, complete repeated-profile checks, explicit reference treatment and transformations, whole-profile permutation validation, global and first-axis tests, bilingual interpretation, tables and figures. Runtime validation pending.

## EcoOrd 0.6.0.9010 (development candidate)

* Added one-factor PERMDISP and joint PERMANOVA diagnostics using vegan, explicit permutation plans, effective draw counts, conservative failed-draw handling, bilingual interpretation, tables, observed-distance figures and report integration. No automatic pretest decision. Runtime validation pending.

## EcoOrd 0.6.0.9009 (development candidate)

* Reviewed ten complementary methods and recorded a staged scientific roadmap, eight additional article references, five observed CRAN versions and candidate acceptance contracts. No changes to statistical engines, exports or dependencies. R validation and vignette rendering remain pending.

## EcoOrd 0.6.0.9008 (development candidate)

* Audited historic bibliography against external sources, recorded one unresolved book DOI and secondary-source limitations, synchronized BibTeX and RIS, added four method references, and revised the state-of-the-art vignette to separate historic validation from the candidate. No numerical code changes; R rendering pending.

## EcoOrd 0.6.0.9007 (development candidate)

* Consolidated dependency audit and portable local validation driver with isolated candidate installation, explicit dependency checks, fresh logs and historical cookbook replay. Removed unused direct declarations of graphics and methods. Kept glmnet as a required engine pending optional-path validation. No minimum-version reductions without execution evidence. R runtime pending.

## EcoOrd 0.6.0.9006 (development candidate)

* Corrected symmetric Procrustes concordance separately from raw alignment residuals; restored sampled-reference centroids in bootstrap scores, refused rank-deficient alignment, and normalized per-axis stability residuals. PCoA reports signed-spectrum diagnostics, full-distance reconstruction and actual correction. dbRDA records imaginary axes and actual correction, guards 3D justification and retains square-root distance in ordinary refits. Historical numerical results require regeneration. R runtime and calibration pending.

## EcoOrd 0.6.0.9005 (development candidate)

* NCCA corrected mode repeats raw-row transformation, screening, CV and fitting for each permutation. Counts ties, fixed budget, suppresses inference on failed draws, supports audited plans. Historical strict frequency and SE available separately in explicit legacy mode. Eq. 15 is a global-null comparison, not a conditional test of nonlinearity. Historical cookbook and figures need regeneration; runtime and calibration pending.

## EcoOrd 0.6.0.9004 (development candidate)

* Corrected CAP canonical correlations and trace, using orthonormal coordinate and group bases. Fixed m and selected m now use matching permutation procedures; invalid candidate dimensions and failed draws are recorded. Added explicit permutation-plan support and conditional LOO cautions. Suppress parametric Pillai p-values after m selection or when a plan is supplied. CAP cookbook outputs from 0.6.0 are historical and require local regeneration. Runtime validation pending.

## EcoOrd 0.6.0.9003 (development candidate)

* Added explicit site-index permutation plans for vegan-backed tests, with complete-enumeration detection and hypothesis-specific design warnings.
* Use engine-returned permutation counts where available instead of requested counts; retain original numeric-input RNG paths. Unknown denominators produce NA uncertainty. Runtime validation remains pending.

## EcoOrd 0.6.0.9002 (development candidate)

* Added site identity checks, environmental finite-value checks, distance size and label checks, and group/stratum validation. Positional inputs remain supported, with no implicit reordering.
* Added `EO_design_audit()` for explicit observation and experimental-unit diagnostics. It does not certify exchangeability or implement dependent resampling.
* Fixed singleton-stratum sampling in the bootstrap; nonlinear CCA bootstrap refits use unique replicate-position labels. Runtime validation remains pending.

## EcoOrd 0.6.0.9001 (development candidate)

* Corrected the README vignette count. Reject non-finite community and dissimilarity inputs and invalid non-integer permutation counts in the shared validators. Added regression tests. Runtime validation remains pending; frozen cookbook evidence pertains to 0.6.0 only.

## EcoOrd 0.6.0 (2026-12-10)

* Sixth release: canonical correspondence analysis, linear and
  partial, with forward selection (Phases 7A/7B), and nonlinear
  canonical correspondence analysis (Phase 7C). Four new exported
  functions in total; the API change is the reason for the
  minor-version bump from 0.5.0. Version 0.6.0 is kept for the
  whole of Phase 7 (7A/7B and 7C): the 7A tarball was a validated
  intermediate, never published, so 0.6.0 is the first published
  version carrying the CCA work.
* `EO_cca()`: linear and partial canonical correspondence analysis
  (ter Braak 1986; ter Braak & Verdonschot 1995) via `vegan::cca()`,
  with `Condition()` in the formula for partial CCA. It reports the
  inertia partition (total / conditional / constrained / residual),
  site and species scores in scalings 1 (Hill) and 2 (biplot),
  canonical coefficients, intra-set and species-environment
  correlations, absolute and relative contributions and cos2 of
  sites, species and environmental variables, species optima and
  tolerances (Hill/N2 correction), the rare-species flag of
  `EO_ca()`, and global / by-axis / by-term permutation tests, every
  p-value with its Monte Carlo standard error. Eigenvalues above
  0.30 are flagged as strong gradients. The object stores the
  fitted values and the chi-square transformed response that the
  Phase 7C difference test will need.
* `EO_cca_species()`: species optima and tolerances per species and
  constrained axis.
* `EO_forward_sel()` extended to CCA: each step records the marginal
  effect (sum of the constrained eigenvalues with the variable
  alone) and the conditional effect ("extra fit", gain in the sum
  of the constrained eigenvalues), with a Monte Carlo permutation
  test at each step and the explicit warning that the tests do not
  control the global type I error rate (Miller 1990); the Blanchet
  double stopping criterion still applies. Conditioning variables
  stay in every trial model and are never candidates.
* Integration: `EO_table()` gains methods for `EO_cca`
  (`what = "eigenvalues"`, `"species"` and `"optima"`);
  `EO_plot()` / `EO_biplot()` draw the CCA triplot (sites, species,
  environmental arrows from the stored scaling-2 biplot scores) in
  scalings 1 and 2; `EO_contrib_plot()` and `EO_plot_3d()` accept
  `EO_cca`; `EO_bootstrap()` and `EO_stability()` accept `EO_cca`
  in the `"sites"`, `"species"` and `"strata"` contexts -- the
  `"residuals"` context is explicitly refused for CCA (a CCA has
  no residuals in the chi-square / distance space to resample);
  `EO_report_bundle()` accepts `EO_cca`; `EO_preflight()` now
  signals that a gradient above 4 SD suggests CCA when
  environmental variables are available to test.
* Scope reversal, documented: the original proposal excluded CCA
  ("CCA deliberately out of scope"); on 2026-12-10 the exclusion
  was reversed for the linear and partial CCA, justified by the
  proposal `Proposta-CCA-EcoOrd.md` (ter Braak & Verdonschot 1995;
  Greenacre, stacked tables): CCA is the direct ordination for
  long gradients with unimodal responses, the case in which
  RDA/dbRDA are inadequate. PCA stays out of scope. The README and
  the documentation of `EO_cca()` and `EO_cap()` now state
  explicitly that CAP (Anderson & Willis 2003, PCoA + LDA) is a
  different method from CCA; "PCCA" is never used on its own
  ("partial CCA" in full, "poly-CCA" for the polynomial CCA).
* Verification: `EO_cca()` matches `vegan::cca()` to 1e-8 on
  eigenvalues and scores (up to sign), the partial CCA matches
  `vegan::cca()` with `Condition()`, and with a single categorical
  restriction the CCA eigenvalue equals the first eigenvalue of
  the CA of the group-aggregated table (Greenacre's stacked
  tables, columns stacked).
* `EO_cca_nonlinear()`: nonlinear canonical correspondence
  analysis (Zhou et al. 2023) with an original five-step engine
  (there is no CRAN engine for NCCA or for poly-CCA to
  orchestrate): chi-square transformation, expansion with the
  five nonlinear functions (`x^2`, `(x+1)^-3`, `log(x+1)`,
  `sin(x)`, `sqrt(x+1)`), correlation screening with the `n - 1`
  cap, LASSO selection per species (`glmnet::cv.glmnet()`,
  `lambda.1se`; the LASSO only selects, the fit is OLS),
  cross-term interactions by the improved heuristic
  optimal-quadratic approximation, axes from the fitted values
  with the standard CCA scores (validated against
  `vegan::cca()` to 1e-14 in the linear case), biplot strategies
  1 and 2, and the permutation test of eq. 14. The function
  refuses -- never falling back silently to the linear CCA --
  when no nonlinear term is selected, when the LASSO selects
  nothing for any species, or when `n - 1 - m <= 0`.
* `EO_cca_compare()`: difference test between the nonlinear and
  the linear CCA (Zhou et al. 2023, eq. 15, permutation
  pseudo-F). The NCCA is recommended only when this test
  rejects; the result is attached to the NCCA object and shown
  by its `print()` / `summary()`.
* Integration: `EO_table()` gains a method for
  `EO_cca_nonlinear` (`what = "eigenvalues"`, `"species"` and
  `"terms"` -- the per-species selected terms with adjusted R^2
  before and after the interactions, the auditable equivalent
  of Table 6 of Zhou et al. 2023); `EO_plot()` / `EO_biplot()`,
  `EO_scree()`, `EO_contrib_plot()` and `EO_plot_3d()` accept
  NCCA objects; `EO_bootstrap()` and `EO_stability()` accept
  NCCA objects in the `"sites"`, `"species"` and `"strata"`
  contexts -- the `"residuals"` context is explicitly refused
  for the NCCA as for the CCA; `EO_report_bundle()` accepts
  NCCA objects. `glmnet (>= 5.2)` is a new `Imports`
  dependency. "PCCA" is never used on its own ("partial CCA"
  in full, "poly-CCA" for the polynomial CCA).
* Verification (Phase 7C): simulation in the design of Zhou et
  al. (2023), Tables 1-2 (see `working/sim-zhou-7C.R` and the
  Phase 7C report for the numbers); on data simulated with
  known nonlinear responses the NCCA explains 72.3% of the
  total variance against 46.8% for the linear CCA and wins the
  difference test, while on data simulated with linear responses
  it does not win. The spider data of Zhou et al. could not be
  reproduced: the raw data are not shipped with the article and
  were not recovered (see the Phase 7C report).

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
