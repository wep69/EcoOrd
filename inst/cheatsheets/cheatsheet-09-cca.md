---
title: "EcoOrd cheatsheet 09 --- Canonical correspondence analysis (CCA)"
subtitle: "EcoOrd 0.6.0 (working copy, 2026-12-10) --- `EO_cca()`, `EO_cca_species()`, `EO_cca_nonlinear()`, `EO_cca_compare()`, `EO_forward_sel()` (CCA), `EO_table()`"
date: "2026-12-10"
geometry: margin=1.4cm
colorlinks: true
header-includes: |
  \newcommand{\cheatsheetid}{09 --- CCA}
---

## What it is

Direct ordination for long gradients with unimodal species responses:
synthetic gradients (linear combinations of the environmental
variables) that maximise the separation of species niches (weighted
variance of the species centroids). The nonlinear CCA (NCCA, Zhou et
al. 2023) removes the linear assumption with a five-step engine of
its own. CCA was out of scope in the original proposal; the exclusion
was reversed in 0.6.0. Guides: v11, v12.

## When to use it --- and when not to

* **Use CCA** when two or more apply (ter Braak & Verdonschot
  1995): unimodal responses, positive data with many zeros,
  compositional data. In `EcoOrd` terms: `EO_preflight()` reports
  a DCA axis 1 above about 4 SD and variables are available to test.
* **Do not use CCA** on a short gradient (below about 4 SD): RDA
  or dbRDA are safer. Do not read unimodal optima into a linear
  fit.
* **Do not use the NCCA** on linear data, on factors, with
  `Condition()`, with predictors $\leq -1$, or with nearly as many
  predictors as sites (refuses when $m \geq n - 1$).

## Minimal example

```r
library(EcoOrd)
data(dune, package = "vegan")
data(dune.env, package = "vegan")
eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
             permutations = 99, seed = 1)
eo
```

## `EO_cca()` --- linear and partial CCA

`EO_cca(x, formula, data, permutations = 999, seed = NULL, ...)`
--- engine `vegan::cca()`. `Condition()` in the formula gives a
partial CCA. The object stores the inertia partition (total /
conditional / constrained / residual), eigenvalues, `axis_table`
(`strong_axes`: eigenvalues $> 0.30$), `terms_table`,
`global_test`/`axis_tests` (permutation tests with Monte Carlo SE),
canonical coefficients, `biplot_scores` (scaling 2), intra-set and
species--environment correlations, contributions and cos², optima
and tolerances, and the rare-species flag (`rare_dominant`:
contribution $> 2\times$ the mean).

* **Dune, `~ Management + A1` (99 permutations, seed 1).** Total
  inertia 2.1153; constrained 0.7798 (36.9%); residual 1.3355.
  Eigenvalues 0.3187 / 0.2372 / 0.1322 / 0.0917; CCA1 40.9% of the
  constrained inertia, axes 1--2 71.3%; only CCA1 strong. Global
  $F = 2.1896$, $p = 0.01$ (MC SE 0.01). By axis: CCA1 $p = 0.01$,
  CCA2 $p = 0.04$, CCA3 $p = 0.15$, CCA4 $p = 0.24$. By term:
  Management 0.6038 (77.4%), $F = 2.2607$, $p = 0.01$; A1 0.1759
  (22.6%), $F = 1.9761$, $p = 0.03$. Species--environment
  correlations 0.8874 / 0.7649 / 0.8056 / 0.7876. Intra-set A1:
  -0.4097 / -0.8144 / -0.5278 / 0.3075.
* **Partial CCA, `~ Management + Condition(Moisture)`.**
  Conditional 0.6283 (29.7%); constrained 0.3741 (17.7%);
  residual 1.1129. Eigenvalues 0.2278 / 0.0849 / 0.0614. Global
  $F = 1.4565$, $p = 0.02$; only CCA1 significant ($p = 0.03$).
  Report the conditional share: without it, uninterpretable.
* **Scaling.** Scaling 1 (Hill) focuses on the sites; scaling 2
  (biplot) focuses on the species. `EO_plot()`/`EO_biplot()`
  default to scaling 1 for sites and use the stored scaling-2
  biplot scores for the arrows. **Fitted values are not counts:**
  they live in the chi-square metric, may be negative, and
  preserve the observed row and column sums.

## Optima and tolerances --- `EO_cca_species()`

`EO_cca_species(eo, axes = NULL)` --- per species and axis: optimum
(weighted mean of the scaling-1 site scores), tolerance (weighted SD,
Hill/N2 correction), N2, abundance, occurrence. **Optima are in axis
score units, not in environmental units.**

* Dune, CCA1: *Airaprae* optimum -1.2238, tolerance 0.3878,
  N2 = 1.92, abundance 5 in 2 sites --- an extreme optimum from
  very few occurrences, flagged as rare-dominant on CCA1.
  *Achimill* optimum 0.2363, tolerance 0.4897, N2 = 6.10,
  abundance 16 in 7 sites --- central and better supported.
* A tolerance of 0.0000 from a single occurrence (dune:
  *Chenalbu*) is no information about niche width.

## Forward selection --- marginal vs conditional

`EO_forward_sel(eo, scope = ..., permutations = 99, seed = 1)` ---
double stopping criterion of Blanchet et al. (2008); the stopping
reason is recorded (`p_exceeds_alpha`, `R2adj_exceeds_global`,
`all_selected`).

* **Marginal effects** (CCA eigenvalue sum with the variable
  alone, dune): Management 0.6038, A1 0.2248, Moisture 0.6283.
* **Selection from the null** (`~ 1`, scope Management + A1 +
  Moisture): Management selected; stop `p_exceeds_alpha` (A1
  $p = 0.07$ at step 2); global adjusted $R^2$ 0.2817.
* **Selection from the partial null** (Moisture as covariable):
  Management and A1 selected; stop `all_selected`; conditional
  ("extra fit") A1 0.1368; global adjusted $R^2$ 0.1061.
* **Miller (1990) warning.** The stepwise tests do not control
  the global type I error rate; the double criterion mitigates
  but does not remove the risk. Report null, scope, candidates,
  stopping reason, seed and permutations.
  With 99 permutations $p$-values move in steps of 0.01: use 999
  for a final selection. The adjusted $R^2$ of a CCA is Monte
  Carlo, so it varies with the RNG state unless a seed is fixed.

## `EO_cca_nonlinear()` and `EO_cca_compare()` --- NCCA

`EO_cca_nonlinear(community,`
`formula, data, functions,`
`alpha, lambda, biplot, nperm, seed)` --- defaults `alpha = 0.01`,
`lambda = c("1se", "min")`, `biplot = c("strategy2", "strategy1")`,
`nperm = 999`
--- own five-step engine (Zhou et al. 2023): (0) chi-square
transformation $Y^*$; (1) expansion with $x^2$, $(x+1)^{-3}$,
$\log(x+1)$, $\sin(x)$, $\sqrt{x+1}$ plus the degree-2 polynomial
(poly-CCA), correlation screening capped at $n - 1 - m$ terms;
(2) LASSO per species with an OLS refit; (3) cross-term
interactions; (4) axes from $\hat{Y}^T\hat{Y}$.
`EO_table(nl, what = "terms")` is the audit table: selected terms,
adjusted $R^2$ before/after, joins per species.

**Historical 0.6.0 examples below.** Frequencies shown as p in the old output are historical only; recommendations are withdrawn. The corrected default refits screening and CV, uses ties and (b+1)/(B+1), and never automatically selects NCCA. Eq. 15 is not a conditional test of nonlinearity.

* **Simulated nonlinear data** (`eo_sim_nonlinear`, seed 20261210;
  Sp01 $\sin(x_1)$, Sp02 $x_1^2$, Sp03 $\log(x_1+1)$, Sp04 Gaussian
  optimum 1.5, Sp05 $\sqrt{x_1+1}$, Sp06 linear, Sp07 $x_1 \cdot
  x_2$, Sp08 generalist): NCCA 72.3% (0.1830 of 0.2530) vs LCCA
  46.8% (0.1185). Eigenvalues 0.0903 / 0.0638 / 0.0196 / 0.0080.
  Eq. 14 $F = 2.6159$, $p = 0.0000$ (0/19). Difference test
  $F = 0.9218$, $p = 0.0000$ --- "Use the NCCA".
* **Spruce forest floor** (`varespec`/`varechem`, `~ pH +
  Humdepth + Baresoil`, `lambda = "min"`, `nperm = 19`): NCCA
  18.9% vs LCCA 21.1%. Eq. 14 $p = 0.0000$, but the difference
  test gives $F = -0.0279$, $p = 0.3158$ --- "Keep the linear
  CCA". A significant eq. 14 test is **not** a recommendation:
  on linear data it rejects in 50/50 simulated experiments; only
  the difference test (eq. 15) discriminates (0/50 linear,
  50/50 nonlinear).
* **`lambda`.** `"1se"` (default) is conservative; on varespec
  10.0% (11 terms screened, 5 columns in $X^*$) vs 18.9% with
  `"min"`. Report the choice.
* **Biplot.** Strategy 2 (default): one arrow per original
  variable, from the multiple correlation with the axis. Strategy
  1: one arrow per column of $X^*$. A strategy-2 arrow is not an
  observed variable; report the strategy (`biplot_strategy`).
* **Refusals, not silent fallbacks.** No term selected, LASSO
  zeroing every species, $m \geq n - 1$, a factor or
  `Condition()` in the formula, or $x \leq -1$ for log/sqrt/inv3
  --- all refuse with an explanation. The `"residuals"` bootstrap
  context is refused for CCA and NCCA alike.
* **Cost.** With `nperm = 99` on 28 x 8: fit 4.3 s, comparison
  2.3 s; the default `nperm = 999` takes tens of seconds there.

## Uncertainty of a CCA

* `EO_bootstrap(eo, context = "sites", B = 19, seed = 1)`:
  `B.used` 19, `B.failed` 0; percentile interval for CCA1
  0.3097--0.6062 around 0.3187. BCa intervals are `NA` with
  $B = 19$ --- use $B \geq 99$ for BCa.
* `EO_stability(eo, context = "sites", B = 19, seed = 1)`: all
  four dune axes flagged unstable by the Procrustes criterion
  (mean SS 0.214--0.270 $> 0.10$) despite mean correlations
  0.92--0.98. Report both numbers.
* NCCA bootstrap (simulated data, sites, $B = 19$): `B.used` 19;
  percentile interval for NCCA1 0.0639--0.1385 around 0.0903.

## Disambiguation --- never write "PCCA" on its own

* **CCA (correspondence)** --- this cheatsheet: chi-square
  geometry, unimodal responses, sites x species table.
* **CCA (correlation)** --- canonical *correlation* analysis
  (Jiang et al. 2023, multi-omics): two or more blocks, maximum
  correlation between linear combinations. **Not** an `EcoOrd`
  method (no `EO_ccor()`).
* **CAP** --- Anderson and Willis (2003): PCoA + LDA
  (`EO_cap()`). Not CCA, and not `vegan::capscale()` (dbRDA).
* **Partial CCA** --- CCA with covariables in `Condition()`;
  write it in full. **Poly-CCA** --- the polynomial CCA of
  Makarenkov and Legendre (2002); also write it in full.

## Common mistakes

1. Reporting the constrained share without the residual inertia.
2. Reporting an optimum in environmental units (it is in score units).
3. Reading a high species--environment correlation as a test.
4. Selecting variables without the null, the scope and the
   stopping reason.
5. Ignoring the rare-species flag on the axis you interpret.
6. Recommending the NCCA from the eq. 14 test alone.
7. Reporting the NCCA without the linear CCA beside it, or
   without `lambda`.
8. Writing "PCCA" without saying which one; calling a
   `capscale()` result a CAP.

## Reporting checklist

* Data, % zeros, pre-flight gradient (SD) and why CCA.
* Inertia partition (total / conditional / constrained /
  residual), eigenvalues, strong axes ($> 0.30$); tests (global,
  by-axis, by-term: $F$, $p$, MC SE, permutations, seed).
* Optima/tolerances with N2, abundance, occurrence; rare flags.
  Partial CCA: conditional share and covariables.
* Forward selection: null, scope, selected set, stopping reason,
  global adjusted $R^2$, Miller warning.
* NCCA: functions, `alpha`, `lambda`, screening and terms table,
  biplot strategy, eq. 14/15 tests with the recommendation verbatim,
  linear CCA beside it.
* Bootstrap: context, $B$, `B.used`/`B.failed`, interval type,
  seed; stability per axis (correlation and Procrustes SS).
  Figures: % inertia in the caption, alt text, `EO_table()` as
  the textual version.
