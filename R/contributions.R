#' Contributions and representation in ordination space
#'
#' @param object A fitted EcoOrd CA, DCA, PCoA, RDA, CCA, nonlinear CCA or dbRDA object.
#' @param entity Character string, sites or species.
#' @param axes Positive integer positions in the available real-axis basis;
#'   NULL returns every axis. The denominator is independent of this selection.
#' @param lang Language of the explanatory metadata, en or pt.
#' @return A long data frame with absolute inertia contribution, relative
#'   contribution (proportion), cos2, mass, coordinate, squared weighted
#'   coordinate and explicit basis labels. Undefined values are NA.
#' @details Constrained analyses use LC site scores and species scores in the
#'   fitted positive constrained subspace, not WA scores or total response
#'   distances. CA uses masses and principal coordinates. PCoA uses unit
#'   weights and positive coordinates. DCA uses centered scores and original
#'   abundance masses for descriptive summaries only, not inertia attribution.
#'   The absolute inertia contribution is NA for DCA. Relative contributions
#'   sum to one per nonzero axis. Cos2 is relative to the complete available
#'   real basis of this function, not a selected display or original distances
#'   in a non-Euclidean space. Tied axes are not uniquely identifiable.
#'   Nonlinear CCA uses the LC and species principal coordinates from the
#'   fitted SVD. For supplementary species in distance-based ordination see
#'   EO_species_projection(). Legacy contribution fields and tables are not changed.
#' @examples
#' data(dune, package = "vegan")
#' f <- EO_ca(dune)
#' head(EO_contributions(f, "species", axes = 1:2))
#' @export
EO_contributions <- function(object, entity = c("sites", "species"),
                             axes = NULL, lang = c("en", "pt")) {
  entity <- match.arg(entity)
  lang <- match.arg(lang)
  tr <- function(en, pt) if (lang == "pt") pt else en
  cls <- class(object)[1L]
  if (!cls %in% c("EO_ca", "EO_dca", "EO_pcoa", "EO_rda", "EO_cca", "EO_dbrda", "EO_cca_nonlinear"))
    stop(tr("No inertia contribution contract for this method in this version.",
            "M\u00e9todo sem contrato de contribui\u00e7\u00e3o de in\u00e9rcia nesta vers\u00e3o."), call. = FALSE)
  if (entity == "species" && cls %in% c("EO_pcoa", "EO_dbrda"))
    stop(tr("Species are not intrinsic to this distance decomposition.",
            "Esp\u00e9cies n\u00e3o s\u00e3o intr\u00ednsecas a esta decomposi\u00e7\u00e3o de dist\u00e2ncias."), call. = FALSE)
  descriptive <- cls == "EO_dca"
  eig <- NULL
  if (cls == "EO_ca") {
    eig <- object$eigenvalues
    z <- if (entity == "sites") object$site_scores1 else object$species_scores2
    w <- if (entity == "sites") object$row_weights else object$col_weights
    basis <- "chi_square_full"
  } else if (cls == "EO_cca_nonlinear") {
    eig <- object$eigenvalues
    z <- if (entity == "sites") object$lc_scores1 else object$species_scores2
    w <- if (entity == "sites") object$row_weights else object$col_weights
    basis <- "positive_nonlinear_fitted_space"
  } else if (descriptive) {
    z <- if (entity == "sites") object$site_scores else object$species_scores
    w <- if (entity == "sites") rowSums(object$x) else colSums(object$x)
    w <- w / sum(w)
    basis <- "dca_centered_available_scores"
  } else if (cls == "EO_pcoa") {
    eig <- object$eigenvalues[object$eigenvalues > sqrt(.Machine$double.eps)]
    z <- object$site_scores
    w <- rep(1, nrow(z))
    basis <- "positive_distance_space"
  } else {
    all_eig <- object$eigenvalues_constrained
    pos <- which(is.finite(all_eig) & all_eig > 0)
    if (!length(pos)) stop(tr("No positive constrained axes.", "Sem eixos restritos positivos."), call. = FALSE)
    eig <- all_eig[pos]
    if (is.null(object$fit)) stop("Stored vegan fit required; refit the object.", call. = FALSE)
    z <- vegan::scores(object$fit, display = if (entity == "sites") "lc" else "species",
                       choices = pos, scaling = 0)
    w <- if (cls == "EO_cca") {
      if (entity == "sites") object$row_weights else object$col_weights
    } else rep(1 / nrow(z), nrow(z))
    basis <- "positive_constrained_space"
  }
  if (is.null(z)) stop("Missing score matrix; refit the object.", call. = FALSE)
  z <- as.matrix(z)
  w <- as.numeric(w)
  if (!ncol(z) || !nrow(z) || length(w) != nrow(z) || any(!is.finite(z)) ||
      any(!is.finite(w)) || any(w <= 0))
    stop("Invalid score geometry or weights.", call. = FALSE)
  if (is.null(rownames(z)) || anyNA(rownames(z)) || anyDuplicated(rownames(z)) ||
      any(!nzchar(rownames(z)))) stop("Scores require unique entity identities.", call. = FALSE)
  if (descriptive) {
    z <- sweep(z, 2L, colSums(sweep(z, 1L, w, `*`)), `-`)
  } else {
    if (length(eig) != ncol(z) || any(!is.finite(eig)) || any(eig <= 0))
      stop("Positive eigenvalues and score axes do not correspond.", call. = FALSE)
    if (!is.null(names(eig)) && !is.null(colnames(z)) &&
        !identical(names(eig), colnames(z)))
      stop("Eigenvalue and score axis labels differ.", call. = FALSE)
    # Normalize weighted orthogonal scores to the eigenvalue units of the
    # engine. This removes arbitrary global plotting constants, not geometry.
    gram <- crossprod(sweep(z, 1L, sqrt(w), `*`))
    norms <- sqrt(diag(gram))
    if (any(!is.finite(norms)) || any(norms <= 0) ||
        max(abs(gram / outer(norms, norms) - diag(ncol(z)))) > 1e-6)
      stop("Scores are not weighted orthogonal; contribution contract unavailable.", call. = FALSE)
    z <- sweep(z, 2L, sqrt(eig) / norms, `*`)
  }
  ans <- eo_contribution_geometry(z, w, axes, eig, basis, entity)
  attr(ans, "method") <- cls
  attr(ans, "caution") <- tr(
    "Cos2 refers only to the complete available real basis, not necessarily the original response. Tied axes may rotate. Relative contributions are not predictor effects.",
    "Cos2 refere-se somente \u00e0 base real dispon\u00edvel completa, n\u00e3o necessariamente \u00e0 resposta original. Eixos empatados podem rotacionar. Contribui\u00e7\u00f5es relativas n\u00e3o s\u00e3o efeitos de preditores.")
  if (descriptive) attr(ans, "caution") <- c(attr(ans, "caution"), tr(
    "DCA uses original abundance masses and centered rescaled scores; these are descriptive, not inertia contributions.",
    "DCA usa massas originais de abund\u00e2ncia e escores centrados; as medidas s\u00e3o descritivas, n\u00e3o contribui\u00e7\u00f5es de in\u00e9rcia."))
  ans
}

# Internal numerical kernel. Select axes only after computing all denominators.
eo_contribution_geometry <- function(z, w, axes, eig, basis, entity) {
  z <- as.matrix(z)
  if (is.null(axes)) axes <- seq_len(ncol(z))
  if (!is.numeric(axes) || !length(axes) || any(!is.finite(axes)) ||
      any(axes != floor(axes)) || any(axes < 1 | axes > ncol(z)) || anyDuplicated(axes))
    stop("axes must be unique integer positions in the available basis.", call. = FALSE)
  a <- sweep(z^2, 1L, w, `*`)
  axis_total <- colSums(a)
  axis_total[axis_total == 0] <- NA_real_
  entity_total <- rowSums(z^2)
  entity_total[entity_total == 0] <- NA_real_
  relative <- sweep(a, 2L, axis_total, `/`)
  cos2 <- sweep(z^2, 1L, entity_total, `/`)
  labs <- colnames(z)
  if (is.null(labs)) labs <- paste0("Axis", seq_len(ncol(z)))
  do.call(rbind, lapply(axes, function(k) data.frame(
    entity = entity, id = rownames(z), axis = labs[k], axis_index = k,
    mass = w, coordinate = z[, k], weighted_square = a[, k],
    contribution_absolute = if (is.null(eig)) NA_real_ else a[, k],
    contribution_relative = relative[, k], cos2 = cos2[, k],
    axis_inertia = if (is.null(eig)) NA_real_ else eig[k],
    basis = basis, metric_kind = if (is.null(eig)) "descriptive" else "inertia",
    row.names = NULL, stringsAsFactors = FALSE)))
}
