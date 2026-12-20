#' Principal coordinates analysis (PCoA)
#'
#' @description
#' `EO_pcoa()` runs a principal coordinates analysis (Gower 1966;
#' Legendre & Legendre 2012, section 9.3) on any dissimilarity matrix,
#' using `ape::pcoa()` as the engine, and adds what the engine does not
#' report: how many eigenvalues were negative before the correction, the
#' correction constant, and what the correction changed in the site
#' scores.
#'
#' @details
#' **Negative eigenvalues and corrections.** A dissimilarity that is not
#' Euclidean (e.g. Bray-Curtis, which is semimetric) produces negative
#' eigenvalues, i.e. imaginary axes. `ape::pcoa()` can correct them
#' (Lingoes 1971; Cailliez 1983). `EO_pcoa()` reports the corrected
#' eigenvalues (`Corr_eig` in the engine output) and the corrected site
#' scores (`vectors.cor`), and compares the corrected scores with the
#' uncorrected ones on the axes common to both runs: for each axis, the
#' maximum absolute difference after aligning signs, and the Procrustes
#' correlation between the two configurations
#' (`sqrt(1 - ss)` from symmetric `vegan::procrustes()`).
#'
#' Lingoes correction adds twice its reported constant to squared dissimilarities;
#' it preserves the eigenvectors and only rescales the axes, so the
#' absolute per-axis correlations between uncorrected and corrected
#' scores are 1 (up to numerical error; signs may flip) while the
#' Procrustes correlation is below 1, because the axes are rescaled by
#' different factors. Cailliez
#' correction adds a constant to the dissimilarities themselves and can
#' change the eigenvectors, so per-axis correlations can drop below 1.
#' **Cailliez is not recommended in a testing context** (Legendre & Anderson 1999): it can inflate type I error,
#' so choosing `correction = "cailliez"` raises a structured warning of
#' class `"EO_cailliez_warning"`.
#'
#' **Inertia.** Percentages of inertia are computed over the positive
#' eigenvalues only (negative eigenvalues carry no inertia in the
#' Euclidean representation). The denominator is stated in the object
#' (`inertia_base`) and in `EO_table()`. Negative rows have zero real-axis
#' percentage and no broken-stick benchmark. `geometry` records positive
#' inertia, absolute negative mass and its fraction of absolute inertia
#' before and after correction. `correction_applied` identifies what was
#' actually done. Corrected distances are checked against the requested
#' geometry; a failed correction raises an error. The engine tolerance
#' remains absolute, so very small distance units can affect axis detection.
#'
#' @param d A `"dist"` object, a symmetric dissimilarity matrix, or a
#'   community matrix (sites x species). In the last case `distance`
#'   must be supplied.
#' @param correction Correction for negative eigenvalues:
#'   `"none"` (default), `"lingoes"` or `"cailliez"`.
#' @param distance Dissimilarity method passed to `vegan::vegdist()`
#'   when `d` is a community matrix (e.g. `"bray"`, `"jaccard"`).
#'   Ignored (with a warning) when `d` is already a `"dist"` object.
#'
#' @return An object of class `"EO_pcoa"`, a list with:
#'   \describe{
#'     \item{`eigenvalues`}{Eigenvalues of the reported run (corrected
#'       eigenvalues when a correction was applied, otherwise the raw
#'       eigenvalues).}
#'     \item{`eigenvalues_uncorrected`}{Eigenvalues before any
#'       correction.}
#'     \item{`site_scores`}{Site scores (principal coordinates) of the
#'       reported run, one column per positive eigenvalue.}
#'     \item{`pct_inertia`, `cum_pct_inertia`}{Percentage of inertia
#'       (over positive eigenvalues) and cumulative percentage.}
#'     \item{`inertia_base`}{Denominator of the percentages (sum of the
#'       positive eigenvalues).}
#'     \item{`correction`}{Correction requested.}
#'     \item{`correction_constant`}{Additive constant of the correction
#'       (`NA` if none was requested, zero if not needed).}
#'     \item{`n_negative_before`}{Number of negative eigenvalues before
#'       the correction.}
#'     \item{`correction_effect`}{`NULL` when no correction was applied;
#'       otherwise a list with `per_axis` (data frame with the
#'       correlation and the maximum absolute score difference per axis,
#'       after sign alignment) and
#'       `procrustes_correlation` between the uncorrected and corrected
#'       configurations on their common axes.}
#'     \item{`distance`}{The `"dist"` object analysed.}
#'    \item{`x`}{The community matrix, when `d` was supplied as a
#'      community matrix with `distance`; `NULL` otherwise. Kept so
#'      `EO_bootstrap()` can resample species.}
#'    \item{`distance_method`}{The dissimilarity method used when `d`
#'      was a community matrix; `NULL` otherwise.}
#'     \item{`trace`, `trace_corrected`}{Trace of the double-centred
#'       matrix before and after correction.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Gower JC (1966). Some distance properties of latent root and vector
#' methods used in multivariate analysis. *Biometrika* 53: 325-338.
#' \doi{10.1093/biomet/53.3-4.325}
#'
#' Lingoes JC (1971). Some boundary conditions for a monotone analysis
#' of symmetric matrices. *Psychometrika* 36: 195-203.
#' \doi{10.1007/BF02291398}
#'
#' Cailliez F (1983). The analytical solution of the additive constant
#' problem. *Psychometrika* 48: 305-308.
#' \doi{10.1007/BF02294026}
#'
#' Legendre P, Anderson MJ (1999). Distance-based redundancy analysis:
#' testing multispecies responses in multifactorial ecological
#' experiments. *Ecological Monographs* 69: 1-24.
#' \doi{10.1890/0012-9615(1999)069[0001:DBRATM]2.0.CO;2}
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: dune meadow vegetation, Bray-Curtis, Lingoes
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   eo
#'   EO_table(eo)
#' }
#'
#' # Agronomic example: soil microbiota under three cropping systems
#' # (DBC), simulated with a fixed seed
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
#' eo_soil$correction_effect$procrustes_correlation
#'
#' # Diagnostic example: community simulated along a known gradient;
#' # the first PCoA axis should recover the gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_pcoa(sim$x, distance = "bray", correction = "none")
#' cor(eo_g$site_scores[, 1], sim$gradient)
#'
#' @export
EO_pcoa <- function(d, correction = c("none", "lingoes", "cailliez"),
                    distance = NULL) {
  call <- match.call()
  correction <- match.arg(correction)
  x_in <- if ((is.matrix(d) || is.data.frame(d)) && !is.null(distance)) {
    eo_validate_community(d, "d")
  } else {
    NULL
  }
  d <- eo_as_dist(d, distance = distance, what = "d")
  n <- attr(d, "Size")
  if (!any(as.numeric(d) > 0)) {
    stop("PCoA requires nonzero dissimilarities.", call. = FALSE)
  }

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

  pc0 <- ape::pcoa(d, correction = "none")
  eig0 <- pc0$values$Eigenvalues
  eps <- sqrt(.Machine$double.eps)
  n_negative <- sum(eig0 < -eps)
  neg_values <- eig0[eig0 < -eps]
  if (!any(eig0 > eps) || is.null(pc0$vectors) ||
      !all(is.finite(pc0$vectors))) {
    stop("No finite positive PCoA axes at the engine tolerance; check distance units.",
         call. = FALSE)
  }

  eigenvalues <- eig0
  site_scores <- pc0$vectors
  correction_constant <- NA_real_
  trace_corrected <- pc0$trace
  correction_effect <- NULL
  correction_applied <- "none"

  if (correction != "none" && n_negative > 0L) {
    pc <- ape::pcoa(d, correction = correction)
    ## Corrected eigenvalues and scores live in Corr_eig / vectors.cor.
    if (!is.null(pc$values$Corr_eig) && !is.null(pc$vectors.cor) &&
        all(is.finite(pc$vectors.cor)) &&
        all(is.finite(pc$values$Corr_eig)) &&
        !any(pc$values$Corr_eig < -eps)) {
      eigenvalues <- pc$values$Corr_eig
      trace_corrected <- pc$trace.cor
      scores_cor <- pc$vectors.cor
      # Recover the constant from the spectrum or full corrected geometry,
      # not from the rounded text of the engine note.
      observed <- as.numeric(d)
      corrected <- as.numeric(stats::dist(scores_cor))
      correction_constant <- if (correction == "lingoes") -min(eig0) else
        max(0, stats::median(corrected - observed))
      target <- if (correction == "lingoes") sqrt(observed^2 + 2 * correction_constant) else
        observed + correction_constant
      reconstruction_error <- max(abs(corrected - target))
      # ape truncates eigenvalues near sqrt(machine epsilon).
      if (!is.finite(reconstruction_error) ||
          reconstruction_error > 10 * sqrt(eps) + 1e-8 * max(target)) {
        stop("Corrected PCoA distances do not reconstruct the requested geometry.",
             call. = FALSE)
      }
      correction_applied <- correction
      ## Compare on the axes common to both runs, after sign alignment.
      k_common <- min(ncol(site_scores), ncol(scores_cor))
      before <- site_scores[, seq_len(k_common), drop = FALSE]
      after <- scores_cor[, seq_len(k_common), drop = FALSE]
      axis_cor <- rep(NA_real_, k_common)
      for (j in seq_len(k_common)) {
        r <- suppressWarnings(stats::cor(before[, j], after[, j]))
        axis_cor[j] <- r
        if (is.finite(r) && r < 0) after[, j] <- -after[, j]
      }
      max_abs_diff <- vapply(seq_len(k_common), function(j) {
        max(abs(before[, j] - after[, j]))
      }, numeric(1))
      correction_effect <- list(
        per_axis = data.frame(
          axis = seq_len(k_common),
          cor = axis_cor,
          max_abs_diff = max_abs_diff
        ),
        procrustes_correlation = eo_procrustes_cor(before, after),
        n_common_axes = k_common,
        reconstruction_max_abs_error = reconstruction_error
      )
      site_scores <- scores_cor
    } else {
      stop("The ", correction, " correction did not produce a valid Euclidean solution.",
           call. = FALSE)
    }
  } else if (correction != "none" && n_negative == 0L) {
    correction_constant <- 0
  }

  pos <- eigenvalues > eps
  inertia_base <- sum(eigenvalues[pos])
  pct <- rep(0, length(eigenvalues))
  pct[pos] <- 100 * eigenvalues[pos] / inertia_base
  out <- list(
    eigenvalues = eigenvalues,
    eigenvalues_uncorrected = eig0,
    site_scores = site_scores,
    pct_inertia = pct,
    cum_pct_inertia = cumsum(pct),
    inertia_base = inertia_base,
    correction = correction,
    correction_applied = correction_applied,
    correction_constant = correction_constant,
    geometry = list(before = eo_spectrum_geometry(eig0, eps),
                    after = eo_spectrum_geometry(eigenvalues, eps)),
    n_negative_before = n_negative,
    negative_eigenvalues = neg_values,
    correction_effect = correction_effect,
    distance = d,
    x = x_in,
    distance_method = distance,
    trace = pc0$trace,
    trace_corrected = trace_corrected,
    call = call
  )
  class(out) <- "EO_pcoa"
  out
}

#' Parse the additive constant from an `ape::pcoa()` note
#'
#' Lingoes note: "Lingoes correction applied ... D' = -0.5*D^2 - <c1> ,
#' except diagonal elements". Cailliez note: "Cailliez correction applied
#' ... D' = -0.5*(D + <c2> )^2, except diagonal elements".
#'
#' @param note Character string from `ape::pcoa()`.
#' @param correction `"lingoes"` or `"cailliez"`.
#' @return Numeric constant, or `NA_real_` if it cannot be parsed.
#' @keywords internal
#' @noRd
eo_parse_correction_constant <- function(note, correction) {
  pat <- if (correction == "lingoes") {
    "-\\s*([0-9.eE+-]+)\\s*,"
  } else {
    "\\(D\\s*\\+\\s*([0-9.eE+-]+)\\s*\\)"
  }
  m <- regmatches(note, regexec(pat, note))[[1L]]
  if (length(m) >= 2L) suppressWarnings(as.numeric(m[2L])) else NA_real_
}

#' @rdname EO_pcoa
#' @param x An object of class `"EO_pcoa"`.
#' @param ... Ignored.
#' @export
print.EO_pcoa <- function(x, ...) {
  cat("EcoOrd principal coordinates analysis (PCoA)\n")
  cat("  Sites:", nrow(x$site_scores),
      " Axes kept:", ncol(x$site_scores), "\n")
  cat("  Requested correction:", x$correction)
  if (!is.null(x$correction_applied)) cat("; applied:", x$correction_applied)
  if (!is.na(x$correction_constant)) {
    cat(sprintf(" (constant %.4g)", x$correction_constant))
  }
  cat("\n")
  cat("  Negative eigenvalues before correction:", x$n_negative_before, "\n")
  k <- min(4L, length(x$eigenvalues))
  cat("  Eigenvalues (first", k, "):",
      paste(sprintf("%.4f", x$eigenvalues[seq_len(k)]), collapse = ", "), "\n")
  cat(sprintf("  Inertia explained by axis 1: %.1f%%; axes 1-2: %.1f%%\n",
              x$pct_inertia[1L],
              sum(x$pct_inertia[seq_len(min(2L, length(x$pct_inertia)))])))
  if (!is.null(x$correction_effect)) {
    cat(sprintf("  Correction effect: Procrustes correlation %.4f; max |score change| %.4f\n",
                x$correction_effect$procrustes_correlation,
                max(x$correction_effect$per_axis$max_abs_diff)))
  }
  invisible(x)
}
