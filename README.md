# EcoOrd

**EcoOrd 0.6.0.9064 (development candidate)** — ordination for ecological data, with interpretation,
diagnostics, auditable reporting, bootstrap uncertainty and publication
graphics.

Community data (sites x species) are usually sparse, with long gradients
and ecologically meaningful distances that are not Euclidean. The
established engines (`vegan`, `ape`) compute the ordinations; EcoOrd
orchestrates them and adds what they do not deliver: a pre-flight
diagnostic, a consolidated interpretation table, and a report of what a
correction for negative eigenvalues actually changed in the scores.

Use `EO_interpret(fit, lang = "pt")` for a bilingual structured summary of stored results, with descriptive metrics, reported tests and cautions. See the scientific interpretation vignette and `v20-unrestricted-interpretation` for axis diagnostics and dimensional screening. See also `v23-complementary-interpretation` for method-specific complementary diagnostics. Runtime validation is pending.

Methods follow Legendre & Legendre (2012), *Numerical Ecology*, 3rd ed.,
chapters 7 and 9. Principal components analysis (PCA) is deliberately
out of scope. Canonical correspondence analysis (CCA) was deliberately
out of scope in the original proposal, but the exclusion was reversed
on 2026-12-10 for the linear and partial CCA: CCA is the direct
ordination for long gradients with unimodal species responses, the case
in which RDA/dbRDA are inadequate (see vignette v11). The
nonlinear CCA is a separate, later phase. Note that `EO_cap()` is the
canonical analysis of principal coordinates of Anderson & Willis
(2003) — PCoA followed by linear discriminant analysis — a different
method from CCA, not a variant of it.

Use `EO_recommend(x, goal = "explore", lang = "pt")` for conditional method guidance without fitting. See `v24-method-decision`.

Use `EO_environment_importance(fit, lang = "pt")` for native environmental scores, weighted LC/WA correlations and conditional term effects in linear constrained ordination. Additional marginal tests require an explicit request; see `v28-environment-importance`.

Use `EO_metric_plot()` with unranked explicit metric tables for lollipops, bars, heatmaps, cumulative contributions, qualified Pareto displays and verified LC correlation circles. Original values, ranking provenance and alt text remain accessible; see `v30-metric-graphics`.

Use `EO_metric_bootstrap()` with an explicit `EO_design_audit()` declaration for conditional metric intervals and Top N frequency; inspect effective counts and failures. `EO_metric_bootstrap_plot()` draws the available intervals. See `v31-metric-bootstrap`. Use `EO_metric_stability()` for rank distributions, Top N, concordance, sign and signed-profile direction diagnostics; see `v50-metric-stability`. Supply precomputed metric tables and metric bootstrap results explicitly to `EO_report_bundle(metric_sections=..., metric_bootstraps=...)`; see `v32-integrated-metric-report`.

## Source distribution integrity

See the [final 10E validation guide](inst/validation/VALIDACAO_FINAL_10E.md) for external SHA-256 verification, local validation and evidence-bound review. The source ZIP is not an R CMD build artifact.

## Documentation of the source candidate

See the [technical manual](inst/documentation/manual.html), [PDF manual](inst/documentation/manual.pdf), [source catalog](inst/documentation/catalogo.html) and [article proposal](inst/documentation/proposta-artigo.md). The source catalog links to extracted package files; vignette compilation and candidate numerical validation remain pending. Archived figures and cookbook outputs are historical.

## Local validation

For the current development candidate, follow `inst/validation/VALIDACAO_LOCAL_10B.md` for the staged Windows-friendly runner. Native validation and scientific review remain pending.

**Validation evidence for candidate 0.6.0.9064 (dist5, 20/12/2026):** technical validation PASS — `R CMD check --as-cran` 3 NOTEs / 0 ERROR / 0 WARNING, testthat 2,847 passed, win-builder R-release 3 NOTEs, macOS (arm64 + x86_64) 3 NOTEs; the official `--release-suite` scientific calibration was **not completed** (PENDING_EVIDENCE; partial results saved for future work). See [`VALIDACAO_10E/README.md`](VALIDACAO_10E/README.md) and the [final report](VALIDACAO_10E/RELATORIO_FINAL_VALIDACAO_10E.md).

## Installation

Install from GitHub with `remotes` (install it first if needed):

```r
install.packages("remotes")
```

Quick install (no vignettes):

```r
remotes::install_github("wep69/EcoOrd")
```

Full install, with the 65 vignette sources (requires pandoc; slower):

```r
remotes::install_github("wep69/EcoOrd", build_vignettes = TRUE)
```

Install with all dependencies, including the packages in `Suggests`
(`ade4`, `plotly`, `knitr`, `rmarkdown`, `testthat` and others), and
upgrade packages already installed:

```r
remotes::install_github("wep69/EcoOrd", dependencies = TRUE, upgrade = "always")
```

Use `upgrade = "ask"` instead of `"always"` if you prefer to confirm
each upgrade interactively. A short `pak` alternative:

```r
# install.packages("pak")
pak::pkg_install("wep69/EcoOrd")
```

Use `EO_plot_theme()`, `EO_plot_palette()`, `EO_plot_number()`, `EO_plot_math()` and `EO_plot_profile()` for explicit styling and export settings. Main ordination plots accept `decimal_mark` without changing numeric data. See `v33-graphic-style`. Runtime and visual validation pending.

## Infographics

The 28 SVG infographics of the package are collected in a single PDF atlas,
[`inst/infographics/atlas-infograficos.pdf`](inst/infographics/atlas-infograficos.pdf),
with the editable SVG files in `inst/infographics/svg/`, an HTML index
(`inst/infographics/indice.html`) and a catalogue
(`inst/infographics/catalogo-infograficos.csv`). The atlas PDF is a
binary asset and is added to the repository separately; the SVGs, index
and catalogue are in this repository.

## Usage

```r
library(EcoOrd)

data(dune, package = "vegan")
data(dune.env, package = "vegan")

EO_preflight(dune)          # zeros, rare species, gradient length
eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
EO_table(eo)                # eigenvalues, broken-stick, Kaiser-Guttman
EO_nmds(dune, distance = "bray", k = 2, seed = 1)
EO_ca(dune)
EO_dca(dune)
EO_dbrda(dune, ~ Management + A1, data = dune.env, distance = "bray")
EO_cap(dune, grouping = dune.env$Management, distance = "bray")
EO_rda(dune, ~ Management + A1, data = dune.env)
EO_varpart(dune, ~ Management, ~ A1, data = dune.env)
EO_test("permanova", formula = dune ~ Management, data = dune.env)
EO_bootstrap(eo, context = "sites", B = 999)   # CIs for eigenvalues and scores
EO_stability(eo)                               # per-axis stability
eo_cca <- EO_cca(dune, ~ Management + A1, data = dune.env) # CCA, linear; + Condition() for partial CCA
EO_cca_species(eo_cca)                         # species optima and tolerances
EO_nmds_stress(dune, distance = "bray", k = 2) # stress over random starts
EO_plot(eo, group = dune.env$Management)       # ordination plot (Okabe-Ito, alt text)
EO_scree(eo)                                   # scree plot with broken-stick
EO_shepard(EO_nmds(dune, distance = "bray", k = 2, seed = 1))
EO_plot_3d(eo, group = dune.env$Management)    # interactive 3D, justified only
```

## Self-contained examples

Each example below is copy-paste runnable: it first simulates its own
data with a fixed seed, so nothing needs to exist beforehand. All six
use the same simulated community — 30 sites along a continuous
moisture gradient, 15 species with Gaussian (unimodal) responses —
and were executed with EcoOrd 0.6.0; the values quoted are the
executed values, not illustrations.

### 1. PCoA — `EO_pcoa()`

```r
library(EcoOrd)

set.seed(20261209)
n <- 30; p <- 15
grad <- seq(0, 3, length.out = n)       # continuous moisture gradient
opt <- runif(p, 0, 3)                   # species optima along the gradient
tol <- runif(p, 0.4, 0.9)
comm <- matrix(0, n, p)
for (j in seq_len(p)) {
  mu <- 15 * exp(-((grad - opt[j])^2) / (2 * tol[j]^2)) + 0.5
  comm[, j] <- rpois(n, mu)
}
colnames(comm) <- paste0("sp", seq_len(p))

eo_pcoa <- EO_pcoa(comm, distance = "bray", correction = "lingoes")
eo_pcoa$eigenvalues[1:4]      # 3.1237, 0.8465, 0.2496, 0.2192
eo_pcoa$n_negative_before     # 11 negative eigenvalues before correction
eo_pcoa$correction_constant   # 0.0981 (Lingoes constant)
EO_table(eo_pcoa)[1:3, ]      # PCoA1: 44.29% of inertia, retained by
                              # broken-stick (13.32%); PCoA2: 12.00%
cor(eo_pcoa$site_scores[, 1], grad)   # 0.9719: axis 1 recovers the gradient
```

### 2. NMDS — `EO_nmds()`

```r
library(EcoOrd)

set.seed(20261209)
n <- 30; p <- 15
grad <- seq(0, 3, length.out = n)
opt <- runif(p, 0, 3)
tol <- runif(p, 0.4, 0.9)
comm <- matrix(0, n, p)
for (j in seq_len(p)) {
  mu <- 15 * exp(-((grad - opt[j])^2) / (2 * tol[j]^2)) + 0.5
  comm[, j] <- rpois(n, mu)
}
colnames(comm) <- paste0("sp", seq_len(p))

eo_nmds <- EO_nmds(comm, distance = "bray", k = 2, nstarts = 20, seed = 1)
eo_nmds$stress                # 0.0524 (k = 2; excellent by Kruskal's rule)
eo_nmds$stress_table          # stress by k: k = 1, min 0.0896;
                              # k = 2, min 0.0524, median 0.0558;
                              # k = 3, min 0.0372
cor(eo_nmds$site_scores[, 1], grad)   # 0.9763
```

### 3. CA — `EO_ca()`

```r
library(EcoOrd)

set.seed(20261209)
n <- 30; p <- 15
grad <- seq(0, 3, length.out = n)
opt <- runif(p, 0, 3)
tol <- runif(p, 0.4, 0.9)
comm <- matrix(0, n, p)
for (j in seq_len(p)) {
  mu <- 15 * exp(-((grad - opt[j])^2) / (2 * tol[j]^2)) + 0.5
  comm[, j] <- rpois(n, mu)
}
colnames(comm) <- paste0("sp", seq_len(p))

eo_ca <- EO_ca(comm)
eo_ca$eigenvalues[1:4]        # 0.5318, 0.1457, 0.0357, 0.0252
sum(eo_ca$eigenvalues)        # total inertia 0.8124
EO_table(eo_ca)[1:3, ]        # CA1: 65.45% of inertia; CA2: 17.93%
cor(eo_ca$site_scores1[, 1], grad)    # -0.9801 (sign is arbitrary in CA)
```

### 4. dbRDA — `EO_dbrda()`

```r
library(EcoOrd)

set.seed(20261209)
n <- 30; p <- 15
grad <- seq(0, 3, length.out = n)
opt <- runif(p, 0, 3)
tol <- runif(p, 0.4, 0.9)
comm <- matrix(0, n, p)
for (j in seq_len(p)) {
  mu <- 15 * exp(-((grad - opt[j])^2) / (2 * tol[j]^2)) + 0.5
  comm[, j] <- rpois(n, mu)
}
colnames(comm) <- paste0("sp", seq_len(p))
env <- data.frame(moisture = grad,
                  management = factor(sample(rep(c("A", "B"), each = 15))))

eo_dbrda <- EO_dbrda(comm, ~ moisture + management, data = env,
                     distance = "bray", permutations = 99, seed = 1)
eo_dbrda$r_squared             # 0.4382
eo_dbrda$adj_r_squared         # 0.3966
eo_dbrda$global_test           # F = 10.53, p = 0.01 (99 permutations)
eo_dbrda$terms_table           # moisture: F = 20.16, p = 0.01,
                               # 95.7% of the constrained inertia;
                               # management: F = 0.90, p = 0.46
eo_dbrda$eigenvalues_constrained[1:2]   # 2.9651, 0.1260
```

### 5. CAP — `EO_cap()`

The original CAP of Anderson & Willis (2003): PCoA followed by
linear discriminant analysis on the first `m` axes, with `m` chosen
by leave-one-out classification success. This is NOT dbRDA and NOT
`vegan::capscale()`.

```r
library(EcoOrd)

set.seed(20261209)
n <- 30; p <- 15
grad <- seq(0, 3, length.out = n)
opt <- runif(p, 0, 3)
tol <- runif(p, 0.4, 0.9)
comm <- matrix(0, n, p)
for (j in seq_len(p)) {
  mu <- 15 * exp(-((grad - opt[j])^2) / (2 * tol[j]^2)) + 0.5
  comm[, j] <- rpois(n, mu)
}
colnames(comm) <- paste0("sp", seq_len(p))
moisture_class <- factor(ifelse(grad < 1.5, "low", "high"))

eo_cap <- EO_cap(comm, grouping = moisture_class, distance = "bray",
                 permutations = 99, seed = 1)
eo_cap$m                        # 2 axes chosen
eo_cap$loo_accuracy             # 1.000 (leave-one-out classification)
eo_cap$trace_statistic          # corrected canonical trace
eo_cap$tests                    # permutation results and MC SE
eo_cap$manova_pillai_p          # NA because m was selected
eo_cap$confusion                # conditional LOO confusion matrix
# Numeric comments for m and accuracy are historical 0.6.0 results.
# Recompute with the development candidate before citing.
```

### 6. CCA — `EO_cca()`

Canonical correspondence analysis (ter Braak 1986; ter Braak &
Verdonschot 1995), linear and partial (`Condition()`). This is NOT
CAP (`EO_cap()`, Anderson & Willis 2003, PCoA + LDA): different
geometry, different question. The values below are the executed
values with EcoOrd 0.6.0.

```r
library(EcoOrd)

set.seed(20261209)
n <- 30; p <- 15
grad <- seq(0, 3, length.out = n)       # continuous moisture gradient
opt <- runif(p, 0, 3)                   # species optima along the gradient
tol <- runif(p, 0.4, 0.9)
comm <- matrix(0, n, p)
for (j in seq_len(p)) {
  mu <- 15 * exp(-((grad - opt[j])^2) / (2 * tol[j]^2)) + 0.5
  comm[, j] <- rpois(n, mu)
}
colnames(comm) <- paste0("sp", seq_len(p))
env <- data.frame(moisture = grad,
                  management = factor(sample(rep(c("A", "B"), each = 15))))

eo_cca <- EO_cca(comm, ~ moisture + management, data = env,
                 permutations = 99, seed = 1)
eo_cca$eigenvalues_constrained     # 0.5142, 0.0066
eo_cca$total_inertia               # 0.8124
eo_cca$constrained_share           # 0.6411 (64.1% of the total inertia)
eo_cca$global_test                 # F = 24.12, p = 0.01 (99 permutations)
EO_cca_species(eo_cca)[1:3, ]      # CCA1 optima: sp1 -0.373, sp2 0.692,
                                   # sp3 -0.025; tolerances 0.527, 0.483, 0.585
cor(eo_cca$site_scores1[, 1], grad) # 0.9834: axis 1 recovers the gradient
```

## Functions (Phases 2-6)

| Function | Method | Engine |
|---|---|---|
| `EO_preflight()` | Pre-flight diagnostic | `vegan::decorana()`, `ape::pcoa()` |
| `EO_pcoa()` | Principal coordinates analysis | `ape::pcoa()` |
| `EO_nmds()` | Non-metric multidimensional scaling | `vegan::metaMDS()` / `monoMDS()` |
| `EO_ca()` | Correspondence analysis | `vegan::cca()` |
| `EO_dca()` | Detrended correspondence analysis | `vegan::decorana()` |
| `EO_table()` | Consolidated interpretation table | — |
| `EO_dbrda()` | Distance-based redundancy analysis | `vegan::dbrda()` |
| `EO_cap()` | Canonical analysis of principal coordinates (Anderson & Willis 2003) | `ape::pcoa()` + `MASS::lda()` |
| `EO_rda()` | RDA on Hellinger/chord-transformed data | `vegan::rda()` + `vegan::decostand()` |
| `EO_cca()` | Canonical correspondence analysis, linear and partial | `vegan::cca()` |
| `EO_cca_species()` | Species optima and tolerances of a CCA | — |
| `EO_varpart()` | Variation partitioning (2-4 tables) | `vegan::varpart()` |
| `EO_test()` | PERMANOVA / ANOSIM / Mantel / partial Mantel | `vegan::adonis2()` / `anosim()` / `mantel()` |
| `EO_envfit()` | Environmental vectors and factors | `vegan::envfit()` |
| `EO_forward_sel()` | Forward selection, Blanchet double criterion | `vegan::rda()` / `vegan::dbrda()` / `vegan::cca()` |
| `EO_bootstrap()` | Bootstrap CIs, five contexts, Procrustes alignment | refits of the above engines |
| `EO_stability()` | Per-axis bootstrap stability | `vegan::procrustes()` |
| `EO_nmds_stress()` | NMDS stress over random starts | `vegan::monoMDS()` |
| `EO_plot()` | Ordination plot (2D, Okabe-Ito, ellipses, arrows) | `ggplot2` |
| `EO_plot_alt_text()` | Alt text of an EcoOrd plot | — |
| `EO_save_plot()` | Save a plot (300/600 dpi, PDF/SVG, `.alt.txt`) | `ggplot2::ggsave()` |
| `EO_scree()` | Scree plot with broken-stick | `ggplot2` |
| `EO_shepard()` | Shepard diagram of an NMDS solution | `ggplot2` |
| `EO_biplot()` | Biplot / triplot (sites + species + environment) | `ggplot2` |
| `EO_dist_heatmap()` | Ordered dissimilarity heatmap | `ggplot2` |
| `EO_contrib_plot()` | Species contributions per axis | `ggplot2` |
| `EO_metric_plot()` | Table-driven metric graphics with auditable rows | `ggplot2` |
| `EO_plot_3d()` | Interactive 3D plot, justified only (static fallback) | `plotly` / `ggplot2` |
| `EO_report_bundle()` | Self-contained HTML report bundle | — |

## License

GPL (>= 2).

## Experimental-unit audit (development checkpoint 01B)

Use `EO_design_audit(site_id, unit_id, design, block, time, coordinates)` to declare observation identity and inspect repeated units before fitting. The diagnostic does not create a permutation scheme. Row-wise permutation and within-block site bootstrap do not automatically respect repeated, clustered or spatial observations. Check randomization and exchangeability for the specific hypothesis. Named inputs with incompatible site order are rejected when the identities are informative; positional legacy inputs cannot establish correspondence. Align data explicitly.

## Explicit permutation plans (development 0.6.0.9003)

Use `EO_design_audit()` followed by `EO_permutation_plan()` to declare the
site-index permutation design and record its size. Supply the plan in
`permutations` to `EO_test()`, `EO_rda()`, `EO_dbrda()`, `EO_cca()`,
`EO_envfit()` or `EO_forward_sel()`. The engine still computes the test.
See `?EO_permutation_plan` and `inst/validation/permutation-contracts.md`
for restrictions and unresolved gates. Runtime validation is pending.

### Nonlinear CCA inference in development version 0.6.0.9005

The corrected default reruns selection and tuning under raw-row permutation. `permutation_mode = "legacy"` reproduces the historical approximation only; `legacy_frequency` is not a calibrated p-value. Eq. 15 is exploratory under global exchangeability. Historical cookbook and printed cheatsheets are not current numerical evidence.

### Geometry audit 01F (development candidate)

Procrustes concordance is now symmetric and normalized, while bootstrap alignment preserves the sampled reference centroid. PCoA and dbRDA record actual distance corrections and negative inertia diagnostics. Frozen cookbook outputs predate these changes; regenerate after local R validation. See `inst/validation/RELATORIO_01F.md`.


## Local validation of the development candidate

Use the portable Python driver documented in `inst/validation/VALIDACAO_LOCAL_01G.md`. The historical cookbook and compiled PDFs refer to earlier releases. A successful structural check alone does not certify numerical correctness.

## Multivariate dispersion diagnostics

`EO_permdisp()` tests group dispersion; `EO_permanova_diagnostic()` reports one-factor PERMANOVA and PERMDISP together. See `v13-dispersion`. Neither test automatically authorizes or invalidates the other. Development candidate, R validation pending.

`EO_prc()` wraps principal response curves for complete repeated profiles, with explicit reference treatment, optional whole-profile permutation plan, and species weights. `EO_plot_prc()` displays curves or weights. See `v14-prc`. Runtime validation pending.

## Spatial eigenfunctions

Use `EO_dbmem()` with explicit Cartesian site coordinates and distance units, `EO_spatial_screen()` for exploratory marginal ranking, `EO_spatial_rda()` for a user-selected subset and adjusted environmental/spatial partition, and `EO_plot_mem()` for observed-site maps. The optional engine is `adespatial`. No automatic selection, spatial permutation inference, interpolation or prediction is performed. See `v15-spatial-dbmem`. R validation remains pending.

## Three-table analysis

`EO_rlq()` uses optional `ade4` for weighted RLQ. `EO_fourthcorner()` uses models 2 and 4 and their maximum p-value, with explicit justification of unrestricted site and species exchangeability. See `v16-rlq-fourthcorner`. Candidate functions await R validation.

## Indicator species and SIMPER

`EO_indicator()` delegates IndVal to optional `indicspecies`. `EO_simper()` describes Bray-Curtis contributions via `vegan`; permutation inference is opt-in and requires an exchangeability rationale. `EO_plot_species_association()` draws bars, lollipops and heatmaps. See `v17-species-association`. Runtime validation pending.

### Model-based pilot

`EO_gllvm()` provides latent scores and diagnostics; `EO_mvabund()` provides additive species GLMs with optional global PIT-trap resampling. Both require a declared independent-site design. See `v18-model-based`. These optional workflows are development candidates, not validated R results.

## Method capabilities

`EO_capabilities()` inventories the 22 table-bearing classes, engine versions, inference, plots, bootstrap and report support. Availability is not scientific validation. See `inst/validation/RELATORIO_02I.md` and `VALIDACAO_LOCAL_02I.md`.

For constrained ordinations, `EO_interpret()` reports conditioned, constrained and residual inertia separately. Explicit `EO_constrained_diagnostics()` adds marginal and axis tests and permutation-adjusted CCA R-squared. See `v21-constrained-interpretation`. Runtime validation pending.

Detailed CAP, nonlinear CCA and multivariate test interpretation is available in `EO_interpret()$inference`; see `v22-inference-interpretation`. Runtime validation pending.

The report now embeds `EO_interpret()` for the primary fit and supplied auxiliary analyses. Pass `recommendation = EO_recommend(...)` explicitly and `supplementary = list(...)` for additional scientific readings. `lang` controls the new sections, not legacy figure labels; `bootstrap = FALSE` avoids new resampling. See `v25-integrated-interpretation-report`. Runtime validation pending.

### Contribution geometry

`EO_contributions()` distinguishes absolute inertia, relative contributions and cos2 in a declared real basis. DCA summaries are descriptive; constrained site contributions use LC scores. See `v26-contribution-geometry`.

`EO_species_projection()` supplies descriptive species centroids, correlations and selected/full-basis R-squared for PCoA, NMDS, dbRDA and CAP. Nonlinear CCA also supports fitted inertia via `EO_contributions()`. See `v27-species-projection`. Runtime validation is pending.

`EO_table(fit, "contributions", entity = "species")` exposes intrinsic or descriptive contributions where applicable. `species_projection` and `species_fit` expose supplementary species results; `environment_associations` and related environmental views retain their original metrics. `EO_rank_table()` ranks by a declared metric, with display-only filters and no renormalization. `EO_metric_dictionary()` documents the units and additive scope. See `v29-metric-tables`.

For auditable unconstrained 2D plots, use `EO_ordination_2d()`; see `v34-unrestricted-2d`. Conditional mean ellipses require a declared independent-unit design and ignore axis uncertainty.

For auditable constrained biplots and triplots, use `EO_constrained_2d()`; see `v35-constrained-2d`. LC/WA are distinguished, and NCCA unsigned strategy 2 magnitudes are not directions.

For equal-unit interactive 3D ordination and vector-exportable orthogonal projections, use `EO_ordination_3d()`; see `v36-ordination-3d`. Projected hulls are planar, not 3D hulls.

For complementary graphics, `EO_complementary_plot()` provides method-specific views with stored source and pre-statistic plot data, signed adjusted fractions, spatial diagnostics and bilingual captions. See `v37-complementary-graphics`. No additional tests are performed.

`EO_diagnostic_plot()` provides bilingual diagnostic graphics from stored results; `EO_sensitivity_compare()` compares explicitly supplied fits by matched site IDs and standardized shape. See `v38-diagnostic-sensitivity`. No automatic refit, removal or inference.

`EO_plot_panel()` composes existing static figures with external tags. Supply figures or panels to `EO_report_bundle(figure_sections = ...)`; opt in to stored graphical tables with `figure_audit = TRUE`. Widgets remain separate HTML exports. See `v39-graphic-integration`.

`EO_publication_table()` separates unchanged numeric source data, editorial display strings and bilingual column metadata. Supports explicit stored inference and metric bootstrap views without new tests; see `v40-publication-tables`. HTML and LaTeX export is provided by `EO_export_table()`.

`EO_publication_catalog()` lists method-specific publication views, including original and additional stored tests. See `v41-method-publication-tables`. No tests are run to produce these views.

`EO_export_table()` writes prepared publication displays to HTML or LaTeX, with literal text escaping and optional standalone documents. See `v42-table-export-html-latex`. LuaLaTeX or XeLaTeX is recommended; no compiler is called by R.

`EO_export_table()` also writes editable Word tables using optional `officer` and `flextable`. See `v43-table-export-docx` for layout, numbering and template options.

`EO_export_table()` exports XLSX (optional `openxlsx`) with six separate data and documentation sheets and UTF-8 CSV with international or Brazilian locale. See `v44-table-export-xlsx-csv` for precision, literal text and import limitations.

Use `EO_export_collection()` to export prepared tables in multiple formats into a new directory with an integrity manifest and session metadata. Use `EO_report_bundle(publication_tables=...)` to embed the same editorial tables; see `v45-publication-integration`.

Editorial audit: prepared table exports reject stale display strings and missing counts; numbered collections avoid duplicate LaTeX caption labels. See `v46-editorial-audit` and `inst/validation/VALIDACAO_LOCAL_06G.md`.

Use `EO_bootstrap(fit, design = EO_design_audit(...))` for declared independent sites, fixed blocks or whole independent clusters, with percentile or normal intervals. Inspect `audit`, `draw_indices`, `resampling_summary` and effective counts. See `v47-bootstrap-design`. Parametric and spatial simulation require additional model-specific development. Runtime validation pending.

Use `EO_axis_alignment()` to compare explicitly matched configurations before rotation. `EO_bootstrap(..., alignment_policy = "ordered_scores")` optionally masks uncertain ordered positive spectral scores for supported methods while retaining accepted eigenvalues. See `v48-axis-identifiability`.

Use `EO_bootstrap_interval()` for stored statistics, explicit BCa deletion inputs, conditional quantile Monte Carlo rank bounds and Bonferroni families. See `v49-bootstrap-calibration`.

### Joint ordination stability (07E)

`EO_subspace_stability()` summarizes pre-rotation bootstrap geometry. `EO_sensitivity_batch()` compares all pairs of explicitly fitted scenarios on identical site sets. `EO_third_axis_stability()` combines descriptive support with the existing method-specific 3D screen. `EO_stability_plot()` and `EO_report_bundle(stability_sections = list(...))` expose stored results. R validation remains pending.

### Prospective calibration (08A)

Local protocol `inst/validation/calibrate_pcoa_08A.R` evaluates ordered covariance eigenvalue intervals for Euclidean PCoA using known population spectra. See `v52-pcoa-calibration`. Run only after installing the candidate; coverage results remain pending.

### Prospective calibration (08B)

`inst/validation/calibrate_constrained_08B.R` extends the prospective experiment to CA, CCA, Hellinger RDA and Euclidean dbRDA. See `v53-constrained-calibration`; use `--calibration-constrained` in the local validation driver. Empirical coverage remains pending.

### Prospective permutation calibration (08C)

`inst/validation/calibrate_permutation_08C.R` evaluates global test size and power with declared randomization units and independently calculated statistics. See `v54-permutation-calibration`; use `--calibration-permutation` in the local driver. Empirical EcoOrd results remain pending.

### Prospective dispersion calibration (08D)

`inst/validation/calibrate_dispersion_08D.R` evaluates joint PERMANOVA/PERMDISP rejection patterns under crossed location and scale effects, including imbalance and bias adjustment. See `v55-dispersion-calibration`; use `--calibration-dispersion` in the local driver. Native calibration pending.

### Prospective geometry calibration (08E)

`inst/validation/calibrate_geometry_08E.R` compares four geometry settings for Bray-Curtis and binary Jaccard with paired datasets and permutation plans. See `v56-geometry-calibration`; use `--calibration-geometry` in the local driver. Native calibration pending.


### Local prospective scientific validation (09A)

From the package source root, run `python inst/validation/run_local_validation.py --profile smoke --scientific-all smoke --output ../eo-smoke` for a workflow check, or `python inst/validation/run_local_validation.py --profile full --scientific-all calibration --output ../eo-full` for the full prospective studies. Output directories must be new. See `vignettes/v57-scientific-validation.Rmd` for limits and review requirements. Neither mode grants automatic scientific or release approval.

### Controlled performance benchmark (09B)

Use `python inst/validation/run_local_validation.py --profile smoke --benchmark smoke --output ../eo-bench-smoke` or replace `--benchmark smoke` with `--benchmark full` for 141 prospective attempts. See `v58-performance-benchmarks`. Times and R heap maxima are not yet measured; the benchmark is not a scientific or release gate.

### Numerical reference checks and version compatibility (09C)

Run `python inst/validation/run_local_validation.py --profile smoke --reference-check --output ../eo-ref-A` for 22 fixed method/fixture combinations and 158 endpoints. Repeat in a separately provisioned R/dependency environment and compare with `python inst/validation/reference_audit_09C.py --version 0.6.0.9057 --runs ../eo-ref-A ../eo-ref-B --output ../eo-ref-comparison.json`. See `v59-reference-validation`. Native results and cross-version evidence are pending; no dependency versions are installed automatically.

### Editorial validation (09D)

Run `python inst/validation/run_local_validation.py --profile smoke --editorial-check --output ../eo-editorial-smoke` for the bilingual prospective publication fixture; use a new output directory with `--profile full` for DOCX/XLSX as well. See `v60-editorial-validation` and `inst/validation/editorial-checklist-09D.csv`. Archived cookbook and infographic values are not current numerical evidence. Source checks and synthetic auditor tests are not R execution or visual certification.

### Release dossier (09E)

Use `python inst/validation/run_local_validation.py --release-suite --output ../eo-primary` for the prospective full suite. Run a secondary `--profile smoke --reference-check` in a different dependency environment and use `python inst/validation/release_audit_09E.py --primary ../eo-primary --secondary ../eo-secondary --output ../eo-dossier`. See `v61-release-dossier`. Historical criteria and outputs are not current evidence. No automatic release authorization.

### Candidate environment (10A)

For Windows 11, use `inst/validation/VALIDACAO_LOCAL_10A.md` and vignette v62. The legacy Windows guide is historical. `--dependency-lib` selects pre-provisioned libraries; R/Rscript identity, dependency versions and source portability are checked locally. R >= 4.1.0 remains declared, not validated.
