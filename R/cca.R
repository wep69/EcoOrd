## Canonical correspondence analysis (CCA), linear and partial (Phase 7A/7B)
## EO_cca() orchestrates vegan::cca() (the same orchestration regime as
## the other methods: the engine is not reimplemented) and adds the
## interpretation quantities of ter Braak & Verdonschot (1995):
## eigenvalues and the inertia partition (total / conditional /
## constrained / residual), site and species scores in scalings 1
## (Hill) and 2 (biplot), canonical coefficients, intra-set and
## species-environment correlations, absolute/relative contributions
## and cos2, species optima and tolerances, the rare-species flag of
## EO_ca(), and global / by-axis / by-term permutation tests with
## Monte Carlo standard errors.
## Partial CCA is the same function with Condition() in the formula.
## EO_cca_compare() (nonlinear vs linear CCA difference test, Zhou et
## al. 2023, eq. 15) belongs to the nonlinear-CCA agent (Phase 7C);
## this file stores everything that test will need (eigenvalues,
## variance explained, fitted values and the chi-square transformed
## response) in the EO_cca object instead of implementing it here.

#' Canonical correspondence analysis (CCA), linear and partial
#'
#' @description
#' `EO_cca()` runs a (linear) canonical correspondence analysis
#' (ter Braak 1986; ter Braak & Verdonschot 1995; Legendre &
#' Legendre 2012, section 11.4) via `vegan::cca()`, and adds the
#' interpretation quantities that the engine leaves dispersed:
#' the inertia partition (total / conditional / constrained /
#' residual), site and species scores in scalings 1 and 2,
#' canonical coefficients, intra-set correlations of the
#' environmental variables with the axes, species-environment
#' correlations, absolute and relative contributions and quality
#' of representation (cos2) of sites, species and environmental
#' variables, species optima and tolerances, the identification of
#' rare species that dominate axes, and permutation tests of the
#' global model, of each axis and of each term, every p-value with
#' its Monte Carlo standard error.
#'
#' @details
#' **When to use CCA.** CCA is the direct ordination for long
#' gradients with unimodal species responses: it extracts synthetic
#' gradients -- linear combinations of the environmental variables
#' -- that maximise the niche separation between species, measured
#' as the weighted variance of the species centroids. Use it when
#' two or more of the following apply (ter Braak & Verdonschot
#' 1995): unimodal relationships, positive data with many zeros,
#' compositional (relative) data. `EO_preflight()` reports the
#' gradient length in standard deviation units; above about 4 SD
#' the responses are expected to be unimodal and CCA is the
#' constrained method to test the environment formally. RDA/dbRDA
#' do not model species optima; CA is unconstrained and cannot
#' test the environment.
#'
#' **Partial CCA.** Put the nuisance variables in `Condition()`
#' in the formula, e.g. `~ nutrients + Condition(month)`: each
#' synthetic gradient is then constrained to be uncorrelated with
#' the conditioning variables, so the effect of interest is
#' isolated from the nuisance (seasonality, block, basin). The
#' inertia partialled out is reported as `conditional_inertia`.
#' Partial CCA is effective when the conditioning variables and
#' the environmental variables have null to moderate correlation
#' (ter Braak & Verdonschot 1995). The same mechanism can
#' partial out an inconvenient set of categories, in the spirit
#' of Greenacre's treatment of missing-response categories: the
#' nuisance is concentrated on the conditioned-out part and the
#' remaining axes are freed for the structure of interest.
#' Never write the partial CCA as "PCCA" on its own: in the
#' polynomial-CCA literature "PCCA" means polynomial CCA
#' (Makarenkov & Legendre 2002). Use "partial CCA" in full.
#'
#' **CCA is not CAP, and not canonical correlation analysis.**
#' `EO_cap()` is the canonical analysis of principal coordinates
#' of Anderson & Willis (2003) -- PCoA followed by linear
#' discriminant analysis of *a priori* groups -- a different
#' method that answers a different question (do the groups
#' differ?) with a different test statistic. Canonical
#' *correlation* analysis (same initials, e.g. Jiang et al.
#' 2023) integrates two blocks of variables by maximum
#' correlation and has no sites-by-species table, no
#' chi-square distance and no unimodal response; it is not
#' implemented in EcoOrd. See the disambiguation box in
#' `EO_cap()`.
#'
#' **Scalings.** As in `EO_ca()` and `EO_rda()`, scores are
#' returned in scaling 1 (`*_scores1`) and scaling 2
#' (`*_scores2`), following the `vegan` definitions. In
#' scaling 1 (Hill scaling, focus on the sites) the distances
#' between site scores approximate chi-square distances and
#' the species scores are weighted averages of the site
#' scores; in scaling 2 (biplot scaling, focus on the species)
#' the species scores are scaled so that the angles between
#' species arrows approximate their correlations. The scale
#' used is recorded in the object (`scaling` is not a stored
#' choice: both scalings are stored) and in `print()`.
#' Biplot rules (ter Braak & Verdonschot 1995, Table 2):
#' centroid principle, distance rule, biplot rule and the
#' biplot rule for environmental variables; the triplot in
#' `EO_plot()` / `EO_biplot()` draws the environmental arrows
#' from the biplot scores stored here (scaling 2).
#'
#' **Canonical coefficients, intra-set and species-environment
#' correlations.** `canonical_coefficients` are the regression
#' (canonical) coefficients of the linear combinations of the
#' environmental variables on each constrained axis, as returned
#' by `vegan::coef.cca()` with `norm = TRUE` (scaling 2);
#' conditioning variables are excluded (they have no canonical
#' coefficient in the partial model). `biplot_scores` are the
#' `vegan` biplot scores (scaling 2), the coordinates of the
#' environmental arrows in the triplot; in scaling 1 they are
#' multiplied by `sqrt(eigenvalue)`. `intraset_cor` is the
#' Pearson correlation of each *numeric* constraining variable
#' with the linear-combination (LC) site scores in scaling 1;
#' factor predictors are represented by their centroids
#' (`centroids`, the LC scores of the factor levels) instead,
#' because a correlation with a factor level is not defined.
#' `species_env_cor` is, per constrained axis, the Pearson
#' correlation between the weighted-average (WA) site scores and
#' the LC site scores in scaling 1 -- the species-environment
#' correlation of ter Braak (1986).
#'
#' **Contributions.** With scaling-1 scores, the absolute
#' contribution of species `j` to axis `k` is `w[j] * u[j, k]^2 /
#' sum_j(w[j] * u[j, k]^2)`, where `w` are the column weights
#' (column sums divided by the grand total) and `u` the species
#' scores; the same formula with row weights and site scores
#' gives the site contributions (see `EO_ca()`). The quality of
#' representation (cos2) of entity `j` on axis `k` is `u[j, k]^2
#' / sum_k(u[j, k]^2)` over the constrained axes. Contributions
#' are proportions (they sum to 1 per axis). For environmental
#' variables the same two quantities are computed from the
#' (scaling-2) biplot scores: `env_ctr[v, k] = bp[v, k]^2 /
#' sum_v(bp[v, k]^2)` and `env_cos2[v, k] = bp[v, k]^2 /
#' sum_k(bp[v, k]^2)`; the rows are the columns of the model
#' matrix (one row per dummy variable for a factor), so a
#' factor contributes one row per level.
#'
#' **Optima and tolerances.** For species `j` and constrained
#' axis `k`, the optimum is the weighted average (centroid) of
#' the scaling-1 WA site scores, weighted by the relative
#' abundance of the species across sites, and the tolerance is
#' the weighted standard deviation of those scores, with the
#' Hill correction of ter Braak & Verdonschot (1995, Box 1):
#' with `N2 = 1 / sum(w^2)` the effective number of occurrences,
#' the tolerance is `sqrt(var * N2 / (N2 - 1))` when `N2 > 1`
#' and `sqrt(var)` otherwise. `EO_cca_species()` returns the
#' optima and tolerances per species and axis. The optimum
#' estimates the species' environmental optimum when its
#' response is symmetric; the tolerance estimates its niche
#' breadth.
#'
#' **Rare species.** As in `EO_ca()`: for each constrained axis,
#' the species whose absolute contribution exceeds twice the mean
#' contribution on that axis (`2 / n_species`) are flagged in
#' `rare_dominant`. CCA inherits the chi-square geometry of CA,
#' so rare species can dominate axes; the flag is the warning,
#' not a correction.
#'
#' **Permutation tests.** The global test, the by-axis tests and
#' the by-term (sequential) tests are the `anova.cca()` tests of
#' the fitted engine object. The by-axis tests condition each
#' axis on the preceding ones (as in ter Braak & Verdonschot
#' 1995). Every permutation p-value `p` from `nperm`
#' permutations is reported with its Monte Carlo standard error
#' `sqrt(p * (1 - p) / nperm)`.
#'
#' **Strong gradients (rule of thumb).** Eigenvalues above 0.30
#' indicate strong gradients (ter Braak & Verdonschot 1995).
#' Axes above that threshold are listed in `strong_axes`.
#'
#' **What the nonlinear-CCA agent needs.** The object stores
#' everything the difference test between the linear and the
#' nonlinear CCA (Zhou et al. 2023, eq. 15) will need:
#' `eigenvalues_constrained` and the variance explained
#' (`axis_table`), `fitted_values` (the fitted values returned
#' by `vegan::fitted.cca()` -- they preserve the observed row
#' and column sums, but they live in the chi-square metric and
#' may be negative, so they are *not* expected counts),
#' `y_chi` (the chi-square transformed community matrix,
#' `vegan::decostand(x, "chi.square")`, i.e. the `Y*` of Zhou
#' et al. 2023, eq. 1) and `fitted_chi` (the fitted values put
#' through the same chi-square transformation with the observed
#' row and column margins held fixed). `EO_cca_compare()` (Phase 7C)
#' implements the difference test of Zhou et al. (2023, eq. 15) on
#' these quantities.
#'
#' @param x A numeric matrix or data frame of counts or abundances
#'   (sites in rows, species in columns). Sites and species with zero
#'   total abundance are not allowed.
#' @param formula Right-hand-side-only formula of the predictors
#'   (e.g. `~ Management + A1`), with the community data supplied
#'   separately in `x` and the explanatory variables in `data`.
#'   Conditioning (nuisance) variables go in `Condition()`, e.g.
#'   `~ Management + Condition(Moisture)` for a partial CCA.
#'   `~ 1` fits the null (intercept-only) model, used as the
#'   starting point of `EO_forward_sel()`.
#' @param data A data frame of explanatory variables, with one row per
#'   site.
#' @param permutations Positive requested number or an explicit plan from
#'   `EO_permutation_plan()`. For numeric input, number of permutations for the global,
#'   by-axis and by-term tests.
#' @param seed Seed for the random number generator (reproducibility
#'   of the permutation tests). If `NULL`, the global RNG state is
#'   used.
#' @param ... Further arguments passed to `vegan::cca()`.
#'
#' @return An object of class `"EO_cca"`, a list with:
#'   \describe{
#'     \item{`eigenvalues_constrained`, `eigenvalues_unconstrained`}{Eigenvalues
#'       of the constrained (CCA) and unconstrained (CA) axes.}
#'     \item{`total_inertia`, `conditional_inertia`,
#'       `constrained_inertia`, `residual_inertia`}{Inertia
#'       partition: total, partialled out by `Condition()`
#'       (0 without it), constrained and residual
#'       (unconstrained).}
#'     \item{`constrained_share`, `conditional_share`}{Constrained
#'       and conditional inertia as shares of the total inertia.}
#'     \item{`axis_table`}{Data frame with one row per constrained
#'       axis: eigenvalue, percentage of total and of constrained
#'       inertia, and whether the eigenvalue exceeds 0.30 (strong
#'       gradient).}
#'     \item{`strong_axes`}{Names of the constrained axes with
#'       eigenvalue above 0.30.}
#'     \item{`terms_table`}{Data frame with one row per predictor
#'       term: degrees of freedom, chi-square, share of the
#'       constrained inertia, F, permutation p-value and its
#'       Monte Carlo standard error (sequential, by-terms ANOVA).}
#'     \item{`axis_tests`}{Data frame with one row per constrained
#'       axis: eigenvalue, F, permutation p-value and its Monte
#'       Carlo standard error (each axis conditioned on the
#'       preceding ones).}
#'     \item{`global_test`}{Data frame with the global permutation
#'       test (degrees of freedom, chi-square, F, p-value, Monte
#'       Carlo standard error, number of permutations).}
#'     \item{`site_scores1`, `site_scores2`}{Site scores
#'       (weighted averages) in scaling 1 and scaling 2
#'       (constrained axes only; all CA axes for the null model).}
#'     \item{`species_scores1`, `species_scores2`}{Species scores
#'       in scaling 1 and scaling 2.}
#'     \item{`lc_scores1`}{Linear-combination site scores in
#'       scaling 1 (constrained axes only).}
#'     \item{`row_weights`, `col_weights`}{Row and column weights
#'       (row/column sums divided by the grand total).}
#'     \item{`site_ctr`, `species_ctr`, `env_ctr`}{Absolute
#'       contributions (proportions) per constrained axis.}
#'     \item{`site_cos2`, `species_cos2`, `env_cos2`}{Quality of
#'       representation (squared cosines) per constrained axis.}
#'     \item{`canonical_coefficients`}{Regression (canonical)
#'       coefficients of the constraining variables per
#'       constrained axis (`vegan::coef.cca()`, `norm = TRUE`).}
#'     \item{`biplot_scores`}{Biplot scores (scaling 2) of the
#'       constraining variables: the environmental-arrow
#'       coordinates of the triplot.}
#'     \item{`centroids`}{Centroids (LC scores) of the factor
#'       levels, or `NULL` when there is no factor predictor.}
#'     \item{`intraset_cor`}{Matrix of Pearson correlations
#'       between each numeric constraining variable and each
#'       constrained axis (LC scores, scaling 1).}
#'     \item{`species_env_cor`}{Named numeric vector, per
#'       constrained axis, of the species-environment
#'       correlation (correlation between WA and LC site scores,
#'       scaling 1).}
#'     \item{`rare_dominant`}{Named list, one entry per constrained
#'       axis, with the names of the species whose contribution
#'       exceeds twice the mean contribution on that axis.}
#'     \item{`fitted_values`}{Fitted values returned by
#'       `vegan::fitted.cca()` (chi-square metric; see Details).}
#'     \item{`y_chi`}{The chi-square transformed community matrix
#'       (`vegan::decostand(x, "chi.square")`).}
#'     \item{`fitted_chi`}{The fitted values through the same
#'       chi-square transformation, with the observed margins
#'       held fixed.}
#'     \item{`terms`, `condition_terms`}{Term labels of the
#'       constraining and of the conditioning variables.}
#'     \item{`x`, `data`}{The community matrix and the explanatory
#'       variables as supplied (kept so `EO_forward_sel()` and
#'       `EO_bootstrap()` can refit the model).}
#'     \item{`formula`}{The right-hand-side-only formula of the
#'       predictors, as supplied.}
#'     \item{`permutations`, `seed`}{Settings used.}
#'     \item{`fit`}{The fitted `vegan::cca()` object.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' ter Braak CJF (1986). Canonical correspondence analysis: a new
#' eigenvector technique for multivariate direct gradient analysis.
#' *Ecology* 67: 1167-1179. \doi{10.2307/1938672}
#'
#' ter Braak CJF, Verdonschot PFM (1995). Canonical correspondence
#' analysis and related multivariate methods in aquatic ecology.
#' *Aquatic Sciences* 57: 255-289.
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' Zhou Y, Zhang L, Li B, et al. (2023). Nonlinear canonical
#' correspondence analysis. *Scientific Reports* 13: 7518.
#' \doi{10.1038/s41598-023-34515-y}
#'
#' @examples
#' # Ecological example: dune meadow vegetation, CCA constrained by
#' # management and thickness of the A1 horizon
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
#'                 permutations = 99, seed = 1)
#'   eo
#'   EO_table(eo)
#'   EO_cca_species(eo)
#' }
#'
#' # Agronomic example: weed flora under three management systems (DIC),
#' # partial CCA with month as the nuisance covariable (simulated with
#' # a fixed seed); the conditional inertia is the part partialled out
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' env_weed <- data.frame(
#'   Management = factor(rep(c("Convencional", "Plantio_direto", "Organico"),
#'                             each = 4)),
#'   Month = factor(rep(c("Jan", "Fev", "Mar", "Abr"), 3)))
#' eo_weed <- EO_cca(x_weed, ~ Management + Condition(Month),
#'                   data = env_weed, permutations = 99, seed = 1)
#' eo_weed$conditional_inertia
#' eo_weed$constrained_inertia
#'
#' # Diagnostic example: community simulated along a known gradient
#' # with known species optima; the first CCA axis should recover the
#' # gradient and the optima should recover the truth
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' env_g <- data.frame(gradient = sim$gradient)
#' eo_g <- EO_cca(sim$x, ~ gradient, data = env_g,
#'                 permutations = 99, seed = 1)
#' cor(eo_g$site_scores1[, 1], sim$gradient)
#' sp_g <- EO_cca_species(eo_g)
#' cor(sp_g$optimum[sp_g$axis == "CCA1"], sim$optima)
#'
#' @export
EO_cca <- function(x, formula, data, permutations = 999, seed = NULL, ...) {
  call <- match.call()
  permutations <- eo_perm_input(permutations)
  terms_all <- eo_rhs_terms(formula)
  condition_terms <- terms_all[startsWith(terms_all, "Condition(")]
  terms <- setdiff(terms_all, condition_terms)
  x <- eo_validate_community(x, "x")
  eo_check_no_empty(x)
  data <- eo_validate_env(data, nrow(x), "data", rownames(x))
  perm_arg <- eo_perm_arg(permutations, nrow(x), rownames(x))
  fml_env <- new.env(parent = parent.frame())
  fml_env[[".EO_Y"]] <- x
  fml <- eo_build_formula(terms_all, response = ".EO_Y")
  environment(fml) <- fml_env
  fit <- vegan::cca(fml, data = data, ...)
  eig_c <- fit$CCA$eig
  if (is.null(eig_c)) eig_c <- numeric(0)
  eig_u <- fit$CA$eig
  if (is.null(eig_u)) eig_u <- numeric(0)
  tot <- fit$tot.chi
  con <- fit$CCA$tot.chi
  if (is.null(con)) con <- 0
  unc <- fit$CA$tot.chi
  if (is.null(unc)) unc <- 0
  cond_inertia <- if (!is.null(fit$pCCA)) fit$pCCA$tot.chi else 0
  if (is.null(cond_inertia)) cond_inertia <- 0
  n_c <- length(eig_c)
  if (n_c == 0L) {
    axis_table <- data.frame(
      axis = character(0), eigenvalue = numeric(0),
      pct_total = numeric(0), pct_constrained = numeric(0),
      strong_gradient = logical(0),
      stringsAsFactors = FALSE
    )
  } else {
    axis_table <- data.frame(
      axis = names(eig_c),
      eigenvalue = as.numeric(eig_c),
      pct_total = 100 * as.numeric(eig_c) / tot,
      pct_constrained = 100 * as.numeric(eig_c) / con,
      strong_gradient = as.numeric(eig_c) > 0.30,
      stringsAsFactors = FALSE
    )
  }
  strong_axes <- if (n_c == 0L) character(0) else
    axis_table$axis[axis_table$strong_gradient]
  ## Permutation tests (skipped for the null model: there is nothing
  ## to test, and anova.cca() returns a table without a p-value column).
  empty_test <- data.frame(
    df = numeric(0), sumsq = numeric(0), F = numeric(0),
    p_value = numeric(0), mc_se = numeric(0), nperm = integer(0),
    stringsAsFactors = FALSE
  )
  global_test <- empty_test
  axis_tests <- empty_test
  terms_table <- data.frame(
    term = character(0), df = numeric(0), sumsq = numeric(0),
    share_constrained = numeric(0), F = numeric(0),
    p_value = numeric(0), mc_se = numeric(0), nperm = integer(0),
    stringsAsFactors = FALSE
  )
  if (n_c > 0L) {
    eo_set_seed(seed)
    an_global <- stats::anova(fit, permutations = perm_arg)
    g <- eo_anova_row(an_global, "Model")
    global_test <- data.frame(
      df = g$df, sumsq = g$sumsq, F = g$F, p_value = g$p,
      mc_se = eo_perm_se(g$p, eo_anova_nperm(an_global, permutations), permutations),
      nperm = eo_anova_nperm(an_global, permutations),
      stringsAsFactors = FALSE
    )
    an_axis <- stats::anova(fit, by = "axis", permutations = perm_arg)
    axis_rows <- rownames(an_axis)
    axis_rows <- axis_rows[!(axis_rows %in% c("Residual", "Model"))]
    axis_tests <- do.call(rbind, lapply(axis_rows, function(ar) {
      r <- eo_anova_row(an_axis, ar)
      data.frame(
        axis = ar, df = r$df, sumsq = r$sumsq, F = r$F, p_value = r$p,
        mc_se = eo_perm_se(r$p, eo_anova_nperm(an_axis, permutations, ar), permutations),
        nperm = eo_anova_nperm(an_axis, permutations, ar),
        stringsAsFactors = FALSE
      )
    }))
    rownames(axis_tests) <- NULL
    an_terms <- stats::anova(fit, by = "terms", permutations = perm_arg)
    term_rows <- rownames(an_terms)
    term_rows <- term_rows[!(term_rows %in% c("Residual", "Model"))]
    terms_table <- do.call(rbind, lapply(term_rows, function(tr) {
      r <- eo_anova_row(an_terms, tr)
      data.frame(
        term = tr, df = r$df, sumsq = r$sumsq,
        share_constrained = r$sumsq / con,
        F = r$F, p_value = r$p,
        mc_se = eo_perm_se(r$p, eo_anova_nperm(an_terms, permutations, tr), permutations),
        nperm = eo_anova_nperm(an_terms, permutations, tr),
        stringsAsFactors = FALSE
      )
    }))
    if (is.null(terms_table)) {
      terms_table <- data.frame(
        term = character(0), df = numeric(0), sumsq = numeric(0),
        share_constrained = numeric(0), F = numeric(0),
        p_value = numeric(0), mc_se = numeric(0), nperm = integer(0),
        stringsAsFactors = FALSE
      )
    }
    rownames(terms_table) <- NULL
  }
  axes_c <- seq_len(n_c)
  if (n_c == 0L) {
    ## Null model: no constrained axes; report the unconstrained
    ## scores so the object is still usable (e.g. by EO_forward_sel()).
    site_scores1 <- vegan::scores(fit, display = "sites", scaling = 1)
    site_scores2 <- vegan::scores(fit, display = "sites", scaling = 2)
    species_scores1 <- vegan::scores(fit, display = "species", scaling = 1)
    species_scores2 <- vegan::scores(fit, display = "species", scaling = 2)
    lc_scores1 <- matrix(numeric(0), nrow = nrow(x), ncol = 0L)
  } else {
    site_scores1 <- vegan::scores(fit, display = "sites", scaling = 1,
                                  choices = axes_c)
    site_scores2 <- vegan::scores(fit, display = "sites", scaling = 2,
                                  choices = axes_c)
    species_scores1 <- vegan::scores(fit, display = "species", scaling = 1,
                                     choices = axes_c)
    species_scores2 <- vegan::scores(fit, display = "species", scaling = 2,
                                     choices = axes_c)
    lc_scores1 <- vegan::scores(fit, display = "lc", scaling = 1,
                                choices = axes_c)
  }
  row_weights <- fit$rowsum
  col_weights <- fit$colsum
  if (n_c == 0L) {
    sp_contrib <- eo_entity_contrib(species_scores1, col_weights)
    si_contrib <- eo_entity_contrib(site_scores1, row_weights)
  } else {
    sp_contrib <- eo_entity_contrib(species_scores1, col_weights)
    si_contrib <- eo_entity_contrib(site_scores1, row_weights)
  }
  mean_ctr <- 1 / ncol(x)
  rare_dominant <- if (n_c == 0L) {
    stats::setNames(list(), character(0))
  } else {
    out_rd <- lapply(axes_c, function(k) {
      colnames(x)[sp_contrib$ctr[, k] > 2 * mean_ctr]
    })
    names(out_rd) <- paste0("CCA", axes_c)
    out_rd
  }
  ## Environmental quantities (constrained axes only).
  if (n_c == 0L) {
    bp2 <- matrix(numeric(0), nrow = 0L, ncol = 0L)
    coef_mat <- matrix(numeric(0), nrow = 0L, ncol = 0L)
    centroids <- NULL
    intraset_cor <- matrix(numeric(0), nrow = 0L, ncol = 0L)
    species_env_cor <- stats::setNames(numeric(0), character(0))
    env_ctr <- matrix(numeric(0), nrow = 0L, ncol = 0L)
    env_cos2 <- matrix(numeric(0), nrow = 0L, ncol = 0L)
  } else {
    bp2 <- vegan::scores(fit, display = "bp", scaling = 2, choices = axes_c)
    bp2 <- as.matrix(bp2)
    ## Canonical coefficients: vegan::coef.cca(norm = TRUE), i.e. the
    ## regression scores in scaling 2; drop the conditioning columns
    ## (their names are the pCCA envcentre names).
    coef_mat <- as.matrix(vegan::scores(fit, display = "reg", scaling = 2,
                                        choices = axes_c))
    if (!is.null(fit$pCCA) && !is.null(fit$pCCA$envcentre)) {
      drop_rows <- rownames(coef_mat) %in% names(fit$pCCA$envcentre)
      coef_mat <- coef_mat[!drop_rows, , drop = FALSE]
    }
    centroids <- fit$CCA$centroids
    if (!is.null(centroids)) centroids <- as.matrix(centroids)
    ## Intra-set correlations: numeric constraining variables only.
    num_vars <- names(data)[vapply(data, is.numeric, logical(1))]
    ## Keep only variables that occur in a constraining term.
    term_vars <- unique(unlist(lapply(terms, function(tm) {
      all.vars(stats::as.formula(paste("~", tm)))
    })))
    num_vars <- intersect(num_vars, term_vars)
    if (length(num_vars) == 0L) {
      intraset_cor <- matrix(numeric(0), nrow = 0L, ncol = n_c)
    } else {
      intraset_cor <- suppressWarnings(
        stats::cor(as.matrix(data[, num_vars, drop = FALSE]),
                   as.matrix(lc_scores1)))
      colnames(intraset_cor) <- names(eig_c)
      rownames(intraset_cor) <- num_vars
    }
    ## Species-environment correlations: cor(WA, LC) per axis.
    wa1 <- as.matrix(site_scores1)
    lc1 <- as.matrix(lc_scores1)
    species_env_cor <- stats::setNames(
      vapply(axes_c, function(k) {
        suppressWarnings(stats::cor(wa1[, k], lc1[, k]))
      }, numeric(1)),
      names(eig_c)
    )
    env_contrib <- eo_entity_contrib(bp2, rep(1, nrow(bp2)))
    ## eo_entity_contrib normalises the weights; with equal weights
    ## ctr[v, k] = bp[v, k]^2 / sum_v(bp[v, k]^2) as documented.
    env_ctr <- env_contrib$ctr
    env_cos2 <- env_contrib$cos2
  }
  ## Chi-square transformed response and fitted values (for the
  ## nonlinear-CCA difference test, Phase 7C). decostand chi.square:
  ## Y*[i, j] = x[i, j] * sqrt(N) / (rowsum[i] * sqrt(colsum[j]));
  ## verified against vegan::decostand() in the Phase 7A probe log.
  y_chi <- vegan::decostand(x, method = "chi.square")
  fitted_values <- tryCatch(
    stats::fitted(fit),
    error = function(e) matrix(NA_real_, nrow = nrow(x), ncol = ncol(x),
                               dimnames = dimnames(x))
  )
  grand <- sum(x)
  rs <- rowSums(x)
  cs <- colSums(x)
  fitted_chi <- fitted_values * sqrt(grand) /
    outer(rs, sqrt(cs))
  dimnames(fitted_chi) <- dimnames(x)
  out <- list(
    eigenvalues_constrained = eig_c,
    eigenvalues_unconstrained = eig_u,
    total_inertia = tot,
    r_squared = if (tot > 0) con / tot else NA_real_,
    adj_r_squared = NA_real_,
    conditional_inertia = cond_inertia,
    constrained_inertia = con,
    residual_inertia = unc,
    constrained_share = if (tot > 0) con / tot else NA_real_,
    conditional_share = if (tot > 0) cond_inertia / tot else NA_real_,
    axis_table = axis_table,
    strong_axes = strong_axes,
    terms_table = terms_table,
    axis_tests = axis_tests,
    global_test = global_test,
    site_scores = site_scores1,
    site_scores1 = site_scores1,
    site_scores2 = site_scores2,
    species_scores1 = species_scores1,
    species_scores2 = species_scores2,
    lc_scores1 = lc_scores1,
    row_weights = row_weights,
    col_weights = col_weights,
    site_ctr = si_contrib$ctr,
    species_ctr = sp_contrib$ctr,
    site_cos2 = si_contrib$cos2,
    species_cos2 = sp_contrib$cos2,
    env_ctr = env_ctr,
    env_cos2 = env_cos2,
    canonical_coefficients = coef_mat,
    biplot_scores = bp2,
    centroids = centroids,
    intraset_cor = intraset_cor,
    species_env_cor = species_env_cor,
    rare_dominant = rare_dominant,
    fitted_values = fitted_values,
    y_chi = y_chi,
    fitted_chi = fitted_chi,
    terms = terms,
    condition_terms = condition_terms,
    x = x,
    data = data,
    formula = formula,
    permutations = eo_perm_requested(permutations),
    permutation_plan = if (inherits(permutations, "EO_permutation_plan")) permutations else NULL,
    seed = seed,
    fit = fit,
    call = call
  )
  class(out) <- "EO_cca"
  out
}

#' @rdname EO_cca
#' @param object An object of class `"EO_cca"`.
#' @param ... Ignored.
#' @export
summary.EO_cca <- function(object, ...) {
  cat("EcoOrd canonical correspondence analysis (CCA)\n")
  if (length(object$condition_terms) > 0L) {
    cat("  Partial CCA: conditioned on",
        paste(object$condition_terms, collapse = ", "), "\n")
  }
  cat(sprintf("  Total inertia: %.4f; conditional: %.4f (%.1f%%); constrained: %.4f (%.1f%%); residual: %.4f\n",
              object$total_inertia, object$conditional_inertia,
              100 * object$conditional_share,
              object$constrained_inertia,
              100 * object$constrained_share,
              object$residual_inertia))
  if (nrow(object$global_test) > 0L) {
    cat(sprintf("  Global test: F = %.4f, p = %.4f (Monte Carlo SE %.4f, %d permutations)\n",
                object$global_test$F, object$global_test$p_value,
                object$global_test$mc_se, object$global_test$nperm))
  }
  k <- min(4L, nrow(object$axis_table))
  if (k > 0L) {
    cat("  Constrained eigenvalues (first", k, "):",
        paste(sprintf("%.4f", object$axis_table$eigenvalue[seq_len(k)]),
              collapse = ", "), "\n")
    cat(sprintf("  Constrained inertia explained by axis 1: %.1f%%; axes 1-2: %.1f%%\n",
                object$axis_table$pct_constrained[1L],
                sum(object$axis_table$pct_constrained[seq_len(min(2L, k))])))
  }
  if (length(object$strong_axes) > 0L) {
    cat("  Strong gradients (eigenvalue > 0.30):",
        paste(object$strong_axes, collapse = ", "), "\n")
  } else {
    cat("  No strong gradient (no eigenvalue above 0.30)\n")
  }
  cat("  Scaling 1 (Hill, focus on sites) and scaling 2 (biplot, focus on species) scores are both stored.\n")
  for (j in seq_along(object$rare_dominant)) {
    dom <- object$rare_dominant[[j]]
    if (length(dom) > 0L) {
      cat(sprintf("  Axis CCA%d dominated by rare species: %s\n",
                  j, paste(dom, collapse = ", ")))
    } else {
      cat(sprintf("  Axis CCA%d: no rare species above 2x the mean contribution\n", j))
    }
  }
  invisible(object)
}

#' @rdname EO_cca
#' @param x An object of class `"EO_cca"`.
#' @export
print.EO_cca <- function(x, ...) {
  summary.EO_cca(x, ...)
}

#' Species optima and tolerances of a CCA
#'
#' @description
#' `EO_cca_species()` returns, for each species and each constrained
#' CCA axis, the optimum (weighted average of the scaling-1
#' weighted-average site scores, weighted by the species' relative
#' abundance across sites) and the tolerance (weighted standard
#' deviation of those scores, with the Hill correction of ter Braak
#' & Verdonschot 1995, Box 1: with `N2 = 1 / sum(w^2)` the
#' effective number of occurrences, the tolerance is
#' `sqrt(var * N2 / (N2 - 1))` when `N2 > 1` and `sqrt(var)`
#' otherwise). The optimum estimates the species' environmental
#' optimum when its response is symmetric; the tolerance estimates
#' its niche breadth.
#'
#' @param eo An object of class `"EO_cca"`.
#' @param axes Constrained axes to report (default all of them).
#'
#' @return A data frame with one row per species and axis:
#'   `species`, `axis`, `optimum`, `tolerance`, `N2` (effective
#'   number of occurrences), `total_abundance` and `occurrence`
#'   (number of sites where the species is present).
#'
#' @references
#' ter Braak CJF, Verdonschot PFM (1995). Canonical correspondence
#' analysis and related multivariate methods in aquatic ecology.
#' *Aquatic Sciences* 57: 255-289.
#'
#' @examples
#' # Ecological example: optima and tolerances of the dune species
#' # on the management CCA axes
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_cca(dune, ~ Management + A1, data = dune.env,
#'                 permutations = 99, seed = 1)
#'   sp <- EO_cca_species(eo)
#'   sp[sp$axis == "CCA1", ][order(-sp$tolerance[sp$axis == "CCA1"]), ][1:3, ]
#' }
#'
#' # Agronomic example: optima of the weed flora on the partial-CCA
#' # axis (month partialled out)
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' env_weed <- data.frame(
#'   Management = factor(rep(c("Convencional", "Plantio_direto", "Organico"),
#'                             each = 4)),
#'   Month = factor(rep(c("Jan", "Fev", "Mar", "Abr"), 3)))
#' eo_weed <- EO_cca(x_weed, ~ Management + Condition(Month),
#'                   data = env_weed, permutations = 99, seed = 1)
#' EO_cca_species(eo_weed)
#'
#' # Diagnostic example: optima of the community simulated along a
#' # known gradient; the CCA1 optima should recover the known optima
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' env_g <- data.frame(gradient = sim$gradient)
#' eo_g <- EO_cca(sim$x, ~ gradient, data = env_g,
#'                 permutations = 99, seed = 1)
#' sp_g <- EO_cca_species(eo_g)
#' cor(sp_g$optimum[sp_g$axis == "CCA1"], sim$optima)
#' sp_g$tolerance[sp_g$axis == "CCA1"]
#'
#' @export
EO_cca_species <- function(eo, axes = NULL) {
  if (!inherits(eo, "EO_cca")) {
    stop("`eo` must be an object of class \"EO_cca\".", call. = FALSE)
  }
  n_c <- length(eo$eigenvalues_constrained)
  if (n_c == 0L) {
    return(data.frame(
      species = character(0), axis = character(0),
      optimum = numeric(0), tolerance = numeric(0), N2 = numeric(0),
      total_abundance = numeric(0), occurrence = integer(0),
      stringsAsFactors = FALSE
    ))
  }
  if (is.null(axes)) {
    axes <- seq_len(n_c)
  } else {
    axes <- as.integer(axes)
    if (any(is.na(axes)) || any(axes < 1L) || any(axes > n_c)) {
      stop("`axes` must select constrained axes between 1 and ", n_c, ".",
           call. = FALSE)
    }
  }
  x <- eo$x
  wa <- as.matrix(eo$site_scores1)
  col_tot <- colSums(x)
  occ <- colSums(x > 0)
  rows <- lapply(axes, function(k) {
    s <- wa[, k]
    do.call(rbind, lapply(seq_len(ncol(x)), function(j) {
      w <- x[, j] / col_tot[j]
      u <- sum(w * s)
      var_w <- sum(w * (s - u)^2)
      n2 <- 1 / sum(w^2)
      tol <- if (is.finite(n2) && n2 > 1) sqrt(var_w * n2 / (n2 - 1)) else sqrt(var_w)
      data.frame(
        species = colnames(x)[j],
        axis = paste0("CCA", k),
        optimum = u,
        tolerance = tol,
        N2 = n2,
        total_abundance = col_tot[j],
        occurrence = occ[j],
        stringsAsFactors = FALSE
      )
    }))
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}
