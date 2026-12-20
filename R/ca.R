#' Correspondence analysis (CA)
#'
#' @description
#' `EO_ca()` runs an (unconstrained) correspondence analysis (Legendre
#' & Legendre 2012, section 9.2) via `vegan::cca()` without constraints,
#' and adds the interpretation quantities that the engine leaves
#' dispersed: row and column weights, absolute and relative
#' contributions of sites and species per axis, quality of
#' representation (squared cosines), and the identification of high-contribution
#' species that dominate axes. The legacy rare_dominant field does not test rarity.
#'
#' @details
#' **Contributions.** With scaling-1 scores, the absolute contribution
#' of species `j` to axis `k` is `w[j] * u[j, k]^2 / sum_j(w[j] *
#' u[j, k]^2)`, where `w` are the column weights (column sums divided
#' by the grand total) and `u` the species scores; the same formula with
#' row weights and site scores gives the site contributions. The
#' quality of representation (cos2) of entity `j` on axis `k` is
#' `u[j, k]^2 / sum_k(u[j, k]^2)` over all axes. Contributions are
#' proportions (they sum to 1 per axis); multiply by the eigenvalue for
#' the contribution to the axis inertia.
#'
#' **Rare species.** A classical problem of CA is that rare species can
#' dominate axes. `EO_ca()` flags, for each axis, the species whose
#' absolute contribution exceeds twice the mean contribution on that
#' axis (`2 / n_species`).
#'
#' @param x A numeric matrix or data frame of counts or abundances
#'   (sites in rows, species in columns). Sites and species with zero
#'   total abundance are not allowed.
#' @param ... Further arguments passed to `vegan::cca()`.
#'
#' @return An object of class `"EO_ca"`, a list with:
#'   \describe{
#'     \item{`eigenvalues`}{Eigenvalues (inertia per axis).}
#'     \item{`total_inertia`}{Total inertia (chi-square divided by the
#'       grand total).}
#'     \item{`site_scores1`, `site_scores2`}{Site scores in scaling 1
#'       and scaling 2.}
#'     \item{`species_scores1`, `species_scores2`}{Species scores in
#'       scaling 1 and scaling 2.}
#'     \item{`row_weights`, `col_weights`}{Row and column weights
#'       (row/column sums divided by the grand total).}
#'     \item{`site_ctr`, `species_ctr`}{Absolute contributions
#'       (proportions) per axis.}
#'     \item{`site_cos2`, `species_cos2`}{Quality of representation
#'       (squared cosines) per axis.}
#'     \item{`rare_dominant`}{Named list, one entry per axis, with the
#'       names of the species whose contribution exceeds twice the mean
#'       contribution on that axis.}
#'     \item{`x`}{The community matrix analysed (kept so
#'       `EO_bootstrap()` can resample sites and species).}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: dune meadow vegetation
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_ca(dune)
#'   summary(eo)
#'   EO_table(eo)
#'   EO_table(eo, what = "species")
#' }
#'
#' # Agronomic example: weed flora under three management systems (DIC),
#' # simulated with a fixed seed
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' eo_weed <- EO_ca(x_weed)
#' eo_weed$rare_dominant[[1]]
#'
#' # Diagnostic example: community simulated along a known gradient;
#' # the first CA axis should recover the gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_ca(sim$x)
#' cor(eo_g$site_scores1[, 1], sim$gradient)
#'
#' @export
EO_ca <- function(x, ...) {
  call <- match.call()
  x <- eo_validate_community(x, "x")
  eo_check_no_empty(x)
  fit <- vegan::cca(x, ...)
  eig <- fit$CA$eig
  n_axes <- length(eig)
  axes <- seq_len(n_axes)
  site_scores1 <- vegan::scores(fit, display = "sites", scaling = 1,
                                choices = axes)
  site_scores2 <- vegan::scores(fit, display = "sites", scaling = 2,
                                choices = axes)
  species_scores1 <- vegan::scores(fit, display = "species", scaling = 1,
                                   choices = axes)
  species_scores2 <- vegan::scores(fit, display = "species", scaling = 2,
                                   choices = axes)
  row_weights <- fit$rowsum
  col_weights <- fit$colsum
  sp_contrib <- eo_entity_contrib(species_scores1, col_weights)
  si_contrib <- eo_entity_contrib(site_scores1, row_weights)
  mean_ctr <- 1 / ncol(x)
  rare_dominant <- lapply(axes, function(k) {
    colnames(x)[sp_contrib$ctr[, k] > 2 * mean_ctr]
  })
  names(rare_dominant) <- paste0("CA", axes)
  out <- list(
    eigenvalues = eig,
    total_inertia = fit$tot.chi,
    site_scores1 = site_scores1,
    site_scores2 = site_scores2,
    species_scores1 = species_scores1,
    species_scores2 = species_scores2,
    row_weights = row_weights,
    col_weights = col_weights,
    site_ctr = si_contrib$ctr,
    species_ctr = sp_contrib$ctr,
    site_cos2 = si_contrib$cos2,
    species_cos2 = sp_contrib$cos2,
    rare_dominant = rare_dominant,
    x = x,
    call = call
  )
  class(out) <- "EO_ca"
  out
}

#' @rdname EO_ca
#' @param object An object of class `"EO_ca"`.
#' @param ... Ignored.
#' @export
summary.EO_ca <- function(object, ...) {
  cat("EcoOrd correspondence analysis (CA)\n")
  cat("  Total inertia:", sprintf("%.4f", object$total_inertia), "\n")
  k <- min(4L, length(object$eigenvalues))
  cat("  Eigenvalues (first", k, "):",
      paste(sprintf("%.4f", object$eigenvalues[seq_len(k)]),
            collapse = ", "), "\n")
  pct <- 100 * object$eigenvalues / object$total_inertia
  cat(sprintf("  Inertia explained by axis 1: %.1f%%; axes 1-2: %.1f%%\n",
              pct[1L], sum(pct[seq_len(min(2L, length(pct)))])))
  for (j in seq_len(k)) {
    dom <- object$rare_dominant[[j]]
    if (length(dom) > 0L) {
      cat(sprintf("  Axis CA%d: high-contribution species (rarity not tested): %s\n",
                  j, paste(dom, collapse = ", ")))
    } else {
      cat(sprintf("  Axis CA%d: no species above 2x the mean contribution\n", j))
    }
  }
  invisible(object)
}

#' @rdname EO_ca
#' @param x An object of class `"EO_ca"`.
#' @export
print.EO_ca <- function(x, ...) {
  summary.EO_ca(x, ...)
}
