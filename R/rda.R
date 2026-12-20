#' Redundancy analysis (RDA) on transformed community data
#'
#' @description
#' `EO_rda()` runs a redundancy analysis (Legendre & Legendre 2012,
#' chapter 11) on community data transformed as in Legendre &
#' Gallagher (2001), via `vegan::rda()` on data transformed with
#' `vegan::decostand()`, and adds what the engine leaves dispersed:
#' R-squared and adjusted R-squared, the contribution of each
#' constrained axis and of each predictor, permutation tests of the
#' global model and of each term, species scores in both scalings with
#' their scale documented, and the correlation of each species with
#' each constrained axis.
#'
#' @details
#' **Transformations (Legendre & Gallagher 2001).** Raw community
#' data should not be analysed by RDA on the Euclidean distance,
#' because of the double-zero problem (Legendre & Legendre 2012,
#' section 7.2). The transformations make the Euclidean distance on
#' the transformed data equal to an ecologically meaningful distance:
#' `"hellinger"` (default) gives the Hellinger distance, and
#' `"chord"` gives the chord distance. The chord transformation is
#' implemented here as the row normalisation to unit Euclidean length
#' (`vegan::decostand(x, "normalize")`), because `vegan::decostand()`
#' has no `"chord"` method in version 2.7-8; the Euclidean distance
#' on the chord-transformed data equals `vegan::vegdist(x, "chord")`
#' (verified to 4.4e-16 on `vegan::dune`). `"none"` keeps the raw
#' data and is only appropriate when the user has already transformed
#' them or has a specific reason to use raw abundances.
#'
#' **Species scores and their scale.** Species scores are returned in
#' scaling 1 (`species_scores1`) and scaling 2 (`species_scores2`),
#' following the `vegan` definitions: in scaling 1, species scores
#' are scaled by the eigenvalues and the distances between site
#' scores approximate chi-square distances; in scaling 2, species
#' scores are scaled so that the angles between species arrows
#' approximate their correlations. In addition,
#' `species_axis_cor` gives, for each species and each constrained
#' axis, the Pearson correlation between the transformed species
#' abundance and the constrained site scores in scaling 1 — the
#' quantity of equation 14 of Legendre & Gallagher (2001) — so the
#' species-axis relationship is available with its scale (a
#' correlation, between -1 and 1) explicitly documented.
#'
#' **Contributions.** The contribution of a predictor is its sum of
#' squares from the sequential (by-terms) ANOVA divided by the
#' constrained sum of squares. Sequential sums of squares depend on
#' the order of the terms in `formula`; marginal tests are available
#' from the fitted engine object (`object$fit`) with
#' `stats::anova(object$fit, by = "margin")`.
#'
#' **Monte Carlo error.** Every permutation p-value `p` from
#' `nperm` permutations is reported with its Monte Carlo standard
#' error `sqrt(p * (1 - p) / nperm)`.
#'
#' @param x A numeric matrix or data frame of counts or abundances
#'   (sites in rows, species in columns). Sites and species with zero
#'   total abundance are not allowed.
#' @param formula Right-hand-side-only formula of the predictors
#'   (e.g. `~ Management + A1`); the community data are supplied
#'   separately in `x`, and the explanatory variables in `data`.
#' @param data A data frame of explanatory variables, with one row per
#'   site.
#' @param transform Transformation of the community data:
#'   `"hellinger"` (default), `"chord"` or `"none"`.
#' @param permutations Positive requested number or an explicit plan from
#'   `EO_permutation_plan()`. For numeric input, number of permutations for the global and
#'   by-term tests.
#' @param seed Seed for the random number generator (reproducibility
#'   of the permutation tests). If `NULL`, the global RNG state is
#'   used.
#' @param ... Further arguments passed to `vegan::rda()`.
#'
#' @return An object of class `"EO_rda"`, a list with:
#'   \describe{
#'     \item{`eigenvalues_constrained`, `eigenvalues_unconstrained`}{Eigenvalues
#'       of the constrained and unconstrained axes.}
#'     \item{`total_inertia`, `constrained_inertia`, `unconstrained_inertia`}{Inertia
#'       partition.}
#'     \item{`r_squared`, `adj_r_squared`}{R-squared and adjusted
#'       R-squared (`vegan::RsquareAdj()`).}
#'     \item{`axis_table`}{Data frame with one row per constrained axis:
#'       eigenvalue, percentage of total and of constrained inertia.}
#'     \item{`terms_table`}{Data frame with one row per predictor term:
#'       degrees of freedom, sum of squares, share of the constrained
#'       sum of squares, F, permutation p-value and its Monte Carlo
#'       standard error (sequential, by-terms ANOVA).}
#'     \item{`global_test`}{Data frame with the global permutation test
#'       (degrees of freedom, sum of squares, F, p-value, Monte Carlo
#'       standard error, number of permutations).}
#'     \item{`site_scores1`, `site_scores2`}{Site scores in scaling 1
#'       and scaling 2 (constrained axes only).}
#'     \item{`species_scores1`, `species_scores2`}{Species scores in
#'       scaling 1 and scaling 2.}
#'     \item{`species_axis_cor`}{Matrix of Pearson correlations between
#'       each transformed species and each constrained site score
#'       (scaling 1); see Details.}
#'     \item{`transform`, `transformed_data`}{Transformation applied
#'       and the transformed community matrix.}
#'     \item{`x`, `data`}{The community matrix and the explanatory
#'       variables as supplied (kept so `EO_forward_sel()` can refit
#'       the model).}
#'     \item{`formula`}{The right-hand-side-only formula of the
#'       predictors, as supplied.}
#'     \item{`permutations`, `seed`}{Settings used.}
#'     \item{`fit`}{The fitted `vegan::rda()` object.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Legendre P, Gallagher ED (2001). Ecologically meaningful
#' transformations for ordination of species data. *Oecologia* 129:
#' 271-280. \doi{10.1007/s004420100716}
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: dune meadow vegetation, Hellinger
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_rda(dune, ~ Management + A1, data = dune.env,
#'                 transform = "hellinger", permutations = 99, seed = 1)
#'   eo
#'   EO_table(eo)
#' }
#'
#' # Agronomic example: soil microbiota under three cropping systems
#' # (DBC), simulated with a fixed seed; chord transformation
#' sim <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' env_soil <- data.frame(
#'   System = factor(rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)),
#'   Block = factor(rep(1:4, 3)))
#' eo_soil <- EO_rda(sim, ~ System + Block, data = env_soil,
#'                    transform = "chord", permutations = 99, seed = 1)
#' eo_soil$terms_table
#'
#' # Diagnostic example: community simulated along a known gradient;
#' # the first RDA axis should recover the gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' env_g <- data.frame(gradient = sim$gradient)
#' eo_g <- EO_rda(sim$x, ~ gradient, data = env_g,
#'                 transform = "hellinger", permutations = 99, seed = 1)
#' cor(eo_g$site_scores1[, 1], sim$gradient)
#' eo_g$species_axis_cor[1:3, 1]
#'
#' @export
EO_rda <- function(x, formula, data, transform = c("hellinger", "chord", "none"),
                   permutations = 999, seed = NULL, ...) {
  call <- match.call()
  transform <- match.arg(transform)
  permutations <- eo_perm_input(permutations)
  terms <- eo_rhs_terms(formula)
  x <- eo_validate_community(x, "x")
  eo_check_no_empty(x)
  data <- eo_validate_env(data, nrow(x), "data", rownames(x))
  perm_arg <- eo_perm_arg(permutations, nrow(x), rownames(x))
  yt <- switch(transform,
               hellinger = vegan::decostand(x, method = "hellinger"),
               chord = vegan::decostand(x, method = "normalize"),
               none = x)
  fml_env <- new.env(parent = parent.frame())
  fml_env[[".EO_Y"]] <- yt
  fml <- if (length(terms) == 0L) stats::as.formula(".EO_Y ~ 1") else
    eo_build_formula(terms, response = ".EO_Y")
  environment(fml) <- fml_env
  fit <- vegan::rda(fml, data = data, ...)
  r2 <- vegan::RsquareAdj(fit)
  eig_c <- fit$CCA$eig
  if (is.null(eig_c)) eig_c <- numeric(0)
  eig_u <- fit$CA$eig
  if (is.null(eig_u)) eig_u <- numeric(0)
  tot <- fit$tot.chi
  con <- fit$CCA$tot.chi
  if (is.null(con)) con <- 0
  unc <- if (is.null(fit$CA$tot.chi)) 0 else fit$CA$tot.chi
  if (length(eig_c) == 0L) {
    axis_table <- data.frame(
      axis = character(0), eigenvalue = numeric(0),
      pct_total = numeric(0), pct_constrained = numeric(0),
      stringsAsFactors = FALSE
    )
  } else {
    axis_table <- data.frame(
      axis = names(eig_c),
      eigenvalue = as.numeric(eig_c),
      pct_total = 100 * as.numeric(eig_c) / tot,
      pct_constrained = 100 * as.numeric(eig_c) / con,
      stringsAsFactors = FALSE
    )
  }
  eo_set_seed(seed)
  an_global <- stats::anova(fit, permutations = perm_arg)
  g <- eo_anova_row(an_global, "Model")
  global_test <- data.frame(
    df = g$df, sumsq = g$sumsq, F = g$F, p_value = g$p,
    mc_se = eo_perm_se(g$p, eo_anova_nperm(an_global, permutations), permutations),
    nperm = eo_anova_nperm(an_global, permutations),
    stringsAsFactors = FALSE
  )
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
  n_c <- length(eig_c)
  axes_c <- seq_len(n_c)
  if (n_c == 0L) {
    ## Null model: no constrained axes; report the unconstrained
    ## scores so the object is still usable (e.g. by EO_forward_sel()).
    site_scores1 <- vegan::scores(fit, display = "sites", scaling = 1)
    site_scores2 <- vegan::scores(fit, display = "sites", scaling = 2)
    species_scores1 <- vegan::scores(fit, display = "species", scaling = 1)
    species_scores2 <- vegan::scores(fit, display = "species", scaling = 2)
  } else {
    site_scores1 <- vegan::scores(fit, display = "sites", scaling = 1,
                                  choices = axes_c)
    site_scores2 <- vegan::scores(fit, display = "sites", scaling = 2,
                                  choices = axes_c)
    species_scores1 <- vegan::scores(fit, display = "species", scaling = 1,
                                     choices = axes_c)
    species_scores2 <- vegan::scores(fit, display = "species", scaling = 2,
                                     choices = axes_c)
  }
  ## Species-axis correlations (Legendre & Gallagher 2001, eq. 14):
  ## correlation of each transformed species with each constrained
  ## site score (scaling 1). Constant species give NA.
  species_axis_cor <- suppressWarnings(
    stats::cor(yt, site_scores1))
  if (n_c > 0L) colnames(species_axis_cor) <- names(eig_c)
  out <- list(
    eigenvalues_constrained = eig_c,
    eigenvalues_unconstrained = eig_u,
    total_inertia = tot,
    conditional_inertia = if (is.null(fit$pCCA$tot.chi)) 0 else fit$pCCA$tot.chi,
    constrained_inertia = con,
    unconstrained_inertia = unc,
    r_squared = if (con == 0 && tot > 0) 0 else eo_constrained_scalar(r2$r.squared),
    adj_r_squared = if (con == 0 && tot > 0 && is.null(fit$pCCA)) 0 else eo_constrained_scalar(r2$adj.r.squared),
    axis_table = axis_table,
    terms_table = terms_table,
    global_test = global_test,
    site_scores = site_scores1,
    site_scores1 = site_scores1,
    site_scores2 = site_scores2,
    species_scores1 = species_scores1,
    species_scores2 = species_scores2,
    species_axis_cor = species_axis_cor,
    transform = transform,
    transformed_data = yt,
    x = x,
    formula = formula,
    data = data,
    permutations = eo_perm_requested(permutations),
    permutation_plan = if (inherits(permutations, "EO_permutation_plan")) permutations else NULL,
    seed = seed,
    fit = fit,
    call = call
  )
  class(out) <- "EO_rda"
  out
}

#' @rdname EO_rda
#' @param x An object of class `"EO_rda"`.
#' @param ... Ignored.
#' @export
print.EO_rda <- function(x, ...) {
  cat("EcoOrd redundancy analysis (RDA)\n")
  cat("  Transformation:", x$transform, "\n")
  cat(sprintf("  Total inertia: %.4f; constrained: %.4f (%.1f%%); unconstrained: %.4f\n",
              x$total_inertia, x$constrained_inertia,
              100 * x$constrained_inertia / x$total_inertia,
              x$unconstrained_inertia))
  cat(sprintf("  R2: %.4f; adjusted R2: %.4f\n",
              x$r_squared, x$adj_r_squared))
  cat(sprintf("  Global test: F = %.4f, p = %.4f (Monte Carlo SE %.4f, %d permutations)\n",
              x$global_test$F, x$global_test$p_value,
              x$global_test$mc_se, x$global_test$nperm))
  k <- min(4L, nrow(x$axis_table))
  cat("  Constrained eigenvalues (first", k, "):",
      paste(sprintf("%.4f", x$axis_table$eigenvalue[seq_len(k)]),
            collapse = ", "), "\n")
  invisible(x)
}
