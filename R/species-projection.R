#' Supplementary species associations in an ordination
#'
#' @param object Fitted EcoOrd PCoA, NMDS, dbRDA or group CAP object.
#' @param x Optional nonnegative site by species matrix with explicit unique
#'   site and species names. NULL uses the original stored community, if any.
#' @param axes Unique integer positions in the available real score basis.
#'   NULL uses all available axes. Selected and full-basis fits are separate.
#' @param min_prevalence Proportion in [0,1] below which species are flagged.
#'   No species are removed.
#' @param min_r2 Selected-basis R-squared threshold for a descriptive flag.
#' @param lang Language of cautions (en or pt).
#' @return List containing a long axis table, a species fit table, the site
#'   coordinates used, provenance, rank diagnostics and bilingual cautions.
#' @details Weighted centroids are unexpanded vegan wascores on the declared
#'   abundance matrix. Pearson correlations and intercept-containing OLS fits
#'   are descriptive, not tests or inertia contributions. The squared centroid
#'   directional share is measured about the unweighted site centroid using all
#'   available axes. It is not the R-squared or an intrinsic species cos2.
#'   dbRDA uses positive constrained LC principal coordinates, CAP uses stored
#'   discriminant coordinates, and PCoA/NMDS use stored site coordinates.
#'   Original abundances are used even if distances were transformed. Full-basis
#'   R-squared may be saturated; no predictive interpretation is warranted.
#' @examples
#' data(dune, package = "vegan")
#' f <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#' p <- EO_species_projection(f, axes = 1:2)
#' head(p$species)
#' @export
EO_species_projection <- function(object, x = NULL, axes = NULL,
                                  min_prevalence = 0.05, min_r2 = 0,
                                  lang = c("en", "pt")) {
  lang <- match.arg(lang)
  tr <- function(en, pt) if (lang == "pt") pt else en
  cls <- class(object)[1L]
  if (!cls %in% c("EO_pcoa", "EO_nmds", "EO_dbrda", "EO_cap"))
    stop("Unsupported supplementary species projection method.", call. = FALSE)
  for (v in list(min_prevalence, min_r2)) {
    if (!is.numeric(v) || length(v) != 1L || !is.finite(v) || v < 0 || v > 1)
      stop("Thresholds must be finite numbers in [0,1].", call. = FALSE)
  }
  source <- if (is.null(x)) "stored_original" else "user_supplied"
  if (is.null(x)) x <- if (cls == "EO_cap") object$pcoa$x else object$x
  if (is.null(x)) stop("No stored community; supply x with explicit site and species names.", call. = FALSE)
  if (is.null(rownames(x)) || is.null(colnames(x)))
    stop("x requires explicit site and species names.", call. = FALSE)
  # Unlike the community fitting contract, a single supplementary species is valid.
  x <- as.matrix(x)
  if (!is.numeric(x) || nrow(x) < 3L || ncol(x) < 1L || any(!is.finite(x)) || any(x < 0))
    stop("x must contain finite nonnegative abundances.", call. = FALSE)
  eo_validate_ids(rownames(x), "site names")
  eo_validate_ids(colnames(x), "species names")
  if (cls == "EO_dbrda") {
    a <- EO_contributions(object, "sites")
    ids <- a$id[a$axis_index == 1L]
    labs <- unique(a$axis)
    z <- matrix(a$coordinate, nrow = length(ids), dimnames = list(ids, labs))
    basis <- "positive_constrained_LC_principal"
  } else {
    z <- as.matrix(if (cls == "EO_cap") object$canonical_scores else object$site_scores)
    basis <- switch(cls, EO_pcoa = "positive_principal_coordinates",
                    EO_nmds = "stored_nonmetric_configuration", EO_cap = "stored_discriminant_coordinates")
  }
  if (!is.numeric(z) || nrow(z) < 3L || ncol(z) < 1L || any(!is.finite(z)) || is.null(rownames(z)))
    stop("Missing finite named site coordinates; refit the object.", call. = FALSE)
  eo_validate_ids(rownames(z), "score site names")
  if (!setequal(rownames(x), rownames(z))) stop("Site identities differ between x and scores.", call. = FALSE)
  reordered <- !identical(rownames(x), rownames(z))
  x <- x[rownames(z), , drop = FALSE]
  if (is.null(colnames(z))) colnames(z) <- paste0("Axis", seq_len(ncol(z)))
  eo_validate_ids(colnames(z), "score axis names")
  if (is.null(axes)) axes <- seq_len(ncol(z))
  if (!is.numeric(axes) || !length(axes) || any(!is.finite(axes)) ||
      any(axes != floor(axes)) || any(axes < 1 | axes > ncol(z)) || anyDuplicated(axes))
    stop("axes must be unique integer positions in the available basis.", call. = FALSE)
  n <- nrow(x); p <- ncol(x); k <- ncol(z)
  totals <- colSums(x)
  if (any(!is.finite(totals))) stop("Nonfinite species totals; rescale abundances.", call. = FALSE)
  prevalence <- colMeans(x > 0)
  nonempty <- totals > 0
  wa <- matrix(NA_real_, p, k, dimnames = list(colnames(x), colnames(z)))
  if (any(nonempty)) wa[nonempty, ] <- vegan::wascores(z, x[, nonempty, drop = FALSE], expand = FALSE)
  center <- colMeans(z)
  zc <- sweep(z, 2L, center, `-`)
  wc <- sweep(wa, 2L, center, `-`)
  den <- rowSums(wc^2)
  constant <- vapply(seq_len(p), function(j) all(x[, j] == x[1L, j]), logical(1L))
  den[!is.finite(den) | den == 0 | constant] <- NA_real_
  share <- sweep(wc^2, 1L, den, `/`)
  # Unit-norm centered columns make the QR rank decision insensitive to units.
  zn <- sqrt(colSums(zc^2))
  keep <- is.finite(zn) & zn > 0
  zs <- zc
  zs[, keep] <- sweep(zc[, keep, drop = FALSE], 2L, zn[keep], `/`)
  zs[, !keep] <- 0
  xc <- sweep(x, 2L, colMeans(x), `-`)
  xn <- sqrt(colSums(xc^2))
  variable <- !constant & is.finite(xn) & xn > 0
  ys <- xc[, variable, drop = FALSE]
  if (any(variable)) ys <- sweep(ys, 2L, xn[variable], `/`)
  r <- matrix(NA_real_, p, k, dimnames = dimnames(wa))
  if (any(variable) && any(keep)) {
    rr <- t(crossprod(zs[, keep, drop = FALSE], ys))
    rr[rr > 1] <- 1; rr[rr < -1] <- -1
    r[variable, keep] <- rr
  }
  fit <- function(index) {
    q <- qr(zs[, index, drop = FALSE], tol = 1e-7)
    rank <- q$rank
    r2 <- rep(NA_real_, p)
    if (any(variable)) {
      if (rank == 0L) r2[variable] <- 0 else {
        Q <- qr.Q(q)[, seq_len(rank), drop = FALSE]
        r2[variable] <- pmin(1, pmax(0, colSums(crossprod(Q, ys)^2)))
      }
    }
    df <- n - 1L - rank
    list(r2 = r2, adjusted = if (df > 0L) 1 - (1-r2)*(n-1)/df else rep(NA_real_, p),
         rank = rank, residual_df = df)
  }
  sel <- fit(axes); full <- fit(seq_len(k))
  species <- data.frame(id = colnames(x), total = totals, prevalence = prevalence,
    rare = prevalence < min_prevalence, constant = constant, absent = !nonempty,
    r2_selected = sel$r2, r2_full = full$r2, adj_r2_selected = sel$adjusted,
    adj_r2_full = full$adjusted, low_fit = ifelse(is.na(sel$r2), NA, sel$r2 < min_r2),
    row.names = NULL, stringsAsFactors = FALSE)
  axis <- do.call(rbind, lapply(axes, function(j) data.frame(id = colnames(x),
    axis = colnames(z)[j], axis_index = j, weighted_centroid = wa[, j],
    centered_centroid = wc[, j], centroid_directional_share = share[, j],
    correlation = r[, j], correlation_squared = r[, j]^2,
    metric_kind = "supplementary", row.names = NULL, stringsAsFactors = FALSE)))
  cautions <- c(tr("Supplementary associations are not inertia contributions or species-level treatment effects.",
                   "Associa\u00e7\u00f5es suplementares n\u00e3o s\u00e3o contribui\u00e7\u00f5es de in\u00e9rcia nem efeitos de tratamento por esp\u00e9cie."),
                tr("R-squared is in-sample OLS on the supplied abundance scale. Axis squared correlations need not add to joint R-squared.",
                   "R\u00b2 \u00e9 de regress\u00e3o na pr\u00f3pria amostra e na escala de abund\u00e2ncia fornecida. Correla\u00e7\u00f5es quadr\u00e1ticas por eixo n\u00e3o necessariamente somam o R\u00b2 conjunto."),
                tr("Centroid directional shares depend on score scaling and are not goodness of fit.",
                   "Fra\u00e7\u00f5es direcionais dos centroides dependem da escala dos escores e n\u00e3o medem qualidade de ajuste."),
                tr("No species removed; thresholds only flag rows. Stored abundance can differ from the scale used to calculate distances.",
                   "Nenhuma esp\u00e9cie removida; limites apenas sinalizam linhas. A abund\u00e2ncia armazenada pode diferir da escala usada nas dist\u00e2ncias."))
  if (full$residual_df <= 0L || sel$residual_df <= 0L) cautions <- c(cautions,
    tr("A score basis is saturated: R-squared can equal one by construction; adjusted R-squared is unavailable.",
       "Uma base de escores \u00e9 saturada: R\u00b2 pode ser um por constru\u00e7\u00e3o; R\u00b2 ajustado indispon\u00edvel."))
  if (cls == "EO_cap") cautions <- c(cautions, tr("CAP associations are conditional on the selected discriminant fit, not cross-validated.",
     "Associa\u00e7\u00f5es CAP s\u00e3o condicionadas ao ajuste discriminante selecionado, sem valida\u00e7\u00e3o cruzada."))
  structure(list(axis = axis, species = species, site_scores = z, axes = axes,
    basis = basis, source = source, reordered = reordered, method = cls,
    selected_rank = sel$rank, full_rank = full$rank, selected_residual_df = sel$residual_df,
    full_residual_df = full$residual_df, thresholds = c(prevalence = min_prevalence, r2 = min_r2),
    cautions = cautions, lang = lang), class = "EO_species_projection")
}
