# EcoOrd Example Cookbook

> **HISTORICAL / HISTÓRICO: EcoOrd 0.6.0. These archived examples and numeric outputs predate the current development candidate. They have not been re-executed for this candidate. / Estes exemplos e resultados numéricos arquivados antecedem o candidato atual e não foram reexecutados para ele.**

One topic per public function (30 functions, EcoOrd 0.6.0 working
copy, 2026-12-10; the validated tarball is 0.6.0 from Phase 7C — see
`working/FASE7C-relatorio.md`). Each topic gives the minimal
executable example — the ecological example of the Rd page, run
verbatim — with its real captured output, and a pointer to the other
two examples (agronomic and diagnostic) on the same Rd page.

**How it was generated.** The examples were extracted from the Rd
pages with `tools::Rd2ex()` (`ex/*.R`), executed in R 4.6.2 against
the installed working copy, and the outputs captured
(`output/*-minimal.out.txt`). The evidence record is `evidence.json`:
per-example status, exit code, elapsed time, SHA-256 of the code and
of the captured output. All 31 Rd example files pass (30 functions +
the heavy NMDS example inside `\dontrun{}`, executed separately as
`EO_nmds-dontrun`). `EO_forward_sel` has a fourth example (CCA),
listed under its topic. No value in this cookbook was invented:
every output block below is the captured output of the code above
it, trimmed only in length (first 30 lines; the full output is in
`output/`).

**Note on plot functions.** Examples that return a graphic object
(`EO_plot()`, `EO_biplot()`, `EO_scree()`, `EO_shepard()`,
`EO_dist_heatmap()`, `EO_contrib_plot()`, `EO_plot_3d()`) produce no
console output; the run is recorded as passed with exit code 0 and
the topic says so explicitly.

---

## EO_biplot — Biplot and triplot

`EO_biplot()` draws sites and species together (a biplot), and sites, species and environmental arrows together when `envfit` is supplied (a triplot). It is `EO_plot()` with `display = c("sites", "species")` and the species labels selective by default; see `EO_plot()` for the palette, theme, arrow scale and labelling rules. For dbRDA, when `envfit` is `NULL`, the predictor biplot scores stored in the object are drawn as stored (vegan returns them in ordination units). For CCA, when `envfit` is `NULL`, the biplot scores stored in the object (scaling 2) are drawn as stored, giving the CCA triplot. For the nonlinear CCA the biplot scores of `EO_cca_nonlinear()` are drawn the same way (strategy 2: one arrow per original variable; strategy 1: one arrow per column of `X*`).

Manual page: `man/EO_biplot.Rd`. Full Rd example: `ex/EO_biplot.R` (status **pass**, 9.79 s, output SHA-256 `79488488398f5f5a…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: RDA triplot of the dune vegetation (Hellinger)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env)
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture")],
                  permutations = 99, seed = 1)
  EO_biplot(eo, group = dune.env$Management, envfit = ef)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 6.31 s.

No console output: the example returns a graphic object (a `ggplot2` object; `EO_plot_3d()` returns a `plotly` htmlwidget when the 3D criterion is met, otherwise the static `ggplot2` fallback). Render it in an interactive session or save it with `EO_save_plot()`.

### The other two examples (in the Rd page)

- **Agronomic:** RDA biplot of the soil microbiota (DBC) without environmental arrows
- **Diagnostic:** CA biplot of the community simulated along a known gradient


## EO_bootstrap — Bootstrap uncertainty for ordinations

`EO_bootstrap()` quantifies the uncertainty of an ordination by refitting it on bootstrap resamples of the data, in one of five contexts, and returns bootstrap confidence intervals for the eigenvalues and for the (Procrustes-aligned) site scores. The design follows `SK_bootstrap_ci()` (ScottKnottX): percentile, normal and BCa intervals, with `B.used`, `B.failed`, seed and method recorded.

Manual page: `man/EO_bootstrap.Rd`. Full Rd example: `ex/EO_bootstrap.R` (status **pass**, 5.6 s, output SHA-256 `64fed23c6bc827d5…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: PCoA of the dune meadow vegetation,
# sites bootstrap, percentile intervals
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  bt
  bt$ci_eigenvalues
  bt$ci_scores[bt$ci_scores$axis == 1, ][1:3, ]
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 3.8 s.

Output:

```
  site axis    estimate    boot_se n_used       lower       upper
1    1    1 -0.36459688 0.06172739     16 -0.41988517 -0.22753423
5    2    1 -0.30281661 0.06362649     13 -0.30217866 -0.10739072
9    3    1 -0.07479045 0.03914496     10 -0.09742069  0.01778765
  lower_percentile upper_percentile lower_normal upper_normal lower_bca
1      -0.41988517      -0.22753423   -0.4855803 -0.243613420        NA
5      -0.30217866      -0.10739072   -0.4275222 -0.178110987        NA
9      -0.09742069       0.01778765   -0.1515132  0.001932267        NA
  upper_bca
1        NA
5        NA
9        NA
```

### The other two examples (in the Rd page)

- **Agronomic:** RDA of soil microbiota (DBC), species bootstrap with BCa intervals
- **Diagnostic:** community simulated along a known gradient; strata bootstrap (sites resampled within gradient terciles), so environments are never mixed


## EO_ca — Correspondence analysis (CA)

`EO_ca()` runs an (unconstrained) correspondence analysis (Legendre & Legendre 2012, section 9.2) via `vegan::cca()` without constraints, and adds the interpretation quantities that the engine leaves dispersed: row and column weights, absolute and relative contributions of sites and species per axis, quality of representation (squared cosines), and the identification of rare species that dominate axes.

Manual page: `man/EO_ca.Rd`. Full Rd example: `ex/EO_ca.R` (status **pass**, 3.29 s, output SHA-256 `e94f0d768dc7d0aa…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  summary(eo)
  EO_table(eo)
  EO_table(eo, what = "species")
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 3.02 s.

Output:

```
EcoOrd correspondence analysis (CA)
  Total inertia: 2.1153 
  Eigenvalues (first 4 ): 0.5360, 0.4001, 0.2598, 0.1760 
  Inertia explained by axis 1: 25.3%; axes 1-2: 44.3%
  Axis CA1 dominated by rare species: Agrostol, Eleopalu, Juncarti, Ranuflam, Callcusp
  Axis CA2 dominated by rare species: Airaprae, Anthodor, Empenigr, Hyporadi, Poatriv, Salirepe
  Axis CA3 dominated by rare species: Alopgeni, Juncbufo, Planlanc, Sagiproc, Trifprat
  Axis CA4 dominated by rare species: Elymrepe, Juncbufo, Lolipere, Rumeacet, Trifprat
    species axis          ctr         cos2
1  Achimill  CA1 3.597495e-02 6.262307e-02
2  Agrostol  CA1 1.139917e-01 2.387539e-01
3  Airaprae  CA1 1.373641e-02 2.618653e-02
4  Alopgeni  CA1 1.575674e-02 2.147370e-02
5  Anthodor  CA1 5.345607e-02 7.481437e-02
6  Bellpere  CA1 8.857921e-03 2.085956e-02
7  Bromhord  CA1 1.766800e-02 2.595487e-02
8  Chenalbu  CA1 4.906770e-04 7.838777e-04
9  Cirsarve  CA1 1.737098e-05 3.180607e-05
10 Comapalu  CA1 4.003139e-02 4.726278e-02
11 Eleopalu  CA1 2.118322e-01 2.797525e-01
12 Elymrepe  CA1 9.733264e-03 1.183104e-02
13 Empenigr  CA1 2.595416e-03 3.568611e-03
14 Hyporadi  CA1 1.788048e-02 2.708267e-02
15 Juncarti  CA1 7.979542e-02 9.963984e-02
16 Juncbufo  CA1 2.355752e-04 2.886236e-04
17 Lolipere  CA1 3.992355e-02 6.043823e-02
18 Planlanc  CA1 5.003497e-02 8.371102e-02
19  Poaprat  CA1 1.980182e-02 4.805268e-02
20  Poatriv  CA1 5.674392e-03 1.578245e-02
21 Ranuflam  CA1 9.265749e-02 1.901316e-01
... [39 more lines; full output: output/EO_ca-minimal.out.txt]
```

### The other two examples (in the Rd page)

- **Agronomic:** weed flora under three management systems (DIC), simulated with a fixed seed
- **Diagnostic:** community simulated along a known gradient; the first CA axis should recover the gradient


## EO_cap — Canonical analysis of principal coordinates (CAP)

`EO_cap()` implements the original canonical analysis of principal coordinates of Anderson & Willis (2003): a principal coordinates analysis (PCoA), followed by a linear discriminant analysis (`MASS::lda()`) on the first `m` principal coordinate axes, with `m` chosen by leave-one-out cross-validated classification success. This is the CAP of the article, and it is **not** the method of `vegan::capscale()` / `vegan::dbrda()` (see Details).

Manual page: `man/EO_cap.Rd`. Full Rd example: `ex/EO_cap.R` (status **pass**, 8.59 s, output SHA-256 `0175b3c9f2101f1e…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation, groups = Management
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cap(dune, grouping = dune.env$Management,
                distance = "bray", permutations = 99, seed = 1)
  eo
  eo$accuracy_by_m
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 4.63 s.

Output:

```
    m accuracy percent
1   1      0.4      40
2   2      0.6      60
3   3      0.6      60
4   4      0.5      50
5   5      0.5      50
6   6      0.6      60
7   7      0.6      60
8   8      0.6      60
9   9      0.8      80
10 10      0.7      70
```

### The other two examples (in the Rd page)

- **Agronomic:** weed flora under three management systems
- **Diagnostic:** 2 x 2 factorial with known effects; the four combinations are well separated, so classification should be high


## EO_cca — Canonical correspondence analysis (CCA), linear and partial

`EO_cca()` runs a (linear) canonical correspondence analysis (ter Braak 1986; ter Braak & Verdonschot 1995; Legendre & Legendre 2012, section 11.4) via `vegan::cca()`, and adds the interpretation quantities that the engine leaves dispersed: the inertia partition (total / conditional / constrained / residual), site and species scores in scalings 1 and 2, canonical coefficients, intra-set correlations of the environmental variables with the axes, species-environment correlations, absolute and relative contributions and quality of representation (cos2) of sites, species and environmental variables, species optima and tolerances, the identification of rare species that dominate axes, and permutation tests of the global model, of each axis and of each term, every p-value with its Monte Carlo standard error.

Manual page: `man/EO_cca.Rd`. Full Rd example: `ex/EO_cca.R` (status **pass**, 3.5 s, output SHA-256 `9abf7225916805cf…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation, CCA constrained by
# management and thickness of the A1 horizon
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
                permutations = 99, seed = 1)
  eo
  EO_table(eo)
  EO_cca_species(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 3.05 s.

Output:

```
     species axis      optimum   tolerance        N2 total_abundance occurrence
1   Achimill CCA1  0.236320204 0.489677085  6.095238              16          7
2   Agrostol CCA1 -0.180100104 0.734243466  9.142857              48         10
3   Airaprae CCA1 -1.223838587 0.387844032  1.923077               5          2
4   Alopgeni CCA1  0.268824026 0.377009702  6.612245              36          8
5   Anthodor CCA1 -0.234983719 0.830167035  5.727273              21          6
6   Bellpere CCA1  0.293868769 0.359198557  5.827586              13          6
7   Bromhord CCA1  0.397106197 0.107855588  4.591837              15          5
8   Chenalbu CCA1  0.409119987 0.000000000  1.000000               1          1
9   Cirsarve CCA1  0.433925550 0.000000000  1.000000               2          1
10  Comapalu CCA1 -1.041344036 0.064133474  2.000000               4          2
11  Eleopalu CCA1 -0.777494073 0.477159272  4.562044              25          5
12  Elymrepe CCA1  0.504157756 0.137841299  5.827586              26          6
13  Empenigr CCA1 -1.443236303 0.000000000  1.000000               2          1
14  Hyporadi CCA1 -1.010825638 0.727677280  2.454545               9          3
15  Juncarti CCA1 -0.466503085 0.740140338  4.909091              18          5
16  Juncbufo CCA1  0.416764939 0.015535469  3.755556              13          4
17  Lolipere CCA1  0.340112636 0.296854447 10.512500              58         12
18  Planlanc CCA1  0.125401983 0.439839904  6.377358              26          7
19   Poaprat CCA1  0.293130975 0.354037979 12.800000              48         14
20   Poatriv CCA1  0.371852833 0.236023148 11.372493              63         13
21  Ranuflam CCA1 -0.703247416 0.691649748  5.444444              14          6
22  Rumeacet CCA1  0.381634905 0.055874440  4.153846              18          5
23  Sagiproc CCA1  0.050858596 0.712904366  6.060606              20          7
24  Salirepe CCA1 -1.115678397 0.515744390  2.813953              11          3
25  Scorautu CCA1 -0.159913143 0.721881629 15.187500              54         18
26  Trifprat CCA1  0.362030343 0.069543682  2.454545               9          3
27  Trifrepe CCA1  0.012295066 0.637479700 12.340782              47         16
28  Vicilath CCA1 -0.072170359 0.311245027  2.666667               4          3
29  Bracruta CCA1 -0.212401032 0.682122268 12.703704              49         15
... [91 more lines; full output: output/EO_cca-minimal.out.txt]
```

### The other two examples (in the Rd page)

- **Agronomic:** weed flora under three management systems (DIC), partial CCA with month as the nuisance covariable (simulated with a fixed seed); the conditional inertia is the part partialled out
- **Diagnostic:** community simulated along a known gradient with known species optima; the first CCA axis should recover the gradient and the optima should recover the truth


## EO_cca_compare — Difference test between the nonlinear and the linear CCA

`EO_cca_compare()` tests whether the nonlinear CCA describes the data better than the linear CCA (Zhou et al. 2023, eq. 15). Both models can reject their own null hypothesis on nonlinear data (Table 2 of Zhou et al.: at alpha = 0.01 the linear CCA rejects in 96.8 alone does not justify reporting it instead of the linear CCA: only this difference test separates the two. The recommendation is therefore: use the NCCA only when this test rejects its null hypothesis of no difference at `alpha`.

Manual page: `man/EO_cca_compare.Rd`. Full Rd example: `ex/EO_cca_compare.R` (status **pass**, 20.77 s, output SHA-256 `1dcd01047410aa1b…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: spruce forest floor vegetation (varespec),
# NCCA vs linear CCA on soil pH, humus depth and bare soil
# (varechem); on this data the NCCA does not beat the linear
# CCA, and the test says so -- that is the point of the test
if (requireNamespace("vegan", quietly = TRUE)) {
  data(varespec, package = "vegan")
  data(varechem, package = "vegan")
  eo_l <- EO_cca(varespec, ~ pH + Humdepth + Baresoil,
                 data = varechem, permutations = 99, seed = 1)
  eo_nl <- EO_cca_nonlinear(varespec, ~ pH + Humdepth + Baresoil,
                            data = varechem, lambda = "min",
                            nperm = 19, seed = 1)
  cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 19, seed = 1)
  cmp
  cmp$ncca
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 13.19 s.

Output:

```
EcoOrd nonlinear canonical correspondence analysis (NCCA)
  Total variance var(Y*): 2.0832; explained var(Y-hat): 0.3931 (18.9%)
  Axes: 7; eigenvalues (first 4): 0.2991, 0.0575, 0.0330, 0.0025
  Nonlinear terms selected: 11 of 15 candidates (X_expand: 14 columns; X*: 8 columns)
  Permutation test (eq. 14): F = 0.2326, p = 0.0000 (Monte Carlo SE 0.0000, 19 permutations)
  Biplot strategy: strategy2 (scaling 2)
  Difference test vs linear CCA (eq. 15): F = -0.0279, p = 0.3158 (19 permutations); No significant difference between the NCCA and the linear CCA
  Recommendation: Keep the linear CCA: the NCCA does not describe the data significantly better.
```

### The other two examples (in the Rd page)

- **Agronomic:** weed community against moisture and fertiliser
- **Diagnostic:** community simulated with known nonlinear responses; the NCCA must beat the linear CCA here


## EO_cca_nonlinear — Nonlinear canonical correspondence analysis (NCCA)

`EO_cca_nonlinear()` runs a nonlinear canonical correspondence analysis (Zhou et al. 2023) with the five-step algorithm of the reference: chi-square transformation of the community matrix (eq. 1), an expanded explanatory matrix with nonlinear functions of the environmental variables, correlation screening, a LASSO per species (selection only - the fit is ordinary least squares, eq. 5), interactions by the improved heuristic optimal-quadratic approximation (cross terms only, eqs. 7-9), and axes from the fitted values (eq. 10), with biplot strategies 1 and 2 (eqs. 11-13) and the permutation test of eq. 14. The polynomial CCA (poly-CCA) of Makarenkov & Legendre (2002) is covered by the square term and the cross terms of step 3; there is no separate poly-CCA function, and "PCCA" is never used on its own in EcoOrd ("partial CCA" in full, "poly-CCA" for the polynomial CCA).

Manual page: `man/EO_cca_nonlinear.Rd`. Full Rd example: `ex/EO_cca_nonlinear.R` (status **pass**, 16.5 s, output SHA-256 `2ba4701f486170bc…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: spruce forest floor vegetation (varespec)
# against soil pH, humus depth and bare soil (varechem) -- few
# permutations so the example stays fast. `lambda = "min"` is
# used here because `lambda.1se` retains almost nothing on this
# sparse 44-species data. (The dune data cannot be used here:
# its environmental variables are factors, and the NCCA needs
# numeric variables.)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(varespec, package = "vegan")
  data(varechem, package = "vegan")
  eo_nl <- EO_cca_nonlinear(varespec, ~ pH + Humdepth + Baresoil,
                            data = varechem, lambda = "min",
                            nperm = 19, seed = 1)
  eo_nl
  EO_table(eo_nl)
  EO_table(eo_nl, what = "terms")
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 10.1 s.

Output:

```
    species
1  Callvulg
2  Empenigr
3  Rhodtome
4  Vaccmyrt
5  Vaccviti
6  Pinusylv
7  Descflex
8  Betupube
9  Vacculig
10 Diphcomp
11   Dicrsp
12 Dicrfusc
13 Dicrpoly
14 Hylosple
15 Pleuschr
16 Polypili
17 Polyjuni
18 Polycomm
19 Pohlnuta
20 Ptilcili
21 Barbhatc
22 Cladarbu
23 Cladrang
24 Cladstel
25 Cladunci
26 Cladcocc
27 Cladcorn
28 Cladgrac
29 Cladfimb
... [105 more lines; full output: output/EO_cca_nonlinear-minimal.out.txt]
```

### The other two examples (in the Rd page)

- **Agronomic:** weed community against soil moisture and fertiliser dose (simulated with a fixed seed); the responses are nonlinear in moisture, so nonlinear terms are selected
- **Diagnostic:** community simulated with known nonlinear responses (sinusoidal and quadratic); the NCCA must beat the linear CCA in the difference test


## EO_cca_species — Species optima and tolerances of a CCA

`EO_cca_species()` returns, for each species and each constrained CCA axis, the optimum (weighted average of the scaling-1 weighted-average site scores, weighted by the species' relative abundance across sites) and the tolerance (weighted standard deviation of those scores, with the Hill correction of ter Braak & Verdonschot 1995, Box 1: with `N2 = 1 / sum(w^2)` the effective number of occurrences, the tolerance is `sqrt(var * N2 / (N2 - 1))` when `N2 > 1` and `sqrt(var)` otherwise). The optimum estimates the species' environmental optimum when its response is symmetric; the tolerance estimates its niche breadth.

Manual page: `man/EO_cca_species.Rd`. Full Rd example: `ex/EO_cca_species.R` (status **pass**, 3.09 s, output SHA-256 `0faf8ed74baedc6b…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: optima and tolerances of the dune species
# on the management CCA axes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
                permutations = 99, seed = 1)
  sp <- EO_cca_species(eo)
  sp[sp$axis == "CCA1", ][order(-sp$tolerance[sp$axis == "CCA1"]), ][1:3, ]
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 3.3 s.

Output:

```
    species axis    optimum tolerance       N2 total_abundance occurrence
5  Anthodor CCA1 -0.2349837 0.8301670 5.727273              21          6
15 Juncarti CCA1 -0.4665031 0.7401403 4.909091              18          5
2  Agrostol CCA1 -0.1801001 0.7342435 9.142857              48         10
```

### The other two examples (in the Rd page)

- **Agronomic:** optima of the weed flora on the partial-CCA axis (month partialled out)
- **Diagnostic:** optima of the community simulated along a known gradient; the CCA1 optima should recover the known optima


## EO_contrib_plot — Contributions of species to the axes

`EO_contrib_plot()` draws, for each plotted axis, the absolute contributions (`ctr`, share of the axis inertia) of the top species from `EO_table(what = "species")`. The numbers are exactly those of that table, which stays the accessible textual version of the figure.

Manual page: `man/EO_contrib_plot.Rd`. Full Rd example: `ex/EO_contrib_plot.R` (status **pass**, 7.89 s, output SHA-256 `3f3feca4e6a19871…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: species contributions of the CA of the dune
# vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_ca(dune)
  EO_contrib_plot(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 5.64 s.

No console output: the example returns a graphic object (a `ggplot2` object; `EO_plot_3d()` returns a `plotly` htmlwidget when the 3D criterion is met, otherwise the static `ggplot2` fallback). Render it in an interactive session or save it with `EO_save_plot()`.

### The other two examples (in the Rd page)

- **Agronomic:** species contributions of the DCA of the weed flora (DIC)
- **Diagnostic:** species contributions of the RDA of the community simulated along a known gradient


## EO_dbrda — Distance-based redundancy analysis (dbRDA)

`EO_dbrda()` runs a distance-based redundancy analysis (Legendre & Anderson 1999) via `vegan::dbrda()`, and adds what the engine leaves dispersed: R-squared and adjusted R-squared, the contribution of each constrained axis and of each predictor, permutation tests of the global model and of each term, and the Monte Carlo standard error of every permutation p-value.

Manual page: `man/EO_dbrda.Rd`. Full Rd example: `ex/EO_dbrda.R` (status **pass**, 2.9 s, output SHA-256 `f583c9eca9551a1e…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation, Bray-Curtis, Lingoes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                  distance = "bray", permutations = 99, seed = 1)
  eo
  EO_table(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 2.8 s.

Output:

```
     axis eigenvalue pct_inertia cum_pct_inertia broken_stick_pct
1  dbRDA1 1.06185904  17.2998983        17.29990       18.6723140
2  dbRDA2 0.77428208  12.6146698        29.91457       13.4091561
3  dbRDA3 0.26189903   4.2668814        34.18145       10.7775771
4  dbRDA4 0.19858353   3.2353399        37.41679        9.0231912
5    MDS1 1.03689724  16.8932185        54.31001        7.7074017
6    MDS2 0.58212501   9.4840304        63.79404        6.6547701
7    MDS3 0.44649247   7.2742936        71.06833        5.7775771
8    MDS4 0.39547139   6.4430537        77.51139        5.0256974
9    MDS5 0.27165724   4.4258629        81.93725        4.3678027
10   MDS6 0.23594861   3.8440949        85.78134        3.7830074
11   MDS7 0.17557252   2.8604425        88.64179        3.2566916
12   MDS8 0.15513100   2.5274075        91.16919        2.7782227
13   MDS9 0.14714715   2.3973340        93.56653        2.3396262
14  MDS10 0.11737685   1.9123137        95.47884        1.9347679
15  MDS11 0.07833130   1.2761803        96.75502        1.5588281
16  MDS12 0.07244364   1.1802580        97.93528        1.2079509
17  MDS13 0.06463072   1.0529692        98.98825        0.8790035
18  MDS14 0.03813180   0.6212465        99.60949        0.5694060
19  MDS15 0.02396901   0.3905052       100.00000        0.2770083
   retained_broken_stick retained_kaiser_guttman
1                  FALSE                    TRUE
2                  FALSE                    TRUE
3                  FALSE                   FALSE
4                  FALSE                   FALSE
5                   TRUE                    TRUE
6                   TRUE                    TRUE
7                   TRUE                    TRUE
8                   TRUE                    TRUE
9                   TRUE                   FALSE
... [10 more lines; full output: output/EO_dbrda-minimal.out.txt]
```

### The other two examples (in the Rd page)

- **Agronomic:** weed flora under three management systems
- **Diagnostic:** 2 x 2 factorial with known effects; the interaction grouping should be recovered


## EO_dca — Detrended correspondence analysis (DCA)

`EO_dca()` runs a detrended correspondence analysis (Hill & Gauch 1980; Legendre & Legendre 2012, section 9.2) via `vegan::decorana()`, and reports axis lengths (in standard deviation units), eigenvalues, site and species scores and the number of segments used for detrending.

Manual page: `man/EO_dca.Rd`. Full Rd example: `ex/EO_dca.R` (status **pass**, 2.8 s, output SHA-256 `e527ce9f6b38275a…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation (gradient ~3.7 SD)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_dca(dune)
  eo
  EO_table(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 2.77 s.

Output:

```
  axis eigenvalue pct_inertia cum_pct_inertia broken_stick_pct
1 DCA1  0.5116675   24.189299        24.18930         52.08333
2 DCA2  0.3035891   14.352303        38.54160         27.08333
3 DCA3  0.1212500    5.732145        44.27375         14.58333
4 DCA4  0.1426635    6.744480        51.01823          6.25000
  retained_broken_stick retained_kaiser_guttman
1                 FALSE                   FALSE
2                 FALSE                   FALSE
3                 FALSE                   FALSE
4                  TRUE                   FALSE
```

### The other two examples (in the Rd page)

- **Agronomic:** soil microbiota under three cropping systems
- **Diagnostic:** community simulated along a known long gradient


## EO_dist_heatmap — Ordered heatmap of a dissimilarity matrix

`EO_dist_heatmap()` draws the dissimilarity matrix as a heatmap, with rows and columns ordered by the first-axis site scores of the ordination (sites with similar scores sit together), or, when `group` is given, by group and then by the first-axis score within the group. The fill is a white-to-blue gradient (Okabe-Ito blue, `#0072B2`). The numbers are the dissimilarities themselves; the ordering criterion is stated in the alt text and in the caption.

Manual page: `man/EO_dist_heatmap.Rd`. Full Rd example: `ex/EO_dist_heatmap.R` (status **pass**, 8 s, output SHA-256 `79488488398f5f5a…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: Bray-Curtis heatmap of the dune vegetation,
# ordered by the first PCoA axis
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_dist_heatmap(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 6.04 s.

No console output: the example returns a graphic object (a `ggplot2` object; `EO_plot_3d()` returns a `plotly` htmlwidget when the 3D criterion is met, otherwise the static `ggplot2` fallback). Render it in an interactive session or save it with `EO_save_plot()`.

### The other two examples (in the Rd page)

- **Agronomic:** heatmap of the soil microbiota (DBC), ordered by cropping system and then by the first PCoA axis
- **Diagnostic:** heatmap of the community simulated along a known gradient, from the NMDS dissimilarity


## EO_envfit — Fit environmental vectors and factors onto an ordination

`EO_envfit()` fits environmental vectors (continuous variables) and factors (classification variables) onto an ordination via `vegan::envfit()`, and adds what the engine leaves dispersed: one table per type with the goodness of fit, the permutation p-value and its Monte Carlo standard error, and p-values adjusted for multiplicity.

Manual page: `man/EO_envfit.Rd`. Full Rd example: `ex/EO_envfit.R` (status **pass**, 3.57 s, output SHA-256 `4466626b56f888b1…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: fit the dune environment onto a dbRDA
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
                  distance = "bray", permutations = 99, seed = 1)
  ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture", "Management")],
                   permutations = 99, seed = 1)
  ef$vectors
  ef$factors
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 2.7 s.

Output:

```
    variable        r2 p_value mc_se p_adj
1   Moisture 0.5033881    0.01  0.01  0.02
2 Management 0.5070400    0.01  0.01  0.02
```

### The other two examples (in the Rd page)

- **Agronomic:** fit management onto a PCoA of the weed flora
- **Diagnostic:** fit the known gradient onto the CA of the community simulated along it; the gradient should fit strongly


## EO_forward_sel — Forward selection of explanatory variables (Blanchet double criterion)

`EO_forward_sel()` performs forward selection of explanatory variables for a redundancy analysis (RDA), a distance-based RDA, or a canonical correspondence analysis (CCA), with the double stopping criterion of Blanchet et al. (2008): selection stops when the permutation p-value of the best candidate exceeds `alpha`, **or** when the adjusted R-squared of the model with that candidate would exceed the adjusted R-squared of the global model (all candidate variables).

Manual page: `man/EO_forward_sel.Rd`. Full Rd example: `ex/EO_forward_sel.R` (status **pass**, 4.05 s, output SHA-256 `b2b4ccce8552def5…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: forward selection for the dune meadow
# vegetation (Hellinger RDA)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  null <- EO_rda(dune, ~ 1, data = dune.env,
                  transform = "hellinger", permutations = 99, seed = 1)
  eo <- EO_forward_sel(null, ~ Management + A1 + Moisture,
                        permutations = 99, seed = 1)
  eo
  eo$steps
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 3.28 s.

Output:

```
Step 1: best candidate Management, p = 0.0100, R2adj = 0.1686 (global R2adj = 0.3373)
Step 2: best candidate Moisture, p = 0.0100, R2adj = 0.3233 (global R2adj = 0.3373)
Step 3: best candidate A1, p = 0.1600, R2adj = 0.3373 (global R2adj = 0.3373)
  step   variable df        F p_value mc_se        r2     r2adj
1    1 Management  3 2.284187    0.01  0.01 0.2998597 0.1685833
2    2   Moisture  3 2.219621    0.01  0.01 0.5370117 0.3233247
  marginal_eigenvalue conditional_eigenvalue
1                  NA                     NA
2                  NA                     NA
```

### The other two examples (in the Rd page)

- **Agronomic:** 2 x 2 factorial, simulated with a fixed seed; the two factors should be selected, the noise variables not
- **Diagnostic:** dbRDA forward selection on the weed flora
- **CCA:** forward selection for the dune meadow vegetation; the steps carry the marginal and conditional eigenvalues


## EO_nmds — Non-metric multidimensional scaling (NMDS)

`EO_nmds()` runs non-metric multidimensional scaling (Kruskal 1964; Legendre & Legendre 2012, section 9.4) via `vegan::metaMDS()` for the reported solution, and adds the distribution of stress over random starts (via `vegan::monoMDS()`) for each number of dimensions, so the choice of `k` is documented rather than asserted.

Manual page: `man/EO_nmds.Rd`. Full Rd example: `ex/EO_nmds.R` (status **pass**, 3.11 s, output SHA-256 `177cb32bf2f10f3f…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation, Bray-Curtis, k = 2
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  eo
  EO_table(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 2.58 s.

Output:

```
  k nstarts stress_min stress_median stress_max n_converged
1 1       5 0.29360560    0.47979873  0.5345162           5
2 2       5 0.11831855    0.11831855  0.1192679           5
3 3       3 0.07641412    0.08506861  0.0867403           2
```

### The other two examples (in the Rd page)

- **Agronomic:** weed flora under three management systems (DIC), simulated with a fixed seed
- **Diagnostic:** community simulated along a known gradient; the first NMDS axis should recover the gradient


## EO_nmds_stress — Distribution of NMDS stress over random starts

`EO_nmds_stress()` runs `vegan::monoMDS()` from `nstarts` independent random starts at a fixed number of dimensions `k` and returns the distribution of the stress: minimum, quartiles, maximum and the number of converged starts. It is the standalone version of the stress distribution already reported inside `EO_nmds()` (`stress_table`, for k = 1, 2, 3) and inside `EO_bootstrap()` for NMDS (`stress_distribution`, stress over bootstrap replicates rather than over random starts).

Manual page: `man/EO_nmds_stress.Rd`. Full Rd example: `ex/EO_nmds_stress.R` (status **pass**, 3.2 s, output SHA-256 `9af959b07ecbab11…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: stress distribution of the dune NMDS, k = 2
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  st <- EO_nmds_stress(dune, distance = "bray", k = 2, nstarts = 10, seed = 1)
  st
  st$summary
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 2.66 s.

Output:

```
  k nstarts stress_min stress_q25 stress_median stress_q75 stress_max
1 2      10  0.1183186  0.1185559     0.1192678  0.1654853  0.1939202
  n_converged
1          10
```

### The other two examples (in the Rd page)

- **Agronomic:** stress distribution of the weed flora (DIC)
- **Diagnostic:** stress distribution along a known gradient; stress should be low at k = 2 for a one-dimensional gradient


## EO_pcoa — Principal coordinates analysis (PCoA)

`EO_pcoa()` runs a principal coordinates analysis (Gower 1966; Legendre & Legendre 2012, section 9.3) on any dissimilarity matrix, using `ape::pcoa()` as the engine, and adds what the engine does not report: how many eigenvalues were negative before the correction, the correction constant, and what the correction changed in the site scores.

Manual page: `man/EO_pcoa.Rd`. Full Rd example: `ex/EO_pcoa.R` (status **pass**, 2.93 s, output SHA-256 `54b408f7cc58b2a5…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation, Bray-Curtis, Lingoes
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  eo
  EO_table(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 2.92 s.

Output:

```
     axis eigenvalue pct_inertia cum_pct_inertia broken_stick_pct
1   PCoA1 1.81305186  29.5383959        29.53840       17.9886983
2   PCoA2 1.11918372  18.2338369        47.77223       12.9886983
3   PCoA3 0.55824976   9.0950529        56.86729       10.4886983
4   PCoA4 0.47903483   7.8044764        64.67176        8.8220316
5   PCoA5 0.37592022   6.1245243        70.79629        7.5720316
6   PCoA6 0.33341660   5.4320517        76.22834        6.5720316
7   PCoA7 0.26590604   4.3321640        80.56050        5.7386983
8   PCoA8 0.19303085   3.1448750        83.70538        5.0244126
9   PCoA9 0.17127743   2.7904665        86.49584        4.3994126
10 PCoA10 0.15849767   2.5822576        89.07810        3.8438570
11 PCoA11 0.15172613   2.4719351        91.55004        3.3438570
12 PCoA12 0.11595996   1.8892296        93.43927        2.8893116
13 PCoA13 0.11290464   1.8394521        95.27872        2.4726449
14 PCoA14 0.10078658   1.6420236        96.92074        2.0880295
15 PCoA15 0.07036054   1.1463200        98.06706        1.7308867
16 PCoA16 0.05392868   0.8786106        98.94567        1.3975533
17 PCoA17 0.04205150   0.6851066        99.63078        1.0850533
18 PCoA18 0.02266261   0.3692212       100.00000        0.7909357
19 PCoA19 0.00000000   0.0000000       100.00000        0.5131579
20 PCoA20 0.00000000   0.0000000       100.00000        0.2500000
   retained_broken_stick retained_kaiser_guttman
1                   TRUE                    TRUE
2                   TRUE                    TRUE
3                  FALSE                    TRUE
4                  FALSE                    TRUE
5                  FALSE                    TRUE
6                  FALSE                    TRUE
7                  FALSE                   FALSE
8                  FALSE                   FALSE
... [12 more lines; full output: output/EO_pcoa-minimal.out.txt]
```

### The other two examples (in the Rd page)

- **Agronomic:** soil microbiota under three cropping systems
- **Diagnostic:** community simulated along a known gradient; the first PCoA axis should recover the gradient


## EO_plot — Ordination plot (2D)

`EO_plot()` draws a publication-ready 2D ordination plot with `ggplot2`: site points coloured and shaped by group, species as points or arrows with selective labelling, environmental arrows with a documented scale, bootstrap confidence ellipses, and axes labelled with their percentage of inertia. The returned ggplot object is editable (add layers or themes with `+`); the alt text it carries (see `EO_plot_alt_text()`) and the consolidated table `EO_table()` - the accessible textual version of the figure - are the screen-reader alternatives.

Manual page: `man/EO_plot.Rd`. Full Rd example: `ex/EO_plot.R` (status **pass**, 9.84 s, output SHA-256 `5c210454b1facc1e…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: PCoA of the dune meadow vegetation, sites
# coloured by management
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_plot(eo, group = dune.env$Management)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 6.16 s.

No console output: the example returns a graphic object (a `ggplot2` object; `EO_plot_3d()` returns a `plotly` htmlwidget when the 3D criterion is met, otherwise the static `ggplot2` fallback). Render it in an interactive session or save it with `EO_save_plot()`.

### The other two examples (in the Rd page)

- **Agronomic:** RDA triplot of the soil microbiota (DBC), sites by cropping system, species, and environmental arrows
- **Diagnostic:** PCoA of the community simulated along a known gradient, with bootstrap confidence ellipses (B = 19)


## EO_plot_3d — Interactive 3D ordination plot (justified only)

`EO_plot_3d()` draws an interactive 3D scatter of the first three axes with `plotly` (rotation, zoom, identification of sites on hover). A 3D plot is only justified when the third axis carries real information - see the criterion below; when it does not, the function refuses (or warns with `require_justification = FALSE`). With `interactive = FALSE`, or when `plotly` is not installed, a static `ggplot2` fallback is returned instead: axes 1 and 2, with the point size proportional to the (rescaled) third-axis score, so the third dimension stays visible in print.

Manual page: `man/EO_plot_3d.Rd`. Full Rd example: `ex/EO_plot_3d.R` (status **pass**, 9.79 s, output SHA-256 `de61b9db6658fe54…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: interactive 3D PCoA of the dune vegetation --
# axis 3 carries 9.1% of the inertia, so the 3D plot is justified
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_plot_3d(eo, group = dune.env$Management)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 5.54 s.

No console output: the example returns a graphic object (a `ggplot2` object; `EO_plot_3d()` returns a `plotly` htmlwidget when the 3D criterion is met, otherwise the static `ggplot2` fallback). Render it in an interactive session or save it with `EO_save_plot()`.

### The other two examples (in the Rd page)

- **Agronomic:** static fallback of the 3D PCoA of the soil microbiota (DBC) -- axis 3 carries 12.4% of the inertia
- **Diagnostic:** dbRDA of the dune vegetation -- axis 3 carries only 4.3% of the inertia and is not retained by broken-stick, so the 3D plot is NOT justified; with `require_justification = FALSE` it warns and draws anyway


## EO_plot_alt_text — Retrieve the alt text of an EcoOrd plot

Returns the alternative text generated by `EO_plot()` (and the other `EO_*` plot functions) from the data the figure draws. The text is stored in the ggplot labels (`labs(alt =...)`) and as the `eo_alt_text` attribute, so it survives adding layers or themes with `+`; `EO_save_plot()` writes it to a sidecar `.alt.txt` file next to the figure.

Manual page: `man/EO_plot_alt_text.Rd`. Full Rd example: `ex/EO_plot_alt_text.R` (status **pass**, 6.01 s, output SHA-256 `8bc72cbb951945b9…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: alt text of a PCoA plot of the dune vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot(eo, group = dune.env$Management)
  EO_plot_alt_text(p)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 5.42 s.

Output:

```
[1] "EcoOrd figure: principal coordinates analysis (PCoA). 20 sites plotted on PCoA 1 (29.5%) by PCoA 2 (18.2%). Sites are coloured and shaped by group (BF, HF, NM, SF). Species are not drawn: EO_pcoa has no species scores, so species cannot be drawn."
```

### The other two examples (in the Rd page)

- **Agronomic:** alt text survives adding a layer with `+`
- **Diagnostic:** a plot not made by EcoOrd carries no alt text


## EO_preflight — Pre-flight diagnostic of a community matrix

`EO_preflight()` inspects a community matrix (sites x species) *before* any ordination and reports the quantities that determine the choice of method (Legendre & Legendre 2012, chapters 7 and 9): the proportion of zeros, rare species, the length of the ecological gradient and the semimetricity of the Bray-Curtis dissimilarity.

Manual page: `man/EO_preflight.Rd`. Full Rd example: `ex/EO_preflight.R` (status **pass**, 3.71 s, output SHA-256 `c98aeabe1863536c…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation (vegan::dune)
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  EO_preflight(dune)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 3.09 s.

Output:

```
EcoOrd pre-flight diagnostic
  Sites: 20   Species: 30 
  Zeros: 67.2% of entries
  Species per site: min 5, median 9.5, max 14
  Rare species (< 5% of sites): 0
  DCA axis 1 length: 3.70 SD
  Negative eigenvalues (Bray-Curtis PCoA): 5 

Recommendation:
    Intermediate gradient (DCA axis 1 = 3.70 SD): CA/DCA and PCoA/NMDS with
  Bray-Curtis are both defensible; compare them and check the arch effect
  in CA. Many zeros (67.2%): the double-zero problem applies; avoid
  Euclidean distances and use Bray-Curtis or Jaccard. Bray-Curtis is
  semimetric here (5 negative eigenvalue(s) in its PCoA); if you run a
  PCoA, apply the Lingoes correction (EO_pcoa(correction = "lingoes")).
```

### The other two examples (in the Rd page)

- **Agronomic:** weed flora under three management systems (DIC), simulated with a fixed seed
- **Diagnostic:** community simulated along a known long gradient


## EO_rda — Redundancy analysis (RDA) on transformed community data

`EO_rda()` runs a redundancy analysis (Legendre & Legendre 2012, chapter 11) on community data transformed as in Legendre & Gallagher (2001), via `vegan::rda()` on data transformed with `vegan::decostand()`, and adds what the engine leaves dispersed: R-squared and adjusted R-squared, the contribution of each constrained axis and of each predictor, permutation tests of the global model and of each term, species scores in both scalings with their scale documented, and the correlation of each species with each constrained axis.

Manual page: `man/EO_rda.Rd`. Full Rd example: `ex/EO_rda.R` (status **pass**, 2.83 s, output SHA-256 `5591293eb0686e2f…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation, Hellinger
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_rda(dune, ~ Management + A1, data = dune.env,
                transform = "hellinger", permutations = 99, seed = 1)
  eo
  EO_table(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 2.91 s.

Output:

```
   axis   eigenvalue pct_inertia cum_pct_inertia broken_stick_pct
1  RDA1 0.0973659077  17.5149471        17.51495       18.6723140
2  RDA2 0.0731107431  13.1517369        30.66668       13.4091561
3  RDA3 0.0266632999   4.7964046        35.46309       10.7775771
4  RDA4 0.0172338007   3.1001519        38.56324        9.0231912
5   PC1 0.0985021498  17.7193433        56.28258        7.7074017
6   PC2 0.0559614959  10.0667951        66.34938        6.6547701
7   PC3 0.0425219355   7.6491810        73.99856        5.7775771
8   PC4 0.0390897752   7.0317769        81.03034        5.0256974
9   PC5 0.0251114410   4.5172440        85.54758        4.3678027
10  PC6 0.0197912847   3.5602123        89.10779        3.7830074
11  PC7 0.0157714315   2.8370894        91.94488        3.2566916
12  PC8 0.0133968750   2.4099355        94.35482        2.7782227
13  PC9 0.0094697723   1.7034973        96.05832        2.3396262
14 PC10 0.0079058215   1.4221615        97.48048        1.9347679
15 PC11 0.0058352938   1.0496986        98.53018        1.5588281
16 PC12 0.0030531799   0.5492301        99.07941        1.2079509
17 PC13 0.0027429108   0.4934164        99.57282        0.8790035
18 PC14 0.0017036544   0.3064668        99.87929        0.5694060
19 PC15 0.0006710365   0.1207113       100.00000        0.2770083
   retained_broken_stick retained_kaiser_guttman
1                  FALSE                    TRUE
2                  FALSE                    TRUE
3                  FALSE                   FALSE
4                  FALSE                   FALSE
5                   TRUE                    TRUE
6                   TRUE                    TRUE
7                   TRUE                    TRUE
8                   TRUE                    TRUE
9                   TRUE                   FALSE
... [10 more lines; full output: output/EO_rda-minimal.out.txt]
```

### The other two examples (in the Rd page)

- **Agronomic:** soil microbiota under three cropping systems
- **Diagnostic:** community simulated along a known gradient; the first RDA axis should recover the gradient


## EO_report_bundle — Self-contained HTML report bundle for an ordination

`EO_report_bundle()` writes a single self-contained HTML file with everything needed to read, check and reproduce an ordination: the method, dissimilarity and negative-eigenvalue correction, the consolidated `EO_table()` (eigenvalues, percentage of inertia, broken-stick and Kaiser-Guttman criteria, and species contributions for CA/DCA), the `EO_plot()` figure and the `EO_scree()` figure embedded as PNG data URIs, the permutation tests, the bootstrap intervals, the environmental fit, the pre-flight diagnostic, `sessionInfo()` and reproducibility metadata (package version, seed, `B.used`). The HTML is self-contained: figures are embedded as base64 PNG data URIs and the stylesheet is inline. No external file is required to read the report and no external URL is referenced.

Manual page: `man/EO_report_bundle.Rd`. Full Rd example: `ex/EO_report_bundle.R` (status **pass**, 12.28 s, output SHA-256 `cbe93b053c27f7d9…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: PCoA of the dune meadow vegetation, with a
# small bootstrap (B = 19) so the example stays fast
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
  f <- EO_report_bundle(eo, bootstrap = bt,
                        group = dune.env$Management,
                        file = file.path(tempdir(), "eo-report-pcoa.html"),
                        overwrite = TRUE)
  file.exists(f)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 9.66 s.

Output:

```
[1] TRUE
Warning message:
```

### The other two examples (in the Rd page)

- **Agronomic:** RDA of the soil microbiota (DBC), with the permutation test and the environmental fit included
- **Diagnostic:** DCA of the community simulated along a known gradient, without bootstrap, showing the overwrite protection

> **Note (history).** An earlier version of this Rd page (before 22:29 on 2026-12-09) had a defect in the agronomic example: it built `env_soil` with `each = 8` (24 rows) for the 12-site simulator `eo_sim_soil_dbc()`, so `EO_rda()` stopped with `` `data` has 24 rows but the community data have 12 sites ``. The defect was found by the 6D evidence run, reported to the coordinator, and fixed in the package by the owning agent (6F/6C) during this phase; the current example (shown in `ex/`) passes. See `working/FASE6D-relatorio.md` §8.


## EO_save_plot — Save an EcoOrd plot for publication

PDF and SVG are written as vector graphics (the `dpi` argument is ignored for them). Raster formats (PNG, TIFF, JPEG) default to 600 dpi; the requested resolution is written into the file metadata (PNG `pHYs` chunk, TIFF resolution tags), so a 7 x 5 in figure at 600 dpi is stored as 4200 x 3000 px. JPEG files written by the R jpeg device carry no dpi metadata (only the pixel dimensions are exact), so prefer PNG or TIFF when the journal checks dpi from the file. The default PDF device uses the standard PDF base-14 fonts (Helvetica), which are not embedded; for fully embedded fonts pass `device = grDevices::cairo_pdf`. TIFF files can be compressed with `compression = "lzw"`. Recommended sizes follow the usual journal columns: 3.5 in (89 mm, single column) or 7 in (178 mm, double column) wide.

Manual page: `man/EO_save_plot.Rd`. Full Rd example: `ex/EO_save_plot.R` (status **pass**, 9.55 s, output SHA-256 `4f6e1c11cea4961e…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: save a PCoA plot of the dune vegetation as PNG
# at 300 dpi, with the .alt.txt sidecar
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  p <- EO_plot(eo, group = dune.env$Management)
  f <- file.path(tempdir(), "dune-pcoa.png")
  EO_save_plot(p, f, dpi = 300)
  file.exists(f)
  file.exists(sub("\\.png$", ".alt.txt", f))
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 7.3 s.

Output:

```
[1] TRUE
```

### The other two examples (in the Rd page)

- **Agronomic:** save a soil-microbiota plot as PDF (vector; dpi is ignored) with the sidecar
- **Diagnostic:** `alt.text = FALSE` writes no sidecar


## EO_scree — Scree plot with the broken-stick criterion

`EO_scree()` draws the scree plot of an ordination: bars of the percentage of inertia per axis, the expected percentage under the broken-stick null model (Frontier 1976; Legendre & Legendre 2012, section 9.1) as a line, and the axes retained by the broken-stick criterion highlighted. The numbers are exactly those of `EO_table()` - the plot is a graphical view of that table, which stays the accessible textual version.

Manual page: `man/EO_scree.Rd`. Full Rd example: `ex/EO_scree.R` (status **pass**, 10.13 s, output SHA-256 `538d6440534fa5f6…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: scree plot of the PCoA of the dune vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_scree(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 7.8 s.

No console output: the example returns a graphic object (a `ggplot2` object; `EO_plot_3d()` returns a `plotly` htmlwidget when the 3D criterion is met, otherwise the static `ggplot2` fallback). Render it in an interactive session or save it with `EO_save_plot()`.

### The other two examples (in the Rd page)

- **Agronomic:** scree plot of the PCoA of the soil microbiota
- **Diagnostic:** scree plot of the CA of the community simulated along a known gradient


## EO_shepard — Shepard diagram of an NMDS solution

`EO_shepard()` draws the Shepard diagram of an NMDS solution: observed dissimilarities against ordination distances (points), with the fitted monotone regression (disparities, `dhat`) as a step line. The subtitle reports the final stress and the non-metric fit `R^2 = 1 - stress^2` (Kruskal's stress-1 is the square root of the residual sum of squares of the monotone regression, so `1 - stress^2` is the share of the variation in the dissimilarities explained by the monotone fit). The numbers are those of the `EO_nmds` object, whose stress table in `EO_table()` stays the accessible textual version.

Manual page: `man/EO_shepard.Rd`. Full Rd example: `ex/EO_shepard.R` (status **pass**, 6.72 s, output SHA-256 `538d6440534fa5f6…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: Shepard diagram of the NMDS of the dune
# vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
  EO_shepard(eo)
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 5.89 s.

No console output: the example returns a graphic object (a `ggplot2` object; `EO_plot_3d()` returns a `plotly` htmlwidget when the 3D criterion is met, otherwise the static `ggplot2` fallback). Render it in an interactive session or save it with `EO_save_plot()`.

### The other two examples (in the Rd page)

- **Agronomic:** Shepard diagram of the NMDS of the weed flora
- **Diagnostic:** Shepard diagram of the NMDS of the community simulated along a known gradient


## EO_stability — Stability of an ordination across bootstrap replicates

`EO_stability()` summarises, per axis, how stable an ordination is across bootstrap replicates: the Procrustes sum of squares and the correlation of the aligned scores with the reference solution, and a flag for unstable axes. It takes either an `"EO_bootstrap"` object (from `EO_bootstrap()`) or an ordination object, in which case it runs `EO_bootstrap()` first with the arguments supplied in `...`.

Manual page: `man/EO_stability.Rd`. Full Rd example: `ex/EO_stability.R` (status **pass**, 4.7 s, output SHA-256 `9f559369444faaa4…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: stability of the PCoA of dune, sites bootstrap
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  st <- EO_stability(eo, context = "sites", B = 19, seed = 1)
  st
  st$per_axis
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 3.7 s.

Output:

```
  axis eigenvalue procrustes_ss_mean procrustes_ss_min procrustes_ss_max
1    1  1.8130519        0.008202366      0.0007231216        0.05441528
2    2  1.1191837        0.020449222      0.0006799069        0.09646980
3    3  0.5582498        0.061154119      0.0046226498        0.27372888
4    4  0.4790348        0.079955612      0.0040637557        0.29464947
   cor_mean   cor_min   cor_max n_replicates n_axis_flagged unstable
1 0.9959403 0.9656987 0.9997255           19              0    FALSE
2 0.9810199 0.9084070 0.9996862           19              0    FALSE
3 0.8981392 0.4946705 0.9949491           19              1     TRUE
4 0.7955990 0.4603465 0.9954732           19              6     TRUE
```

### The other two examples (in the Rd page)

- **Agronomic:** stability of the NMDS of weed flora (DIC)
- **Diagnostic:** stability of the CA of the known gradient; the first axis should be stable (strong gradient)


## EO_table — Consolidated interpretation table

`EO_table()` builds the consolidated interpretation table of an ordination: eigenvalues, percentage of inertia, cumulative percentage, expected percentage under the broken-stick model, and whether each axis is retained by the broken-stick criterion and by the Kaiser-Guttman criterion. For CA and DCA it can also return the species contribution table; for NMDS it returns the stress-by-k table. `EO_table()` is the accessible textual version of the `EO_plot()` figures: every number a figure draws - eigenvalues and percentages of inertia (`EO_scree()`), stress (`EO_shepard()`), species contributions (`EO_contrib_plot()`), axis percentages (`EO_plot()`, `EO_biplot()`, `EO_plot_3d()`) - appears in the table, so the figures can be read without seeing them. The plot functions point back to the table in their documentation, and their alt text (see `EO_plot_alt_text()`) is built from the same numbers.

Manual page: `man/EO_table.Rd`. Full Rd example: `ex/EO_table.R` (status **pass**, 3.45 s, output SHA-256 `0e181b4772cb2a10…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: PCoA and CA of the dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  eo_pcoa <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
  EO_table(eo_pcoa)
  eo_ca <- EO_ca(dune)
  EO_table(eo_ca)
  EO_table(eo_ca, what = "species")
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 4.29 s.

Output:

```
    species axis          ctr         cos2
1  Achimill  CA1 3.597495e-02 6.262307e-02
2  Agrostol  CA1 1.139917e-01 2.387539e-01
3  Airaprae  CA1 1.373641e-02 2.618653e-02
4  Alopgeni  CA1 1.575674e-02 2.147370e-02
5  Anthodor  CA1 5.345607e-02 7.481437e-02
6  Bellpere  CA1 8.857921e-03 2.085956e-02
7  Bromhord  CA1 1.766800e-02 2.595487e-02
8  Chenalbu  CA1 4.906770e-04 7.838777e-04
9  Cirsarve  CA1 1.737098e-05 3.180607e-05
10 Comapalu  CA1 4.003139e-02 4.726278e-02
11 Eleopalu  CA1 2.118322e-01 2.797525e-01
12 Elymrepe  CA1 9.733264e-03 1.183104e-02
13 Empenigr  CA1 2.595416e-03 3.568611e-03
14 Hyporadi  CA1 1.788048e-02 2.708267e-02
15 Juncarti  CA1 7.979542e-02 9.963984e-02
16 Juncbufo  CA1 2.355752e-04 2.886236e-04
17 Lolipere  CA1 3.992355e-02 6.043823e-02
18 Planlanc  CA1 5.003497e-02 8.371102e-02
19  Poaprat  CA1 1.980182e-02 4.805268e-02
20  Poatriv  CA1 5.674392e-03 1.578245e-02
21 Ranuflam  CA1 9.265749e-02 1.901316e-01
22 Rumeacet  CA1 2.089761e-02 3.938857e-02
23 Sagiproc  CA1 7.216437e-07 9.488172e-07
24 Salirepe  CA1 1.116073e-02 1.432990e-02
25 Scorautu  CA1 5.630212e-03 1.317142e-02
26 Trifprat  CA1 1.903253e-02 3.068172e-02
27 Trifrepe  CA1 7.522883e-04 1.118422e-03
28 Vicilath  CA1 4.173369e-03 7.023463e-03
29 Bracruta  CA1 4.431470e-03 7.425214e-03
... [31 more lines; full output: output/EO_table-minimal.out.txt]
```

### The other two examples (in the Rd page)

- **Agronomic:** NMDS stress table for the weed flora (DIC), simulated with a fixed seed
- **Diagnostic:** DCA table for the community simulated along a known gradient


## EO_test — Permutation tests of community differences (PERMANOVA, ANOSIM, Mantel)

`EO_test()` is the single dispatch point for the permutation tests of the package: PERMANOVA (`vegan::adonis2()`), ANOSIM (`vegan::anosim()`), the Mantel test and the partial Mantel test (`vegan::mantel()`, `vegan::mantel.partial()`). The test is chosen with `test =`, and every p-value is reported with its Monte Carlo standard error `sqrt(p * (1 - p) / nperm)`.

Manual page: `man/EO_test.Rd`. Full Rd example: `ex/EO_test.R` (status **pass**, 2.87 s, output SHA-256 `bbcc82bff4b626d1…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: PERMANOVA of the dune meadow vegetation
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_test("permanova", formula = dune ~ Management,
                data = dune.env, permutations = 99, seed = 1)
  eo
  eo$table
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 3.76 s.

Output:

```
         Df SumOfSqs        R2        F Pr(>F) mc_se
Model     3 1.468592 0.3416107 2.767243   0.01  0.01
Residual 16 2.830430 0.6583893       NA     NA    NA
Total    19 4.299022 1.0000000       NA     NA    NA
```

### The other two examples (in the Rd page)

- **Agronomic:** ANOSIM of the weed flora under three management systems (DIC), simulated with a fixed seed
- **Diagnostic:** Mantel test on the 2 x 2 factorial with known effects; community dissimilarity against the dissimilarity of the grouping (sites of the same combination should be similar)


## EO_varpart — Variation partitioning

`EO_varpart()` partitions the variation of a community matrix among 2 to 4 explanatory tables via `vegan::varpart()`, and adds permutation tests of the testable (pure) fractions, following Peres-Neto et al. (2006): each pure fraction is tested by a partial redundancy analysis of its table conditioned on all the other tables. Shared fractions and the residual are not testable, and this is stated, not hidden.

Manual page: `man/EO_varpart.Rd`. Full Rd example: `ex/EO_varpart.R` (status **pass**, 2.53 s, output SHA-256 `1be6468d9dd3a16e…`; see `evidence.json`).

### Minimal example (ecological)

```r
# Ecological example: dune meadow vegetation, Management vs A1
if (requireNamespace("vegan", quietly = TRUE)) {
  data(dune, package = "vegan")
  data(dune.env, package = "vegan")
  eo <- EO_varpart(dune, ~ Management, ~ A1, data = dune.env,
                    permutations = 99, seed = 1)
  eo
  eo$tests
}
```

Executed in R version 4.6.2 (2026-10-29), EcoOrd 0.6.0: status **pass**, 4.47 s.

Output:

```
         fraction df adj_r_squared        F p_value      mc_se nperm testable
1     [a] = X1|X2  3    0.19295586 2.521777    0.01 0.01000000    99     TRUE
2     [b] = X2|X1  1    0.01409756 1.296487    0.18 0.03861229    99     TRUE
3             [c]  0    0.03216823       NA      NA         NA    99    FALSE
4 [d] = Residuals NA    0.76077835       NA      NA         NA    99    FALSE
```

### The other two examples (in the Rd page)

- **Agronomic:** soil microbiota (DBC), cropping system vs block, simulated with a fixed seed
- **Diagnostic:** gradient vs Zone, simulated with known truth

