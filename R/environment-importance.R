#' Environmental geometry and term effects in constrained ordination
#'
#' @param object Fitted EO_rda, EO_dbrda or EO_cca object.
#' @param axes Unique positions in the positive constrained basis; NULL uses all.
#' @param permutations NULL reuses stored tests; otherwise a positive count or
#'   EO_permutation_plan explicitly requests a marginal test.
#' @param seed Optional seed for the new test.
#' @param adjust Adjustment for a newly requested marginal test family.
#' @param lang Language of cautions, en or pt.
#' @return List of associations, native coefficients, biplot and centroid scores,
#'   sequential and marginal term effects, VIF, geometry and cautions.
#' @details Correlations use the reconstructed engine constraint columns, not
#'   necessarily original variables. CCA uses row masses. LC correlations are
#'   structure coefficients and WA correlations are interset associations on
#'   the reconstructed columns. The squared LC correlation is an angular cos2,
#'   not the contribution of a predictor to response inertia. Relative squared
#'   correlations are descriptive shares across columns, including contrasts.
#'   Partial models additionally report correlations after projecting out
#'   conditions. Native regression, biplot and centroid scores use scaling 0.
#'   These may include factor contrasts and conditioning coefficients. Marginal
#'   effects are conditional drop-one tests, not predictive permutation importance.
#'   No new inference is performed unless explicitly requested.
#' @examples
#' data(dune, package = "vegan")
#' data(dune.env, package = "vegan")
#' f <- EO_rda(dune, ~ A1 + Management, dune.env, permutations = 19, seed = 1)
#' EO_environment_importance(f, axes = 1)$associations
#' @export
EO_environment_importance <- function(object, axes = NULL, permutations = NULL,
                                      seed = NULL, adjust = c("holm", "BH", "BY", "none"),
                                      lang = c("en", "pt")) {
  lang <- match.arg(lang); adjust <- match.arg(adjust)
  tr <- function(en, pt) if (lang == "pt") pt else en
  if (!inherits(object, c("EO_rda", "EO_dbrda", "EO_cca")) || is.null(object$fit))
    stop(tr("A fitted linear constrained EcoOrd object is required.",
            "\u00c9 necess\u00e1rio um objeto EcoOrd restrito linear ajustado."), call. = FALSE)
  fit <- object$fit
  pos <- which(is.finite(object$eigenvalues_constrained) & object$eigenvalues_constrained > 0)
  if (!length(pos)) stop("No positive constrained axes.", call. = FALSE)
  if (is.null(axes)) axes <- seq_along(pos)
  if (!is.numeric(axes) || !length(axes) || any(!is.finite(axes)) ||
      any(axes != floor(axes) | axes < 1 | axes > length(pos)) || anyDuplicated(axes))
    stop("axes must be unique positions in the positive constrained basis.", call. = FALSE)
  lc <- as.matrix(vegan::scores(fit, display = "lc", choices = pos, scaling = 0))
  wa <- as.matrix(vegan::scores(fit, display = "wa", choices = pos, scaling = 0))
  ids <- rownames(lc)
  if (is.null(ids) || anyNA(ids) || anyDuplicated(ids) || !identical(ids, rownames(wa)) ||
      !identical(dim(lc), dim(wa)) || ncol(lc) != length(pos) ||
      any(!is.finite(lc)) || any(!is.finite(wa))) stop("Invalid LC/WA score identity or geometry.", call. = FALSE)
  mm <- stats::model.matrix(fit)
  partial <- !is.null(fit$pCCA)
  X <- if (is.list(mm)) mm$Constraints else mm
  Z <- if (is.list(mm)) mm$Conditions else NULL
  if (partial && is.null(Z)) stop("Partial model conditions could not be reconstructed.", call. = FALSE)
  check <- function(m) {
    m <- as.matrix(m)
    if (nrow(m) != length(ids) || !ncol(m) || any(!is.finite(m)) ||
        (!is.null(rownames(m)) && !identical(rownames(m), ids)) ||
        is.null(colnames(m)) || anyDuplicated(colnames(m)))
      stop("Engine design matrix does not correspond to the fitted sites.", call. = FALSE)
    m
  }
  X <- check(X)
  if (!is.null(Z)) Z <- check(Z)
  w <- if (inherits(object, "EO_cca")) as.numeric(object$row_weights) else rep(1, length(ids))
  if (length(w) != length(ids) || any(!is.finite(w) | w <= 0)) stop("Invalid site masses.", call. = FALSE)
  w <- w/sum(w)
  # Weighted, centered matrices in Euclidean coordinates. Correlations do
  # not depend on positive column scaling or the arbitrary plot constants.
  center <- function(m) {
    m <- sweep(m, 2, m[1L, ], `-`)
    sweep(sweep(m, 2, colSums(sweep(m, 1, w, `*`)), `-`), 1, sqrt(w), `*`)
  }
  xc <- center(X); uc <- center(lc); vc <- center(wa)
  a <- eo_environment_cor(xc, uc); b <- eo_environment_cor(xc, vc)
  ap <- bp <- matrix(NA_real_, nrow(a), ncol(a), dimnames = dimnames(a))
  if (!is.null(Z)) {
    q <- qr(center(Z)); residual <- function(m) qr.resid(q, m)
    ap <- eo_environment_cor(residual(xc), residual(uc), reference_x = xc, reference_y = uc)
    bp <- eo_environment_cor(residual(xc), residual(vc), reference_x = xc, reference_y = vc)
  }
  relative <- sweep(a^2, 2, colSums(a^2, na.rm = TRUE), `/`)
  relative[!is.finite(relative)] <- NA_real_
  association <- do.call(rbind, lapply(axes, function(k) data.frame(
    variable = colnames(X), axis = colnames(lc)[k], axis_index = k,
    lc_correlation = a[, k], wa_correlation = b[, k], lc_cos2 = a[, k]^2,
    relative_lc_squared = relative[, k], partial_lc_correlation = ap[, k],
    partial_wa_correlation = bp[, k], partial_lc_cos2 = ap[, k]^2,
    contribution_absolute = NA_real_, row.names = NULL, stringsAsFactors = FALSE)))
  # Keep native score labels separate: no matching of factor centroids to
  # contrasts and no relabelling of condition coefficients as constraints.
  native <- function(display) {
    m <- vegan::scores(fit, display = display, choices = pos[axes], scaling = 0)
    if (is.null(m) || !length(m)) return(data.frame(label=character(), axis=character(), score=numeric(), scaling=integer()))
    m <- as.matrix(m)
    if (ncol(m) != length(axes) || is.null(rownames(m)) || is.null(colnames(m)))
      stop("Unexpected native score dimensions.", call. = FALSE)
    do.call(rbind, lapply(seq_len(ncol(m)), function(k) data.frame(label=rownames(m),
      axis=colnames(m)[k], score=m[, k], scaling=0L, row.names=NULL)))
  }
  seqtab <- object$terms_table
  marg <- object$constrained_diagnostics$tests$marginal_terms
  source <- if (is.null(marg)) "not_requested" else "stored_diagnostics"
  plan <- object$constrained_diagnostics$permutation_plan
  if (!is.null(permutations)) {
    permutations <- eo_perm_input(permutations)
    if ((!is.null(object$permutation_plan) || !is.null(plan)) && !inherits(permutations, "EO_permutation_plan"))
      stop("Supply an explicit permutation plan for the additional marginal test.", call. = FALSE)
    arg <- eo_perm_arg(permutations, length(ids), ids)
    eo_set_seed(seed)
    tab <- stats::anova(fit, by = "margin", permutations = arg)
    marg <- eo_constrained_anova(tab, "marginal_terms", permutations, adjust)
    source <- "new_marginal_test"
    plan <- if (inherits(permutations, "EO_permutation_plan")) permutations else NULL
  }
  d <- eo_constrained_summary(object)
  total <- d$total_inertia
  con <- d$inertia$inertia[d$inertia$component == "constrained"]
  effects <- function(tab) {
    if (is.null(tab)) return(NULL)
    tab$share_total <- if (is.finite(total) && total > 0) tab$sumsq/total else rep(NA_real_, nrow(tab))
    tab$share_constrained <- if (is.finite(con) && con > 0) tab$sumsq/con else rep(NA_real_, nrow(tab))
    tab
  }
  list(associations=association, coefficients=native("reg"), biplot=native("bp"), centroids=native("cn"),
       sequential=effects(seqtab), marginal=effects(marg), vif=d$vif,
       geometry=list(axes=colnames(lc), selected=axes, weights=w, site_id=ids,
         design_columns=colnames(X), condition_columns=colnames(Z), partial=partial,
         native_scaling=0L, lc_correlation_gram=eo_environment_cor(uc, uc)), marginal_source=source, permutation_plan=plan,
       marginal_adjust=if(source == "new_marginal_test") adjust else object$constrained_diagnostics$adjust,
       seed=if(source == "new_marginal_test") seed else object$constrained_diagnostics$seed,
       cautions=c(tr("Squared correlations and relative shares describe geometry, not independent effects or inertia contributions. Factor contrasts depend on coding.",
                     "Correla\u00e7\u00f5es quadr\u00e1ticas e parcelas relativas descrevem geometria, n\u00e3o efeitos independentes nem contribui\u00e7\u00f5es de in\u00e9rcia. Contrastes dependem da codifica\u00e7\u00e3o."),
         tr("LC and WA correlations use reconstructed design columns; partial correlations additionally remove conditions. Native coefficients may include conditions.",
            "Correla\u00e7\u00f5es LC e WA usam colunas reconstru\u00eddas do modelo; correla\u00e7\u00f5es parciais removem adicionalmente as condi\u00e7\u00f5es. Coeficientes nativos podem incluir condi\u00e7\u00f5es."),
         tr("Sequential effects depend on order; marginal effects condition on other terms and may not add to the global effect. These are not out-of-sample permutation importance. Permutability must be justified.",
            "Efeitos sequenciais dependem da ordem; efeitos marginais condicionam nos demais termos e podem n\u00e3o somar o efeito global. N\u00e3o s\u00e3o import\u00e2ncia preditiva por permuta\u00e7\u00e3o. A permutabilidade precisa ser justificada.")), lang=lang)
}

# Input already centered and multiplied by sqrt(mass). A residual that is
# numerically zero relative to the original column is undefined, not zero.
eo_environment_cor <- function(x, y, reference_x = x, reference_y = y) {
  nx <- sqrt(colSums(x^2)); ny <- sqrt(colSums(y^2))
  nx[nx <= sqrt(.Machine$double.eps)*sqrt(colSums(reference_x^2))] <- NA_real_
  ny[ny <= sqrt(.Machine$double.eps)*sqrt(colSums(reference_y^2))] <- NA_real_
  a <- crossprod(x, y)/outer(nx, ny)
  a[is.finite(a)] <- pmax(-1, pmin(1, a[is.finite(a)]))
  a
}
