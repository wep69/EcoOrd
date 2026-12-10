# EcoOrd

**EcoOrd 0.6.0** — ordination for ecological data, with interpretation,
diagnostics, auditable reporting, bootstrap uncertainty and publication
graphics.

Community data (sites x species) are usually sparse, with long gradients
and ecologically meaningful distances that are not Euclidean. The
established engines (`vegan`, `ape`) compute the ordinations; EcoOrd
orchestrates them and adds what they do not deliver: a pre-flight
diagnostic, a consolidated interpretation table, and a report of what a
correction for negative eigenvalues actually changed in the scores.

Methods follow Legendre & Legendre (2012), *Numerical Ecology*, 3rd ed.,
chapters 7 and 9. Principal components analysis (PCA) is deliberately
out of scope. Canonical correspondence analysis (CCA) was deliberately
out of scope in the original proposal, but the exclusion was reversed
on 2026-12-10 for the linear and partial CCA: CCA is the direct
ordination for long gradients with unimodal species responses, the case
in which RDA/dbRDA are inadequate (see `Proposta-CCA-EcoOrd.md`, based
on ter Braak & Verdonschot 1995 and Greenacre's stacked tables). The
nonlinear CCA is a separate, later phase. Note that `EO_cap()` is the
canonical analysis of principal coordinates of Anderson & Willis
(2003) — PCoA followed by linear discriminant analysis — a different
method from CCA, not a variant of it.

## Installation

Install from GitHub with `remotes` (install it first if needed):

```r
install.packages("remotes")
```

Quick install (no vignettes):

```r
remotes::install_github("wep69/EcoOrd")
```

Full install, with the 11 vignettes (requires pandoc; slower):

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

## Infographics

The 24 infographics of the package are collected in a single PDF atlas,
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
EO_cca(dune, ~ Management + A1, data = dune.env) # CCA, linear; + Condition() for partial CCA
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
eo_cap$trace_statistic          # 0.994
eo_cap$tests                    # permutation p = 0.01 for both
                                # loo_accuracy and trace (99 permutations)
eo_cap$manova_pillai_p          # 5.03e-12
eo_cap$confusion                # perfect: 15/15 "low" and 15/15 "high"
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
| `EO_plot_3d()` | Interactive 3D plot, justified only (static fallback) | `plotly` / `ggplot2` |
| `EO_report_bundle()` | Self-contained HTML report bundle | — |

## License

GPL (>= 2).
