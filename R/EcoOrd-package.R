#' EcoOrd: Ordination for Ecological Data
#'
#' @description
#' Unconstrained ordination of community (sites x species) data with an
#' emphasis on interpretation, diagnostics and auditable reporting.
#' EcoOrd orchestrates the established engines of \pkg{vegan} and
#' \pkg{ape} and adds a pre-flight diagnostic, a consolidated
#' interpretation table, and a report of the effect of corrections for
#' negative eigenvalues. Methods follow Legendre & Legendre (2012),
#' *Numerical Ecology*, 3rd ed., chapters 7 and 9.
#'
#' @section Functions (Phases 2-3):
#' \describe{
#'   \item{`EO_preflight()`}{Pre-flight diagnostic of a community matrix.}
#'   \item{`EO_pcoa()`}{Principal coordinates analysis.}
#'   \item{`EO_nmds()`}{Non-metric multidimensional scaling.}
#'   \item{`EO_ca()`}{Correspondence analysis.}
#'   \item{`EO_dca()`}{Detrended correspondence analysis.}
#'   \item{`EO_dbrda()`}{Distance-based redundancy analysis.}
#'   \item{`EO_cap()`}{Canonical analysis of principal coordinates
#'     (Anderson & Willis 2003).}
#'   \item{`EO_rda()`}{Redundancy analysis on transformed data.}
#'   \item{`EO_varpart()`}{Variation partitioning.}
#'   \item{`EO_test()`}{PERMANOVA, ANOSIM, Mantel and partial Mantel tests.}
#'   \item{`EO_envfit()`}{Environmental vectors and factors.}
#'   \item{`EO_forward_sel()`}{Forward selection (Blanchet double criterion).}
#'   \item{`EO_table()`}{Consolidated interpretation table.}
#' }
#'
#' @section Functions (Phase 7A/7B):
#' \describe{
#'   \item{`EO_cca()`}{Canonical correspondence analysis, linear and
#'     partial (ter Braak 1986; ter Braak & Verdonschot 1995).}
#'   \item{`EO_cca_species()`}{Species optima and tolerances of a CCA.}
#' }
#'
#' @section Functions (Phase 7C):
#' \describe{
#'   \item{`EO_cca_nonlinear()`}{Nonlinear canonical correspondence
#'     analysis (Zhou et al. 2023), with its own five-step engine.}
#'   \item{`EO_cca_compare()`}{Difference test between the nonlinear
#'     and the linear CCA (Zhou et al. 2023, eq. 15).}
#' }
#'
#' @references
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @keywords internal
"_PACKAGE"

## `.data` is used inside `ggplot2::aes()` throughout the graphics
## code; declaring it here keeps `R CMD check` from reporting it as
## an undefined global variable.
utils::globalVariables(".data")
