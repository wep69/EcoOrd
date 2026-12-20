#' Detrended correspondence analysis (DCA)
#'
#' @description
#' `EO_dca()` runs a detrended correspondence analysis (Hill & Gauch
#' 1980; Legendre & Legendre 2012, section 9.2) via
#' `vegan::decorana()`, and reports axis lengths (in standard deviation
#' units), eigenvalues, site and species scores and the number of
#' segments used for detrending.
#'
#' @details
#' **The detrending controversy.** Detrending by segments removes the
#' arch effect of CA, but the procedure is controversial and sensitive
#' to its parameters: different numbers of segments or rescaling
#' choices can change the solution, and detrending can distort the
#' distances between sites. For this reason `EO_dca()` exposes the
#' main parameters (`segments`, `rescaling`, `iweigh`) instead of
#' hiding them, and the user is encouraged to check the sensitivity of
#' the axis lengths and eigenvalues to them. DCA should be used when
#' the gradient is long (see `EO_preflight()`), not by default.
#'
#' Axis lengths are the ranges of the site scores
#' (`decorana()$rproj`) per axis, in approximate SD units only after rescaling and detrending. Species
#' contributions for DCA are computed with the same weighted
#' sum-of-squares formula as in `EO_ca()`, but because DCA scores are
#' rescaled, they are descriptive, not CA contributions; see
#' `EO_table()` with `what = "species"`.
#'
#' @param x A numeric matrix or data frame of counts or abundances
#'   (sites in rows, species in columns). Sites and species with zero
#'   total abundance are not allowed.
#' @param segments Number of segments used for detrending (argument
#'   `mk` of `vegan::decorana()`).
#' @param rescaling Number of rescaling iterations (argument `iresc` of
#'   `vegan::decorana()`); 0 means no rescaling.
#' @param iweigh Downweighting of rare species (argument `iweigh` of
#'   `vegan::decorana()`); 0 means no downweighting, 1 downweights
#'   species rarer than `freq = 1 / 5` of the commonest.
#' @param ... Further arguments passed to `vegan::decorana()`
#'   (e.g. `ira`, `short`).
#'
#' @return An object of class `"EO_dca"`, a list with:
#'   \describe{
#'     \item{`eigenvalues`}{Eigenvalues (decorana values).}
#'     \item{`additive_eigenvalues`, `axiswise_eigenvalues`}{Engine-derived
#'       additive and non-additive axiswise eigenvalues.}
#'     \item{`rescaling`, `detrended`}{Recorded rescaling and detrending.}
#'     \item{`axis_lengths`}{Ranges of scores; approximate SD units only
#'       for a detrended, rescaled fit.}
#'     \item{`site_scores`}{Site scores (rescaled).}
#'     \item{`species_scores`}{Species scores.}
#'     \item{`total_inertia`}{Total inertia (scaled chi-square).}
#'     \item{`n_segments`}{Number of segments used for detrending.}
#'     \item{`species_ctr`, `species_cos2`}{Descriptive species
#'       contributions and quality of representation (see Details).}
#'     \item{`site_ctr`, `site_cos2`}{Descriptive site contributions
#'       and quality of representation.}
#'     \item{`x`}{The community matrix analysed (kept so
#'       `EO_bootstrap()` can resample sites and species).}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Hill MO, Gauch HG (1980). Detrended correspondence analysis: an
#' improved ordination technique. *Vegetatio* 42: 47-58.
#' \doi{10.1007/BF00048870}
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: dune meadow vegetation (gradient ~3.7 SD)
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_dca(dune)
#'   eo
#'   EO_table(eo)
#' }
#'
#' # Agronomic example: soil microbiota under three cropping systems
#' # (DBC), simulated with a fixed seed
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' eo_soil <- EO_dca(x_soil)
#' eo_soil$axis_lengths
#'
#' # Diagnostic example: community simulated along a known long gradient
#' # (0 to 10); the first DCA axis should be long (several SD) and
#' # should recover the gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_dca(sim$x)
#' eo_g$axis_lengths[1]
#' cor(eo_g$site_scores[, 1], sim$gradient)
#'
#' @export
EO_dca <- function(x, segments = 26, rescaling = 4, iweigh = 0, ...) {
  call <- match.call()
  x <- eo_validate_community(x, "x")
  eo_check_no_empty(x)
  segments <- as.integer(segments)
  if (length(segments) != 1L || is.na(segments) || segments < 1L) {
    stop("`segments` must be a positive integer.", call. = FALSE)
  }
  rescaling <- as.integer(rescaling)
  if (length(rescaling) != 1L || is.na(rescaling) || rescaling < 0L) {
    stop("`rescaling` must be a non-negative integer.", call. = FALSE)
  }
  iweigh <- as.integer(iweigh)
  if (length(iweigh) != 1L || is.na(iweigh) || !iweigh %in% c(0L, 1L)) {
    stop("`iweigh` must be 0 or 1.", call. = FALSE)
  }
  fit <- vegan::decorana(x, iweigh = iweigh, iresc = rescaling,
                         mk = segments, ...)
  n_sites <- nrow(x)
  site_scores <- matrix(fit$rproj, nrow = n_sites)
  colnames(site_scores) <- names(fit$evals)
  rownames(site_scores) <- rownames(x)
  species_scores <- fit$cproj
  colnames(species_scores) <- names(fit$evals)
  axis_lengths <- apply(site_scores, 2L, function(z) diff(range(z)))
  row_weights <- rowSums(x) / sum(x)
  col_weights <- colSums(x) / sum(x)
  sp_contrib <- eo_entity_contrib(species_scores, col_weights)
  si_contrib <- eo_entity_contrib(site_scores, row_weights)
  out <- list(
    eigenvalues = fit$evals, # legacy decorana values
    additive_eigenvalues = as.numeric(vegan::eigenvals(fit, kind = "additive")),
    axiswise_eigenvalues = as.numeric(vegan::eigenvals(fit, kind = "axiswise")),
    rescaling = rescaling,
    detrended = isTRUE(is.null(list(...)$ira) || list(...)$ira == 0),
    axis_lengths = axis_lengths,
    site_scores = site_scores,
    species_scores = species_scores,
    total_inertia = fit$totchi,
    n_segments = fit$mk,
    species_ctr = sp_contrib$ctr,
    species_cos2 = sp_contrib$cos2,
    site_ctr = si_contrib$ctr,
    site_cos2 = si_contrib$cos2,
    x = x,
    call = call
  )
  class(out) <- "EO_dca"
  out
}

#' @rdname EO_dca
#' @param x An object of class `"EO_dca"`.
#' @param ... Ignored.
#' @export
print.EO_dca <- function(x, ...) {
  cat("EcoOrd detrended correspondence analysis (DCA)\n")
  cat("  Segments:", x$n_segments,
      " Total inertia:", sprintf("%.4f", x$total_inertia), "\n")
  cat(if (isTRUE(x$detrended) && isTRUE(x$rescaling > 0)) "  Axis lengths (approximate SD):" else "  Axis lengths (score units):",
      paste(sprintf("%.2f", x$axis_lengths), collapse = ", "), "\n")
  cat("  Legacy decorana values:",
      paste(sprintf("%.4f", x$eigenvalues), collapse = ", "), "\n")
  invisible(x)
}
