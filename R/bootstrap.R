## Bootstrap uncertainty for ordinations (Phase 4) ------------------------
## EO_bootstrap(), EO_stability() and EO_nmds_stress().
## Design follows SK_bootstrap_ci() (ScottKnottX): percentile, normal and
## BCa intervals, with B.used, B.failed, seed and method recorded.
## Every bootstrap replicate is aligned to the reference solution by
## Procrustes (vegan::procrustes(), rotation AND reflection) before any
## site-score interval is computed (risk R3, Phase 1).

#' Extract the reference site scores of an EcoOrd ordination object
#'
#' @param object An EcoOrd ordination object.
#' @return A numeric matrix of site scores (scaling 1 where the method
#'   has scalings).
#' @keywords internal
#' @noRd
eo_boot_ref_scores <- function(object) {
  if (inherits(object, "EO_pcoa") || inherits(object, "EO_nmds") ||
      inherits(object, "EO_dca") || inherits(object, "EO_dbrda")) {
    as.matrix(object$site_scores)
  } else if (inherits(object, "EO_ca") || inherits(object, "EO_rda") ||
             inherits(object, "EO_cca") ||
             inherits(object, "EO_cca_nonlinear")) {
    as.matrix(object$site_scores1)
  } else {
    stop("Cannot extract site scores from an object of class ",
         paste(class(object), collapse = ", "), ".", call. = FALSE)
  }
}

#' Extract the reference eigenvalues of an EcoOrd ordination object
#'
#' @param object An EcoOrd ordination object.
#' @return A numeric vector of eigenvalues, or `numeric(0)` for NMDS,
#'   which has no eigenvalues.
#' @keywords internal
#' @noRd
eo_boot_ref_eigenvalues <- function(object) {
  if (inherits(object, "EO_pcoa")) {
    as.numeric(object$eigenvalues)
  } else if (inherits(object, "EO_ca") || inherits(object, "EO_dca")) {
    as.numeric(object$eigenvalues)
  } else if (inherits(object, "EO_dbrda")) {
    as.numeric(object$eigenvalues_constrained)
  } else if (inherits(object, "EO_rda") || inherits(object, "EO_cca")) {
    as.numeric(object$eigenvalues_constrained)
  } else if (inherits(object, "EO_cca_nonlinear")) {
    as.numeric(object$eigenvalues)
  } else if (inherits(object, "EO_nmds")) {
    numeric(0)
  } else {
    stop("Cannot extract eigenvalues from an object of class ",
         paste(class(object), collapse = ", "), ".", call. = FALSE)
  }
}

#' Subset a `"dist"` object to a set of row/column indices
#'
#' @param d A `"dist"` object.
#' @param idx Integer indices (with replacement allowed).
#' @return A `"dist"` object on the resampled objects.
#' @keywords internal
#' @noRd
eo_subset_dist <- function(d, idx) {
  m <- as.matrix(d)
  stats::as.dist(m[idx, idx, drop = FALSE])
}

#' Refit an ordination on resampled data (lightweight engine call)
#'
#' This refits only the ordination itself -- no permutation tests, no
#' stress-by-k table -- so that hundreds of bootstrap replicates stay
#' affordable. It returns the site scores and eigenvalues on the same
#' axes as the reference solution, plus the NMDS stress when relevant.
#'
#' @param object The reference EcoOrd ordination object.
#' @param x_new Community matrix for the replicate, or `NULL`.
#' @param data_new Data frame of explanatory variables for the
#'   replicate, or `NULL`.
#' @param dist_new Dissimilarity object for the replicate, or `NULL`.
#' @param nstarts Number of random starts for NMDS refits.
#' @return A list with `site_scores` (matrix), `eigenvalues` (numeric
#'   vector, possibly `numeric(0)` for NMDS) and `stress` (numeric or
#'   `NA_real_`).
#' @keywords internal
#' @noRd
eo_refit <- function(object, x_new = NULL, data_new = NULL,
                     dist_new = NULL, nstarts = 5L) {
  cls <- class(object)[1L]
  if (cls == "EO_pcoa") {
    d <- if (!is.null(dist_new)) {
      dist_new
    } else {
      vegan::vegdist(x_new, method = object$distance_method)
    }
    pc <- ape::pcoa(d, correction = object$correction)
    if (!is.null(pc$values$Corr_eig) && object$correction != "none") {
      eig <- pc$values$Corr_eig
      sc <- pc$vectors.cor
    } else {
      eig <- pc$values$Eigenvalues
      sc <- pc$vectors
    }
    if (is.null(sc) || !all(is.finite(sc))) stop("PCoA refit failed.")
    list(site_scores = as.matrix(sc), eigenvalues = as.numeric(eig),
         stress = NA_real_)
  } else if (cls == "EO_nmds") {
    k <- object$k
    input <- if (!is.null(x_new)) x_new else dist_new
    fit <- if (!is.null(x_new)) {
      vegan::metaMDS(x_new, k = k, distance = object$distance_method,
                     trymax = nstarts, autotransform = FALSE, trace = 0)
    } else {
      vegan::metaMDS(dist_new, k = k, trymax = nstarts,
                     autotransform = FALSE, trace = 0)
    }
    sc <- fit$points
    if (is.null(sc) || !all(is.finite(sc))) stop("NMDS refit failed.")
    list(site_scores = as.matrix(sc), eigenvalues = numeric(0),
         stress = fit$stress,
         converged = isTRUE(fit$converged > 0))
  } else if (cls == "EO_ca") {
    fit <- vegan::cca(x_new)
    sc <- vegan::scores(fit, display = "sites", scaling = 1, choices = seq_along(fit$CA$eig))
    list(site_scores = as.matrix(sc),
         eigenvalues = as.numeric(fit$CA$eig), stress = NA_real_)
  } else if (cls == "EO_dca") {
    fit <- vegan::decorana(x_new)
    sc <- matrix(fit$rproj, nrow = nrow(x_new))
    list(site_scores = sc, eigenvalues = as.numeric(fit$evals),
         stress = NA_real_)
  } else if (cls == "EO_dbrda") {
    terms <- eo_rhs_terms(object$formula)
    d <- if (!is.null(dist_new)) dist_new else
      vegan::vegdist(x_new, method = object$distance)
    add <- switch(object$correction, none = FALSE,
                  lingoes = "lingoes", cailliez = "cailliez")
    fml_env <- new.env(parent = parent.frame())
    fml_env[[".EO_Y"]] <- d
    fml <- if (length(terms) == 0L) stats::as.formula(".EO_Y ~ 1") else
      eo_build_formula(terms, response = ".EO_Y")
    environment(fml) <- fml_env
    fit <- vegan::dbrda(fml, data = data_new, distance = "bray", add = add,
                         sqrt.dist = isTRUE(object$fit$sqrt.dist))
    sc <- vegan::scores(fit, display = "sites")
    eig <- fit$CCA$eig
    if (is.null(eig)) eig <- numeric(0)
    list(site_scores = as.matrix(sc), eigenvalues = as.numeric(eig),
         stress = NA_real_)
  } else if (cls == "EO_rda") {
    terms <- eo_rhs_terms(object$formula)
    yt <- switch(object$transform,
                 hellinger = vegan::decostand(x_new, method = "hellinger"),
                 chord = vegan::decostand(x_new, method = "normalize"),
                 none = x_new)
    fml_env <- new.env(parent = parent.frame())
    fml_env[[".EO_Y"]] <- yt
    fml <- if (length(terms) == 0L) stats::as.formula(".EO_Y ~ 1") else
      eo_build_formula(terms, response = ".EO_Y")
    environment(fml) <- fml_env
    fit <- vegan::rda(fml, data = data_new)
    eig <- fit$CCA$eig
    if (is.null(eig)) eig <- numeric(0)
    if (length(eig) == 0L) {
      sc <- vegan::scores(fit, display = "sites", scaling = 1)
    } else {
      sc <- vegan::scores(fit, display = "sites", scaling = 1,
                          choices = seq_along(eig))
    }
    list(site_scores = as.matrix(sc), eigenvalues = as.numeric(eig),
         stress = NA_real_)
  } else if (cls == "EO_cca") {
    ## Terms include Condition() labels, which eo_build_formula()
    ## passes through into the vegan::cca() formula unchanged.
    terms <- eo_rhs_terms(object$formula)
    fml_env <- new.env(parent = parent.frame())
    fml_env[[".EO_Y"]] <- x_new
    fml <- eo_build_formula(terms, response = ".EO_Y")
    environment(fml) <- fml_env
    fit <- vegan::cca(fml, data = data_new)
    eig <- fit$CCA$eig
    if (is.null(eig)) eig <- numeric(0)
    if (length(eig) == 0L) {
      sc <- vegan::scores(fit, display = "sites", scaling = 1)
    } else {
      sc <- vegan::scores(fit, display = "sites", scaling = 1,
                          choices = seq_along(eig))
    }
    list(site_scores = as.matrix(sc), eigenvalues = as.numeric(eig),
         stress = NA_real_)
  } else if (cls == "EO_cca_nonlinear") {
    ## Refit the NCCA without its permutation test (nperm = 0) and
    ## without resetting the RNG (seed = NULL: the bootstrap drives
    ## the random numbers). A refit can fail -- e.g. when the
    ## resample selects no nonlinear term -- and is then counted
    ## as a failed replicate by the caller, never silently replaced.
    # Internal draws may repeat rows/columns or deliberately permute data.
    # Give replicate positions unique IDs without changing their mapping.
    rownames(x_new) <- rownames(data_new) <- paste0("Draw", seq_len(nrow(x_new)))
    colnames(x_new) <- make.unique(colnames(x_new))
    fit <- EO_cca_nonlinear(x_new, object$formula, data = data_new,
                            functions = object$functions,
                            alpha = object$alpha,
                            lambda = object$lambda_choice,
                            nfolds = object$nfolds,
                            biplot = object$biplot_strategy,
                            scaling = object$scaling,
                            nperm = 0, seed = NULL,
                            permutation_mode = if (identical(object$permutation_mode, "corrected")) "corrected" else "legacy")
    list(site_scores = as.matrix(fit$site_scores1),
         eigenvalues = as.numeric(fit$eigenvalues),
         stress = NA_real_)
  } else {
    stop("No refit method for objects of class ", cls, ".", call. = FALSE)
  }
}

#' Align one bootstrap replicate to the reference by Procrustes
#'
#' `vegan::procrustes()` rotates (and, through the singular value
#' decomposition, reflects) the replicate configuration onto the
#' reference, with a single global scaling. Axes are compared on the
#' `axes` requested.
#'
#' @param ref_scores Reference site scores (matrix).
#' @param rep_scores Replicate site scores (matrix, same row order as
#'   `ref_rows`).
#' @param ref_rows Row indices of the reference that the replicate
#'   rows correspond to (for resampling with replacement, the
#'   resampled indices; otherwise `seq_len(nrow(ref_scores))`).
#' @param axes Axes to align (integer vector).
#' @return A list with `aligned` (matrix in reference row order, one
#'   row per resampled row), `ss` (Procrustes sum of squares),
#'   `correlation` (symmetric), and `per_axis` (data frame with
#'   the per-axis correlation, a flag for a failed axis alignment
#'   and a flag for a possible axis-order swap).
#' @keywords internal
#' @noRd
eo_align_procrustes <- function(ref_scores, rep_scores, ref_rows, axes) {
  ref_all <- as.matrix(ref_scores)[ref_rows, , drop = FALSE]
  rep_all <- as.matrix(rep_scores)
  if (nrow(rep_all) != nrow(ref_all)) {
    return(list(aligned = NULL, ss = NA_real_, correlation = NA_real_,
                per_axis = NULL, failed = TRUE))
  }
  ## Axes the replicate actually has (resampling with replacement can
  ## reduce the rank, e.g. duplicated sites in a CA refit): align the
  ## available ones, flag the missing ones.
  axes_ok <- axes[axes <= ncol(rep_all) & axes <= ncol(ref_all)]
  axes_missing <- setdiff(axes, axes_ok)
  if (length(axes_ok) == 0L) {
    return(list(aligned = NULL, ss = NA_real_, correlation = NA_real_,
                per_axis = NULL, failed = TRUE))
  }
  ref <- ref_all[, axes_ok, drop = FALSE]
  rep <- rep_all[, axes_ok, drop = FALSE]
  ## A rank-deficient cross-product does not identify a unique rotation.
  if (!all(is.finite(ref)) || !all(is.finite(rep)) ||
      qr(crossprod(scale(ref, scale = FALSE),
                   scale(rep, scale = FALSE)))$rank < length(axes_ok)) {
    return(list(aligned = NULL, ss = NA_real_, correlation = NA_real_,
                per_axis = NULL, failed = TRUE))
  }
  pr <- tryCatch(vegan::procrustes(ref, rep, scale = TRUE, symmetric = FALSE),
                 error = function(e) NULL)
  if (is.null(pr) || !all(is.finite(pr$Yrot))) {
    return(list(aligned = NULL, ss = NA_real_, correlation = NA_real_,
                per_axis = NULL, failed = TRUE))
  }
  ## Yrot is centred at zero; restore the reference centroid of the sampled rows.
  aligned_ok <- sweep(pr$Yrot, 2L, colMeans(ref), "+")
  ss <- sum((ref - aligned_ok)^2)
  correlation <- eo_procrustes_cor(ref, rep)
  aligned <- matrix(NA_real_, nrow = nrow(ref_all), ncol = length(axes))
  colnames(aligned) <- paste0("Axis", axes)
  aligned[, match(axes_ok, axes)] <- aligned_ok
  per_axis_ok <- do.call(rbind, lapply(seq_along(axes_ok), function(j) {
    rj <- suppressWarnings(stats::cor(aligned_ok[, j], ref[, j]))
    ## Best-matching reference axis (axis-order swap detection).
    cors <- suppressWarnings(vapply(seq_len(ncol(ref)), function(jj) {
      stats::cor(aligned_ok[, j], ref[, jj])
    }, numeric(1)))
    best <- if (all(!is.finite(cors))) NA_integer_ else which.max(abs(cors))
    data.frame(
      axis = axes_ok[j],
      cor = if (is.finite(rj)) rj else NA_real_,
      abs_cor = if (is.finite(rj)) abs(rj) else NA_real_,
      flagged = !is.finite(rj) || abs(rj) < 0.7,
      swapped = !is.na(best) && best != j,
      stringsAsFactors = FALSE
    )
  }))
  per_axis_missing <- if (length(axes_missing) > 0L) {
    data.frame(
      axis = axes_missing,
      cor = NA_real_, abs_cor = NA_real_, flagged = TRUE,
      swapped = FALSE, stringsAsFactors = FALSE)
  } else {
    NULL
  }
  per_axis <- rbind(per_axis_ok, per_axis_missing)
  per_axis <- per_axis[order(per_axis$axis), , drop = FALSE]
  rownames(per_axis) <- NULL
  list(aligned = aligned, ss = ss,
       correlation = correlation,
       per_axis = per_axis, failed = FALSE)
}

#' Bootstrap intervals for one statistic (percentile, normal, BCa)
#'
#' Mirrors the BCa computation of `SK_bootstrap_ci()` (ScottKnottX):
#' bias correction `z0 = qnorm(mean(draws < theta_hat))` and
#' acceleration from a jackknife, with the adjusted quantiles
#' `pnorm(z0 + (z0 + z_alpha) / (1 - acc * (z0 + z_alpha)))`.
#'
#' @param theta_hat Point estimate.
#' @param draws Numeric vector of bootstrap draws.
#' @param jack Numeric vector of jackknife values (or `NULL` to skip
#'   BCa).
#' @param level Confidence level.
#' @return A list with `se`, `lower_percentile`, `upper_percentile`,
#'   `lower_normal`, `upper_normal`, `lower_bca`, `upper_bca` and
#'   `bca_ok` (logical).
#' @keywords internal
#' @noRd
eo_boot_ci_one <- function(theta_hat, draws, jack = NULL, level = 0.95) {
  draws <- draws[is.finite(draws)]
  alpha <- 1 - level
  z <- stats::qnorm(1 - alpha / 2)
  if (length(draws) == 0L) {
    return(list(se = NA_real_, lower_percentile = NA_real_,
                upper_percentile = NA_real_, lower_normal = NA_real_,
                upper_normal = NA_real_, lower_bca = NA_real_,
                upper_bca = NA_real_, bca_ok = FALSE))
  }
  se <- if (length(draws) >= 2L) stats::sd(draws) else NA_real_
  lo_p <- stats::quantile(draws, probs = alpha / 2, names = FALSE)
  hi_p <- stats::quantile(draws, probs = 1 - alpha / 2, names = FALSE)
  lo_n <- theta_hat - z * se
  hi_n <- theta_hat + z * se
  lo_bca <- NA_real_
  hi_bca <- NA_real_
  bca_ok <- FALSE
  if (!is.null(jack)) {
    # A partial deletion series is not a complete jackknife.
    if (any(!is.finite(jack))) jack <- numeric(0)
    p_less <- mean(draws < theta_hat)
    if (p_less > 0 && p_less < 1 && length(jack) >= 3L) {
      z0 <- stats::qnorm(p_less)
      jm <- mean(jack)
      num <- sum((jm - jack)^3)
      den <- 6 * (sum((jm - jack)^2))^1.5
      acc <- if (is.finite(den) && den != 0) num / den else NA_real_
      if (is.finite(z0) && is.finite(acc) &&
          all(1 - acc * (z0 + stats::qnorm(c(alpha/2, 1-alpha/2))) > 0)) {
        a1 <- stats::pnorm(z0 + (z0 + stats::qnorm(alpha / 2)) /
                             (1 - acc * (z0 + stats::qnorm(alpha / 2))))
        a2 <- stats::pnorm(z0 + (z0 + stats::qnorm(1 - alpha / 2)) /
                             (1 - acc * (z0 + stats::qnorm(1 - alpha / 2))))
        if (is.finite(a1) && is.finite(a2) && a1 > 0 && a1 < 1 &&
            a2 > 0 && a2 < 1 && a1 < a2) {
          lo_bca <- stats::quantile(draws, probs = a1, names = FALSE)
          hi_bca <- stats::quantile(draws, probs = a2, names = FALSE)
          bca_ok <- TRUE
        }
      }
    }
  }
  list(se = se, lower_percentile = unname(lo_p),
       upper_percentile = unname(hi_p), lower_normal = unname(lo_n),
       upper_normal = unname(hi_n), lower_bca = unname(lo_bca),
       upper_bca = unname(hi_bca), bca_ok = bca_ok)
}

#' Bootstrap uncertainty for ordinations
#'
#' @description
#' `EO_bootstrap()` quantifies the uncertainty of an ordination by
#' refitting it on bootstrap resamples of the data, in one of five
#' contexts, and returns bootstrap confidence intervals for the
#' eigenvalues and for the (Procrustes-aligned) site scores. The design
#' follows `SK_bootstrap_ci()` (ScottKnottX): percentile, normal and
#' BCa intervals, with `B.used`, `B.failed`, seed and method recorded.
#'
#' @details
#' For explicit designs the same unit sampler as `EO_metric_bootstrap()` is
#' used. Whole-cluster draws preserve all rows and their within-unit order;
#' unequal cluster sizes imply variable row counts. `indices` is a list for
#' this scheme, and a matrix for historical fixed-size non-null contexts.
#' Explicit designs currently support percentile and normal intervals only.
#' The original seed is restored after seeded calls. Without a seed the RNG
#' advances. Non-null sampling indices are generated before stochastic refits.
#' The draw audit records failures, partial axes, warnings and convergence.
#' Eigenvalue `n_used` and site `n_used` are effective denominators. The
#' valid-fraction Monte Carlo SE is descriptive simulation precision, not an
#' endpoint SE. Legacy null p-values are not certified permutation tests.
#' Parametric simulation and spatial/crossed dependence are not implemented.
#'
#' **The five contexts.** Each context resamples a different unit, and
#' therefore measures a different source of uncertainty:
#' \describe{
#'   \item{`"sites"`}{Sites are resampled with replacement. The unit
#'     is the site. It measures the sampling uncertainty of the
#'     ordination due to which sites were observed -- the usual
#'     nonparametric bootstrap for a site-based ordination. It does
#'     NOT measure uncertainty about species identities or about the
#'     choice of dissimilarity.}
#'   \item{`"species"`}{Species (columns of the community matrix) are
#'     resampled with replacement; sites stay fixed. The unit is the
#'     species. It measures how much the ordination depends on which
#'     species were recorded. It does NOT measure site-sampling
#'     uncertainty, and it requires the original community matrix:
#'     ordinations fitted from a dissimilarity object alone cannot
#'     be bootstrapped in this context.}
#'   \item{`"strata"`}{Sites are resampled with replacement *within*
#'     each stratum (block) given in `strata`, never mixing strata.
#'     The unit is the site within its stratum. It measures
#'     site-sampling uncertainty while respecting the design (e.g.
#'     blocks of a randomised block design, or environments that must
#'     not be mixed). It does NOT measure uncertainty about the
#'     strata themselves, and it does NOT test stratum effects.}
#'   \item{`"residuals"`}{Residual bootstrap of the constrained
#'     model, only for `EO_dbrda()` and `EO_rda()` with predictors.
#'     The fitted values are kept fixed and the residuals are
#'     resampled (rows, with replacement) and added back. The unit is
#'     the residual vector of a site. It measures the uncertainty of
#'     the constrained solution conditional on the fitted model --
#'     i.e. how much the scores would move if the residuals were
#'     redrawn. It does NOT measure uncertainty about the choice of
#'     predictors or about the model form. For `EO_dbrda()` there are
#'     no residuals in distance space (`stats::residuals()` is
#'     `NULL` for a `dbrda` fit), so the residuals are taken in the
#'     (corrected) principal-coordinate space: the PCoA coordinates
#'     are regressed on the predictors, and the resampled response is
#'     converted back to a Euclidean distance before refitting.
#'     The context is explicitly refused for `EO_cca()` and for
#'     `EO_cca_nonlinear()`: a CCA has no residuals in the
#'     chi-square / distance space to resample (the same reason as
#'     for dbRDA, applied to the CCA geometry); use the `"sites"`,
#'     `"species"` or `"strata"` contexts for a CCA or an NCCA
#'     instead.}
#'   \item{`"null"`}{Parametric bootstrap under the permutation null:
#'     the association that the ordination is meant to detect is
#'     broken and the ordination is refitted, generating the null
#'     distribution of the eigenvalues and of the (aligned) scores.
#'     For unconstrained ordinations each species column is permuted
#'     independently (breaking the site-species association while
#'     preserving each species' marginal distribution); for
#'     constrained ordinations the rows of the explanatory data are
#'     permuted (breaking the community-environment association).
#'     The unit is the permuted data set. It measures what the
#'     ordination would look like under no association -- it is a
#'     null distribution, NOT a confidence interval: the `lower` /
#'     `upper` columns for this context are null quantiles, and the
#'     eigenvalue table carries `p_null`, the proportion of null
#'     eigenvalues at least as large as the observed one.}
#' }
#'
#' **Procrustes alignment (risk R3).** Configuration geometry is
#' invariant to orthogonal changes of orientation; separated spectral axes
#' are not freely rotatable. Under the legacy policy each successful replicate is aligned to the reference
#' solution with `vegan::procrustes()`, which allows rotation AND
#' reflection (a sign flip is a reflection with sum of squares
#' essentially 0) and a single global scaling; the aligned scores are
#' what the intervals are computed from. The per-replicate Procrustes
#' raw sum of squares `ss` and separately normalized symmetric correlation are recorded.
#' The reference centroid is restored after alignment; rank-deficient cross-products are refused.
#' Alignment can fail or mislead when: (1) two consecutive reference
#' eigenvalues are nearly equal (degenerate axes -- the axes span a
#' plane, not two directions, and any rotation within the plane is
#' equivalent; such pairs are listed in `degenerate_axes`); (2) the
#' axis order swaps between replicates (an axis whose best-matching
#' reference axis is not itself is flagged `swapped` in pre-rotation
#' `axis_correspondence`); (3) NMDS
#' stress is high (above about 0.2), so the configuration itself is
#' unstable and the alignment chases noise. An axis whose aligned
#' correlation with the reference is below 0.7 in absolute value (or
#' not finite) is flagged in `alignment_flags`; flagged axes are
#' reported. The ordered score policy additionally masks axes without
#' unique ordered correspondence and spectral separation. It uses sign
#' correction and centroid translation, not rotation or dilation. The
#' accepted eigenvalue draws are unchanged. Principal angles and ranks
#' are descriptive for the matched sampled rows, not population inference.
#'
#' **BCa intervals.** As in `SK_bootstrap_ci()`: the bias correction
#' is `z0 = qnorm(mean(draws < theta_hat))` and the acceleration
#' comes from a leave-one-unit-out jackknife (one refit per site, or
#' per species in the `"species"` context). BCa is computed only when
#' `type = "bca"`, and only when there are at least 99 successful
#' replicates and at most 150 jackknife units; otherwise the BCa
#' columns are `NA` and the reason is in `bca_note`. For the
#' `"null"` context BCa is not computed (a null distribution has no
#' bias correction to estimate). Jackknife refits of site scores are
#' aligned the same way as bootstrap replicates; the jackknife value
#' for a site left out of its own refit is `NA` (a site cannot score
#' itself out), and the acceleration for that site uses the remaining
#' jackknife values.
#'
#' **Sites missing from a replicate.** In the `"sites"` and
#' `"strata"` contexts a site may be absent from a replicate (about
#' 37% of replicates for a given site). Its aligned score for that
#' replicate is `NA` and its interval uses only the replicates in
#' which it appears (`n_used` in `ci_scores`); a site present in
#' fewer than 10 replicates gets `NA` intervals.
#'
#' @param object An ordination object of class `"EO_pcoa"`,
#'   `"EO_nmds"`, `"EO_ca"`, `"EO_dca"`, `"EO_dbrda"`, `"EO_rda"`,
#'   `"EO_cca"` or `"EO_cca_nonlinear"`.
#'   Other EcoOrd objects (`"EO_cap"`, `"EO_varpart"`,
#'   `"EO_forward_sel"`, `"EO_test"`, `"EO_envfit"`,
#'   `"EO_preflight"`) are refused with an informative error: their
#'   scores are not site scores of a single ordination, or the refit
#'   is not defined.
#' @param context Bootstrap context: `"sites"` (default),
#'   `"species"`, `"strata"`, `"residuals"` or `"null"`.
#' @param B Number of bootstrap replicates requested (default 999).
#' @param type Interval type: `"percentile"` (default), `"normal"` (legacy uncorrected), `"basic"`, `"normal_bias_corrected"` or
#'   `"bca"`. The historical percentile, normal and BCa columns are returned when
#'   they can be computed; `type` selects the `lower` / `upper`
#'   columns. BCa columns are computed only when `type = "bca"`.
#' @param level Confidence level (default 0.95).
#' @param seed Seed for the random number generator. If `NULL`, the
#'   global RNG state is used.
#' @param strata A vector of stratum (block) labels, one per site,
#'   required for `context = "strata"` and ignored otherwise.
#' @param axes Axes to interval (default: the first four available
#'   axes, or fewer when the ordination has fewer).
#' @param nstarts Number of random starts for NMDS refits (default:
#'   the `nstarts` of the reference object).
#' @param design Optional aligned `EO_design_audit()` declaration for
#'   `context = "sites"`. Supports independent sites, fixed blocks and whole
#'   independent clusters (including repeated observations). Spatial and
#'   crossed dependence are not implemented. Without it, legacy contexts
#'   remain available but do not establish exchangeability.
#' @param alignment_policy Legacy Procrustes scores or optional ordered_scores
#'   (sign and translation only; unidentified scores set to NA, not eigenvalues).
#' @param alignment_min_cor,alignment_gap Descriptive pre-rotation correlation
#'   and relative spectral separation thresholds.
#' @param require_convergence Reject NMDS draws without a repeated best
#'   solution. Defaults to TRUE for explicit designs and FALSE otherwise.
#' @param ... Ignored.
#'
#' @return An object of class `"EO_bootstrap"`, a list with:
#'   \describe{
#'     \item{`method`, `context`, `type`, `level`}{Settings used.}
#'     \item{`B`, `B.used`, `B.failed`}{Replicates requested,
#'       successful and failed (failed refits are dropped and
#'       counted, never silently replaced).}
#'     \item{`seed`}{Seed used (or `NULL`).}
#'     \item{`ci_eigenvalues`}{Data frame with one row per axis:
#'       estimate, bootstrap standard error, and the percentile,
#'       normal and BCa intervals; `lower` / `upper` are the
#'       intervals of the requested `type`. For `context = "null"`
#'       the intervals are null quantiles and a `p_null` column is
#'       added. Empty for NMDS (no eigenvalues); see
#'       `stress_distribution` instead.}
#'     \item{`ci_scores`}{Data frame with one row per site and axis:
#'       estimate (reference score), bootstrap standard error,
#'       `n_used`, and the percentile, normal and BCa intervals;
#'       `lower` / `upper` are the intervals of the requested
#'       `type`.}
#'     \item{`boot_eigenvalues`}{Matrix of bootstrap eigenvalues
#'       (successful replicates by axes).}
#'     \item{`boot_scores`}{Array of aligned bootstrap site scores
#'       (replicates by sites by axes), `NA` where a site was absent
#'       from a replicate.}
#'     \item{`boot_stress`}{Numeric vector of NMDS stress per
#'       successful replicate (NMDS only, otherwise `NULL`).}
#'     \item{`stress_distribution`}{For NMDS, the distribution of the
#'       bootstrap stress: minimum, quartiles, maximum and number of
#'       converged replicates; `NULL` otherwise.}
#'     \item{`procrustes`}{Data frame with one row per successful
#'       replicate: Procrustes sum of squares `ss`, correlation
#'       (symmetric, dimensionless), and the number of flagged axes.}
#'     \item{`alignment_flags`}{Data frame with one row per replicate
#'       and axis: the correlation of the aligned axis with the
#'       reference axis, whether the alignment was flagged
#'       (`|cor| < 0.7` or non-finite) and whether the axis order
#'       swapped.}
#'     \item{`degenerate_axes`}{Pairs of consecutive reference axes
#'       whose eigenvalues differ by at most alignment_gap (relative),
#'       indicating possible individual-axis instability; `NULL` when
#'       there are none or the method has no eigenvalues.}
#'     \item{`indices`}{Matrix of resampled indices (sites, or
#'       residual rows) per successful replicate; for
#'       `context = "species"` the resampled species indices are in
#'       `species_indices` instead; `NULL` for `context = "null"`.}
#'     \item{`audit`, `draw_indices`, `draw_warnings`}{One record per attempted
#'       draw; non-null sampling indices include failures. Null indices are
#'       not retained. All-failed calls signal an EO_bootstrap_failure
#'       condition with the audit.}
#'     \item{`design`, `sampling_scheme`, `resampling_summary`, `cautions`}{
#'       Declared design, scheme, simulation precision and limitations.}
#'     \item{`bca_note`}{Note on the BCa computation (`NULL` when BCa
#'       was computed).}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Efron B, Tibshirani RJ (1993). *An Introduction to the Bootstrap*.
#' Chapman & Hall. ISBN 978-0-412-04231-7.
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: PCoA of the dune meadow vegetation,
#' # sites bootstrap, percentile intervals
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
#'   bt
#'   bt$ci_eigenvalues
#'   bt$ci_scores[bt$ci_scores$axis == 1, ][1:3, ]
#' }
#'
#' # Agronomic example: RDA of soil microbiota (DBC), species
#' # bootstrap with BCa intervals
#' sim <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' env_soil <- data.frame(
#'   System = factor(rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)),
#'   Block = factor(rep(1:4, 3)))
#' eo_soil <- EO_rda(sim, ~ System + Block, data = env_soil,
#'                    transform = "chord", permutations = 99, seed = 1)
#' bt_soil <- EO_bootstrap(eo_soil, context = "species", B = 19,
#'                         type = "bca", seed = 1)
#' bt_soil$ci_eigenvalues
#'
#' # Diagnostic example: community simulated along a known gradient;
#' # strata bootstrap (sites resampled within gradient terciles),
#' # so environments are never mixed
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_pcoa(sim$x, distance = "bray", correction = "none")
#' strata_g <- cut(sim$gradient, breaks = 3, labels = c("Low", "Mid", "High"))
#' bt_g <- EO_bootstrap(eo_g, context = "strata", B = 19,
#'                      strata = strata_g, seed = 1)
#' bt_g$procrustes
#'
#' @export
EO_bootstrap <- function(object,
                         context = c("sites", "species", "strata",
                                     "residuals", "null"),
                         B = 999,
                         type = c("percentile", "normal", "bca", "basic", "normal_bias_corrected"),
                         level = 0.95, seed = NULL, strata = NULL,
                         axes = NULL, nstarts = NULL, ..., design = NULL,
                         require_convergence = !is.null(design),
                         alignment_policy = c("legacy", "ordered_scores"),
                         alignment_min_cor = 0.7, alignment_gap = 0.05) {
  call <- match.call()
  allowed <- c("EO_pcoa", "EO_nmds", "EO_ca", "EO_dca", "EO_dbrda",
               "EO_rda", "EO_cca", "EO_cca_nonlinear")
  if (!inherits(object, allowed)) {
    stop("`EO_bootstrap()` accepts objects of class ",
         paste0('"', allowed, '"', collapse = ", "), "; got ",
         paste(class(object), collapse = ", "),
         ". CAP, variation partitioning, forward selection, tests, ",
         "environmental fitting and pre-flight objects have no ",
         "single ordination whose site scores can be bootstrapped.",
         call. = FALSE)
  }
  context <- match.arg(context)
  type <- match.arg(type)
  if (context == "null" && type %in% c("basic", "normal_bias_corrected"))
    stop("Bias correction and basic intervals are not defined for the null scenario.", call.=FALSE)
  alignment_policy <- match.arg(alignment_policy)
  valid_threshold <- function(z) is.numeric(z) && length(z)==1L && is.finite(z) && z>=0 && z<=1
  if (!valid_threshold(alignment_min_cor) || !valid_threshold(alignment_gap))
    stop("Invalid alignment thresholds.",call.=FALSE)
  if (!is.numeric(B) || length(B) != 1L || !is.finite(B) ||
      B != floor(B) || B < 1 || B > .Machine$integer.max) {
    stop("`B` must be a positive integer.", call. = FALSE)
  }
  B <- as.integer(B)
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 || level >= 1) {
    stop("`level` must be between 0 and 1.", call. = FALSE)
  }
  if (!is.logical(require_convergence) || length(require_convergence) != 1L ||
      is.na(require_convergence)) stop("Invalid require_convergence.", call. = FALSE)
  if (!is.null(seed)) {
    restore_rng <- eo_boot_rng_restore()
    on.exit(restore_rng(), add = TRUE)
    eo_set_seed(seed)
  }

  cls <- class(object)[1L]
  ref_scores <- eo_boot_ref_scores(object)
  ref_eig <- eo_boot_ref_eigenvalues(object)
  n <- nrow(ref_scores)
  n_axes_avail <- ncol(ref_scores)
  if (!n_axes_avail) stop("No reference axes available.", call. = FALSE)
  if (is.null(axes)) {
    axes <- seq_len(min(4L, n_axes_avail))
  } else {
    if (!is.numeric(axes) || !length(axes) || any(!is.finite(axes)) ||
        any(axes != floor(axes)) || anyDuplicated(axes) ||
        any(axes < 1L) || any(axes > n_axes_avail)) {
      stop("`axes` must select axes between 1 and ", n_axes_avail, ".",
           call. = FALSE)
    }
  }
  axes <- as.integer(axes)
  n_ax <- length(axes)
  spectral_alignment <- cls %in% c("EO_pcoa", "EO_ca", "EO_rda", "EO_cca") &&
    length(ref_eig) >= max(axes) && all(is.finite(ref_eig)) && all(ref_eig[axes]>0)
  if (alignment_policy == "ordered_scores" && (!spectral_alignment || type == "bca" || context == "null"))
    stop("ordered_scores requires supported positive spectral axes, non-BCa intervals, and a non-null context.",call.=FALSE)
  site_names <- rownames(ref_scores)
  if (is.null(site_names)) site_names <- paste0("Site", seq_len(n))

  ## Stored inputs for refitting.
  x0 <- object$x
  data0 <- if (cls %in% c("EO_dbrda", "EO_rda", "EO_cca",
                         "EO_cca_nonlinear")) object$data else NULL
  dist0 <- if (cls == "EO_pcoa") object$distance else
    if (cls == "EO_dbrda") object$Y else
    if (cls == "EO_nmds") object$dist else NULL
  n_species <- if (!is.null(x0)) ncol(x0) else NA_integer_
  scheme <- NULL
  if (!is.null(design)) {
    if (context != "sites" || !is.null(strata))
      stop("Explicit design requires context = 'sites' and no separate strata.", call. = FALSE)
    if (!cls %in% c("EO_pcoa", "EO_nmds", "EO_ca", "EO_rda", "EO_cca", "EO_dbrda") ||
        is.null(x0)) stop("Explicit design requires a supported community-matrix fit.", call. = FALSE)
    eo_check_site_order(site_names, rownames(x0), n, "community")
    scheme <- eo_metric_boot_design(design, as.character(site_names))
    eo_metric_boot_contract(object, cls)
    if (type == "bca")
      stop("BCa requires a design-specific replay jackknife; use a non-BCa interval.", call. = FALSE)
  }


  if (context == "species" && is.null(x0)) {
    stop("context = \"species\" needs the original community matrix, ",
         "but this ", cls, " object was fitted from a dissimilarity ",
         "object alone. Refit it from a community matrix with ",
         "`distance` to use the species bootstrap.", call. = FALSE)
  }
  if (context == "strata") {
    if (is.null(strata)) {
      stop("context = \"strata\" requires the `strata` argument ",
           "(one stratum label per site).", call. = FALSE)
    }
    if (length(strata) != n) {
      stop("`strata` has length ", length(strata), " but there are ",
           n, " sites.", call. = FALSE)
    }
    strata <- eo_validate_site_factor(strata, n, site_names, "strata")
    if (any(table(strata) < 2L)) {
      warning("Some strata have a single site; those sites are always ",
              "present in every replicate.", call. = FALSE)
    }
  }
  terms <- NULL
  if (cls %in% c("EO_dbrda", "EO_rda", "EO_cca",
                 "EO_cca_nonlinear")) terms <- eo_rhs_terms(object$formula)
  if (context == "residuals") {
    if (cls %in% c("EO_cca", "EO_cca_nonlinear")) {
      stop("context = \"residuals\" is not defined for `EO_cca()` ",
           "or `EO_cca_nonlinear()`: ",
           "a CCA has no residuals in the chi-square / distance space ",
           "to resample (there is no residual vector of a site to redraw). ",
           "Use context = \"sites\", \"species\" or \"strata\" for a CCA or an NCCA instead.",
           call. = FALSE)
    }
    if (!cls %in% c("EO_dbrda", "EO_rda")) {
      stop("context = \"residuals\" is only defined for `EO_dbrda()` ",
           "and `EO_rda()` objects (it needs a constrained model ",
           "with fitted values and residuals).", call. = FALSE)
    }
    if (length(terms) == 0L) {
      stop("context = \"residuals\" needs a model with predictors; ",
           "this ", cls, " object is an intercept-only (null) model.",
           call. = FALSE)
    }
  }
  nstarts_refit <- if (!is.null(nstarts)) nstarts else
    if (cls == "EO_nmds") object$nstarts else 5L

  if (!is.numeric(nstarts_refit) || length(nstarts_refit) != 1L ||
      !is.finite(nstarts_refit) || nstarts_refit < 1L ||
      nstarts_refit != floor(nstarts_refit) || nstarts_refit > .Machine$integer.max)
    stop("Invalid nstarts.", call. = FALSE)
  nstarts_refit <- as.integer(nstarts_refit)
  ## Degenerate axes: retain actual spectrum positions.
  degenerate_axes <- NULL
  if (length(ref_eig) >= 2L) {
    pos <- ref_eig
    if (length(pos) >= 2L) {
      rel <- abs(diff(pos)) / pmax(abs(pos[-length(pos)]), abs(pos[-1L]), .Machine$double.eps)
      hit <- which(pos[-length(pos)] > 0 & pos[-1L] > 0 & rel <= alignment_gap)
      if (length(hit) > 0L) {
        degenerate_axes <- data.frame(
          axis1 = hit, axis2 = hit + 1L,
          eigenvalue1 = pos[hit], eigenvalue2 = pos[hit + 1L],
          relative_difference = rel[hit],
          stringsAsFactors = FALSE)
      }
    }
  }

  ## Residuals context: fitted values and residuals, once.
  resid_fit <- NULL
  resid_res <- NULL
  resid_pcoa_scores <- NULL
  if (context == "residuals") {
    if (cls == "EO_rda") {
      yt <- object$transformed_data
      resid_fit <- stats::fitted(object$fit)
      resid_res <- yt - resid_fit
    } else { ## EO_dbrda: residuals in principal-coordinate space
      if (isTRUE(object$fit$sqrt.dist)) {
        stop("Residual dbRDA bootstrap with sqrt.dist = TRUE is not implemented.", call. = FALSE)
      }
      pc <- ape::pcoa(dist0, correction = object$correction)
      if (object$correction == "none" && any(pc$values$Eigenvalues < -sqrt(.Machine$double.eps))) {
        stop("Residual dbRDA bootstrap requires Euclidean coordinates; imaginary axes cannot be resampled.",
             call. = FALSE)
      }
      ypc <- if (!is.null(pc$vectors.cor) &&
                 object$correction != "none") pc$vectors.cor else pc$vectors
      fml_env <- new.env(parent = parent.frame())
      fml_env[[".EO_Y"]] <- ypc
      fml <- eo_build_formula(terms, response = ".EO_Y")
      environment(fml) <- fml_env
      fitp <- vegan::rda(fml, data = data0)
      resid_fit <- stats::fitted(fitp)
      resid_res <- ypc - resid_fit
      resid_pcoa_scores <- ypc
    }
  }

  ## ---- bootstrap loop ----
  boot_eig <- matrix(NA_real_, nrow = B, ncol = n_ax)
  colnames(boot_eig) <- paste0("Axis", axes)
  boot_scores <- array(NA_real_, dim = c(B, n, n_ax))
  dimnames(boot_scores) <- list(NULL, site_names, paste0("Axis", axes))
  boot_stress <- rep(NA_real_, B)
  boot_converged <- rep(NA, B)
  proc_ss <- rep(NA_real_, B)
  proc_cor <- rep(NA_real_, B)
  flag_list <- vector("list", B)
  axis_audit <- vector("list", B)
  geometry_audit <- vector("list", B)
  idx_mat <- matrix(NA_integer_, nrow = B, ncol = n)
  sp_idx_mat <- if (context == "species") {
    matrix(NA_integer_, nrow = B, ncol = n_species)
  } else {
    NULL
  }
  B.failed <- 0L
  used <- 0L
  draw_indices <- vector("list", B)
  successful_indices <- vector("list", B)
  draw_warnings <- vector("list", B)
  audit <- data.frame(draw = seq_len(B), status = rep("failed", B),
    reason = rep("", B), n_rows = NA_integer_, n_distinct_sites = NA_integer_,
    converged = NA, successful_replica = NA_integer_, stringsAsFactors = FALSE)
  # Generate the sampling indices before stochastic refits. Null scenarios
  # retain their historical permutation mechanism and separate interpretation.
  if (context != "null") for (b in seq_len(B)) {
    draw_indices[[b]] <- if (!is.null(scheme)) eo_metric_boot_draw(scheme, n) else
      if (context == "species") sample.int(n_species, n_species, replace = TRUE) else
      if (context == "strata") unlist(lapply(levels(strata), function(lv) {
        j <- which(strata == lv); j[sample.int(length(j), length(j), replace = TRUE)]
      }), use.names = FALSE) else sample.int(n, n, replace = TRUE)
  }

  for (b in seq_len(B)) {
    ## Include data preparation in the failure audit, not only engine fitting.
    warn <- character()
    rep <- tryCatch(withCallingHandlers({
    x_new <- NULL
    data_new <- data0
    dist_new <- NULL
    ref_rows <- seq_len(n)
    idx <- seq_len(n)
    audit$n_rows[b] <- if (context %in% c("sites", "strata")) length(draw_indices[[b]]) else n
    audit$n_distinct_sites[b] <- if (context %in% c("sites", "strata")) length(unique(draw_indices[[b]])) else n
    if (context == "sites") {
      idx <- draw_indices[[b]]
      ref_rows <- idx
      if (!is.null(x0)) x_new <- x0[idx, , drop = FALSE]
      if (!is.null(data0)) {
        data_new <- data0[idx, , drop = FALSE]
      }
      if (is.null(x0) && !is.null(dist0)) dist_new <- eo_subset_dist(dist0, idx)
      if (!is.null(x0) && cls %in% c("EO_pcoa", "EO_dbrda") &&
          is.null(dist_new)) {
        dist_new <- vegan::vegdist(x_new, method = if (cls == "EO_pcoa") object$distance_method else object$distance)
      }
    } else if (context == "species") {
      jdx <- draw_indices[[b]]
      x_new <- x0[, jdx, drop = FALSE]
      if (cls %in% c("EO_pcoa", "EO_dbrda")) {
        dist_new <- vegan::vegdist(x_new, method = if (cls == "EO_pcoa") object$distance_method else object$distance)
      }
    } else if (context == "strata") {
      idx <- as.integer(draw_indices[[b]])
      ref_rows <- idx
      if (!is.null(x0)) x_new <- x0[idx, , drop = FALSE]
      if (!is.null(data0)) data_new <- data0[idx, , drop = FALSE]
      if (is.null(x0) && !is.null(dist0)) dist_new <- eo_subset_dist(dist0, idx)
      if (!is.null(x0) && cls %in% c("EO_pcoa", "EO_dbrda")) {
        dist_new <- vegan::vegdist(x_new, method = if (cls == "EO_pcoa") object$distance_method else object$distance)
      }
    } else if (context == "residuals") {
      idx <- draw_indices[[b]]
      if (cls == "EO_rda") {
        x_new <- resid_fit + resid_res[idx, , drop = FALSE]
        ## x_new is a transformed matrix, not counts: refit RDA on it
        ## directly by passing it as the transformed data.
        colnames(x_new) <- colnames(resid_fit)
      } else {
        y_star <- resid_fit + resid_res[idx, , drop = FALSE]
        dist_new <- stats::dist(y_star)
      }
    } else if (context == "null") {
      if (cls %in% c("EO_dbrda", "EO_rda", "EO_cca",
                     "EO_cca_nonlinear")) {
        perm <- sample.int(n)
        data_new <- data0[perm, , drop = FALSE]
        if (!is.null(x0)) x_new <- x0
        if (cls == "EO_dbrda" && !is.null(dist0)) dist_new <- dist0
      } else {
        x_new <- x0
        if (!is.null(x_new)) {
          for (j in seq_len(ncol(x_new))) {
            x_new[, j] <- sample(x_new[, j])
          }
        } else if (!is.null(dist0)) {
          ## Dissimilarity-only input: permute the distance matrix
          ## labels (equivalent to permuting site identities).
          perm <- sample.int(n)
          dist_new <- eo_subset_dist(dist0, perm)
          ref_rows <- perm
        }
        if (!is.null(x_new) && cls %in% c("EO_pcoa", "EO_dbrda")) {
          dist_new <- vegan::vegdist(x_new, method = if (cls == "EO_pcoa") object$distance_method else object$distance)
        }
      }
    }

    audit$n_rows[b] <- length(ref_rows)
    audit$n_distinct_sites[b] <- length(unique(ref_rows))
    if (!is.null(scheme) && cls != "EO_nmds") {
      eo_boot_design_refit(object, cls, idx)
    } else if (context == "residuals" && cls == "EO_rda") {
          ## Refit RDA on the bootstrapped transformed response.
          fml_env <- new.env(parent = parent.frame())
          fml_env[[".EO_Y"]] <- x_new
          fml <- eo_build_formula(terms, response = ".EO_Y")
          environment(fml) <- fml_env
          fit <- vegan::rda(fml, data = data_new)
          eig <- fit$CCA$eig
          if (is.null(eig)) eig <- numeric(0)
          sc <- if (length(eig) == 0L) {
            vegan::scores(fit, display = "sites", scaling = 1)
          } else {
            vegan::scores(fit, display = "sites", scaling = 1,
                          choices = seq_along(eig))
          }
          list(site_scores = as.matrix(sc), eigenvalues = as.numeric(eig),
               stress = NA_real_)
        } else {
          eo_refit(object, x_new = x_new, data_new = data_new,
                   dist_new = dist_new, nstarts = nstarts_refit)
        }
    }, warning = function(w) {
      warn <<- c(warn, conditionMessage(w)); invokeRestart("muffleWarning")
    }), error = function(e) { audit$reason[b] <<- conditionMessage(e); NULL })
    draw_warnings[b] <- list(warn)
    if (is.null(rep) || is.null(rep$site_scores) ||
        !all(is.finite(rep$site_scores))) {
      if (!nzchar(audit$reason[b])) audit$reason[b] <- "Invalid site scores"
      B.failed <- B.failed + 1L
      next
    }
    if (cls == "EO_nmds") {
      audit$converged[b] <- isTRUE(rep$converged)
      if (require_convergence && !isTRUE(rep$converged)) {
        audit$reason[b] <- "NMDS best solution not repeated"
        B.failed <- B.failed + 1L; next
      }
    }
    # Diagnose the unrotated scores, before legacy alignment can hide swaps.
    ad <- tryCatch(EO_axis_alignment(ref_scores, rep$site_scores, ref_rows, axes,
      reference_eigenvalues = if (spectral_alignment) ref_eig else NULL,
      replicate_eigenvalues = if (spectral_alignment) rep$eigenvalues else NULL,
      min_cor = alignment_min_cor, gap = alignment_gap), error=function(e) e)
    if (!inherits(ad,"error")) {
      axis_audit[[b]] <- cbind(draw=b, ad$correspondence)
      g <- ad$geometry
      geometry_audit[[b]] <- data.frame(draw=b, rank_reference=g$rank_reference,
        rank_replicate=g$rank_replicate, rank_changed=g$rank_changed,
        reference_columns=ad$reference_columns, replicate_columns=ad$replicate_columns,
        full_selected_rank=g$full_selected_rank, cross_rank=g$cross_rank,
        max_angle_deg=g$max_angle_deg, projection_distance=g$projection_distance,
        similarity=g$similarity, diagnostic_error="", stringsAsFactors=FALSE)
      geometry_audit[[b]]$angles_deg <- list(g$angles_deg)
    } else {
      geometry_audit[[b]] <- data.frame(draw=b, rank_reference=NA_integer_,
        rank_replicate=NA_integer_,rank_changed=NA,reference_columns=ncol(ref_scores),
        replicate_columns=ncol(rep$site_scores),full_selected_rank=NA,cross_rank=NA_integer_,
        max_angle_deg=NA_real_,projection_distance=NA_real_,similarity=NA_real_,
        diagnostic_error=conditionMessage(ad),stringsAsFactors=FALSE)
      geometry_audit[[b]]$angles_deg <- list(numeric(0))
    }
    al <- tryCatch(eo_align_procrustes(ref_scores, rep$site_scores, ref_rows, axes),
                   error = function(e) { audit$reason[b] <<- conditionMessage(e); NULL })
    if (is.null(al) || isTRUE(al$failed)) {
      if (!nzchar(audit$reason[b])) audit$reason[b] <- "Procrustes alignment failed"
      B.failed <- B.failed + 1L
      next
    }
    if (alignment_policy == "ordered_scores") {
      al$aligned <- if (!inherits(ad,"error")) ad$ordered_scores else
        matrix(NA_real_,nrow=length(ref_rows),ncol=n_ax)
      if (!inherits(ad,"error")) {
        m <- ad$correspondence[match(al$per_axis$axis,ad$correspondence$axis),,drop=FALSE]
        al$per_axis$flagged <- !m$ordered_eligible
        al$per_axis$swapped <- m$swapped
        al$per_axis$cor <- ifelse(m$ordered_eligible,abs(m$raw_cor),NA_real_)
        al$per_axis$abs_cor <- al$per_axis$cor
      } else {
        al$per_axis$flagged[] <- TRUE
        al$per_axis$cor[] <- al$per_axis$abs_cor[] <- NA_real_
      }
    }
    used <- used + 1L
    audit$status[b] <- if (any(!is.finite(al$aligned))) "partial" else
      if (cls == "EO_nmds" && !isTRUE(rep$converged)) "nonconverged" else "valid"
    audit$successful_replica[b] <- used
    successful_indices[[used]] <- idx
    if (context == "species") sp_idx_mat[used, ] <- jdx
    boot_eig[used, ] <- if (length(rep$eigenvalues) >= max(axes)) {
      rep$eigenvalues[axes]
    } else if (length(rep$eigenvalues) > 0L) {
      c(rep$eigenvalues, rep(NA_real_, max(axes) - length(rep$eigenvalues)))[axes]
    } else {
      rep(NA_real_, n_ax)
    }
    ## Collapse duplicate sites (sites/strata contexts): average the
    ## aligned scores of a site over its occurrences in the replicate.
    if (context %in% c("sites", "strata")) {
      for (s in seq_len(n)) {
        rows_s <- which(idx == s)
        if (length(rows_s) > 0L) {
          boot_scores[used, s, ] <- colMeans(
            al$aligned[rows_s, , drop = FALSE])
        }
      }
    } else {
      boot_scores[used, , ] <- al$aligned
    }
    if (cls == "EO_nmds") {
      boot_stress[used] <- rep$stress
      boot_converged[used] <- if (!is.null(rep$converged)) rep$converged else NA
    }
    proc_ss[used] <- al$ss
    proc_cor[used] <- al$correlation
    flag_list[[used]] <- cbind(replica = used, al$per_axis)
    if (length(idx) == n) idx_mat[used, ] <- idx
  }

  B.used <- used
  if (B.used == 0L) {
    stop(structure(list(message = paste0("All ", B,
      " bootstrap replicates failed; no intervals can be computed."), call = NULL,
      audit = audit, draw_indices = draw_indices, warnings = draw_warnings,
      axis_correspondence=do.call(rbind,axis_audit), subspace_diagnostics=do.call(rbind,geometry_audit)),
      class = c("EO_bootstrap_failure", "error", "condition")))
  }
  keep <- seq_len(B.used)
  boot_eig <- boot_eig[keep, , drop = FALSE]
  boot_scores <- boot_scores[keep, , , drop = FALSE]
  boot_stress <- if (cls == "EO_nmds") boot_stress[keep] else NULL
  boot_converged <- if (cls == "EO_nmds") boot_converged[keep] else NULL
  proc_ss <- proc_ss[keep]
  proc_cor <- proc_cor[keep]
  idx_mat <- idx_mat[keep, , drop = FALSE]
  successful_indices <- successful_indices[keep]
  if (!is.null(sp_idx_mat)) sp_idx_mat <- sp_idx_mat[keep, , drop = FALSE]
  alignment_flags <- do.call(rbind, flag_list[keep])
  rownames(alignment_flags) <- NULL

  ## ---- BCa jackknife (only when requested) ----
  bca_note <- NULL
  jack_eig <- NULL
  jack_scores <- NULL
  if (type == "bca") {
    if (context == "null") {
      bca_note <- "BCa not computed for context = \"null\": a null distribution has no bias correction to estimate."
    } else if (B.used < 99L) {
      bca_note <- paste0("BCa skipped: only ", B.used,
                         " successful replicates (< 99).")
    } else {
      n_units <- if (context == "species") n_species else n
      if (n_units > 150L) {
        bca_note <- paste0("BCa skipped: jackknife needs one refit per unit and n = ",
                           n_units, " exceeds the cap of 150; use type = \"percentile\".")
      } else {
        jack <- eo_boot_jackknife(object, context = context, axes = axes,
                                  ref_scores = ref_scores,
                                  nstarts = nstarts_refit,
                                  resid_fit = resid_fit,
                                  resid_res = resid_res,
                                  strata = strata)
        jack_eig <- jack$eig
        jack_scores <- jack$scores
        if (is.null(jack_eig)) {
          bca_note <- "BCa unavailable: more than 25% of the jackknife refits failed."
        }
      }
    }
  } else {
    bca_note <- "BCa not requested (type != \"bca\"); BCa columns are NA."
  }

  ## ---- intervals ----
  ci_eig <- NULL
  if (length(ref_eig) > 0L && max(axes) <= length(ref_eig)) {
    rows <- lapply(seq_along(axes), function(j) {
      ax <- axes[j]
      th <- ref_eig[ax]
      draws <- boot_eig[, j]
      jk <- if (!is.null(jack_eig)) jack_eig[j, ] else NULL
      ci <- eo_boot_ci_one(th, draws, jack = jk, level = level)
      row <- data.frame(
        axis = ax, estimate = th, boot_se = ci$se,
        n_used = sum(is.finite(draws)),
        lower = switch(type, percentile = ci$lower_percentile,
                       normal = ci$lower_normal, bca = ci$lower_bca,
                       basic = 2*th-ci$upper_percentile,
                       normal_bias_corrected = ci$lower_normal - ((if (any(is.finite(draws))) mean(draws[is.finite(draws)]) else NA_real_)-th)),
        upper = switch(type, percentile = ci$upper_percentile,
                       normal = ci$upper_normal, bca = ci$upper_bca,
                       basic = 2*th-ci$lower_percentile,
                       normal_bias_corrected = ci$upper_normal - ((if (any(is.finite(draws))) mean(draws[is.finite(draws)]) else NA_real_)-th)),
        lower_percentile = ci$lower_percentile,
        upper_percentile = ci$upper_percentile,
        lower_normal = ci$lower_normal,
        upper_normal = ci$upper_normal,
        lower_bca = ci$lower_bca,
        upper_bca = ci$upper_bca,
        stringsAsFactors = FALSE)
      if (context == "null") {
        row$p_null <- if (row$n_used > 0L)
          (1 + sum(draws[is.finite(draws)] >= th)) / (1 + row$n_used) else NA_real_
      }
      row
    })
    ci_eig <- do.call(rbind, rows)
    rownames(ci_eig) <- NULL
  } else {
    ci_eig <- data.frame(
      axis = integer(0), estimate = numeric(0), boot_se = numeric(0), n_used = integer(0),
      lower = numeric(0), upper = numeric(0),
      lower_percentile = numeric(0), upper_percentile = numeric(0),
      lower_normal = numeric(0), upper_normal = numeric(0),
      lower_bca = numeric(0), upper_bca = numeric(0))
  }

  ci_rows <- lapply(seq_len(n), function(s) {
    lapply(seq_along(axes), function(j) {
      ax <- axes[j]
      th <- ref_scores[s, ax]
      draws <- boot_scores[, s, j]
      n_used_s <- sum(is.finite(draws))
      jk <- if (!is.null(jack_scores)) jack_scores[s, j, ] else NULL
      ci <- if (n_used_s >= 10L) {
        eo_boot_ci_one(th, draws, jack = jk, level = level)
      } else {
        list(se = NA_real_, lower_percentile = NA_real_,
             upper_percentile = NA_real_, lower_normal = NA_real_,
             upper_normal = NA_real_, lower_bca = NA_real_,
             upper_bca = NA_real_, bca_ok = FALSE)
      }
      data.frame(
        site = site_names[s], axis = ax, estimate = th,
        boot_se = ci$se, n_used = n_used_s,
        lower = switch(type, percentile = ci$lower_percentile,
                       normal = ci$lower_normal, bca = ci$lower_bca,
                       basic = 2*th-ci$upper_percentile,
                       normal_bias_corrected = ci$lower_normal - ((if (any(is.finite(draws))) mean(draws[is.finite(draws)]) else NA_real_)-th)),
        upper = switch(type, percentile = ci$upper_percentile,
                       normal = ci$upper_normal, bca = ci$upper_bca,
                       basic = 2*th-ci$lower_percentile,
                       normal_bias_corrected = ci$upper_normal - ((if (any(is.finite(draws))) mean(draws[is.finite(draws)]) else NA_real_)-th)),
        lower_percentile = ci$lower_percentile,
        upper_percentile = ci$upper_percentile,
        lower_normal = ci$lower_normal,
        upper_normal = ci$upper_normal,
        lower_bca = ci$lower_bca,
        upper_bca = ci$upper_bca,
        stringsAsFactors = FALSE)
    })
  })
  ci_scores <- do.call(rbind, unlist(ci_rows, recursive = FALSE))
  rownames(ci_scores) <- NULL

  ## ---- NMDS stress distribution ----
  stress_distribution <- NULL
  if (cls == "EO_nmds") {
    st <- boot_stress[is.finite(boot_stress)]
    stress_distribution <- data.frame(
      n_replicates = length(st),
      stress_min = if (length(st)) min(st) else NA_real_,
      stress_q25 = if (length(st)) stats::quantile(st, 0.25, names = FALSE) else NA_real_,
      stress_median = if (length(st)) stats::median(st) else NA_real_,
      stress_q75 = if (length(st)) stats::quantile(st, 0.75, names = FALSE) else NA_real_,
      stress_max = if (length(st)) max(st) else NA_real_,
      n_converged = sum(boot_converged %in% TRUE),
      stringsAsFactors = FALSE)
  }

  procrustes <- data.frame(
    replica = seq_len(B.used),
    ss = proc_ss,
    correlation = proc_cor,
    n_axis_flagged = vapply(seq_len(B.used), function(b) {
      sum(alignment_flags$replica == b & alignment_flags$flagged)
    }, integer(1)),
    stringsAsFactors = FALSE)

  out <- list(
    method = paste0("bootstrap (", context, ") of ", cls),
    context = context,
    type = type,
    level = level,
    B = B,
    B.used = B.used,
    B.failed = B.failed,
    seed = seed,
    procrustes_contract = "symmetric_correlation_reference_centroid_v1",
    ci_eigenvalues = ci_eig,
    ci_scores = ci_scores,
    boot_eigenvalues = boot_eig,
    boot_scores = boot_scores,
    boot_stress = boot_stress,
    stress_distribution = stress_distribution,
    procrustes = procrustes,
    alignment_flags = alignment_flags,
    alignment_policy = alignment_policy,
    alignment_thresholds = list(min_cor=alignment_min_cor,gap=alignment_gap),
    axis_correspondence = do.call(rbind,axis_audit),
    subspace_diagnostics = do.call(rbind,geometry_audit),
    degenerate_axes = degenerate_axes,
    indices = if (context == "null") NULL else if (!is.null(scheme) &&
      scheme$type == "whole_cluster") successful_indices else idx_mat,
    design = design,
    sampling_scheme = if (is.null(scheme)) paste0("legacy_", context) else scheme$type,
    audit = audit, draw_indices = draw_indices, draw_warnings = draw_warnings,
    require_convergence = require_convergence,
    resampling_summary = eo_boot_sampling_summary(audit, level),
    cautions = c(if (type == "bca") "Incomplete deletion series and invalid adjusted probabilities yield missing BCa endpoints; site deletions can make site-score BCa unavailable.",
      "Intervals are conditional on successful refits and, for site scores, inclusion in the draw and reference alignment.",
      if (alignment_policy == "legacy") "Procrustes-aligned score intervals describe reference-oriented geometry, not individual spectral eigenvectors.",
      if (alignment_policy == "ordered_scores") "Score intervals condition additionally on unique ordered correspondence and spectral separation; eigenvalues retain the original accepted-refit denominator.",
      "Principal angles use matched sampled rows and do not establish population eigenspace coverage.",
      if (is.null(design)) "Legacy sampling context: independence and exchangeability are not established.",
      if (context == "null") "Legacy null scenario, not a certified hypothesis-specific permutation test; p_null is descriptive.",
      if (!is.null(scheme) && scheme$n_units < 10L) "Few independent sampling units; interval calibration may be poor."),
    species_indices = sp_idx_mat,
    bca_note = bca_note,
    call = call
  )
  class(out) <- "EO_bootstrap"
  out
}

#' Leave-one-unit-out jackknife refits for BCa acceleration
#'
#' One refit per site (or per species for `context = "species"`),
#' aligned to the reference by Procrustes. Returns the jackknife
#' eigenvalues (axes by units) and scores (sites by axes by units),
#' or `NULL` components when more than 25% of the refits fail.
#'
#' @param object The reference EcoOrd ordination object.
#' @param context Bootstrap context (only `"species"` changes the
#'   jackknife unit; `"null"` is not jackknifed by the caller).
#' @param axes Axes to align.
#' @param ref_scores Reference site scores.
#' @param nstarts Number of random starts for NMDS refits.
#' @param resid_fit, resid_res Fitted values and residuals for the
#'   residuals context (from `EO_bootstrap()`), or `NULL`.
#' @param strata Strata for the strata context (units are still sites;
#'   the stratum of a left-out site is simply absent from that refit).
#' @return A list with `eig` (matrix, axes by units) and `scores`
#'   (array, sites by axes by units).
#' @keywords internal
#' @noRd
eo_boot_jackknife <- function(object, context, axes, ref_scores,
                              nstarts, resid_fit = NULL, resid_res = NULL,
                              strata = NULL) {
  cls <- class(object)[1L]
  x0 <- object$x
  data0 <- if (cls %in% c("EO_dbrda", "EO_rda", "EO_cca",
                         "EO_cca_nonlinear")) object$data else NULL
  dist0 <- if (cls == "EO_pcoa") object$distance else
    if (cls == "EO_dbrda") object$Y else
    if (cls == "EO_nmds") object$dist else NULL
  n <- nrow(ref_scores)
  n_ax <- length(axes)
  if (context == "species") {
    units <- seq_len(ncol(x0))
    unit_is_species <- TRUE
  } else {
    units <- seq_len(n)
    unit_is_species <- FALSE
  }
  n_units <- length(units)
  jack_eig <- matrix(NA_real_, nrow = n_ax, ncol = n_units)
  jack_scores <- array(NA_real_, dim = c(n, n_ax, n_units))
  n_fail <- 0L
  for (u in seq_along(units)) {
    unit <- units[u]
    rep <- tryCatch(
      {
        if (unit_is_species) {
          x_new <- x0[, -unit, drop = FALSE]
          dist_new <- if (cls %in% c("EO_pcoa", "EO_dbrda")) {
            vegan::vegdist(x_new, method = if (cls == "EO_pcoa") object$distance_method else object$distance)
          } else {
            NULL
          }
          eo_refit(object, x_new = x_new, data_new = data0,
                   dist_new = dist_new, nstarts = nstarts)
        } else if (context == "residuals" && cls == "EO_rda") {
          keep <- setdiff(seq_len(n), unit)
          fml_env <- new.env(parent = parent.frame())
          fml_env[[".EO_Y"]] <- resid_fit[keep, , drop = FALSE] +
            resid_res[keep, , drop = FALSE]
          terms <- eo_rhs_terms(object$formula)
          fml <- eo_build_formula(terms, response = ".EO_Y")
          environment(fml) <- fml_env
          fit <- vegan::rda(fml, data = data0[keep, , drop = FALSE])
          eig <- fit$CCA$eig
          if (is.null(eig)) eig <- numeric(0)
          sc <- vegan::scores(fit, display = "sites", scaling = 1,
                              choices = seq_along(eig))
          list(site_scores = as.matrix(sc), eigenvalues = as.numeric(eig),
               stress = NA_real_)
        } else if (context == "residuals" && cls == "EO_dbrda") {
          keep <- setdiff(seq_len(n), unit)
          y_star <- resid_fit[keep, , drop = FALSE] +
            resid_res[keep, , drop = FALSE]
          eo_refit(object, data_new = data0[keep, , drop = FALSE],
                   dist_new = stats::dist(y_star), nstarts = nstarts)
        } else {
          keep <- setdiff(seq_len(n), unit)
          x_new <- if (!is.null(x0)) x0[keep, , drop = FALSE] else NULL
          data_new <- if (!is.null(data0)) data0[keep, , drop = FALSE] else NULL
          dist_new <- NULL
          if (is.null(x0) && !is.null(dist0)) {
            dist_new <- eo_subset_dist(dist0, keep)
          }
          if (!is.null(x_new) && cls %in% c("EO_pcoa", "EO_dbrda")) {
            dist_new <- vegan::vegdist(x_new, method = if (cls == "EO_pcoa") object$distance_method else object$distance)
          }
          eo_refit(object, x_new = x_new, data_new = data_new,
                   dist_new = dist_new, nstarts = nstarts)
        }
      },
      error = function(e) NULL)
    if (is.null(rep) || is.null(rep$site_scores) ||
        !all(is.finite(rep$site_scores))) {
      n_fail <- n_fail + 1L
      next
    }
    if (unit_is_species) {
      al <- eo_align_procrustes(ref_scores, rep$site_scores,
                                seq_len(n), axes)
      if (isTRUE(al$failed)) {
        n_fail <- n_fail + 1L
        next
      }
      jack_scores[, , u] <- al$aligned
    } else {
      keep <- setdiff(seq_len(n), unit)
      al <- eo_align_procrustes(ref_scores[keep, , drop = FALSE],
                                rep$site_scores, seq_len(n - 1L), axes)
      if (isTRUE(al$failed)) {
        n_fail <- n_fail + 1L
        next
      }
      jack_scores[keep, , u] <- al$aligned
    }
    if (length(rep$eigenvalues) >= max(axes)) {
      jack_eig[, u] <- rep$eigenvalues[axes]
    }
  }
  if (n_fail > 0.25 * n_units) {
    return(list(eig = NULL, scores = NULL))
  }
  list(eig = jack_eig, scores = jack_scores)
}

#' @rdname EO_bootstrap
#' @param x An object of class `"EO_bootstrap"`.
#' @param ... Ignored.
#' @export
print.EO_bootstrap <- function(x, ...) {
  cat("EcoOrd bootstrap (", x$context, "; ", x$method, ")\n", sep = "")
  cat("  Replicates: requested", x$B, "; used", x$B.used,
      "; failed", x$B.failed, "\n")
  if (!is.null(x$seed)) cat("  Seed:", x$seed, "\n")
  cat("  Interval type:", x$type, "; level:", x$level, "\n")
  if (nrow(x$ci_eigenvalues) > 0L) {
    cat("  Eigenvalue intervals (first axes):\n")
    print(x$ci_eigenvalues, row.names = FALSE)
  } else {
    cat("  No eigenvalues (NMDS); see $stress_distribution.\n")
  }
  if (!is.null(x$stress_distribution)) {
    cat("  Bootstrap stress: median",
        sprintf("%.4f", x$stress_distribution$stress_median),
        "; range",
        sprintf("%.4f-%.4f", x$stress_distribution$stress_min,
                x$stress_distribution$stress_max),
        "; converged", x$stress_distribution$n_converged, "of",
        x$stress_distribution$n_replicates, "\n")
  }
  cat(sprintf("  Procrustes: mean ss %.4f (range %.4f-%.4f); mean correlation %.4f\n",
              mean(x$procrustes$ss), min(x$procrustes$ss),
              max(x$procrustes$ss), mean(x$procrustes$correlation)))
  n_flag <- sum(x$alignment_flags$flagged)
  if (n_flag > 0L) {
    cat("  Alignment flags:", n_flag, "replicate-axis combinations with |cor| < 0.7\n")
  }
  if (!is.null(x$bca_note)) cat("  BCa note:", x$bca_note, "\n")
  invisible(x)
}

#' Stability of an ordination across bootstrap replicates
#'
#' @description
#' `EO_stability()` summarises, per axis, how stable an ordination is
#' across bootstrap replicates: the Procrustes sum of squares and the
#' correlation of the aligned scores with the reference solution, and
#' a flag for unstable axes. It takes either an `"EO_bootstrap"`
#' object (from `EO_bootstrap()`) or an ordination object, in which
#' case it runs `EO_bootstrap()` first with the arguments supplied in
#' `...`.
#'
#' @details
#' **Per-axis Procrustes.** For each replicate and each axis, the
#' one-dimensional Procrustes sum of squares between the aligned
#' bootstrap scores of that axis and the reference scores of the same
#' axis is computed in normalized form (one minus squared Pearson
#' correlation); it is invariant to units and is distinct from the raw
#' alignment sum of squares. The correlation reported is the
#' absolute Pearson correlation between the aligned bootstrap axis
#' and the reference axis, over the sites present in that replicate.
#'
#' **Unstable-axis criterion (documented).** An axis is flagged
#' unstable when its mean absolute correlation with the reference is
#' below `cor_threshold` (default 0.9) **or** its mean Procrustes sum
#' of squares exceeds `ss_threshold` (default 0.1). The thresholds
#' are arguments, not hidden constants; axes near the thresholds
#' should be interpreted with the full distribution (minimum and
#' maximum are reported), not only with the flag. A flagged axis is
#' reported, never hidden.
#'
#' **Limitations.** Stability is defined for the seven ordination
#' classes accepted by `EO_bootstrap()`; it works at least for PCoA
#' and NMDS, and for CA, DCA, dbRDA, RDA and CCA on the same footing (the
#' same aligned-score machinery). For NMDS, a high stress (above
#' about 0.2) makes the configuration itself unstable, so an
#' unstable flag there usually means the NMDS solution -- not only
#' the axis -- should be reconsidered (more dimensions, another
#' dissimilarity). For dbRDA, RDA, CCA and NCCA only the constrained
#' axes are assessed (unconstrained axes are not part of the fitted
#' model; the NCCA has no unconstrained axes at all).
#' For `context = "null"` the stability summary describes the null
#' distribution, not the stability of the observed ordination, and
#' the flags should not be read as instability of the data.
#'
#' @param object An `"EO_bootstrap"` object, or an ordination object
#'   of one of the classes accepted by `EO_bootstrap()`.
#' @param cor_threshold Mean absolute correlation below which an axis
#'   is flagged unstable (default 0.9).
#' @param ss_threshold Mean Procrustes sum of squares above which an
#'   axis is flagged unstable (default 0.1). Axes without usable
#' correlations are unassessable, not stable.
#' @param ... Arguments passed to `EO_bootstrap()` when `object` is
#'   an ordination object (e.g. `context`, `B`, `seed`).
#'
#' @return An object of class `"EO_stability"`, a list with:
#'   \describe{
#'     \item{`per_axis`}{Data frame with one row per axis: eigenvalue,
#'       mean/minimum/maximum Procrustes sum of squares, mean/minimum/
#'       maximum absolute correlation of the aligned scores, number of
#'       replicates in which the axis alignment was flagged, and
#'       `unstable` (logical).}
#'     \item{`overall`}{Data frame with the mean Procrustes sum of
#'       squares and correlation over all replicates and axes, and
#'       the number of unstable axes.}
#'     \item{`context`, `B.used`, `cor_threshold`, `ss_threshold`}{Settings used.}
#'     \item{`bootstrap`}{The `"EO_bootstrap"` object used.}
#'   }
#'
#' @examples
#' # Ecological example: stability of the PCoA of dune, sites bootstrap
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   st <- EO_stability(eo, context = "sites", B = 19, seed = 1)
#'   st
#'   st$per_axis
#' }
#'
#' # Agronomic example: stability of the NMDS of weed flora (DIC)
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' eo_weed <- EO_nmds(x_weed, distance = "bray", k = 2, nstarts = 5, seed = 1)
#' st_weed <- EO_stability(eo_weed, context = "sites", B = 19, seed = 1)
#' st_weed$per_axis
#'
#' # Diagnostic example: stability of the CA of the known gradient;
#' # the first axis should be stable (strong gradient)
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_ca(sim$x)
#' st_g <- EO_stability(eo_g, context = "sites", B = 19, seed = 1)
#' st_g$per_axis$unstable
#'
#' @export
EO_stability <- function(object, cor_threshold = 0.9, ss_threshold = 0.1,
                         ...) {
  call <- match.call()
  if (inherits(object, "EO_bootstrap")) {
    bt <- object
  } else {
    bt <- EO_bootstrap(object, ...)
  }
  if (length(cor_threshold) != 1L || is.na(cor_threshold) ||
      cor_threshold <= 0 || cor_threshold >= 1) {
    stop("`cor_threshold` must be between 0 and 1.", call. = FALSE)
  }
  if (length(ss_threshold) != 1L || is.na(ss_threshold) ||
      ss_threshold <= 0) {
    stop("`ss_threshold` must be positive.", call. = FALSE)
  }
  axes <- sort(unique(bt$ci_scores$axis))
  ref_eig <- NULL
  ## Eigenvalues of the reference, when available, for reporting.
  if (nrow(bt$ci_eigenvalues) > 0L) {
    ref_eig <- bt$ci_eigenvalues$estimate
    names(ref_eig) <- bt$ci_eigenvalues$axis
  }
  if (is.null(bt$procrustes_contract)) {
    warning("Historical bootstrap object: refit to obtain corrected alignment and correlation.", call. = FALSE)
  }
  n_rep <- bt$B.used
  rows <- lapply(axes, function(ax) {
    j <- which(axes == ax)
    cors <- rep(NA_real_, n_rep)
    sss <- rep(NA_real_, n_rep)
    for (b in seq_len(n_rep)) {
      ref <- bt$boot_scores[b, , j]
      ## Reference scores are recovered from ci_scores estimates.
      ref_scores_ax <- bt$ci_scores$estimate[
        bt$ci_scores$axis == ax]
      ok <- is.finite(ref) & is.finite(ref_scores_ax)
      if (sum(ok) >= 3L) {
        cors[b] <- abs(suppressWarnings(
          stats::cor(ref[ok], ref_scores_ax[ok])))
        # In one dimension symmetric Procrustes correlation is |Pearson r|.
        # The normalized residual is dimensionless, unlike the raw alignment SS.
        if (is.finite(cors[b])) sss[b] <- max(0, 1 - cors[b]^2)
      }
    }
    n_flag <- sum(bt$alignment_flags$axis == ax &
                    bt$alignment_flags$flagged, na.rm = TRUE)
    data.frame(
      axis = ax,
      eigenvalue = if (!is.null(ref_eig) &&
                       as.character(ax) %in% names(ref_eig)) {
        unname(ref_eig[as.character(ax)])
      } else {
        NA_real_
      },
      procrustes_ss_mean = mean(sss, na.rm = TRUE),
      procrustes_ss_min = suppressWarnings(min(sss, na.rm = TRUE)),
      procrustes_ss_max = suppressWarnings(max(sss, na.rm = TRUE)),
      cor_mean = mean(cors, na.rm = TRUE),
      cor_min = suppressWarnings(min(cors, na.rm = TRUE)),
      cor_max = suppressWarnings(max(cors, na.rm = TRUE)),
      n_replicates = sum(is.finite(cors)),
      n_axis_flagged = n_flag,
      unstable = if (!any(is.finite(cors))) NA else
        mean(cors, na.rm = TRUE) < cor_threshold ||
          mean(sss, na.rm = TRUE) > ss_threshold,
      stringsAsFactors = FALSE)
  })
  per_axis <- do.call(rbind, rows)
  per_axis$procrustes_ss_min[is.infinite(per_axis$procrustes_ss_min)] <- NA_real_
  per_axis$procrustes_ss_max[is.infinite(per_axis$procrustes_ss_max)] <- NA_real_
  per_axis$cor_min[is.infinite(per_axis$cor_min)] <- NA_real_
  per_axis$cor_max[is.infinite(per_axis$cor_max)] <- NA_real_
  per_axis$cor_mean[is.nan(per_axis$cor_mean)] <- NA_real_
  per_axis$procrustes_ss_mean[is.nan(per_axis$procrustes_ss_mean)] <- NA_real_
  rownames(per_axis) <- NULL
  overall <- data.frame(
    procrustes_ss_mean = mean(per_axis$procrustes_ss_mean, na.rm = TRUE),
    cor_mean = mean(per_axis$cor_mean, na.rm = TRUE),
    n_axes = nrow(per_axis),
    n_unstable = sum(per_axis$unstable, na.rm = TRUE),
    n_unassessable = sum(is.na(per_axis$unstable)),
    stringsAsFactors = FALSE)
  out <- list(
    per_axis = per_axis,
    overall = overall,
    context = bt$context,
    B.used = bt$B.used,
    cor_threshold = cor_threshold,
    ss_threshold = ss_threshold,
    bootstrap = bt,
    call = call
  )
  class(out) <- "EO_stability"
  out
}

#' @rdname EO_stability
#' @param x An object of class `"EO_stability"`.
#' @param ... Ignored.
#' @export
print.EO_stability <- function(x, ...) {
  cat("EcoOrd ordination stability (bootstrap context:", x$context,
      "; B.used:", x$B.used, ")\n")
  cat(sprintf("  Unstable axes: %d of %d (cor < %.2f or Procrustes ss > %.2f)\n",
              x$overall$n_unstable, x$overall$n_axes,
              x$cor_threshold, x$ss_threshold))
  if (!is.null(x$overall$n_unassessable))
    cat("  Unassessable axes:", x$overall$n_unassessable, "\n")
  print(x$per_axis, row.names = FALSE)
  invisible(x)
}

#' Distribution of NMDS stress over random starts
#'
#' @description
#' `EO_nmds_stress()` runs `vegan::monoMDS()` from `nstarts`
#' independent random starts at a fixed number of dimensions `k` and
#' returns the distribution of the stress: minimum, quartiles,
#' maximum and the number of converged starts. It is the standalone
#' version of the stress distribution already reported inside
#' `EO_nmds()` (`stress_table`, for k = 1, 2, 3) and inside
#' `EO_bootstrap()` for NMDS (`stress_distribution`, stress over
#' bootstrap replicates rather than over random starts).
#'
#' @details
#' A start counts as converged when `monoMDS()` terminates by a
#' stress criterion (`icause != 1`; `icause == 1` means the maximum
#' number of iterations was reached). The minimum stress over the
#' starts is the best solution found; when the minimum is reached by
#' only one start and the median is far above it, the solution is a
#' local optimum that other starts miss, and `k` or the dissimilarity
#' should be reconsidered. As a rule of thumb (Kruskal 1964), stress
#' below 0.05 is excellent, 0.05-0.10 good, 0.10-0.20 usable with
#' caution, and above 0.20 the configuration may be a poor
#' representation. The decision recorded here is: the stress
#' distribution over random starts is the primary evidence for the
#' NMDS solution at a given `k`; `EO_bootstrap()` adds the
#' distribution of the stress over bootstrap replicates, which
#' measures sampling uncertainty, not the multiplicity of local
#' optima -- the two distributions answer different questions and
#' are reported separately.
#'
#' @param d A `"dist"` object, a symmetric dissimilarity matrix, or a
#'   community matrix (sites x species). In the last case `distance`
#'   must be supplied.
#' @param k Number of dimensions.
#' @param nstarts Number of random starts.
#' @param seed Seed for the random number generator. If `NULL`, the
#'   global RNG state is used.
#' @param distance Dissimilarity method passed to `vegan::vegdist()`
#'   when `d` is a community matrix (e.g. `"bray"`).
#' @param ... Ignored.
#'
#' @return An object of class `"EO_nmds_stress"`, a list with:
#'   \describe{
#'     \item{`stresses`}{Numeric vector of stress per start (`NA`
#'       for starts that failed).}
#'     \item{`summary`}{Data frame with `k`, `nstarts`,
#'       `stress_min`, `stress_q25`, `stress_median`, `stress_q75`,
#'       `stress_max` and `n_converged`.}
#'     \item{`k`, `nstarts`, `seed`}{Settings used.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Kruskal JB (1964). Multidimensional scaling by optimizing goodness
#' of fit to a nonmetric hypothesis. *Psychometrika* 29: 1-27.
#' \doi{10.1007/BF02289565}
#'
#' @examples
#' # Ecological example: stress distribution of the dune NMDS, k = 2
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   st <- EO_nmds_stress(dune, distance = "bray", k = 2, nstarts = 10, seed = 1)
#'   st
#'   st$summary
#' }
#'
#' # Agronomic example: stress distribution of the weed flora (DIC)
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' st_weed <- EO_nmds_stress(x_weed, distance = "bray", k = 2,
#'                           nstarts = 10, seed = 1)
#' st_weed$summary
#'
#' # Diagnostic example: stress distribution along a known gradient;
#' # stress should be low at k = 2 for a one-dimensional gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' st_g <- EO_nmds_stress(sim$x, distance = "bray", k = 2,
#'                        nstarts = 10, seed = 1)
#' st_g$summary
#'
#' @export
EO_nmds_stress <- function(d, k = 2, nstarts = 20, seed = NULL,
                           distance = NULL, ...) {
  call <- match.call()
  d <- eo_as_dist(d, distance = distance, what = "d")
  n <- attr(d, "Size")
  k <- as.integer(k)
  if (length(k) != 1L || is.na(k) || k < 1L || k >= n) {
    stop("`k` must be an integer between 1 and ", n - 1L, ".", call. = FALSE)
  }
  nstarts <- as.integer(nstarts)
  if (length(nstarts) != 1L || is.na(nstarts) || nstarts < 1L) {
    stop("`nstarts` must be a positive integer.", call. = FALSE)
  }
  eo_set_seed(seed)
  stresses <- rep(NA_real_, nstarts)
  n_conv <- 0L
  for (i in seq_len(nstarts)) {
    m <- tryCatch(vegan::monoMDS(d, k = k), error = function(e) NULL)
    if (!is.null(m) && is.finite(m$stress)) {
      stresses[i] <- m$stress
      if (!is.null(m$icause) && m$icause != 1L) n_conv <- n_conv + 1L
    }
  }
  st <- stresses[is.finite(stresses)]
  summary <- data.frame(
    k = k,
    nstarts = nstarts,
    stress_min = if (length(st)) min(st) else NA_real_,
    stress_q25 = if (length(st)) stats::quantile(st, 0.25, names = FALSE) else NA_real_,
    stress_median = if (length(st)) stats::median(st) else NA_real_,
    stress_q75 = if (length(st)) stats::quantile(st, 0.75, names = FALSE) else NA_real_,
    stress_max = if (length(st)) max(st) else NA_real_,
    n_converged = n_conv,
    stringsAsFactors = FALSE)
  out <- list(
    stresses = stresses,
    summary = summary,
    k = k,
    nstarts = nstarts,
    seed = seed,
    call = call
  )
  class(out) <- "EO_nmds_stress"
  out
}

#' @rdname EO_nmds_stress
#' @param x An object of class `"EO_nmds_stress"`.
#' @param ... Ignored.
#' @export
print.EO_nmds_stress <- function(x, ...) {
  cat("EcoOrd NMDS stress distribution over random starts\n")
  cat("  Dimensions (k):", x$k, " Starts:", x$nstarts, "\n")
  print(x$summary, row.names = FALSE)
  invisible(x)
}
