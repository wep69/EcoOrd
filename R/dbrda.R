#' Distance-based redundancy analysis (dbRDA)
#'
#' @description
#' `EO_dbrda()` runs a distance-based redundancy analysis (Legendre &
#' Anderson 1999) via `vegan::dbrda()`, and adds what the engine leaves
#' dispersed: R-squared and adjusted R-squared, the contribution of
#' each constrained axis and of each predictor, permutation tests of
#' the global model and of each term, and the Monte Carlo standard
#' error of every permutation p-value.
#'
#' @details
#' **Correction of negative eigenvalues (risk R5).** A semimetric
#' dissimilarity such as Bray-Curtis produces negative eigenvalues.
#' `vegan::dbrda()` corrects them through its `add` argument.
#' `EO_dbrda()` uses Lingoes by default. Choosing
#' `correction = "cailliez"` raises a structured warning of class
#' `"EO_cailliez_warning"`: Legendre & Anderson (1999) show that the
#' Cailliez correction can inflate type I error in distance-based
#' tests, so it should not be used in a testing context without a
#' specific reason. The same warning class is used by `EO_pcoa()`.
#' The fitted spectrum diagnostics in `geometry` distinguish real and
#' imaginary axes. Negative eigenvalues imply signed inertia shares, not
#' ordinary variance percentages. `correction_applied`, `correction_constant`
#' and `sqrt_distance` record the engine settings actually used.
#'
#' **Contributions.** The contribution of constrained axis `k` is its
#' eigenvalue divided by the total inertia, and also divided by the
#' constrained inertia. The contribution of a predictor is its sum of
#' squares from the sequential (by-terms) ANOVA divided by the
#' constrained sum of squares. Sequential sums of squares depend on
#' the order of the terms in `formula`; marginal tests are available
#' from the fitted engine object (`object$fit`) with
#' `stats::anova(object$fit, by = "margin")`.
#'
#' **Species scores.** dbRDA is distance-based: species are not part
#' of the analysis, so there are no species scores. `species_scores`
#' is `NULL` and this is stated, not silently omitted.
#'
#' **Monte Carlo error.** Every permutation p-value `p` from
#' `nperm` permutations is reported with its Monte Carlo standard
#' error `sqrt(p * (1 - p) / nperm)`.
#'
#' @param d A `"dist"` object, a symmetric dissimilarity matrix, or a
#'   community matrix (sites x species). In the last case `distance`
#'   must be supplied.
#' @param formula Right-hand-side-only formula of the predictors
#'   (e.g. `~ Management + A1`); the community data are supplied
#'   separately in `d`, and the explanatory variables in `data`.
#' @param data A data frame of explanatory variables, with one row per
#'   site.
#' @param distance Dissimilarity method passed to `vegan::vegdist()`
#'   when `d` is a community matrix (e.g. `"bray"`).
#' @param correction Correction for negative eigenvalues:
#'   `"lingoes"` (default), `"none"` or `"cailliez"`.
#' @param permutations Positive requested number or an explicit plan from
#'   `EO_permutation_plan()`. For numeric input, number of permutations for the global and
#'   by-term tests.
#' @param seed Seed for the random number generator (reproducibility
#'   of the permutation tests). If `NULL`, the global RNG state is
#'   used.
#' @param ... Further arguments passed to `vegan::dbrda()` (e.g.
#'   `sqrt.dist`).
#'
#' @return An object of class `"EO_dbrda"`, a list with:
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
#'     \item{`site_scores`}{Site scores (weighted averages).}
#'     \item{`lc_scores`}{Linear-constraint (fitted) site scores, or
#'       `NULL` if unavailable.}
#'     \item{`biplot_scores`}{Biplot scores of the predictors.}
#'     \item{`species_scores`}{Always `NULL`: dbRDA has no species
#'       scores (see Details).}
#'     \item{`correction`, `distance`}{Settings used.}
#'     \item{`Y`, `data`}{The dissimilarity object analysed and the
#'       explanatory variables as supplied (kept so `EO_forward_sel()`
#'       can refit the model).}
#'     \item{`x`}{The community matrix, when `d` was supplied as a
#'       community matrix with `distance`; `NULL` otherwise. Kept so
#'       `EO_bootstrap()` can resample species.}
#'     \item{`formula`}{The right-hand-side-only formula of the
#'       predictors, as supplied.}
#'     \item{`permutations`, `seed`}{Settings used.}
#'     \item{`fit`}{The fitted `vegan::dbrda()` object.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Legendre P, Anderson MJ (1999). Distance-based redundancy analysis:
#' testing multispecies responses in multifactorial ecological
#' experiments. *Ecological Monographs* 69: 1-24.
#' \doi{10.1890/0012-9615(1999)069[0001:DBRATM]2.0.CO;2}
#'
#' McArdle BH, Anderson MJ (2001). Fitting multivariate models to
#' community data: a comment on distance-based redundancy analysis.
#' *Ecology* 82: 290-297.
#' \doi{10.1890/0012-9658(2001)082[0290:FMMTCD]2.0.CO;2}
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: dune meadow vegetation, Bray-Curtis, Lingoes
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
#'                   distance = "bray", permutations = 99, seed = 1)
#'   eo
#'   EO_table(eo)
#' }
#'
#' # Agronomic example: weed flora under three management systems
#' # (DIC), simulated with a fixed seed
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' env_weed <- data.frame(
#'   Management = factor(rep(c("Convencional", "Plantio_direto", "Organico"),
#'                             each = 4)))
#' eo_weed <- EO_dbrda(x_weed, ~ Management, data = env_weed,
#'                      distance = "bray", permutations = 99, seed = 1)
#' eo_weed$terms_table
#'
#' # Diagnostic example: 2 x 2 factorial with known effects; the
#' # interaction grouping should be recovered
#' sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
#' eo_f <- EO_dbrda(sim$x, ~ Irrigation * Fertiliser, data = sim$env,
#'                   distance = "bray", permutations = 99, seed = 1)
#' eo_f$global_test
#' eo_f$r_squared
#'
#' @export
EO_dbrda <- function(d, formula, data, distance = "bray",
                     correction = c("lingoes", "none", "cailliez"),
                     permutations = 999, seed = NULL, ...) {
  call <- match.call()
  correction <- match.arg(correction)
  permutations <- eo_perm_input(permutations)
  terms <- eo_rhs_terms(formula)
  x_in <- if ((is.matrix(d) || is.data.frame(d)) && !is.null(distance)) {
    eo_validate_community(d, "d")
  } else {
    NULL
  }
  d_dist <- eo_as_dist(d, distance = distance, what = "d")
  n <- attr(d_dist, "Size")
  data <- eo_validate_env(data, n, "data", attr(d_dist, "Labels"))
  perm_arg <- eo_perm_arg(permutations, n, attr(d_dist, "Labels"))
  if (correction == "cailliez") {
    msg <- paste0(
      "Cailliez correction is not recommended in a testing context: ",
      "Legendre & Anderson (1999) show that it can inflate type I error ",
      "in distance-based tests. Prefer correction = \"lingoes\" unless ",
      "you have a specific reason to use Cailliez.")
    cond <- structure(
      list(message = msg, call = NULL),
      class = c("EO_cailliez_warning", "warning", "condition")
    )
    warning(cond)
  }
  add <- switch(correction, none = FALSE, lingoes = "lingoes",
                cailliez = "cailliez")
  ## The response (a "dist" object) cannot be a column of the data
  ## frame, so it lives in the environment of the formula; the
  ## predictors are looked up in `data`.
  fml_env <- new.env(parent = parent.frame())
  fml_env[[".EO_Y"]] <- d_dist
  fml <- if (length(terms) == 0L) stats::as.formula(".EO_Y ~ 1") else
    eo_build_formula(terms, response = ".EO_Y")
  environment(fml) <- fml_env
  fit <- vegan::dbrda(fml, data = data, distance = "bray", add = add, ...)
  ## Note: distance is already encoded in d_dist; "bray" here is only
  ## the formal argument of dbrda() and is ignored for a "dist" LHS.
  r2 <- vegan::RsquareAdj(fit)
  eig_c <- fit$CCA$eig
  if (is.null(eig_c)) eig_c <- numeric(0)
  eig_u <- fit$CA$eig
  if (is.null(eig_u)) eig_u <- numeric(0)
  tot <- fit$tot.chi
  con <- fit$CCA$tot.chi
  if (is.null(con)) con <- 0
  unc <- if (is.null(fit$CA$tot.chi)) 0 else fit$CA$tot.chi
  spectrum <- eo_spectrum_geometry(c(eig_c, eig_u))
  if (spectrum$n_negative > 0L) {
    warning("dbRDA has negative eigenvalues: inertia shares are signed, not ordinary variance percentages.",
            call. = FALSE)
  }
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
      pct_total = if (is.finite(tot) && tot != 0) 100 * as.numeric(eig_c) / tot else NA_real_,
      pct_constrained = if (is.finite(con) && con != 0) 100 * as.numeric(eig_c) / con else NA_real_,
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
  site_scores <- vegan::scores(fit, display = "sites")
  lc_scores <- tryCatch(vegan::scores(fit, display = "lc"),
                        error = function(e) NULL)
  biplot_scores <- tryCatch(vegan::scores(fit, display = "bp"),
                            error = function(e) NULL)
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
    site_scores = site_scores,
    lc_scores = lc_scores,
    biplot_scores = biplot_scores,
    species_scores = NULL,
    correction = correction,
    correction_applied = if (!is.null(fit$ac) && fit$ac > 0) correction else "none",
    correction_constant = if (is.null(fit$ac)) 0 else fit$ac,
    sqrt_distance = isTRUE(fit$sqrt.dist),
    geometry = list(constrained = eo_spectrum_geometry(eig_c),
                    unconstrained = eo_spectrum_geometry(eig_u),
                    fitted = spectrum),
    distance = distance,
    Y = d_dist,
    x = x_in,
    formula = formula,
    data = data,
    permutations = eo_perm_requested(permutations),
    permutation_plan = if (inherits(permutations, "EO_permutation_plan")) permutations else NULL,
    seed = seed,
    fit = fit,
    call = call
  )
  class(out) <- "EO_dbrda"
  out
}

#' @rdname EO_dbrda
#' @param x An object of class `"EO_dbrda"`.
#' @param ... Ignored.
#' @export
print.EO_dbrda <- function(x, ...) {
  cat("EcoOrd distance-based redundancy analysis (dbRDA)\n")
  cat("  Requested correction:", x$correction)
  if (!is.null(x$correction_applied)) cat("; applied:", x$correction_applied)
  cat("\n")
  if (!is.null(x$geometry)) cat("  Negative fitted eigenvalues:",
                                x$geometry$fitted$n_negative, "\n")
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
