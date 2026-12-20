#' Pre-flight diagnostic of a community matrix
#'
#' @description
#' `EO_preflight()` inspects a community matrix (sites x species) *before*
#' any ordination and reports the quantities that determine the choice of
#' method (Legendre & Legendre 2012, chapters 7 and 9): the proportion of
#' zeros, rare species, the length of the ecological gradient and the
#' semimetricity of the Bray-Curtis dissimilarity.
#'
#' @details
#' * **Zeros.** Community data usually contain many zeros. A high
#'   proportion of zeros is the double-zero problem (Legendre & Legendre
#'   2012, section 7.2): two sites sharing the absence of a species are
#'   not necessarily similar, so raw Euclidean distance may be misleading. Consider Hellinger
#'   transformation, Bray-Curtis or binary Jaccard according to the question.
#' * **Rare species.** A species is *rare* here if it occurs in fewer
#'   than 5\% of the sites. Rare species can dominate correspondence
#'   analysis axes; they are listed by name so the user can decide
#'   whether to downweight or remove them.
#' * **Gradient length.** The length of the first DCA axis, in standard
#'   deviation units, from `vegan::decorana()`. As a rule of thumb
#'   (Legendre & Legendre 2012, section 9.2): gradients shorter than
#'   about 3 SD are short (species respond approximately linearly);
#'   gradients longer than about 4 SD are long (unimodal responses,
#'   DCA is appropriate); 3-4 SD is intermediate. A long gradient is
#'   also the case for CCA (`EO_cca()`): when environmental variables
#'   are available to test, a constrained unimodal method may be considered; the gradient is not a proof of response shape.
#' * **Bray-Curtis semimetricity.** Bray-Curtis is semimetric, so a
#'   PCoA of it can produce negative eigenvalues (imaginary axes). The
#'   number of negative eigenvalues is reported; if positive, inspect distortion and consider a Lingoes correction.
#'
#' The textual recommendation is a heuristic guide, not a decision rule:
#' it combines gradient length, the proportion of zeros and the number
#' of negative eigenvalues. The user should also consider the research
#' question and the properties of the dissimilarity chosen.
#'
#' @param x A numeric matrix or data frame of counts or abundances
#'   (sites in rows, species in columns).
#'
#' @return An object of class `"EO_preflight"`, a list with:
#'   \describe{
#'     \item{`n_sites`, `n_species`}{Dimensions of `x`.}
#'     \item{`pct_zeros`}{Percentage of zero entries.}
#'     \item{`species_per_site`}{Named vector with the minimum, median
#'       and maximum number of species per site.}
#'     \item{`n_rare`, `rare_species`}{Number and names of rare species
#'       (occurring in fewer than 5\% of the sites).}
#'     \item{`gradient_length`}{Length of DCA axis 1 in standard
#'       deviation units (`NA` if `vegan::decorana()` fails).}
#'     \item{`n_negative_bray`}{Number of negative eigenvalues of the
#'       PCoA of the Bray-Curtis dissimilarity (`NA` if it fails).}
#'     \item{`n_empty_sites`, `n_empty_species`}{Number of sites and
#'       species with zero total abundance.}
#'     \item{`recommendation`}{Textual method recommendation.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' Hill MO, Gauch HG (1980). Detrended correspondence analysis: an
#' improved ordination technique. *Vegetatio* 42: 47-58.
#' \doi{10.1007/BF00048870}
#'
#' @examples
#' # Ecological example: dune meadow vegetation (vegan::dune)
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   EO_preflight(dune)
#' }
#'
#' # Agronomic example: weed flora under three management systems (DIC),
#' # simulated with a fixed seed
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' EO_preflight(x_weed)
#'
#' # Diagnostic example: community simulated along a known long gradient
#' # (0 to 10); the first DCA axis should be long (several SD) and the
#' # recommendation should point to DCA
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' pf <- EO_preflight(sim$x)
#' pf$gradient_length
#' pf$recommendation
#'
#' @export
EO_preflight <- function(x) {
  call <- match.call()
  x <- eo_validate_community(x, "x")
  n_sites <- nrow(x)
  n_species <- ncol(x)
  pct_zeros <- 100 * mean(x == 0)
  occ <- colSums(x > 0)
  spp_per_site <- rowSums(x > 0)
  species_per_site <- c(
    min = min(spp_per_site),
    median = stats::median(spp_per_site),
    max = max(spp_per_site)
  )
  rare <- occ < 0.05 * n_sites
  n_empty_sites <- sum(rowSums(x) == 0)
  n_empty_species <- sum(colSums(x) == 0)

  ## Gradient length: DCA axis 1 (range of rescaled site scores).
  gradient_length <- NA_real_
  dc <- tryCatch(
    vegan::decorana(x),
    error = function(e) NULL
  )
  if (!is.null(dc)) {
    rp <- matrix(dc$rproj, nrow = n_sites)
    gradient_length <- diff(range(rp[, 1L]))
  }

  ## Bray-Curtis semimetricity: negative eigenvalues of its PCoA.
  n_negative_bray <- NA_integer_
  pc <- tryCatch(
    ape::pcoa(vegan::vegdist(x, method = "bray")),
    error = function(e) NULL
  )
  if (!is.null(pc)) {
    n_negative_bray <- sum(pc$values$Eigenvalues < -sqrt(.Machine$double.eps))
  }

  ## Recommendation (heuristic; see Details).
  rec <- character(0)
  if (!is.na(gradient_length) && gradient_length >= 4) {
    rec <- c(rec, paste0(
      "Long gradient (DCA axis 1 = ", sprintf("%.2f", gradient_length),
      " SD): unimodal species responses may be plausible; ",
      "consider DCA (EO_dca) or CA (EO_ca) with attention to rare species, ",
      "and, when environmental variables are available to test, ",
      "consider CCA (EO_cca) with a justified permutation design."))
  } else if (!is.na(gradient_length) && gradient_length >= 3) {
    rec <- c(rec, paste0(
      "Intermediate gradient (DCA axis 1 = ", sprintf("%.2f", gradient_length),
      " SD): CA/DCA and PCoA/NMDS with Bray-Curtis are both defensible; ",
      "compare them and check the arch effect in CA."))
  } else if (!is.na(gradient_length)) {
    rec <- c(rec, paste0(
      "Short gradient (DCA axis 1 = ", sprintf("%.2f", gradient_length),
      " SD): linear responses may be plausible; ",
      "consider PCoA or NMDS (EO_pcoa, EO_nmds) and transformed RDA if predictors are available."))
  } else {
    rec <- c(rec, "Gradient length could not be estimated (DCA failed); check the data for empty sites or species.")
  }
  if (pct_zeros > 50) {
    rec <- c(rec, paste0(
      "Many zeros (", sprintf("%.1f%%", pct_zeros),
      "): the double-zero problem applies; consider Bray-Curtis, binary Jaccard or Hellinger followed by Euclidean distance; justify the geometry."))
  }
  if (!is.na(n_negative_bray) && n_negative_bray > 0L) {
    rec <- c(rec, paste0(
      "Bray-Curtis is semimetric here (", n_negative_bray,
      " negative eigenvalue(s) in its PCoA); inspect distortion and consider the Lingoes correction (EO_pcoa(correction = \"lingoes\"))."))
  }
  if (sum(rare) > 0L) {
    rec <- c(rec, paste0(
      sum(rare), " rare species (occurring in < 5% of sites) may dominate CA axes; ",
      "consider downweighting or removing them before CA/DCA."))
  }
  if (n_empty_sites > 0L || n_empty_species > 0L) {
    rec <- c(rec, paste0(
      "There are ", n_empty_sites, " empty site(s) and ", n_empty_species,
      " empty species; review their ecological meaning and explicitly decide how to handle them before ordination."))
  }

  out <- list(
    n_sites = n_sites,
    n_species = n_species,
    pct_zeros = pct_zeros,
    species_per_site = species_per_site,
    n_rare = sum(rare),
    rare_species = colnames(x)[rare],
    gradient_length = gradient_length,
    n_negative_bray = n_negative_bray,
    n_empty_sites = n_empty_sites,
    n_empty_species = n_empty_species,
    recommendation = paste(rec, collapse = " "),
    call = call
  )
  class(out) <- "EO_preflight"
  out
}

#' @rdname EO_preflight
#' @param x An object of class `"EO_preflight"`.
#' @param ... Ignored.
#' @export
print.EO_preflight <- function(x, ...) {
  cat("EcoOrd pre-flight diagnostic\n")
  cat("  Sites:", x$n_sites, "  Species:", x$n_species, "\n")
  cat(sprintf("  Zeros: %.1f%% of entries\n", x$pct_zeros))
  cat(sprintf("  Species per site: min %d, median %g, max %d\n",
              x$species_per_site[["min"]],
              x$species_per_site[["median"]],
              x$species_per_site[["max"]]))
  cat("  Rare species (< 5% of sites):", x$n_rare)
  if (x$n_rare > 0L && x$n_rare <= 10L) {
    cat(" (", paste(x$rare_species, collapse = ", "), ")", sep = "")
  } else if (x$n_rare > 10L) {
    cat(" (", paste(utils::head(x$rare_species, 10L), collapse = ", "), ", ...)", sep = "")
  }
  cat("\n")
  cat(sprintf("  DCA axis 1 length: %s SD\n",
              if (is.na(x$gradient_length)) "NA (DCA failed)"
              else sprintf("%.2f", x$gradient_length)))
  cat("  Negative eigenvalues (Bray-Curtis PCoA):",
      if (is.na(x$n_negative_bray)) "NA" else x$n_negative_bray, "\n")
  if (x$n_empty_sites > 0L || x$n_empty_species > 0L) {
    cat("  Empty sites:", x$n_empty_sites,
        " Empty species:", x$n_empty_species, "\n")
  }
  cat("\nRecommendation:\n  ",
      paste(strwrap(x$recommendation, width = 76, prefix = "  "),
            collapse = "\n"),
      "\n", sep = "")
  invisible(x)
}
