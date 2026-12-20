## Nonlinear canonical correspondence analysis (NCCA), Phase 7C --------
## EO_cca_nonlinear() implements the five-step algorithm of Zhou et al.
## (2023, Scientific Reports 13:7518, DOI 10.1038/s41598-023-34515-y)
## with the EcoOrd decisions of working/FASE7C-especificacao-ncca.md.
## There is no CRAN engine to orchestrate for NCCA (or for poly-CCA):
## the only poly-CCA implementation is the Fortran program Plrdacca of
## Makarenkov & Legendre (2002), outside CRAN, so this is an original
## engine, not an orchestration. The LASSO uses glmnet (Imports).
##
## The five steps (Zhou et al. 2023, pp. 2-5):
##   0. Chi-square transformation of Y (eq. 1) and weighted X (eq. 2).
##   1. Expanded matrix X_e with the five nonlinear functions, weighted
##      centring (eq. 4), correlation screening with the n-1-m cap.
##   2. LASSO per species (cv.glmnet, lambda.1se) -- selection only;
##      the fit is OLS (eq. 5); union of the per-species selections
##      is X* (eq. 6).
##   3. Interactions by the improved heuristic optimal-quadratic
##      approximation (cross terms only): regress the residual (eq. 7)
##      on x_r * x_s, adjusted R^2 (eq. 8), merge the best improving
##      pair into x_join (eq. 9); repeat; fitted Y-hat (eq. 10).
##   4. Axes: eigenvalues/eigenvectors of Y-hat^T Y-hat, with the
##      site/species scores of the standard CCA algorithm (Legendre &
##      Legendre 2012, Table 11.5; the same formulas vegan::cca() uses
##      -- verified against vegan to 1e-14 in working/logs/7C-probe5.log,
##      because the eqs. (C.6)-(C.11) of Makarenkov & Legendre 2002 are
##      in the online supplement E083-018-A3, not in the article PDF).
##   5. Biplot strategies 1 and 2 (eqs. 11-13) and permutation tests
##      with the pseudo-F of eq. 14; the difference test against the
##      linear CCA (eq. 15) is EO_cca_compare().
##
## Historical 0.6.0 decisions (legacy mode only for permutation inference; see the
## specification, section 3, and the Details of EO_cca_nonlinear()):
## Pearson correlation with a two-sided t-test p-value in step 1;
## cv.glmnet with lambda.1se; standardize = FALSE, intercept = FALSE;
## var(U) = sum(U^2) = tr(U^T U) in eqs. 14-15; the permutation p-value
## is the literal frequency of permutations with F_perm > F, divided by N; early stopping uses the
## binomial standard error delta_p = sqrt(p (1 - p) / N_done).
## Two documented deviations from the specification: (a) in step 3
## the pairs are ranked by the eq. 8 adjusted R^2 of the residual
## regression, as the article says, but a merge is accepted only
## when the refitted augmented model improves the adjusted R^2 of
## the current model -- comparing the eq. 8 value directly with the
## adjusted R^2 of the eq. 5 model would compare a share of the
## remaining variance with a share of the total variance, and the
## published Table 6 (species s5: 0.94541 -> 0.95262) is only
## attainable under the augmented-model reading; (b) permutation refits re-run
## the LASSO selection with glmnet at the lambda.1se fitted on the
## observed data instead of a fresh cv.glmnet per permutation -- a
## full cross-validation inside every permutation would make the
## default 999 permutations unaffordable, and the selection rule is
## unchanged. Both are recorded in the object ($decisions).
##
## Terminology: "PCCA" is never used on its own in EcoOrd: in the
## polynomial-CCA literature it means polynomial CCA (Makarenkov &
## Legendre 2002), while in the CCA literature it is read as partial
## CCA. This file says "partial CCA" in full and "poly-CCA" for the
## polynomial CCA; the polynomial (degree-2) part of the NCCA is the
## square term plus the cross terms of step 3.

## Nonlinear functions ------------------------------------------------------

#' Nonlinear functions of the NCCA expansion
#'
#' @param name Function name: `"square"`, `"inv3"`, `"log"`, `"sin"`
#'   or `"sqrt"`.
#' @return The function itself (internal).
#' @keywords internal
#' @noRd
eo_ncca_fun <- function(name) {
  switch(name,
         square = function(x) x^2,
         inv3 = function(x) (x + 1)^(-3),
         log = function(x) log(x + 1),
         sin = function(x) sin(x),
         sqrt = function(x) sqrt(x + 1),
         stop("Unknown nonlinear function: ", name, ".", call. = FALSE))
}

#' Display label of a nonlinear term
#'
#' @param var Name of the original environmental variable.
#' @param fun Function name.
#' @return Character label, e.g. `"Moisture^2"`.
#' @keywords internal
#' @noRd
eo_ncca_fun_label <- function(var, fun) {
  switch(fun,
         square = paste0(var, "^2"),
         inv3 = paste0("(", var, "+1)^-3"),
         log = paste0("log(", var, "+1)"),
         sin = paste0("sin(", var, ")"),
         sqrt = paste0("sqrt(", var, "+1)"),
         paste0(var, "_", fun))
}

## Chi-square transformation (eq. 1) ----------------------------------------

#' Chi-square transformation of a community matrix (Zhou et al. eq. 1)
#'
#' @param x A numeric community matrix (sites x species).
#' @return A list with `Ystar`, `p_row` (row weights) and `p_col`
#'   (column weights). Note that this is *not* `vegan::decostand(x,
#'   "chi.square")`: that transformation has a different scaling (its
#'   sum of squares on the dune data is 68.88, not the total inertia
#'   2.1153). The eq. 1 matrix satisfies `sum(Ystar^2)` = total
#'   inertia, as in Zhou et al. (2023, p. 9: 1.92296 for the spider
#'   data). `EO_cca()$y_chi` is the decostand version and must not be
#'   used as the Y* of the difference test; `EO_cca_compare()`
#'   recomputes Y* from the community matrix with this function.
#' @keywords internal
#' @noRd
eo_chi_square <- function(x) {
  rs <- rowSums(x)
  cs <- colSums(x)
  grand <- sum(x)
  p_row <- rs / grand
  p_col <- cs / grand
  p_ij <- x / grand
  Ystar <- (p_ij - outer(p_row, p_col)) / sqrt(outer(p_row, p_col))
  dimnames(Ystar) <- dimnames(x)
  list(Ystar = Ystar, p_row = p_row, p_col = p_col)
}

#' Variance of a matrix in the sense of Zhou et al. (eqs. 14-15)
#'
#' `var(U) := sum(u_ij^2) = tr(U^T U)`, the squared Frobenius norm.
#' With this definition the total variance of Y* is the total
#' (chi-square) inertia and the sum of the eigenvalues of
#' Y-hat^T Y-hat is var(Y-hat).
#'
#' @param U A numeric matrix.
#' @return A single number.
#' @keywords internal
#' @noRd
eo_ncca_var <- function(U) sum(U^2)

## OLS with QR pivoting -------------------------------------------------------

#' Ordinary least squares with collinearity handling
#'
#' Fits `y` on `X` (no intercept: the columns are already weighted-mean
#' centred) by QR with pivoting; columns that are collinear with the
#' ones already kept are dropped and recorded.
#'
#' @param X Numeric matrix of predictors.
#' @param y Numeric response vector.
#' @return A list with `coef` (named, zeros for dropped columns),
#'   `fitted`, `r2`, `r2adj`, `kept` (kept column names) and `dropped`.
#' @keywords internal
#' @noRd
eo_ncca_ols <- function(X, y) {
  X <- as.matrix(X)
  n <- nrow(X)
  if (ncol(X) == 0L) {
    return(list(coef = stats::setNames(numeric(0), character(0)),
                fitted = rep(0, n), r2 = 0, r2adj = 0,
                kept = character(0), dropped = character(0)))
  }
  q <- qr(X)
  rank <- q$rank
  keep_idx <- sort(q$pivot[seq_len(rank)])
  drop_idx <- setdiff(seq_len(ncol(X)), keep_idx)
  Xk <- X[, keep_idx, drop = FALSE]
  fit <- stats::lm.fit(Xk, y)
  coef_full <- rep(0, ncol(X))
  names(coef_full) <- colnames(X)
  coef_full[keep_idx] <- fit$coefficients
  fitted <- as.numeric(Xk %*% fit$coefficients)
  tss <- sum((y - mean(y))^2)
  rss <- sum((y - fitted)^2)
  r2 <- if (tss > 0) 1 - rss / tss else 0
  k <- length(keep_idx)
  r2adj <- if (tss > 0 && n - k - 1L > 0L) {
    1 - (1 - r2) * (n - 1) / (n - k - 1)
  } else {
    r2
  }
  list(coef = coef_full, fitted = fitted, r2 = r2, r2adj = r2adj,
       kept = colnames(X)[keep_idx],
       dropped = colnames(X)[drop_idx])
}

## One species: LASSO selection, OLS, interactions ---------------------------

#' Fit one species of the NCCA (steps 2-3)
#'
#' The LASSO selects; the fit is OLS (eq. 5). Interactions follow
#' the improved heuristic optimal-quadratic approximation (cross
#' terms only, eqs. 7-9).
#'
#' @param y Response column of Y* (one species).
#' @param Xw Weighted expanded matrix `D(sqrt(p_row)) X_expand`.
#' @param mode `"cv"` (fresh `cv.glmnet`, observed fit) or `"fixed"`
#'   (glmnet at a fixed lambda, permutation refits).
#' @param lambda_choice `"1se"` or `"min"` (only for `mode = "cv"`).
#' @param lambda_fixed Fixed lambda (only for `mode = "fixed"`).
#' @param nfolds Folds of the cross-validation (only for `"cv"`).
#' @return A list with `fitted`, `selected` (columns kept by the
#'   LASSO), `lambda`, `r2adj_before` (eq. 5 model), `r2adj_after`
#'   (after the interactions), `joins` (data frame of the merges),
#'   `dropped` (collinear columns dropped by the OLS) and `coef`.
#' @keywords internal
#' @noRd
eo_ncca_fit_species <- function(y, Xw, mode = c("cv", "fixed"),
                                lambda_choice = "1se",
                                lambda_fixed = NULL, nfolds = 10L,
                                foldid = NULL, strict = FALSE) {
  mode <- match.arg(mode)
  n <- nrow(Xw)
  info <- list(fitted = rep(0, n), selected = character(0),
               lambda = NA_real_, r2adj_before = 0, r2adj_after = 0,
               joins = data.frame(pair = character(0),
                                  r2adj_before = numeric(0),
                                  r2adj_after = numeric(0),
                                  stringsAsFactors = FALSE),
               dropped = character(0),
               coef = stats::setNames(numeric(0), character(0)))
  if (isTRUE(stats::sd(y) == 0) || !any(is.finite(y))) return(info)
  sel <- character(0)
  lambda_used <- NA_real_
  if (mode == "cv") {
    cv <- tryCatch(
      suppressWarnings(glmnet::cv.glmnet(Xw, y, nfolds = nfolds, foldid = foldid,
                                         standardize = FALSE,
                                         intercept = FALSE,
                                         type.measure = "mse")),
      error = function(e) { if (strict) stop(e); NULL })
    if (is.null(cv)) return(info)
    lambda_used <- if (lambda_choice == "1se") cv$lambda.1se else cv$lambda.min
    if (strict && (length(lambda_used) != 1L || !is.finite(lambda_used)))
      stop("Invalid cross-validated penalty.", call. = FALSE)
    cf <- as.numeric(stats::coef(cv, s = lambda_used))[-1L]
    sel <- colnames(Xw)[cf != 0]
  } else {
    if (is.null(lambda_fixed) || !is.finite(lambda_fixed)) return(info)
    lambda_used <- lambda_fixed
    fit_g <- tryCatch(
      suppressWarnings(glmnet::glmnet(Xw, y, lambda = lambda_used,
                                      standardize = FALSE,
                                      intercept = FALSE)),
      error = function(e) NULL)
    if (is.null(fit_g)) return(info)
    cf <- as.numeric(stats::coef(fit_g))[-1L]
    sel <- colnames(Xw)[cf != 0]
  }
  info$lambda <- lambda_used
  if (length(sel) == 0L) return(info)
  ols <- eo_ncca_ols(Xw[, sel, drop = FALSE], y)
  info$selected <- ols$kept
  info$dropped <- ols$dropped
  info$r2adj_before <- ols$r2adj
  info$r2adj_after <- ols$r2adj
  info$fitted <- ols$fitted
  info$coef <- ols$coef
  ## Step 3: interactions (skipped when the species already uses
  ## n - 1 predictors -- the shortcut of Zhou et al. p. 3).
  if (length(ols$kept) >= 2L && length(ols$kept) < n - 1L) {
    M <- Xw[, ols$kept, drop = FALSE]
    b <- ols$coef[ols$kept]
    fitted <- ols$fitted
    r2adj_cur <- ols$r2adj
    joins <- list()
    repeat {
      k <- ncol(M)
      if (k < 2L || k >= n - 1L) break
      res <- y - fitted
      tss_res <- sum((res - mean(res))^2)
      if (!(tss_res > 0)) break
      ## All cross terms at once: cor(res, x_r * x_s) gives the
      ## simple-regression R^2 of the residual on the cross term.
      pairs <- utils::combn(k, 2L)
      cross <- M[, pairs[1L, ], drop = FALSE] * M[, pairs[2L, ], drop = FALSE]
      colnames(cross) <- paste0(colnames(M)[pairs[1L, ]], " x ",
                                colnames(M)[pairs[2L, ]])
      cm <- colMeans(cross)
      cross_c <- sweep(cross, 2L, cm, `-`)
      res_c <- res - mean(res)
      denom <- sqrt(colSums(cross_c^2) * sum(res_c^2))
      r_rs <- ifelse(denom > 0, as.numeric(crossprod(res_c, cross_c)) / denom, 0)
      r2_rs <- r_rs^2
      ## Eq. 8 with k = number of elements of the current set.
      r2adj_rs <- 1 - (n - 1) / (n - k - 1) * (1 - r2_rs)
      best <- which.max(r2adj_rs)
      if (!is.finite(r2adj_rs[best])) break
      ## The pair is *ranked* by the eq. 8 adjusted R^2 of the
      ## residual regression, as the article says; but the merge
      ## is *accepted* only when the refitted augmented model
      ## (with x_join replacing the pair, one column fewer)
      ## improves the adjusted R^2 of the current model. Comparing
      ## the eq. 8 value directly with the adjusted R^2 of the
      ## current model -- the literal reading of "comparing ...
      ## with the original one" -- would compare a share of the
      ## *remaining* variance with a share of the *total*
      ## variance, and could never merge for a species whose
      ## model already explains most of the variance (Table 6 of
      ## Zhou et al.: species s5 goes from 0.94541 to 0.95262,
      ## a gain that needs a residual R^2 of only 0.13, far below
      ## 0.945). The augmented-model comparison is the reading
      ## under which the published table is attainable.
      r <- pairs[1L, best]
      s <- pairs[2L, best]
      cr <- cross[, best]
      c1 <- sum((cr - mean(cr)) * res_c) / sum((cr - mean(cr))^2)
      c0 <- mean(res) - c1 * mean(cr)
      x_join <- b[r] * M[, r] + b[s] * M[, s] + c1 * cr + c0
      join_name <- paste0("join(", colnames(M)[r], " + ",
                          colnames(M)[s], ")")
      keep_cols <- setdiff(seq_len(k), c(r, s))
      M_new <- cbind(M[, keep_cols, drop = FALSE], x_join)
      colnames(M_new)[ncol(M_new)] <- join_name
      ols_new <- eo_ncca_ols(M_new, y)
      if (!(ols_new$r2adj > r2adj_cur)) break
      joins[[length(joins) + 1L]] <- data.frame(
        pair = colnames(cross)[best],
        r2adj_before = r2adj_cur,
        r2adj_after = ols_new$r2adj,
        stringsAsFactors = FALSE)
      M <- M_new[, ols_new$kept, drop = FALSE]
      b <- ols_new$coef[ols_new$kept]
      fitted <- ols_new$fitted
      r2adj_cur <- ols_new$r2adj
      info$dropped <- c(info$dropped, ols_new$dropped)
    }
    if (length(joins) > 0L) {
      info$joins <- do.call(rbind, joins)
      rownames(info$joins) <- NULL
    }
    info$fitted <- fitted
    info$r2adj_after <- r2adj_cur
    info$coef <- b
  }
  info
}

## Axes (step 4) ---------------------------------------------------------------

#' Axes of the NCCA from Y-hat (step 4)
#'
#' Eigenvalues/eigenvectors of Y-hat^T Y-hat; site and species scores
#' by the standard CCA formulas (Legendre & Legendre 2012, Table 11.5;
#' the formulas vegan::cca() uses internally): with the SVD
#' Y-hat = U D V^T, species scores are V / sqrt(p_col), LC site scores
#' are U / sqrt(p_row), and WA site scores are
#' Y* V / sqrt(lambda) / sqrt(p_row). Scaling 1 multiplies the WA site
#' scores and the LC scores by sqrt(lambda); scaling 2 multiplies the
#' species scores by sqrt(lambda). Signs are fixed deterministically
#' (the species scores of each axis sum to a positive number).
#'
#' @param Ystar Chi-square transformed response (eq. 1).
#' @param Yhat Fitted values (eq. 10).
#' @param p_row Row weights, `p_col` column weights.
#' @return A list with `eigenvalues`, `site_scores1`, `site_scores2`,
#'   `species_scores1`, `species_scores2` and `lc_scores1`.
#' @keywords internal
#' @noRd
eo_ncca_axes <- function(Ystar, Yhat, p_row, p_col) {
  sv <- svd(Yhat)
  lam <- sv$d^2
  zero_tol <- max(sqrt(.Machine$double.eps),
                  sqrt(.Machine$double.eps) * lam[1L])
  keep <- lam > zero_tol
  lam <- lam[keep]
  V <- sv$v[, keep, drop = FALSE]
  U <- sv$u[, keep, drop = FALSE]
  k <- length(lam)
  ax_names <- paste0("NCCA", seq_len(k))
  sp_base <- sweep(V, 1L, sqrt(p_col), `/`)
  lc_base <- sweep(U, 1L, sqrt(p_row), `/`)
  wa_base <- sweep(Ystar %*% V %*% diag(1 / sqrt(lam), nrow = k),
                   1L, sqrt(p_row), `/`)
  ## Deterministic sign: species scores of each axis sum positive.
  for (j in seq_len(k)) {
    if (sum(sp_base[, j]) < 0) {
      sp_base[, j] <- -sp_base[, j]
      lc_base[, j] <- -lc_base[, j]
      wa_base[, j] <- -wa_base[, j]
    }
  }
  rownames(sp_base) <- colnames(Ystar)
  rownames(lc_base) <- rownames(Ystar)
  rownames(wa_base) <- rownames(Ystar)
  colnames(sp_base) <- ax_names
  colnames(lc_base) <- ax_names
  colnames(wa_base) <- ax_names
  site1 <- sweep(wa_base, 2L, sqrt(lam), `*`)
  site2 <- wa_base
  sp1 <- sp_base
  sp2 <- sweep(sp_base, 2L, sqrt(lam), `*`)
  lc1 <- sweep(lc_base, 2L, sqrt(lam), `*`)
  list(eigenvalues = stats::setNames(lam, ax_names),
       site_scores1 = site1, site_scores2 = site2,
       species_scores1 = sp1, species_scores2 = sp2,
       lc_scores1 = lc1)
}

## Biplot (step 5) -------------------------------------------------------------

#' Weighted Pearson correlation
#'
#' @param a,b Numeric vectors.
#' @param w Non-negative weights.
#' @return Weighted Pearson correlation.
#' @keywords internal
#' @noRd
eo_ncca_wcor <- function(a, b, w) {
  w <- w / sum(w)
  ma <- sum(w * a)
  mb <- sum(w * b)
  ac <- a - ma
  bc <- b - mb
  den <- sqrt(sum(w * ac^2) * sum(w * bc^2))
  if (!(den > 0)) return(NA_real_)
  sum(w * ac * bc) / den
}

#' Multiple correlation of a site-score axis with a set of components
#'
#' Eq. 11 of Zhou et al. (2023): `R(Z, xbar) = sign(r(Z, x)) *
#' sqrt(R(Z, xbar)^T R(xbar, xbar)^{-1} R(Z, xbar))`, with the inverse
#' replaced by the Moore-Penrose pseudoinverse (eigen decomposition,
#' eigenvalues below 1e-8 of the largest dropped) when the correlation
#' matrix is singular.
#'
#' @param z Site scores of one axis.
#' @param comp Matrix of the components (original variable plus its
#'   nonlinear terms), columns in the order of `xbar`.
#' @param w Row weights.
#' @return The signed multiple correlation.
#' @keywords internal
#' @noRd
eo_ncca_multicor <- function(z, comp, w) {
  comp <- as.matrix(comp)
  a <- ncol(comp)
  r_z <- vapply(seq_len(a), function(j) eo_ncca_wcor(z, comp[, j], w),
                numeric(1))
  if (any(!is.finite(r_z))) return(NA_real_)
  if (a == 1L) return(r_z[1L])
  Rm <- matrix(NA_real_, a, a)
  for (i in seq_len(a)) {
    for (j in seq_len(a)) {
      Rm[i, j] <- if (i == j) 1 else eo_ncca_wcor(comp[, i], comp[, j], w)
    }
  }
  if (any(!is.finite(Rm))) return(NA_real_)
  ev <- eigen(Rm, symmetric = TRUE)
  tol <- 1e-8 * max(ev$values)
  inv_vals <- ifelse(ev$values > tol, 1 / ev$values, 0)
  Rinv <- ev$vectors %*% diag(inv_vals) %*% t(ev$vectors)
  q <- as.numeric(t(r_z) %*% Rinv %*% r_z)
  sign(r_z[1L]) * sqrt(max(0, q))
}

#' Environmental (biplot) scores of the NCCA
#'
#' @param site_scores1 WA site scores in scaling 1.
#' @param X_star Union matrix X* (eq. 6), in the original (unweighted,
#'   centred) scale.
#' @param X_orig Original environmental variables (unweighted).
#' @param x_star_origin Named character vector: for each column of
#'   `X_star`, the original variable it derives from.
#' @param p_row Row weights.
#' @param strategy `"strategy1"` or `"strategy2"`.
#' @param eigenvalues Eigenvalues (for the scaling-1 factor
#'   sqrt(lambda), eq. 13).
#' @return A list with `env_scores1`, `env_scores2` and `biplot_scores`
#'   (the scaling-2 scores, drawn by `EO_plot()` / `EO_biplot()`).
#' @keywords internal
#' @noRd
eo_ncca_biplot <- function(site_scores1, X_star, X_orig, x_star_origin,
                          p_row, strategy, eigenvalues) {
  k <- length(eigenvalues)
  ax_names <- names(eigenvalues)
  if (strategy == "strategy1") {
    vars <- colnames(X_star)
    R <- matrix(NA_real_, nrow = length(vars), ncol = k,
                dimnames = list(vars, ax_names))
    for (v in seq_along(vars)) {
      for (j in seq_len(k)) {
        R[v, j] <- eo_ncca_wcor(site_scores1[, j], X_star[, v], p_row)
      }
    }
    env2 <- R
    env1 <- sweep(R, 2L, sqrt(eigenvalues), `*`)
  } else {
    vars <- colnames(X_orig)
    R <- matrix(NA_real_, nrow = length(vars), ncol = k,
                dimnames = list(vars, ax_names))
    for (v in seq_along(vars)) {
      ## A variable whose original column and none of its nonlinear
      ## terms were selected for any species has no components in
      ## X*: it gets no arrow (NA) instead of an invented one.
      comps <- X_star[, x_star_origin == vars[v], drop = FALSE]
      if (ncol(comps) == 0L) next
      for (j in seq_len(k)) {
        R[v, j] <- eo_ncca_multicor(site_scores1[, j], comps, p_row)
      }
    }
    env2 <- R
    env1 <- sweep(R, 2L, sqrt(eigenvalues), `*`)
  }
  list(env_scores1 = env1, env_scores2 = env2, biplot_scores = env2)
}

## Core fit (steps 0-4) and permutation test -------------------------------

#' Core NCCA fit (steps 0-4, without the permutation test)
#'
#' Runs the screening, the per-species LASSO/OLS/interactions and the
#' axes, and returns the fitted values together with everything a
#' permutation refit needs (the expanded matrix and the per-species
#' lambda.1se). The public `EO_cca_nonlinear()` adds the permutation
#' test of eq. 14 on top of this; `EO_cca_compare()` and
#' `EO_bootstrap()` refit through `eo_ncca_fast_yhat()`.
#'
#' @param x Community matrix (validated).
#' @param X Numeric matrix of the original environmental variables.
#' @param functions Nonlinear functions to try.
#' @param alpha Significance level of the correlation screening.
#' @param lambda_choice `"1se"` or `"min"`.
#' @param nfolds Folds of the LASSO cross-validation.
#' @return A list with the fitted values and the audit trail (see
#'   `EO_cca_nonlinear()` for the public fields built from it).
#' @keywords internal
#' @noRd
eo_ncca_core <- function(x, X, functions, alpha, lambda_choice, nfolds,
                         folds = NULL, null_refit = FALSE, strict = FALSE) {
  n <- nrow(x)
  p <- ncol(x)
  m <- ncol(X)
  chi <- eo_chi_square(x)
  Ystar <- chi$Ystar
  p_row <- chi$p_row
  p_col <- chi$p_col
  sqrt_w <- sqrt(p_row)
  ## --- Step 1a: expanded matrix -------------------------------------------
  ## Candidate columns: f0 = the variable itself, then each function.
  cand_list <- list()
  cand_origin <- character(0)
  cand_fun <- character(0)
  for (j in seq_len(m)) {
    vname <- colnames(X)[j]
    cand_list[[length(cand_list) + 1L]] <- X[, j]
    cand_origin <- c(cand_origin, vname)
    cand_fun <- c(cand_fun, "linear")
    for (fn in functions) {
      cand_list[[length(cand_list) + 1L]] <- eo_ncca_fun(fn)(X[, j])
      cand_origin <- c(cand_origin, vname)
      cand_fun <- c(cand_fun, fn)
    }
  }
  Xe <- do.call(cbind, cand_list)
  cand_names <- character(length(cand_list))
  for (i in seq_along(cand_list)) {
    cand_names[i] <- if (cand_fun[i] == "linear") cand_origin[i] else
      eo_ncca_fun_label(cand_origin[i], cand_fun[i])
  }
  colnames(Xe) <- cand_names
  ## Weighted-mean centring (eq. 4) and weighting.
  wmean <- colSums(Xe * p_row)
  Xc <- sweep(Xe, 2L, wmean, `-`)
  Xw_screen <- sqrt_w * Xc
  ## --- Step 1b: correlation screening --------------------------------------
  ## Pearson correlations of every candidate with every species, and
  ## two-sided t-test p-values (df = n - 2).
  Rmat <- suppressWarnings(stats::cor(Xw_screen, Ystar))
  Rmat[!is.finite(Rmat)] <- 0
  tstat <- Rmat * sqrt((n - 2) / pmax(1 - Rmat^2, .Machine$double.eps))
  Pmat <- 2 * stats::pt(-abs(tstat), df = n - 2)
  lin_idx <- which(cand_fun == "linear")
  nl_idx <- which(cand_fun != "linear")
  screening <- data.frame(
    term = cand_names[nl_idx],
    variable = cand_origin[nl_idx],
    fun = cand_fun[nl_idx],
    max_abs_cor = vapply(nl_idx, function(i) max(abs(Rmat[i, ])), numeric(1)),
    best_species = colnames(Ystar)[vapply(
      nl_idx, function(i) which.max(abs(Rmat[i, ])), integer(1))],
    min_p = vapply(nl_idx, function(i) min(Pmat[i, ]), numeric(1)),
    selected = FALSE,
    stringsAsFactors = FALSE
  )
  if (nrow(screening) > 0L) {
    for (r in seq_len(nrow(screening))) {
      i <- nl_idx[r]
      jvar <- match(screening$variable[r], colnames(X))
      orig_col <- lin_idx[jvar]
      better <- FALSE
      for (s in seq_len(p)) {
        if (Pmat[i, s] < alpha && abs(Rmat[i, s]) > abs(Rmat[orig_col, s])) {
          better <- TRUE
          break
        }
      }
      screening$selected[r] <- better
    }
  }
  cap <- n - 1L - m
  if (cap <= 0L) {
    stop("The nonlinear CCA cannot be fitted: with ", n, " sites and ",
         m, " environmental variables the cap n - 1 - m = ", cap,
         " leaves no room for nonlinear terms (the number of ",
         "explanatory factors must stay below n - 1 to avoid ",
         "overfitting; Zhou et al. 2023, p. 2). Use fewer variables ",
         "or more sites.", call. = FALSE)
  }
  sel_terms <- screening$term[screening$selected]
  if (length(sel_terms) > 0L) {
    ord <- order(screening$max_abs_cor[screening$selected],
                 decreasing = TRUE)
    sel_terms <- sel_terms[ord]
    if (length(sel_terms) > cap) sel_terms <- sel_terms[seq_len(cap)]
  }
  if (length(sel_terms) == 0L) {
    if (null_refit) return(list(no_selection = TRUE, var_explained = 0,
                                var_total = eo_ncca_var(Ystar)))
    stop("No nonlinear term passed the correlation screening ",
         "(alpha = ", alpha, "): no term is significantly correlated ",
         "with any species and more strongly than its original ",
         "variable. The data are not suitable for a nonlinear CCA ",
         "with these functions and this alpha (Zhou et al. 2023, ",
         "p. 3). Try another set of functions in `functions` or a ",
         "larger `alpha`; when alpha is already above 0.2 and still ",
         "nothing is selected, the data are not suitable for the ",
         "NCCA at all. The fit does NOT fall back silently to the ",
         "linear CCA -- use `EO_cca()` for that.", call. = FALSE)
  }
  ## X_expand: original variables + selected nonlinear terms, centred
  ## as in eq. 4 (weighted-mean centring, unweighted scale).
  expand_names <- c(colnames(X), sel_terms)
  expand_origin <- c(colnames(X),
                     screening$variable[match(sel_terms, screening$term)])
  X_expand <- Xc[, expand_names, drop = FALSE]
  Xw <- sqrt_w * X_expand
  ## --- Steps 2-3: per-species fits -----------------------------------------
  species_fits <- vector("list", p)
  names(species_fits) <- colnames(x)
  Yhat <- matrix(0, nrow = n, ncol = p, dimnames = dimnames(x))
  lambda_used <- stats::setNames(rep(NA_real_, p), colnames(x))
  for (j in seq_len(p)) {
    fj <- eo_ncca_fit_species(Ystar[, j], Xw, mode = "cv",
                              lambda_choice = lambda_choice,
                              nfolds = nfolds,
                              foldid = if (is.null(folds)) NULL else folds[, j],
                              strict = strict)
    species_fits[[j]] <- fj
    lambda_used[j] <- fj$lambda
    Yhat[, j] <- fj$fitted
  }
  if (!any(vapply(species_fits, function(f) length(f$selected) > 0L,
                  logical(1)))) {
    if (null_refit) return(list(no_selection = TRUE, var_explained = 0,
                                var_total = eo_ncca_var(Ystar)))
    stop("The LASSO selected no predictor for any species ",
         "(lambda = ", lambda_choice, "): the data are not suitable ",
         "for a nonlinear CCA with these settings. Try ",
         "`lambda = \"min\"` or a larger `alpha`, or use `EO_cca()` ",
         "for the linear CCA.", call. = FALSE)
  }
  if (null_refit) return(list(no_selection = FALSE,
                              var_explained = eo_ncca_var(Yhat),
                              var_total = eo_ncca_var(Ystar)))
  ## X* (eq. 6): union of the per-species LASSO selections.
  union_terms <- unique(unlist(lapply(species_fits, function(f) f$selected)))
  union_terms <- intersect(expand_names, union_terms)
  X_star <- X_expand[, union_terms, drop = FALSE]
  x_star_origin <- expand_origin[match(union_terms, expand_names)]
  names(x_star_origin) <- union_terms
  ## --- Step 4: axes ---------------------------------------------------------
  axes <- eo_ncca_axes(Ystar, Yhat, p_row, p_col)
  list(Ystar = Ystar, Yhat = Yhat, p_row = p_row, p_col = p_col,
       X_expand = X_expand, X_star = X_star,
       x_star_origin = x_star_origin, expand_origin = expand_origin,
       screening = screening, selected_terms = sel_terms,
       species_fits = species_fits, lambda_used = lambda_used,
       axes = axes, functions = functions, alpha = alpha,
       lambda_choice = lambda_choice, nfolds = nfolds,
       var_total = eo_ncca_var(Ystar),
       var_explained = eo_ncca_var(Yhat))
}

#' Fast NCCA refit of a permuted response (for the permutation tests)
#'
#' Re-runs steps 2-3 on a permuted Y* with the *observed* X_expand
#' and the per-species lambda.1se of the observed fit (the EcoOrd
#' decision documented at the top of this file: a fresh
#' cross-validation inside every permutation is unaffordable).
#'
#' @param Ystar_perm Permuted chi-square response.
#' @param core The `eo_ncca_core()` result of the observed fit.
#' @return The permuted fitted matrix Y-hat.
#' @keywords internal
#' @noRd
eo_ncca_fast_yhat <- function(Ystar_perm, core) {
  n <- nrow(Ystar_perm)
  p <- ncol(Ystar_perm)
  Xw <- sqrt(core$p_row) * core$X_expand
  Yhat <- matrix(0, nrow = n, ncol = p, dimnames = dimnames(Ystar_perm))
  for (j in seq_len(p)) {
    fj <- eo_ncca_fit_species(Ystar_perm[, j], Xw, mode = "fixed",
                              lambda_fixed = core$lambda_used[j])
    Yhat[, j] <- fj$fitted
  }
  Yhat
}

#' Permutation loop of a pseudo-F statistic (Zhou et al. p. 5, steps 1-6)
#'
#' @param F_obs Observed pseudo-F.
#' @param refit A function of one argument (a permuted row index
#'   vector) returning the permuted pseudo-F.
#' @param nperm Number of historical permutations requested.
#' @param epsilon Historical early-stopping threshold on delta_p.
#' @param nperm_check Check the stopping rule every this many
#'   permutations.
#' @param n Number of sites (rows permuted).
#' @return A list with `F`, `p_value`, `count`, `nperm_done`,
#'   `nperm_requested`, `mc_se` and `early_stop`.
#' @keywords internal
#' @noRd
eo_ncca_legacy_loop <- function(F_obs, refit, nperm, epsilon, nperm_check, n) {
  count <- 0L
  done <- 0L
  early_stop <- FALSE
  for (b in seq_len(nperm)) {
    perm <- sample.int(n)
    F_perm <- refit(perm)
    if (is.finite(F_perm) && F_perm > F_obs) count <- count + 1L
    done <- b
    if (done %% nperm_check == 0L) {
      p_now <- count / done
      delta_p <- sqrt(p_now * (1 - p_now) / done)
      if (is.finite(delta_p) && delta_p < epsilon) {
        early_stop <- TRUE
        break
      }
    }
  }
  p_value <- if (done > 0L) count / done else NA_real_
  list(F = F_obs, p_value = p_value, count = count, nperm_done = done,
       nperm_requested = nperm,
       mc_se = if (done > 0L) sqrt(p_value * (1 - p_value) / done) else NA_real_,
       early_stop = early_stop)
}

# Corrected fixed-budget test. The legacy algorithm is isolated and its
# frequency is never exposed as a corrected inferential p-value.
eo_ncca_nperm <- function(nperm, allow_zero = FALSE) {
  if (allow_zero && is.numeric(nperm) && length(nperm) == 1L &&
      is.finite(nperm) && nperm == 0) return(0L)
  eo_perm_input(nperm)
}

eo_ncca_perm_loop <- function(F_obs, refit, nperm, epsilon, nperm_check, n,
                              mode = "corrected", ids = NULL) {
  if (identical(mode, "legacy")) {
    if (inherits(nperm, "EO_permutation_plan"))
      stop("Legacy reproduction accepts only a numeric permutation count.", call. = FALSE)
    old <- eo_ncca_legacy_loop(F_obs, refit, nperm, epsilon, nperm_check, n)
    old$legacy_frequency <- old$p_value
    old$legacy_mc_se <- old$mc_se
    old$p_value <- old$mc_se <- NA_real_
    old$mode <- "legacy"
    old$nperm_valid <- old$nperm_failed <- NA_integer_
    old$null_hypothesis <- "Historical approximation; not calibrated inference"
    return(old)
  }
  planned <- inherits(nperm, "EO_permutation_plan")
  # Numeric counts sample from the full group, including the identity.
  # Generate indices first so that refit RNG cannot alter the null draws.
  indices <- if (planned) eo_perm_arg(nperm, n, ids) else
    t(vapply(seq_len(nperm), function(i) sample.int(n), integer(n)))
  B <- nrow(indices)
  stat <- rep(NA_real_, B)
  errors <- rep(NA_character_, B)
  for (b in seq_len(B)) {
    ans <- tryCatch(refit(indices[b, ]), error = function(e) e)
    if (inherits(ans, "error")) errors[b] <- conditionMessage(ans)
    else if (!is.numeric(ans) || length(ans) != 1L || !is.finite(ans))
      errors[b] <- "Non-finite or invalid statistic"
    else stat[b] <- ans
  }
  valid <- sum(is.finite(stat))
  exact <- planned && identical(eo_perm_mode(nperm, B), "exact")
  ok <- valid == B && is.finite(F_obs)
  # Numerical ties count as extreme. No conditional deletion of failed draws.
  tol <- if (is.finite(F_obs)) sqrt(.Machine$double.eps) * max(1, abs(F_obs)) else NA_real_
  count <- if (is.finite(F_obs)) sum(stat >= F_obs - tol, na.rm = TRUE) else NA_integer_
  p <- if (ok) (count + 1) / (B + 1) else NA_real_
  if (!ok) warning("NCCA permutation inference withheld: invalid observed or null statistic.", call. = FALSE)
  list(F = F_obs, p_value = p, count = count, nperm_done = B,
       nperm_requested = eo_perm_requested(nperm), nperm_valid = valid,
       nperm_failed = B - valid, mc_se = if (!ok) NA_real_ else if (exact) 0 else eo_mc_se(p, B),
       early_stop = FALSE, mode = if (exact) "exact" else "monte_carlo",
       null_statistics = stat, errors = errors, indices = indices,
       legacy_frequency = NA_real_, legacy_mc_se = NA_real_,
       null_hypothesis = "Global exchangeability of community rows relative to environmental predictors")
}

eo_ncca_folds <- function(n, p, nfolds) {
  vapply(seq_len(p), function(j) sample(rep(seq_len(nfolds), length.out = n)), integer(n))
}

eo_ncca_null_fit <- function(x, X, object) {
  eo_ncca_core(x, X, object$functions, object$alpha, object$lambda_choice,
               object$nfolds, folds = object$cv_folds, null_refit = TRUE,
               strict = TRUE)
}

#' Pseudo-F of eq. 14 for a fitted Y-hat
#'
#' @param var_hat var(Y-hat), `var_total` var(Y*).
#' @return The pseudo-F, or `Inf` when the denominator is not positive.
#' @keywords internal
#' @noRd
eo_ncca_F14 <- function(var_hat, var_total) {
  den <- var_total - var_hat
  if (!(den > 0)) return(Inf)
  var_hat / den
}

## Public function: nonlinear CCA -------------------------------------------

#' Nonlinear canonical correspondence analysis (NCCA)
#'
#' @description
#' `EO_cca_nonlinear()` runs a nonlinear canonical correspondence
#' analysis (Zhou et al. 2023) with the five-step algorithm of the
#' reference: chi-square transformation of the community matrix
#' (eq. 1), an expanded explanatory matrix with nonlinear functions
#' of the environmental variables, correlation screening, a LASSO
#' per species (selection only -- the fit is ordinary least squares,
#' eq. 5), interactions by the improved heuristic
#' optimal-quadratic approximation (cross terms only, eqs. 7-9),
#' and axes from the fitted values (eq. 10), with biplot strategies
#' 1 and 2 (eqs. 11-13) and the permutation test of eq. 14.
#' The polynomial CCA (poly-CCA) of Makarenkov & Legendre (2002) is
#' covered by the square term and the cross terms of step 3; there
#' is no separate poly-CCA function, and "PCCA" is never used on
#' its own in EcoOrd ("partial CCA" in full, "poly-CCA" for the
#' polynomial CCA).
#'
#' @details
#' **When to use NCCA.** When the species-environment relationship
#' is nonlinear -- a species optimum inside the observed gradient,
#' a saturating or sinusoidal response -- the linear CCA still
#' rejects its null hypothesis (Zhou et al. 2023, Table 2) but
#' interprets the relationship as linear, i.e. wrongly. The NCCA
#' is recommended only when it *beats* the linear CCA in the
#' difference test of `EO_cca_compare()` (eq. 15); run that test
#' before reporting an NCCA instead of a CCA. The `print()` /
#' `summary()` of an NCCA object shows the result of the
#' difference test when it has been run, and says so explicitly
#' when it has not.
#'
#' **Step 1 -- expansion and screening.** The five nonlinear
#' functions of Zhou et al. (2023, p. 9) are applied to every
#' environmental variable: `square` (`x^2`), `inv3`
#' (`(x + 1)^-3`), `log` (`log(x + 1)`), `sin` (`sin(x)`, radians)
#' and `sqrt` (`sqrt(x + 1)`). The expanded matrix is centred by
#' its weighted mean (eq. 4) and weighted by `sqrt(p_i+)`. A
#' nonlinear term is kept when it is significantly correlated
#' (Pearson, two-sided t-test, `p < alpha`) with at least one
#' species *and* more strongly than the original variable for
#' that species. At most `n - 1 - m` terms are kept (the total
#' number of explanatory factors never exceeds `n - 1`, the
#' overfitting cap of Zhou et al. p. 2), taking the largest
#' maximum absolute correlations first. If no term is selected
#' the function *refuses* with an explanatory error -- it never
#' falls back silently to the linear CCA. `log`, `sqrt` and
#' `inv3` require `x > -1` for every variable they are applied
#' to; otherwise an instructive error is raised (rescale the
#' variable or drop the function from `functions`).
#'
#' **Step 2 -- LASSO and OLS.** For each species, a LASSO
#' (`glmnet::cv.glmnet()`, `nfolds`-fold cross-validation,
#' `standardize = FALSE`, `intercept = FALSE` -- the weighted
#' matrix is already centred and weighted, so standardising
#' would change the geometry of the penalty) selects the
#' factors at `lambda.1se` (the one-standard-error rule, the
#' most parsimonious choice, coherent with minimising the
#' number of factors) or at `lambda.min` when
#' `lambda = "min"`. The LASSO only selects: the fit is
#' recomputed by ordinary least squares on the selected
#' variables (eq. 5), with QR pivoting dropping collinear
#' columns. A species whose LASSO selects nothing gets a
#' fitted vector of zero and is recorded as such; if no species
#' retains any predictor the function refuses. The union of
#' the per-species selections is `X*` (eq. 6).
#'
#' **Step 3 -- interactions.** For each species, the residual
#' of eq. 5 (eq. 7) is regressed on every cross term `x_r * x_s`
#' of the species' current set; the adjusted R^2 of eq. 8 (with
#' `k` the size of the current set) ranks the pairs, and the
#' best pair is merged into `x_join` (eq. 9), which carries the
#' linear and the cross contributions of the pair, when the
#' refitted model with `x_join` (one column fewer) improves
#' the adjusted R^2 of the current model. The loop repeats
#' until one column is left or no pair improves the model, and
#' the species is refitted by OLS. The step is skipped for a
#' species that already uses `n - 1` predictors. (Comparing
#' the eq. 8 value directly with the adjusted R^2 of the eq. 5
#' model would compare a share of the remaining variance with
#' a share of the total variance; see the deviation recorded
#' in `$decisions`.)
#'
#' **Step 4 -- axes.** Eigenvalues and eigenvectors of
#' `Y-hat^T Y-hat`; site and species scores by the standard
#' CCA formulas (Legendre & Legendre 2012, Table 11.5 -- the
#' same formulas `vegan::cca()` uses: WA site scores from
#' `Y*`, LC site scores from `Y-hat`, species scores from the
#' eigenvectors, all rescaled by the row and column weights).
#' In the linear case these scores reproduce `vegan::cca()`
#' to 1e-14 (working/logs/7C-probe5.log). The equations
#' (C.6)-(C.11) of the appendix of Makarenkov & Legendre
#' (2002) are in the online supplement E083-018-A3, not in
#' the article PDF, so the standard CCA algorithm is used
#' instead and validated against `vegan` as above.
#'
#' **Step 5 -- biplot.** Strategy 1 draws one arrow per column
#' of `X*`, with the weighted correlation of the column with
#' each axis score as its coordinate (the weighted form of
#' eq. C.12 of Makarenkov & Legendre 2002, whose exact formula
#' is in the same online supplement). Strategy 2 (the default)
#' draws one arrow per *original* variable, with the multiple
#' correlation of eq. 11 (eq. 12 for the correlation matrix;
#' a Moore-Penrose pseudoinverse when that matrix is singular)
#' as its coordinate, so the arrow reflects the nonlinear
#' components of the variable. In scaling 1 the coordinates
#' are multiplied by `sqrt(lambda_k)` (eq. 13); in scaling 2
#' they are used as they are. The strategy is recorded in the
#' object (`biplot_strategy`).
#'
#' **Permutation test (eq. 14).** In corrected mode the raw community rows are permuted, chi-square weights, screening, LASSO cross-validation and interactions are recomputed using fixed fold assignments. No selection in a null draw gives a zero statistic, not a fitted NCCA. The global exchangeability hypothesis must match the design. With b extreme draws (ties included) among B draws, p = (b + 1)/(B + 1). No early stopping. Invalid observed or null statistics withhold inference. Monte Carlo SE is approximate; full enumeration has zero simulation error. Legacy mode preserves the historical fixed expansion, observed lambda, strict frequency and stopping rule; the frequency may be zero and is stored separately, not as a calibrated p-value. Neither test establishes nonlinearity conditional on a linear association. Screening is exploratory and unadjusted for multiplicity.
#'
#' **Cost.** Corrected refits rerun screening and cross-validation and can be substantially slower than the historical algorithm. Use small budgets for exploratory code and calibrate larger budgets locally.
#'
#' @param comunidade A numeric matrix or data frame of counts or
#'   abundances (sites in rows, species in columns). Sites and
#'   species with zero total abundance are not allowed.
#' @param formula Right-hand-side-only formula of the *numeric*
#'   environmental variables (e.g. `~ moisture + fertiliser`),
#'   with the community data supplied separately in `comunidade`
#'   and the explanatory variables in `data`. Only plain numeric
#'   variables are accepted: factors, `Condition()`, interactions
#'   and transformations in the formula are refused (dummy-code a
#'   factor yourself when you need it).
#' @param data A data frame of explanatory variables, with one row
#'   per site.
#' @param functions Nonlinear functions to try, among `"square"`,
#'   `"inv3"`, `"log"`, `"sin"` and `"sqrt"` (default: all five).
#' @param alpha Significance level of the correlation screening
#'   (default 0.01, the value of the spider example and of the
#'   simulations of Zhou et al. 2023).
#' @param lambda Choice of the LASSO penalty: `"1se"` (default,
#'   the one-standard-error rule) or `"min"`.
#' @param nfolds Folds of the LASSO cross-validation (default 10
#'   when `n >= 30`, 5 otherwise).
#' @param biplot Biplot strategy: `"strategy2"` (default, one
#'   arrow per original variable, multiple correlation) or
#'   `"strategy1"` (one arrow per column of `X*`).
#' @param scaling Scaling of the scores and of the biplot arrows:
#'   `1` (Hill, focus on the sites) or `2` (biplot, focus on the
#'   species). The object stores both scalings of the site and
#'   species scores; `scaling` selects the scaling of
#'   `env_scores` (the scaling-2 scores are always stored in
#'   `biplot_scores` for the plots).
#' @param nperm An EO_permutation_plan in corrected mode, or number of permutations of the eq. 14 test
#'   (default 999). `0` skips the permutation test (used by
#'   `EO_bootstrap()` refits); the object then has
#'   `perm_test = NULL`.
#' @param permutation_mode Corrected (default) or legacy historical reproduction. Legacy frequency and its historical SE are separate fields; `p_value` and `mc_se` are NA in legacy mode.
#' @param epsilon Legacy-only early-stopping threshold on the binomial
#'   standard error of the permutation p-value (default 0.001).
#' @param nperm_check Legacy only. Check the early-stopping rule every this
#'   many permutations (default 100).
#' @param seed Seed for the random number generator
#'   (reproducibility of the LASSO cross-validation folds and of
#'   the permutations). If `NULL`, the global RNG state is used.
#'
#' @return An object of class `"EO_cca_nonlinear"`, a list with:
#'   \describe{
#'     \item{`eigenvalues`}{Eigenvalues of `Y-hat^T Y-hat`
#'       (constrained axes only; there are no unconstrained axes
#'       in the NCCA).}
#'     \item{`tot_variance`, `var_explained`}{`var(Y*)` (the total
#'       chi-square inertia) and `var(Y-hat)` (the explained
#'       variance); `var_explained / tot_variance` is the share
#'       of the total inertia the NCCA explains.}
#'     \item{`axis_table`}{Data frame with one row per axis:
#'       eigenvalue, percentage of the total inertia, percentage
#'       of the explained variance, cumulative percentage of the
#'       explained variance.}
#'     \item{`Y_hat`, `fitted_values`}{The fitted matrix (eq. 10),
#'       in the chi-square metric of eq. 1.}
#'     \item{`y_chi`}{The chi-square transformed response `Y*`
#'       (eq. 1). Note that this is *not* the `y_chi` of
#'       `EO_cca()`, which uses `vegan::decostand(x,
#'       "chi.square")` (a different scaling).}
#'     \item{`X_expand`, `X_star`}{The expanded matrix (original
#'       variables plus the selected nonlinear terms, centred as
#'       in eq. 4) and the union `X*` of eq. 6.}
#'     \item{`screening`}{Data frame with the correlation
#'       screening of step 1 (one row per candidate nonlinear
#'       term): term, variable, function, maximum absolute
#'       correlation, best species, smallest p-value, selected.}
#'     \item{`selected_terms`}{Named list, one entry per species:
#'       the terms the LASSO selected, the joins of step 3 and
#'       the adjusted R^2 before and after the interactions.}
#'     \item{`terms_table`}{Data frame with one row per species:
#'       selected terms, number of terms, adjusted R^2 before
#'       and after the interactions, number of joins (the
#'       auditable equivalent of Table 6 of Zhou et al. 2023).}
#'     \item{`lambda_used`}{Per-species LASSO penalty actually
#'       used (`lambda.1se` or `lambda.min`).}
#'     \item{`site_scores1`, `site_scores2`, `species_scores1`,
#'       `species_scores2`, `lc_scores1`}{Site (WA), species and
#'       LC site scores in scalings 1 and 2.}
#'     \item{`site_ctr`, `species_ctr`, `site_cos2`,
#'       `species_cos2`}{Absolute contributions and quality of
#'       representation (cos2) per axis.}
#'     \item{`env_scores`, `biplot_scores`}{Environmental scores:
#'       `env_scores` in the requested `scaling`,
#'       `biplot_scores` in scaling 2 (drawn by `EO_plot()` /
#'       `EO_biplot()`).}
#'     \item{`biplot_strategy`, `scaling`}{Settings used.}
#'     \item{`perm_test`}{The eq. 14 permutation test (pseudo-F,
#'       p-value, count, permutations done and requested, Monte
#'       Carlo standard error, early stop), or `NULL` when
#'       `nperm = 0`.}
#'     \item{`comparison`}{The `EO_cca_compare()` result, once
#'       that test has been run on this object (`NULL` before).}
#'     \item{`functions`, `alpha`, `lambda_choice`, `nfolds`}{Settings used.}
#'     \item{`decisions`}{The EcoOrd decisions where the article
#'       is silent (lambda rule, var(U), p-value definition,
#'       early stopping, and the two deviations recorded in the
#'       Details).}
#'     \item{`x`, `data`, `formula`, `call`, `seed`}{Inputs and call.}
#'   }
#'
#' @references
#' Zhou L, Liu Z, Liu F, Peng J, Zhou T (2023). Nonlinear canonical
#' correspondence analysis and its application. *Scientific Reports*
#' 13: 7518. \doi{10.1038/s41598-023-34515-y}
#'
#' Makarenkov V, Legendre P (2002). Nonlinear redundancy analysis
#' and canonical correspondence analysis based on polynomial
#' regression. *Ecology* 83: 1146-1161. \doi{10.2307/3071920}
#'
#' Tibshirani R (1996). Regression shrinkage and selection via the
#' Lasso. *Journal of the Royal Statistical Society B* 58: 267-288.
#'
#' Friedman J, Hastie T, Tibshirani R (2010). Regularization paths
#' for generalized linear models via coordinate descent. *Journal
#' of Statistical Software* 33(1).
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: spruce forest floor vegetation (varespec)
#' # against soil pH, humus depth and bare soil (varechem) -- few
#' # permutations so the example stays fast. `lambda = "min"` is
#' # used here because `lambda.1se` retains almost nothing on this
#' # sparse 44-species data. (The dune data cannot be used here:
#' # its environmental variables are factors, and the NCCA needs
#' # numeric variables.)
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(varespec, package = "vegan")
#'   data(varechem, package = "vegan")
#'   eo_nl <- EO_cca_nonlinear(varespec, ~ pH + Humdepth + Baresoil,
#'                             data = varechem, lambda = "min",
#'                             nperm = 3, seed = 1)
#'   eo_nl
#'   EO_table(eo_nl)
#'   EO_table(eo_nl, what = "terms")
#' }
#'
#' # Agronomic example: weed community against soil moisture and
#' # fertiliser dose (simulated with a fixed seed); the responses
#' # are nonlinear in moisture, so nonlinear terms are selected
#' sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
#' env_ag <- data.frame(moisture = sim$env$x1,
#'                      fertiliser = sim$env$x2)
#' eo_ag <- EO_cca_nonlinear(sim$x, ~ moisture + fertiliser,
#'                           data = env_ag, nperm = 3, seed = 1)
#' eo_ag$var_explained / eo_ag$tot_variance
#' eo_ag$terms_table[, c("species", "r2adj_before", "r2adj_after")]
#'
#' # Diagnostic example: community simulated with known nonlinear
#' # responses (sinusoidal and quadratic); compare the NCCA and the
#' # linear CCA under the global null
#' sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
#' env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
#' eo_nl <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d,
#'                           nperm = 3, seed = 1)
#' eo_l <- EO_cca(sim$x, ~ x1 + x2, data = env_d,
#'                permutations = 99, seed = 1)
#' cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 3, seed = 1)
#' cmp
#'
#' @export
EO_cca_nonlinear <- function(comunidade, formula, data,
                             functions = c("square", "inv3", "log",
                                           "sin", "sqrt"),
                             alpha = 0.01,
                             lambda = c("1se", "min"),
                             nfolds = NULL,
                             biplot = c("strategy2", "strategy1"),
                             scaling = 2,
                             nperm = 999, epsilon = 0.001,
                             nperm_check = 100, seed = 1,
                             permutation_mode = c("corrected", "legacy")) {
  call <- match.call()
  permutation_mode <- match.arg(permutation_mode)
  lambda_choice <- match.arg(lambda)
  biplot_strategy <- match.arg(biplot)
  if (!scaling %in% c(1, 2)) {
    stop("`scaling` must be 1 or 2.", call. = FALSE)
  }
  functions <- match.arg(functions,
                         choices = c("square", "inv3", "log", "sin", "sqrt"),
                         several.ok = TRUE)
  if (length(alpha) != 1L || is.na(alpha) || alpha <= 0 || alpha >= 1) {
    stop("`alpha` must be between 0 and 1.", call. = FALSE)
  }
  nperm <- eo_ncca_nperm(nperm, allow_zero = TRUE)
  if (length(epsilon) != 1L || is.na(epsilon) || epsilon <= 0) {
    stop("`epsilon` must be positive.", call. = FALSE)
  }
  nperm_check <- as.integer(nperm_check)
  if (length(nperm_check) != 1L || is.na(nperm_check) || nperm_check < 1L) {
    stop("`nperm_check` must be a positive integer.", call. = FALSE)
  }
  x <- eo_validate_community(comunidade, "comunidade")
  eo_check_no_empty(x)
  n <- nrow(x)
  terms_all <- eo_rhs_terms(formula)
  if (any(startsWith(terms_all, "Condition("))) {
    stop("`EO_cca_nonlinear()` does not support `Condition()`: the ",
         "nonlinear CCA has no partial form in Zhou et al. (2023). ",
         "Use `EO_cca()` for a partial (linear) CCA.", call. = FALSE)
  }
  if (length(terms_all) == 0L) {
    stop("`formula` must name at least one environmental variable.",
         call. = FALSE)
  }
  data <- eo_validate_env(data, n, "data", rownames(x))
  ## Only plain numeric variables: no factors, no transformations,
  ## no interactions in the formula.
  for (tm in terms_all) {
    if (!identical(tm, trimws(tm)) || grepl("[^A-Za-z0-9_.]", tm)) {
      stop("`formula` must list plain variable names (e.g. ",
           "`~ moisture + fertiliser`); term \"", tm, "\" is not a ",
           "plain variable name. Transformations, interactions and ",
           "`Condition()` are not supported.", call. = FALSE)
    }
    if (!tm %in% names(data)) {
      stop("Variable \"", tm, "\" is not in `data`.", call. = FALSE)
    }
    if (!is.numeric(data[[tm]])) {
      stop("Variable \"", tm, "\" is not numeric; the nonlinear CCA ",
           "needs numeric environmental variables. Dummy-code a ",
           "factor yourself when you need it.", call. = FALSE)
    }
  }
  X <- as.matrix(data[, terms_all, drop = FALSE])
  colnames(X) <- terms_all
  ## Domain guard for log / sqrt / inv3 (they need x > -1).
  need_gt <- intersect(functions, c("log", "sqrt", "inv3"))
  if (length(need_gt) > 0L) {
    mn <- apply(X, 2L, min)
    bad <- names(mn)[mn <= -1]
    if (length(bad) > 0L) {
      stop("Functions ", paste(need_gt, collapse = ", "),
           " need x > -1, but variable(s) ",
           paste(bad, collapse = ", "),
           " reach ", paste(sprintf("%.3g", mn[bad]), collapse = ", "),
           ". Rescale the variable(s) (e.g. shift them above -1) or ",
           "drop ", paste(need_gt, collapse = ", "),
           " from `functions`.", call. = FALSE)
    }
  }
  if (is.null(nfolds)) nfolds <- if (n >= 30L) 10L else 5L
  if (!is.numeric(nfolds) || length(nfolds) != 1L || !is.finite(nfolds) ||
      nfolds != floor(nfolds) || nfolds < 3L || nfolds > n) {
    stop("`nfolds` must be an integer between 3 and the number of sites (",
         n, ").", call. = FALSE)
  }
  eo_set_seed(seed)
  folds <- if (permutation_mode == "corrected") eo_ncca_folds(n, ncol(x), nfolds) else NULL
  if (inherits(nperm, "EO_permutation_plan")) {
    if (permutation_mode == "legacy") stop("Legacy reproduction does not accept a permutation plan.", call. = FALSE)
    eo_perm_arg(nperm, n, rownames(x))
  }
  core <- eo_ncca_core(x, X, functions, alpha, lambda_choice, nfolds,
                       folds = folds, strict = permutation_mode == "corrected")
  axes <- core$axes
  eig <- axes$eigenvalues
  k <- length(eig)
  axis_table <- data.frame(
    axis = names(eig),
    eigenvalue = as.numeric(eig),
    pct_total = 100 * as.numeric(eig) / core$var_total,
    pct_constrained = 100 * as.numeric(eig) / core$var_explained,
    cum_pct_constrained = cumsum(100 * as.numeric(eig) / core$var_explained),
    stringsAsFactors = FALSE
  )
  ## Contributions (scaling-1 scores, as in EO_ca / EO_cca).
  sp_contrib <- eo_entity_contrib(axes$species_scores1, core$p_col)
  si_contrib <- eo_entity_contrib(axes$site_scores1, core$p_row)
  ## Biplot scores.
  bp <- eo_ncca_biplot(axes$site_scores1, core$X_star, X,
                       core$x_star_origin, core$p_row,
                       biplot_strategy, eig)
  env_scores <- if (scaling == 1L) bp$env_scores1 else bp$env_scores2
  ## Per-species audit table (Table 6 of Zhou et al.).
  terms_table <- do.call(rbind, lapply(seq_len(ncol(x)), function(j) {
    fj <- core$species_fits[[j]]
    data.frame(
      species = colnames(x)[j],
      selected_terms = paste(fj$selected, collapse = "; "),
      n_terms = length(fj$selected),
      r2adj_before = fj$r2adj_before,
      r2adj_after = fj$r2adj_after,
      n_joins = nrow(fj$joins),
      stringsAsFactors = FALSE
    )
  }))
  rownames(terms_table) <- NULL
  selected_terms <- lapply(core$species_fits, function(fj) {
    list(lasso_selected = fj$selected, joins = fj$joins,
         r2adj_before = fj$r2adj_before, r2adj_after = fj$r2adj_after,
         dropped_collinear = fj$dropped)
  })
  ## Permutation test (eq. 14).
  perm_test <- NULL
  if (inherits(nperm, "EO_permutation_plan") || nperm > 0L) {
    F_obs <- eo_ncca_F14(core$var_explained, core$var_total)
    refit <- function(perm) {
      if (permutation_mode == "legacy") {
        Yp <- core$Ystar[perm, , drop = FALSE]
        return(eo_ncca_F14(eo_ncca_var(eo_ncca_fast_yhat(Yp, core)), core$var_total))
      }
      # Recompute chi-square weights, screening, tuning and fit on raw permuted rows.
      cp <- eo_ncca_core(x[perm, , drop = FALSE], X, functions, alpha,
                         lambda_choice, nfolds, folds = folds,
                         null_refit = TRUE, strict = TRUE)
      if (isTRUE(cp$no_selection)) return(0)
      eo_ncca_F14(cp$var_explained, cp$var_total)
    }
    perm_test <- eo_ncca_perm_loop(F_obs, refit, nperm, epsilon,
                                   nperm_check, n, permutation_mode, rownames(x))
  }
  out <- list(
    eigenvalues = eig,
    tot_variance = core$var_total,
    var_explained = core$var_explained,
    axis_table = axis_table,
    Y_hat = core$Yhat,
    fitted_values = core$Yhat,
    y_chi = core$Ystar,
    X_expand = core$X_expand,
    X_star = core$X_star,
    screening = core$screening,
    selected_terms = selected_terms,
    terms_table = terms_table,
    lambda_used = core$lambda_used,
    site_scores = axes$site_scores1,
    site_scores1 = axes$site_scores1,
    site_scores2 = axes$site_scores2,
    species_scores1 = axes$species_scores1,
    species_scores2 = axes$species_scores2,
    lc_scores1 = axes$lc_scores1,
    row_weights = core$p_row,
    col_weights = core$p_col,
    site_ctr = si_contrib$ctr,
    species_ctr = sp_contrib$ctr,
    site_cos2 = si_contrib$cos2,
    species_cos2 = sp_contrib$cos2,
    env_scores = env_scores,
    env_scores1 = bp$env_scores1,
    env_scores2 = bp$env_scores2,
    biplot_scores = bp$biplot_scores,
    biplot_strategy = biplot_strategy,
    scaling = scaling,
    perm_test = perm_test,
    comparison = NULL,
    functions = functions,
    alpha = alpha,
    lambda_choice = lambda_choice,
    nfolds = nfolds,
    permutation_mode = permutation_mode,
    cv_folds = folds,
    decisions = list(
      lambda_rule = "cv.glmnet with lambda.1se (or lambda.min); the article does not specify how lambda is chosen",
      var_definition = "var(U) = sum(U^2) = tr(U^T U)",
      p_value = if (permutation_mode == "legacy") "Historical strict frequency only; not an inferential p-value" else "(b + 1)/(B + 1), ties included",
      early_stop = if (permutation_mode == "legacy") "Historical threshold" else "Disabled; fixed budget",
      step3_comparator = "pairs ranked by the eq. 8 adjusted R2 of the residual regression; a merge is accepted only when the refitted augmented model improves the adjusted R2 of the current model (the literal comparison with the eq. 5 adjusted R2 would compare a share of the remaining variance with a share of the total variance)",
      perm_refit = if (permutation_mode == "legacy") "Historical fixed expansion and lambda" else "Raw community rows permuted; weights, screening, LASSO CV and interactions refitted with fixed fold assignments",
      scores = "standard CCA scores (Legendre & Legendre 2012, Table 11.5), validated against vegan::cca() to 1e-14 in the linear case; eqs. (C.6)-(C.11) are in the online supplement E083-018-A3"
    ),
    x = x,
    data = data,
    formula = formula,
    nperm = nperm,
    epsilon = epsilon,
    nperm_check = nperm_check,
    seed = seed,
    call = call
  )
  class(out) <- "EO_cca_nonlinear"
  out
}

#' @rdname EO_cca_nonlinear
#' @param object An object of class `"EO_cca_nonlinear"`.
#' @param ... Ignored.
#' @export
summary.EO_cca_nonlinear <- function(object, ...) {
  cat("EcoOrd nonlinear canonical correspondence analysis (NCCA)\n")
  cat(sprintf("  Total variance var(Y*): %.4f; explained var(Y-hat): %.4f (%.1f%%)\n",
              object$tot_variance, object$var_explained,
              100 * object$var_explained / object$tot_variance))
  cat(sprintf("  Axes: %d; eigenvalues (first %d): %s\n",
              length(object$eigenvalues), min(4L, length(object$eigenvalues)),
              paste(sprintf("%.4f",
                            object$eigenvalues[seq_len(min(4L, length(object$eigenvalues)))]),
                    collapse = ", ")))
  cat(sprintf("  Nonlinear terms selected: %d of %d candidates (X_expand: %d columns; X*: %d columns)\n",
              length(object$screening$term[object$screening$selected]),
              nrow(object$screening),
              ncol(object$X_expand), ncol(object$X_star)))
  if (!is.null(object$perm_test)) {
    cat(sprintf("  Permutation test (eq. 14): F = %.4f, p = %.8g (Monte Carlo SE %.4g, %d permutations%s)\n",
                object$perm_test$F, object$perm_test$p_value,
                object$perm_test$mc_se, object$perm_test$nperm_done,
                if (isTRUE(object$perm_test$early_stop)) ", early stop" else ""))
    if (!is.null(object$perm_test$mode)) cat("  Permutation mode:", object$perm_test$mode, "\n")
    if (identical(object$perm_test$mode, "legacy"))
      cat("  Historical frequency:", object$perm_test$legacy_frequency, "historical SE:", object$perm_test$legacy_mc_se, "(not an inferential p-value)\n")
  } else {
    cat("  Permutation test (eq. 14): not run (nperm = 0)\n")
  }
  cat(sprintf("  Biplot strategy: %s (scaling %d)\n",
              object$biplot_strategy, object$scaling))
  if (!is.null(object$comparison)) {
    cmp <- object$comparison
    cat(sprintf("  Difference test vs linear CCA (eq. 15): F = %.4f, p = %.8g (%d permutations); %s\n",
                cmp$F, cmp$p_value, cmp$nperm_done, cmp$conclusion))
    cat(sprintf("  Recommendation: %s\n", cmp$recommendation))
    if (identical(cmp$mode, "legacy")) cat("  Historical frequency:", cmp$legacy_frequency, "historical SE:", cmp$legacy_mc_se, "(not an inferential p-value)\n")
  } else {
    cat("  Difference test vs linear CCA (eq. 15): not run; compare descriptive fit and predictive validation before choosing a method.\n")
  }
  invisible(object)
}

#' @rdname EO_cca_nonlinear
#' @param x An object of class `"EO_cca_nonlinear"`.
#' @export
print.EO_cca_nonlinear <- function(x, ...) {
  summary.EO_cca_nonlinear(x, ...)
}

## Difference test: NCCA vs linear CCA (eq. 15) ----------------------------

#' Difference test between the nonlinear and the linear CCA
#'
#' @description
#' `EO_cca_compare()` compares the observed fits using the eq. 15 statistic. The corrected reference distribution tests global exchangeability, not incremental nonlinearity conditional on a genuine linear relationship. It never automatically recommends either model.
#'
#' @details
#' The pseudo-F of the difference (eq. 15) is
#' `(var(Y-hat_NCCA) - var(Y-hat_LCCA)) / (var(Y*) - var(Y-hat_NCCA))`,
#' with `var(U) = sum(U^2)` and `Y*` the chi-square transformation
#' of eq. 1. Both fitted matrices are computed in that common
#' metric: the linear-CCA fitted values are recomputed here by
#' weighted regression of `Y*` on the (weighted-mean centred,
#' row-weighted) design matrix of the linear model -- the fitted
#' values stored in an `EO_cca` object live in a different metric
#' (`vegan::fitted.cca()` through the decostand transformation)
#' and must not be used for this test. The permutation procedure
#' uses the corrected fixed-budget refit of eq. 14, with both models recomputed in the permuted chi-square metric. A draw with no selected nonlinear model has zero improvement statistic. The legacy approximation is available only for historical reproduction. Corrected comparisons require identical predictors, observations and stored CV folds.
#' A partial (linear) CCA -- a model with `Condition()` -- is
#' refused: the difference test compares two models on the same
#' unconditioned response.
#'
#' @param eo_cca An object of class `"EO_cca"` (the linear CCA,
#'   without `Condition()`).
#' @param eo_ncca An object of class `"EO_cca_nonlinear"`.
#' @param alpha Significance level of the difference test
#'   (default 0.05).
#' @param nperm An EO_permutation_plan in corrected mode, or number of permutations (default 999).
#' @param permutation_mode Corrected (default) or legacy historical reproduction. Legacy frequency and historical SE are separate fields; `p_value` and `mc_se` are NA in legacy mode.
#' @param epsilon Legacy-only early-stopping threshold on the binomial
#'   standard error of the p-value (default 0.001).
#' @param nperm_check Legacy only. Check the early-stopping rule every this
#'   many permutations (default 100).
#' @param seed Seed for the random number generator. If `NULL`,
#'   the global RNG state is used.
#'
#' @return An object of class `"EO_cca_compare"`, a list with:
#'   \describe{
#'     \item{`F`, `p_value`, `count`, `nperm_done`,
#'       `nperm_requested`, `mc_se`, `early_stop`}{The
#'       pseudo-F of eq. 15, the permutation p-value, the count
#'       of permutations at least as extreme as observed (strict inequality in legacy mode), the permutations done
#'       and requested, the Monte Carlo standard error of the
#'       p-value and whether the loop stopped early.}
#'     \item{`var_total`, `var_ncca`, `var_lcca`}{`var(Y*)`,
#'       `var(Y-hat)` of the NCCA and of the linear CCA.}
#'     \item{`alpha`}{Significance level used.}
#'     \item{`conclusion`, `recommendation`}{The conclusion
#'       (global-null comparison and caution; no automatic selection).}
#'     \item{`ncca`}{A copy of the NCCA object with the result
#'       of this test attached in `$comparison`, so its
#'       `print()` / `summary()` reports it.}
#'     \item{`lcca`}{The linear CCA object, unchanged.}
#'     \item{`call`, `seed`}{The call and the seed used.}
#'   }
#'
#' @references
#' Zhou L, Liu Z, Liu F, Peng J, Zhou T (2023). Nonlinear canonical
#' correspondence analysis and its application. *Scientific Reports*
#' 13: 7518. \doi{10.1038/s41598-023-34515-y}
#'
#' @examples
#' # Ecological example: spruce forest floor vegetation (varespec),
#' # NCCA vs linear CCA on soil pH, humus depth and bare soil
#' # (varechem); compare observed fits; no automatic selection
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(varespec, package = "vegan")
#'   data(varechem, package = "vegan")
#'   eo_l <- EO_cca(varespec, ~ pH + Humdepth + Baresoil,
#'                  data = varechem, permutations = 99, seed = 1)
#'   eo_nl <- EO_cca_nonlinear(varespec, ~ pH + Humdepth + Baresoil,
#'                             data = varechem, lambda = "min",
#'                             nperm = 3, seed = 1)
#'   cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 3, seed = 1)
#'   cmp
#'   cmp$ncca
#' }
#'
#' # Agronomic example: weed community against moisture and fertiliser
#' # (simulated with a fixed seed, nonlinear responses)
#' sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
#' env_ag <- data.frame(moisture = sim$env$x1,
#'                      fertiliser = sim$env$x2)
#' eo_l <- EO_cca(sim$x, ~ moisture + fertiliser, data = env_ag,
#'                permutations = 99, seed = 1)
#' eo_nl <- EO_cca_nonlinear(sim$x, ~ moisture + fertiliser,
#'                           data = env_ag, nperm = 3, seed = 1)
#' cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 3, seed = 1)
#' cmp$recommendation
#'
#' # Diagnostic example: community simulated with known nonlinear
#' # responses; compare the NCCA and the linear CCA here
#' sim <- EcoOrd:::eo_sim_nonlinear(seed = 20261210)
#' env_d <- data.frame(x1 = sim$env$x1, x2 = sim$env$x2)
#' eo_l <- EO_cca(sim$x, ~ x1 + x2, data = env_d,
#'                permutations = 99, seed = 1)
#' eo_nl <- EO_cca_nonlinear(sim$x, ~ x1 + x2, data = env_d,
#'                           nperm = 3, seed = 1)
#' cmp <- EO_cca_compare(eo_l, eo_nl, nperm = 3, seed = 1)
#' cmp$F
#' cmp$p_value
#'
#' @export
EO_cca_compare <- function(eo_cca, eo_ncca, alpha = 0.05,
                           nperm = 999, epsilon = 0.001,
                           nperm_check = 100, seed = 1,
                             permutation_mode = c("corrected", "legacy")) {
  call <- match.call()
  permutation_mode <- match.arg(permutation_mode)
  if (!inherits(eo_cca, "EO_cca")) {
    stop("`eo_cca` must be an object of class \"EO_cca\".", call. = FALSE)
  }
  if (!inherits(eo_ncca, "EO_cca_nonlinear")) {
    stop("`eo_ncca` must be an object of class \"EO_cca_nonlinear\".",
         call. = FALSE)
  }
  if (length(eo_cca$condition_terms) > 0L) {
    stop("`EO_cca_compare()` does not accept a partial (linear) CCA: ",
         "the difference test compares two models on the same ",
         "unconditioned response. Refit the linear CCA without ",
         "`Condition()`.", call. = FALSE)
  }
  if (!identical(dim(eo_cca$x), dim(eo_ncca$x)) ||
      !isTRUE(all.equal(eo_cca$x, eo_ncca$x, check.attributes = TRUE))) {
    stop("`eo_cca` and `eo_ncca` must be fitted on the same community ",
         "matrix.", call. = FALSE)
  }
  if (length(alpha) != 1L || is.na(alpha) || alpha <= 0 || alpha >= 1) {
    stop("`alpha` must be between 0 and 1.", call. = FALSE)
  }
  nperm <- eo_ncca_nperm(nperm)
  if (length(epsilon) != 1L || is.na(epsilon) || epsilon <= 0) {
    stop("`epsilon` must be positive.", call. = FALSE)
  }
  nperm_check <- as.integer(nperm_check)
  if (length(nperm_check) != 1L || is.na(nperm_check) || nperm_check < 1L) {
    stop("`nperm_check` must be a positive integer.", call. = FALSE)
  }
  if (permutation_mode == "legacy" && identical(eo_ncca$permutation_mode, "corrected"))
    stop("Refit NCCA with permutation_mode = 'legacy' for historical reproduction.", call. = FALSE)
  x <- eo_ncca$x
  chi <- eo_chi_square(x)
  Ystar <- chi$Ystar
  p_row <- chi$p_row
  n <- nrow(x)
  var_total <- eo_ncca_var(Ystar)
  var_ncca <- eo_ncca_var(eo_ncca$Y_hat)
  ## Linear-CCA fitted values in the eq. 1 metric: weighted regression
  ## of Y* on the design matrix of the linear model (weighted-mean
  ## centred, row-weighted), as in vegan::cca() (ordConstrain).
  terms_l <- eo_rhs_terms(eo_cca$formula)
  fml_env <- new.env(parent = parent.frame())
  fml_env[[".EO_data"]] <- eo_cca$data
  rhs <- if (length(terms_l) == 0L) "1" else paste(terms_l, collapse = " + ")
  fml <- stats::as.formula(paste("~", rhs))
  environment(fml) <- fml_env
  if (permutation_mode == "corrected") {
    if (is.null(eo_ncca$cv_folds) || !identical(eo_ncca$permutation_mode, "corrected"))
      stop("Refit the NCCA with permutation_mode = 'corrected' before comparing.", call. = FALSE)
    tn <- eo_rhs_terms(eo_ncca$formula)
    if (!setequal(terms_l, tn) ||
        !isTRUE(all.equal(eo_cca$data[, tn, drop = FALSE],
                          eo_ncca$data[, tn, drop = FALSE], check.attributes = TRUE)))
      stop("Corrected comparison requires identical environmental predictors and site order.", call. = FALSE)
    Xn <- as.matrix(eo_ncca$data[, tn, drop = FALSE])
  }
  Xl <- stats::model.matrix(fml, data = eo_cca$data)
  Xl <- Xl[, colnames(Xl) != "(Intercept)", drop = FALSE]
  if (ncol(Xl) == 0L) {
    stop("The linear CCA has no constraining variable (null model); ",
         "the difference test needs a constrained linear CCA.",
         call. = FALSE)
  }
  centre <- colSums(Xl * p_row)
  Xl_c <- sweep(Xl, 2L, centre, `-`)
  Xl_w <- sqrt(p_row) * Xl_c
  ql <- qr(Xl_w)
  Yhat_l <- qr.fitted(ql, Ystar)
  var_lcca <- eo_ncca_var(Yhat_l)
  F_obs <- {
    den <- var_total - var_ncca
    if (!(den > 0)) Inf else (var_ncca - var_lcca) / den
  }
  eo_set_seed(seed)
  core_like <- list(p_row = p_row, X_expand = eo_ncca$X_expand,
                    lambda_used = eo_ncca$lambda_used)
  refit <- function(perm) {
    if (permutation_mode == "legacy") {
      Yp <- Ystar[perm, , drop = FALSE]
      var_np <- eo_ncca_var(eo_ncca_fast_yhat(Yp, core_like))
      var_lp <- eo_ncca_var(qr.fitted(ql, Yp))
    } else {
      xp <- x[perm, , drop = FALSE]
      cp <- eo_ncca_null_fit(xp, Xn, eo_ncca)
      # No selected nonlinear model means no positive improvement statistic.
      if (isTRUE(cp$no_selection)) return(0)
      chp <- eo_chi_square(xp)
      Xlp <- sqrt(chp$p_row) * sweep(Xl, 2L, colSums(Xl * chp$p_row), `-`)
      var_lp <- eo_ncca_var(qr.fitted(qr(Xlp), chp$Ystar))
      var_np <- cp$var_explained
    }
    den <- var_total - var_np
    if (!(den > 0)) return(Inf)
    (var_np - var_lp) / den
  }
  loop <- eo_ncca_perm_loop(F_obs, refit, nperm, epsilon, nperm_check, n,
                            permutation_mode, rownames(x))
  conclusion <- if (permutation_mode == "legacy") {
    "Historical frequency only; not calibrated inference"
  } else if (!is.finite(loop$p_value)) {
    "Global-null comparison unavailable"
  } else if (loop$p_value < alpha) {
    "Difference statistic extreme under global exchangeability; not a specific test of nonlinearity"
  } else {
    "Difference statistic not extreme under global exchangeability; not evidence of equivalence"
  }
  recommendation <- "Compare descriptive fit and independent predictive validation; no automatic method selection."
  comparison <- c(loop, list(alpha = alpha, conclusion = conclusion,
                              recommendation = recommendation))
  ncca2 <- eo_ncca
  ncca2$comparison <- comparison
  out <- c(comparison, list(
    var_total = var_total, var_ncca = var_ncca, var_lcca = var_lcca,
    ncca = ncca2, lcca = eo_cca, call = call, seed = seed))
  class(out) <- "EO_cca_compare"
  out
}

#' @rdname EO_cca_compare
#' @param object An object of class `"EO_cca_compare"`.
#' @param ... Ignored.
#' @export
summary.EO_cca_compare <- function(object, ...) {
  cat("EcoOrd difference test: nonlinear CCA vs linear CCA (Zhou et al. 2023, eq. 15)\n")
  cat(sprintf("  var(Y*): %.4f; var(Y-hat NCCA): %.4f; var(Y-hat linear CCA): %.4f\n",
              object$var_total, object$var_ncca, object$var_lcca))
  cat(sprintf("  Pseudo-F: %.4f; p = %.8g (Monte Carlo SE %.4g, %d permutations%s)\n",
              object$F, object$p_value, object$mc_se, object$nperm_done,
              if (isTRUE(object$early_stop)) ", early stop" else ""))
  if (identical(object$mode, "legacy")) cat("  Historical frequency:", object$legacy_frequency, "historical SE:", object$legacy_mc_se, "(not an inferential p-value)\n")
  cat(sprintf("  Conclusion (alpha = %.2f): %s\n", object$alpha, object$conclusion))
  cat(sprintf("  Recommendation: %s\n", object$recommendation))
  invisible(object)
}

#' @rdname EO_cca_compare
#' @param x An object of class `"EO_cca_compare"`.
#' @export
print.EO_cca_compare <- function(x, ...) {
  summary.EO_cca_compare(x, ...)
}
