## Internal helpers -----------------------------------------------------

#' Validate a community matrix (sites x species)
#'
#' @param x A matrix or data frame of counts or abundances.
#' @param what Name used in error messages.
#' @return A numeric matrix with row and column names preserved.
#' @keywords internal
#' @noRd
eo_validate_community <- function(x, what = "x") {
  if (is.data.frame(x)) x <- as.matrix(x)
  if (!is.matrix(x) || !is.numeric(x)) {
    stop(sprintf("%s must be a numeric matrix or data frame (sites x species).",
                 what), call. = FALSE)
  }
  if (nrow(x) < 3L || ncol(x) < 2L) {
    stop(sprintf("%s must have at least 3 sites and 2 species.", what),
         call. = FALSE)
  }
  if (anyNA(x)) {
    stop(sprintf("%s contains missing values (NA); remove or impute them before ordination.",
                 what), call. = FALSE)
  }
  if (any(!is.finite(x))) {
    stop(sprintf("%s contains non-finite values (Inf).", what), call. = FALSE)
  }
  if (any(x < 0)) {
    stop(sprintf("%s contains negative values; abundances cannot be negative.",
                 what), call. = FALSE)
  }
  eo_validate_ids(rownames(x), "site names")
  eo_validate_ids(colnames(x), "species names")
  if (is.null(rownames(x))) rownames(x) <- paste0("Site", seq_len(nrow(x)))
  if (is.null(colnames(x))) colnames(x) <- paste0("Sp", seq_len(ncol(x)))
  x
}

#' Check that a community matrix has no empty sites or species
#'
#' @param x A numeric matrix.
#' @return Invisibly `x`; errors on empty rows or columns.
#' @keywords internal
#' @noRd
eo_check_no_empty <- function(x) {
  rs <- rowSums(x)
  cs <- colSums(x)
  if (any(rs == 0)) {
    stop("Empty site(s) with zero total abundance: ",
         paste(rownames(x)[rs == 0], collapse = ", "),
         ". Remove them before ordination.", call. = FALSE)
  }
  if (any(cs == 0)) {
    stop("Empty species with zero total abundance: ",
         paste(colnames(x)[cs == 0], collapse = ", "),
         ". Remove them before ordination.", call. = FALSE)
  }
  invisible(x)
}

#' Convert user input to a dissimilarity object
#'
#' Accepts an object of class `"dist"`, a symmetric dissimilarity matrix,
#' or a community matrix together with a `distance` method passed to
#' `vegan::vegdist()`.
#'
#' @param d A `"dist"` object, a symmetric matrix, or a community matrix.
#' @param distance Dissimilarity method (e.g. `"bray"`), passed to
#'   `vegan::vegdist()` when `d` is a community matrix. If `NULL` and `d`
#'   is a matrix, `d` is taken to be a dissimilarity matrix already.
#' @param what Name used in error messages.
#' @return An object of class `"dist"`.
#' @keywords internal
#' @noRd
eo_as_dist <- function(d, distance = NULL, what = "d") {
  if (inherits(d, "dist")) {
    if (!is.null(distance)) {
      warning("`distance` is ignored when `d` is already a \"dist\" object.",
              call. = FALSE)
    }
    size <- attr(d, "Size")
    if (length(size) != 1L || !is.numeric(size) || !is.finite(size) ||
        size < 3 || size != floor(size) || length(d) != size * (size - 1) / 2) {
      stop(sprintf("%s has invalid dissimilarity dimensions.", what), call. = FALSE)
    }
    eo_validate_ids(attr(d, "Labels"), "distance labels", size)
    dv <- as.vector(d)
    if (anyNA(dv)) stop(sprintf("%s contains missing values (NA).", what),
                        call. = FALSE)
    if (any(!is.finite(dv))) stop(sprintf("%s contains non-finite dissimilarities.", what),
                                    call. = FALSE)
    if (any(dv < 0)) stop(sprintf("%s contains negative dissimilarities.",
                                  what), call. = FALSE)
    if (length(dv) == 0L || attr(d, "Size") < 3L) {
      stop(sprintf("%s must describe at least 3 objects.", what), call. = FALSE)
    }
    return(d)
  }
  if (is.data.frame(d)) d <- as.matrix(d)
  if (!is.matrix(d) || !is.numeric(d)) {
    stop(sprintf("%s must be a \"dist\" object, a symmetric dissimilarity matrix, or a community matrix with `distance`.", what),
         call. = FALSE)
  }
  if (anyNA(d)) {
    stop(sprintf("%s contains missing values (NA).", what), call. = FALSE)
  }
  if (any(!is.finite(d))) {
    stop(sprintf("%s contains non-finite values.", what), call. = FALSE)
  }
  if (!is.null(distance)) {
    ## Community matrix: rows are sites, columns are species.
    d <- eo_validate_community(d, what)
    dd <- vegan::vegdist(d, method = distance)
    return(eo_as_dist(dd, what = what))
  }
  ## Otherwise `d` must already be a dissimilarity matrix.
  if (nrow(d) != ncol(d)) {
    stop(sprintf("%s is not square; supply a dissimilarity matrix or a community matrix with `distance`.", what),
         call. = FALSE)
  }
  eo_validate_ids(rownames(d), "distance row labels")
  eo_validate_ids(colnames(d), "distance column labels")
  if (!isSymmetric(d)) {
    stop(sprintf("%s is not symmetric; a dissimilarity matrix must be symmetric.", what),
         call. = FALSE)
  }
  if (any(diag(d) != 0)) {
    stop(sprintf("The diagonal of %s must be zero for a dissimilarity matrix.", what),
         call. = FALSE)
  }
  if (any(d < 0)) {
    stop(sprintf("%s contains negative dissimilarities.", what), call. = FALSE)
  }
  if (nrow(d) < 3L) {
    stop(sprintf("%s must describe at least 3 objects.", what), call. = FALSE)
  }
  stats::as.dist(d)
}

#' Broken-stick expected proportions
#'
#' Standard broken-stick model (Frontier 1976; Legendre & Legendre 2012,
#' section 9.1): for `p` axes, the expected proportion of the total
#' inertia under the null model of random division of a stick is
#' `b[k] = (1/p) * sum_{i=k}^{p} 1/i`. The proportions sum to 1.
#'
#' This is the textbook definition. Note that `ape::pcoa()` reports a
#' different internal variant (it divides by the number of eigenvalues
#' strictly above the minimum, excluding the most negative and the zero
#' eigenvalue); `EO_table()` uses the textbook definition throughout so
#' that PCoA, CA and DCA tables are comparable.
#'
#' @param p Number of axes (positive integer).
#' @return Numeric vector of length `p` of expected proportions.
#' @keywords internal
#' @noRd
eo_broken_stick <- function(p) {
  p <- as.integer(p)
  if (length(p) != 1L || is.na(p) || p < 1L) {
    stop("`p` must be a positive integer.", call. = FALSE)
  }
  s <- rev(cumsum(rev(1 / seq_len(p))))
  s / p
}

#' Procrustes correlation between two configurations
#'
#' @param X,Y Numeric matrices with the same number of rows.
#' @return The symmetric, dimensionless Procrustes correlation. Undefined
#'   configurations return `NA_real_`.
#' @keywords internal
#' @noRd
eo_procrustes_cor <- function(X, Y) {
  X <- as.matrix(X)
  Y <- as.matrix(Y)
  if (nrow(X) != nrow(Y) || ncol(X) != ncol(Y)) {
    stop("Configurations must have the same dimensions for a Procrustes comparison.",
         call. = FALSE)
  }
  if (nrow(X) < 2L || ncol(X) < 1L || !all(is.finite(X)) ||
      !all(is.finite(Y))) return(NA_real_)
  Xc <- scale(X, scale = FALSE)
  Yc <- scale(Y, scale = FALSE)
  if (max(abs(Xc)) == 0 || max(abs(Yc)) == 0) return(NA_real_)
  ## Rescale before the engine call to avoid overflow/underflow in squared norms.
  pr <- vegan::procrustes(Xc / max(abs(Xc)), Yc / max(abs(Yc)),
                           scale = TRUE, symmetric = TRUE)
  if (!is.finite(pr$ss)) return(NA_real_)
  sqrt(min(1, max(0, 1 - pr$ss)))
}

#' Absolute and relative species/site contributions
#'
#' For one set of scores (species or sites) with weights `w` (column sums
#' for species, row sums for sites, divided by the grand total), the
#' absolute contribution of entity `j` to axis `k` is
#' `ctr[j, k] = w[j] * u[j, k]^2 / sum_j(w[j] * u[j, k]^2)`,
#' i.e. the share of the axis inertia attributable to `j`. The quality of
#' representation (squared cosine, cos2) is
#' `cos2[j, k] = u[j, k]^2 / sum_k(u[j, k]^2)` over all axes.
#'
#' For CA with scaling-1 scores these are exact: the denominator of the
#' species contributions is 1 and that of the site contributions is the
#' eigenvalue. For DCA the scores are rescaled (axis lengths in standard
#' deviation units), so the contributions are descriptive, not CA
#' contributions; this is stated in the documentation of `EO_dca()`.
#'
#' @param scores Numeric matrix of scores (entities x axes).
#' @param weights Numeric vector of weights (one per entity).
#' @return A list with `ctr` and `cos2` matrices.
#' @keywords internal
#' @noRd
eo_entity_contrib <- function(scores, weights) {
  scores <- as.matrix(scores)
  w <- as.numeric(weights)
  if (length(w) != nrow(scores) || any(w < 0) || sum(w) <= 0) {
    stop("Weights must be non-negative with positive sum.", call. = FALSE)
  }
  w <- w / sum(w)
  wu2 <- sweep(scores^2, 1L, w, `*`)
  denom <- colSums(wu2)
  denom[denom == 0] <- NA_real_
  ctr <- sweep(wu2, 2L, denom, `/`)
  ctr[is.na(ctr)] <- 0
  tot <- rowSums(scores^2)
  tot[tot == 0] <- NA_real_
  cos2 <- sweep(scores^2, 1L, tot, `/`)
  cos2[is.na(cos2)] <- 0
  list(ctr = ctr, cos2 = cos2)
}

#' Monte Carlo standard error of a permutation p-value
#'
#' For a permutation p-value `p` estimated from `nperm` permutations,
#' the Monte Carlo standard error is `sqrt(p * (1 - p) / nperm)`.
#' It is reported for every permutation p-value in the package so the
#' user can see how precisely the p-value itself is known.
#'
#' @param p Permutation p-value (between 0 and 1).
#' @param nperm Number of permutations.
#' @return Numeric Monte Carlo standard error.
#' @keywords internal
#' @noRd
eo_mc_se <- function(p, nperm) {
  sqrt(pmax(0, p * (1 - p)) / nperm)
}

#' Set the random seed when one is supplied
#'
#' @param seed Seed or `NULL` (leave the RNG state untouched).
#' @return Invisibly `NULL`.
#' @keywords internal
#' @noRd
eo_set_seed <- function(seed) {
  if (!is.null(seed)) {
    if (length(seed) != 1L || is.na(seed)) {
      stop("`seed` must be a single integer or NULL.", call. = FALSE)
    }
    set.seed(seed)
  }
  invisible(NULL)
}

#' Validate a permutation count
#'
#' @param permutations Number of permutations.
#' @return The validated integer.
#' @keywords internal
#' @noRd
eo_validate_permutations <- function(permutations) {
  if (!is.numeric(permutations) || length(permutations) != 1L ||
      !is.finite(permutations) || permutations < 1 ||
      permutations > .Machine$integer.max || permutations != floor(permutations)) {
    stop("`permutations` must be a positive integer.", call. = FALSE)
  }
  as.integer(permutations)
}

#' Extract a permutation p-value from an `anova.cca` table
#'
#' @param tab An object of class `"anova.cca"` (a data frame with a
#'   `Pr(>F)` column).
#' @param row Row name (or index) of the term of interest.
#' @return A list with `df`, `sumsq`, `F` and `p`.
#' @keywords internal
#' @noRd
eo_anova_row <- function(tab, row) {
  if (!("Pr(>F)" %in% names(tab))) {
    stop("The ANOVA table has no p-value column.", call. = FALSE)
  }
  r <- tab[row, , drop = FALSE]
  if (nrow(r) == 0L) stop("Term not found in the ANOVA table.", call. = FALSE)
  ss_col <- intersect(c("SumOfSqs", "Variance", "ChiSquare"), names(tab))
  list(
    df = r[["Df"]],
    sumsq = if (length(ss_col)) r[[ss_col[1L]]] else NA_real_,
    F = r[["F"]],
    p = r[["Pr(>F)"]]
  )
}

#' Site scores of an ordination object
#'
#' Extracts a site-score matrix from an EcoOrd object (classes
#' `"EO_pcoa"`, `"EO_nmds"`, `"EO_ca"`, `"EO_dca"`, `"EO_dbrda"`,
#' `"EO_rda"`, `"EO_cap"`, `"EO_cca"`), from a vegan ordination object, or returns
#' a numeric matrix unchanged. Used by `EO_envfit()` so environmental
#' variables can be fitted on any ordination of the package.
#'
#' @param object An ordination object or a numeric matrix of scores.
#' @param choices Axes to keep (default all available).
#' @return A numeric matrix of site scores.
#' @keywords internal
#' @noRd
eo_site_scores <- function(object, choices = NULL) {
  scores <- NULL
  if (is.matrix(object) || is.data.frame(object)) {
    scores <- as.matrix(object)
  } else if (inherits(object, "EO_pcoa") || inherits(object, "EO_nmds")) {
    scores <- object$site_scores
  } else if (inherits(object, "EO_ca")) {
    scores <- object$site_scores1
  } else if (inherits(object, "EO_cca")) {
    scores <- object$site_scores1
  } else if (inherits(object, "EO_dca")) {
    scores <- object$site_scores
  } else if (inherits(object, "EO_dbrda") || inherits(object, "EO_rda")) {
    scores <- object$site_scores
  } else if (inherits(object, "EO_cap")) {
    scores <- object$canonical_scores
  } else if (inherits(object, c("cca", "rda", "dbrda", "capscale",
                                "metaMDS", "decorana"))) {
    scores <- vegan::scores(object, display = "sites")
  } else {
    stop("Cannot extract site scores from an object of class ",
         paste(class(object), collapse = ", "), ".", call. = FALSE)
  }
  if (!is.null(choices)) {
    choices <- intersect(as.integer(choices), seq_len(ncol(scores)))
    if (length(choices) == 0L) {
      stop("`choices` does not select any axis.", call. = FALSE)
    }
    scores <- scores[, choices, drop = FALSE]
  }
  scores
}

#' Build a constrained-ordination formula from term labels
#'
#' @param terms Character vector of term labels (right-hand side).
#' @param response Name of the response object in `data`.
#' @param condition Character vector of term labels to condition on
#'   (as `Condition()`), or `NULL`.
#' @return A formula object.
#' @keywords internal
#' @noRd
eo_build_formula <- function(terms, response = "Y", condition = NULL) {
  rhs <- if (length(terms) == 0L) "1" else paste(terms, collapse = " + ")
  if (!is.null(condition) && length(condition) > 0L) {
    cond <- paste0("Condition(", paste(condition, collapse = " + "), ")")
    rhs <- if (identical(rhs, "1")) cond else paste0(rhs, " + ", cond)
  }
  stats::as.formula(paste(response, "~", rhs))
}

#' Term labels of a right-hand-side-only formula
#'
#' @param formula A formula such as `~ Management + A1`.
#' @return Character vector of term labels.
#' @keywords internal
#' @noRd
eo_rhs_terms <- function(formula) {
  if (!inherits(formula, "formula")) {
    stop("`formula` must be a formula.", call. = FALSE)
  }
  if (length(formula) == 3L) {
    stop("`formula` must be right-hand-side only (e.g. `~ Management + A1`), ",
         "with the community data supplied separately.", call. = FALSE)
  }
  attr(stats::terms(formula), "term.labels")
}

#' Validate an environment data frame against a community matrix
#'
#' @param data A data frame of explanatory variables.
#' @param n Number of sites (rows) expected.
#' @param what Name used in error messages.
#' @param site_ids Optional reference site identifiers.
#' @return `data` as a data frame.
#' @keywords internal
#' @noRd
eo_validate_env <- function(data, n, what = "data", site_ids = NULL) {
  if (is.null(data) || !is.data.frame(data)) {
    stop(sprintf("`%s` must be a data frame of explanatory variables.", what),
         call. = FALSE)
  }
  if (nrow(data) != n) {
    stop(sprintf("`%s` has %d rows but the community data have %d sites.",
                 what, nrow(data), n), call. = FALSE)
  }
  if (anyNA(data)) {
    stop(sprintf("`%s` contains missing values (NA).", what), call. = FALSE)
  }
  eo_validate_ids(names(data), "environmental variable names")
  if (any(vapply(data, function(v) is.numeric(v) && any(!is.finite(v)), logical(1)))) {
    stop(sprintf("`%s` contains non-finite environmental values.", what), call. = FALSE)
  }
  eo_check_site_order(site_ids, rownames(data), n, what)
  data
}

#' Coerce a possibly empty numeric to a single number
#'
#' `vegan::RsquareAdj()` returns `NULL` R-squared values for a null
#' (intercept-only) model; this coerces them to 0.
#'
#' @param v A numeric value or `NULL`.
#' @return A single numeric (0 when `v` is empty).
#' @keywords internal
#' @noRd
eo_num0 <- function(v) {
  v <- as.numeric(v)
  if (length(v) == 0L) 0 else v
}


## Spectral diagnostics. Negative mass is the absolute sum of negative
## eigenvalues, not a percentage of ordinary explained variance.
eo_spectrum_geometry <- function(eig, tol = NULL) {
  eig <- as.numeric(eig)
  if (is.null(tol)) tol <- if (length(eig))
    sqrt(.Machine$double.eps) * max(abs(eig)) else 0
  positive <- eig[eig > tol]
  negative <- eig[eig < -tol]
  pos <- sum(positive)
  neg <- -sum(negative)
  list(n_positive = length(positive), n_negative = length(negative),
       positive_inertia = pos, negative_mass = neg,
       signed_inertia = pos - neg,
       negative_fraction_abs = if (pos + neg > 0) neg / (pos + neg) else NA_real_,
       tolerance = tol)
}
