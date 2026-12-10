#' Consolidated interpretation table
#'
#' @description
#' `EO_table()` builds the consolidated interpretation table of an
#' ordination: eigenvalues, percentage of inertia, cumulative
#' percentage, expected percentage under the broken-stick model, and
#' whether each axis is retained by the broken-stick criterion and by
#' the Kaiser-Guttman criterion. For CA and DCA it can also return the
#' species contribution table; for NMDS it returns the stress-by-k
#' table.
#'
#' `EO_table()` is the accessible textual version of the `EO_plot()`
#' figures: every number a figure draws -- eigenvalues and percentages
#' of inertia (`EO_scree()`), stress (`EO_shepard()`), species
#' contributions (`EO_contrib_plot()`), axis percentages
#' (`EO_plot()`, `EO_biplot()`, `EO_plot_3d()`) -- appears in the
#' table, so the figures can be read without seeing them. The plot
#' functions point back to the table in their documentation, and their
#' alt text (see `EO_plot_alt_text()`) is built from the same numbers.
#'
#' @details
#' **Broken-stick.** The expected percentage of inertia for axis `k`
#' under the broken-stick null model (Frontier 1976; Legendre &
#' Legendre 2012, section 9.1) is 100 times (1/p) times the sum of
#' 1/i for i = k, ..., p, where `p` is the number of axes in the table.
#' An axis is retained when its observed percentage exceeds the
#' expected one. This is the textbook definition, used identically for
#' PCoA, CA and DCA; note that `ape::pcoa()` reports a different
#' internal variant in its `Broken_stick` column.
#'
#' **Kaiser-Guttman.** An axis is retained when its eigenvalue exceeds
#' the mean eigenvalue (total inertia divided by the number of axes).
#'
#' **PCoA percentages.** Percentages are computed over the positive
#' eigenvalues only; negative eigenvalues carry no inertia in the
#' Euclidean representation. The table includes all eigenvalues of the
#' reported run (corrected eigenvalues when a correction was applied),
#' so the percentages of the negative axes are negative and the
#' cumulative percentage is over the positive part only in the sense
#' that the denominator is the sum of the positive eigenvalues.
#'
#' @param object An ordination object of class `"EO_pcoa"`,
#'   `"EO_nmds"`, `"EO_ca"`, `"EO_dca"`, `"EO_dbrda"`, `"EO_rda"`,
#'   `"EO_cca"`, `"EO_cca_nonlinear"`, `"EO_cap"`, `"EO_varpart"`
#'   or `"EO_forward_sel"`. For `"EO_cap"` the table is the
#'   classification accuracy by `m`; for `"EO_varpart"` the
#'   fractions table; for `"EO_forward_sel"` the selection steps
#'   (for CCA, with the marginal and conditional eigenvalues of
#'   each step).
#' @param what What to tabulate: `"eigenvalues"` (default),
#'   `"species"` (species contributions; only for `"EO_ca"`,
#'   `"EO_dca"`, `"EO_rda"`, `"EO_cca"` and
#'   `"EO_cca_nonlinear"`) or `"optima"` (species optima and
#'   tolerances; only for `"EO_cca"`) or `"terms"` (selected
#'   nonlinear terms per species with adjusted R^2 before and
#'   after the interactions; only for `"EO_cca_nonlinear"`,
#'   the auditable equivalent of Table 6 of Zhou et al. 2023).
#' @param axes Axes included in the species table (default `1:2`).
#' @param ... Ignored.
#'
#' @return A data frame. For `what = "eigenvalues"`, one row per axis
#'   with `axis`, `eigenvalue`, `pct_inertia`, `cum_pct_inertia`,
#'   `broken_stick_pct`, `retained_broken_stick` and
#'   `retained_kaiser_guttman`. For `what = "species"`, one row per
#'   species and axis with `species`, `axis`, `ctr` (absolute
#'   contribution, proportion) and `cos2` (quality of representation).
#'   For `what = "optima"` (CCA only), the `EO_cca_species()` table.
#'   For `what = "terms"` (NCCA only), one row per species with the
#'   selected terms, the number of terms, the adjusted R^2 before
#'   and after the interactions and the number of joins.
#'   For `"EO_nmds"`, the stress-by-k table (`k`, `nstarts`,
#'   `stress_min`, `stress_median`, `stress_max`, `n_converged`).
#'
#' @references
#' Frontier S (1976). Etude de la decroissance des valeurs propres dans
#' une analyse en composantes principales: comparaison avec le modele du
#' baton brise. *Journal of Experimental Marine Biology and Ecology*
#' 25: 67-75. \doi{10.1016/0022-0981(76)90076-9}
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: PCoA and CA of the dune meadow vegetation
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo_pcoa <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   EO_table(eo_pcoa)
#'   eo_ca <- EO_ca(dune)
#'   EO_table(eo_ca)
#'   EO_table(eo_ca, what = "species")
#' }
#'
#' # Agronomic example: NMDS stress table for the weed flora (DIC),
#' # simulated with a fixed seed
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' eo_nmds <- EO_nmds(x_weed, distance = "bray", k = 2, nstarts = 5, seed = 1)
#' EO_table(eo_nmds)
#'
#' # Diagnostic example: DCA table for the community simulated along a
#' # known gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_dca <- EO_dca(sim$x)
#' EO_table(eo_dca)
#'
#' @export
EO_table <- function(object, ...) {
  UseMethod("EO_table")
}

#' @rdname EO_table
#' @export
EO_table.default <- function(object, ...) {
  stop("No `EO_table()` method for objects of class ",
       paste(class(object), collapse = ", "), ".", call. = FALSE)
}

#' Build an eigenvalue table from eigenvalues and a total
#'
#' @param eigenvalues Numeric vector of eigenvalues.
#' @param total Total inertia (denominator of the percentages). If
#'   `NULL`, the sum of the positive eigenvalues is used.
#' @param axis_names Names of the axes.
#' @return Data frame with the eigenvalue table columns.
#' @keywords internal
#' @noRd
eo_eigen_table <- function(eigenvalues, total = NULL, axis_names = NULL) {
  eig <- as.numeric(eigenvalues)
  p <- length(eig)
  if (is.null(total)) total <- sum(eig[eig > 0])
  if (is.null(axis_names)) axis_names <- paste0("Axis", seq_len(p))
  pct <- 100 * eig / total
  bs <- 100 * eo_broken_stick(p)
  mean_eig <- total / p
  data.frame(
    axis = axis_names,
    eigenvalue = eig,
    pct_inertia = pct,
    cum_pct_inertia = cumsum(pct),
    broken_stick_pct = bs,
    retained_broken_stick = pct > bs,
    retained_kaiser_guttman = eig > mean_eig,
    stringsAsFactors = FALSE
  )
}

#' Species contribution table (long format)
#'
#' @param ctr Matrix of absolute contributions (species x axes).
#' @param cos2 Matrix of squared cosines (species x axes).
#' @param axes Axes to include.
#' @return Data frame with `species`, `axis`, `ctr`, `cos2`.
#' @keywords internal
#' @noRd
eo_species_table <- function(ctr, cos2, axes) {
  axes <- intersect(as.integer(axes), seq_len(ncol(ctr)))
  if (length(axes) == 0L) {
    stop("`axes` must include at least one valid axis.", call. = FALSE)
  }
  do.call(rbind, lapply(axes, function(k) {
    data.frame(
      species = rownames(ctr),
      axis = colnames(ctr)[k],
      ctr = ctr[, k],
      cos2 = cos2[, k],
      stringsAsFactors = FALSE,
      row.names = NULL
    )
  }))
}

#' @rdname EO_table
#' @export
EO_table.EO_pcoa <- function(object, what = c("eigenvalues", "species"),
                             axes = 1:2, ...) {
  what <- match.arg(what)
  if (what == "species") {
    stop("Species contributions are not available for PCoA; ",
         "use what = \"eigenvalues\".", call. = FALSE)
  }
  tab <- eo_eigen_table(object$eigenvalues,
                        total = object$inertia_base,
                        axis_names = paste0("PCoA", seq_along(object$eigenvalues)))
  attr(tab, "note") <- paste0(
    "Percentages over positive eigenvalues only (sum = ",
    sprintf("%.4f", object$inertia_base),
    "); correction: ", object$correction, ".")
  tab
}

#' @rdname EO_table
#' @export
EO_table.EO_ca <- function(object, what = c("eigenvalues", "species"),
                           axes = 1:2, ...) {
  what <- match.arg(what)
  if (what == "species") {
    return(eo_species_table(object$species_ctr, object$species_cos2, axes))
  }
  eo_eigen_table(object$eigenvalues,
                 total = object$total_inertia,
                 axis_names = paste0("CA", seq_along(object$eigenvalues)))
}

#' @rdname EO_table
#' @export
EO_table.EO_dca <- function(object, what = c("eigenvalues", "species"),
                            axes = 1:2, ...) {
  what <- match.arg(what)
  if (what == "species") {
    return(eo_species_table(object$species_ctr, object$species_cos2, axes))
  }
  eo_eigen_table(object$eigenvalues,
                 total = object$total_inertia,
                 axis_names = paste0("DCA", seq_along(object$eigenvalues)))
}

#' @rdname EO_table
#' @export
EO_table.EO_dbrda <- function(object, what = c("eigenvalues", "species"),
                              axes = 1:2, ...) {
  what <- match.arg(what)
  if (what == "species") {
    stop("Species contributions are not available for dbRDA; ",
         "use what = \"eigenvalues\".", call. = FALSE)
  }
  eig <- c(object$eigenvalues_constrained,
           object$eigenvalues_unconstrained)
  tab <- eo_eigen_table(eig, total = object$total_inertia,
                        axis_names = names(eig))
  attr(tab, "note") <- paste0(
    "Constrained axes first, then unconstrained axes; correction: ",
    object$correction, ".")
  tab
}

#' @rdname EO_table
#' @export
EO_table.EO_rda <- function(object, what = c("eigenvalues", "species"),
                            axes = 1:2, ...) {
  what <- match.arg(what)
  if (what == "species") {
    ## Descriptive contributions: scaling-1 species scores with the
    ## species weights of the (untransformed) community matrix.
    contrib <- eo_entity_contrib(object$species_scores1,
                                 colSums(object$x) / sum(object$x))
    return(eo_species_table(contrib$ctr, contrib$cos2, axes))
  }
  eig <- c(object$eigenvalues_constrained,
           object$eigenvalues_unconstrained)
  tab <- eo_eigen_table(eig, total = object$total_inertia,
                        axis_names = names(eig))
  attr(tab, "note") <- paste0("Transformation: ", object$transform, ".")
  tab
}

#' @rdname EO_table
#' @export
EO_table.EO_cca <- function(object, what = c("eigenvalues", "species", "optima"),
                            axes = 1:2, ...) {
  what <- match.arg(what)
  if (what == "species") {
    return(eo_species_table(object$species_ctr, object$species_cos2, axes))
  }
  if (what == "optima") {
    sp <- EO_cca_species(object)
    if (nrow(sp) == 0L) return(sp)
    keep <- paste0("CCA", intersect(as.integer(axes),
                                    seq_len(length(object$eigenvalues_constrained))))
    return(sp[sp$axis %in% keep, , drop = FALSE])
  }
  eig <- c(object$eigenvalues_constrained,
           object$eigenvalues_unconstrained)
  tab <- eo_eigen_table(eig, total = object$total_inertia,
                        axis_names = names(eig))
  attr(tab, "note") <- paste0(
    "Constrained (CCA) axes first, then unconstrained (CA) axes. ",
    "Total inertia ", sprintf("%.4f", object$total_inertia),
    "; conditional (partialled out) ", sprintf("%.4f", object$conditional_inertia),
    " (", sprintf("%.1f%%", 100 * object$conditional_share),
    "); constrained ", sprintf("%.4f", object$constrained_inertia),
    " (", sprintf("%.1f%%", 100 * object$constrained_share),
    "); residual ", sprintf("%.4f", object$residual_inertia), ".")
  tab
}

#' @rdname EO_table
#' @export
EO_table.EO_cca_nonlinear <- function(object,
                                      what = c("eigenvalues", "species",
                                               "terms"),
                                      axes = 1:2, ...) {
  what <- match.arg(what)
  if (what == "species") {
    return(eo_species_table(object$species_ctr, object$species_cos2, axes))
  }
  if (what == "terms") {
    return(object$terms_table)
  }
  tab <- eo_eigen_table(object$eigenvalues,
                        total = object$tot_variance,
                        axis_names = names(object$eigenvalues))
  perm_note <- if (!is.null(object$perm_test)) {
    paste0("Permutation test (eq. 14): F = ",
           sprintf("%.4f", object$perm_test$F), ", p = ",
           sprintf("%.4f", object$perm_test$p_value), " (",
           object$perm_test$nperm_done, " permutations). ")
  } else {
    "Permutation test (eq. 14) not run. "
  }
  attr(tab, "note") <- paste0(
    "Nonlinear CCA (Zhou et al. 2023). Total variance ",
    sprintf("%.4f", object$tot_variance), "; explained ",
    sprintf("%.4f", object$var_explained), " (",
    sprintf("%.1f%%", 100 * object$var_explained / object$tot_variance),
    "). ", perm_note,
    "Biplot strategy: ", object$biplot_strategy, ".")
  tab
}

#' @rdname EO_table
#' @export
EO_table.EO_cap <- function(object, what = c("eigenvalues", "species"),
                            axes = 1:2, ...) {
  object$accuracy_by_m
}

#' @rdname EO_table
#' @export
EO_table.EO_varpart <- function(object, what = c("eigenvalues", "species"),
                                axes = 1:2, ...) {
  object$fractions
}

#' @rdname EO_table
#' @export
EO_table.EO_forward_sel <- function(object,
                                    what = c("eigenvalues", "species"),
                                    axes = 1:2, ...) {
  object$steps
}

#' @rdname EO_table
#' @export
EO_table.EO_nmds <- function(object, what = c("eigenvalues", "species"),
                             axes = 1:2, ...) {
  what <- match.arg(what)
  if (what == "species") {
    stop("Species contributions are not available for NMDS; ",
         "the stress-by-k table is returned.", call. = FALSE)
  }
  object$stress_table
}
