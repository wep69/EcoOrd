#' Variation partitioning
#'
#' @description
#' `EO_varpart()` partitions the variation of a community matrix among
#' 2 to 4 explanatory tables via `vegan::varpart()`, and adds
#' permutation tests of the testable (pure) fractions, following
#' Peres-Neto et al. (2006): each pure fraction is tested by a partial
#' redundancy analysis of its table conditioned on all the other
#' tables. Shared fractions and the residual are not testable, and
#' this is stated, not hidden.
#'
#' @details
#' **Fractions.** For two tables, `[a]` is the pure fraction of the
#' first table, `[b]` the pure fraction of the second, `[c]` the
#' shared fraction and `[d]` the residual. With three or four tables
#' the letters follow `vegan::varpart()` (see its `indfract` table).
#' All fractions are reported as adjusted R-squared, as recommended
#' by Peres-Neto et al. (2006), because unadjusted R-squared is
#' biased when tables have different numbers of predictors; the
#' unadjusted values of the combined tables are also returned.
#'
#' **Tests.** A pure fraction `[a] = X1 | X2 (+ X3, X4)` is tested by
#' the partial RDA `Y ~ X1 + Condition(X2 + X3 + X4)` with a
#' permutation test of the model. The shared fractions cannot be
#' tested (there is no null model that isolates them), and neither
#' can the residual; their p-values are `NA` with `testable =
#' FALSE`. Every permutation p-value is reported with its Monte
#' Carlo standard error `sqrt(p * (1 - p) / nperm)`.
#'
#' **Response.** The partitioning is an RDA partitioning of the
#' matrix `Y` as supplied. To partition Hellinger-transformed data
#' (Legendre & Gallagher 2001), transform `Y` before calling
#' `EO_varpart()`; the transformation is recorded in the object
#' only as the user's responsibility (see `transform_note`).
#'
#' @param Y A numeric matrix or data frame of counts or abundances
#'   (sites in rows, species in columns).
#' @param ... Two to four right-hand-side-only formulas, one per
#'   explanatory table (e.g. `~ Management`, `~ A1`).
#' @param data A data frame of explanatory variables, with one row per
#'   site.
#' @param permutations Number of permutations for the tests of the
#'   pure fractions.
#' @param seed Seed for the random number generator (reproducibility
#'   of the permutation tests). If `NULL`, the global RNG state is
#'   used.
#'
#' @return An object of class `"EO_varpart"`, a list with:
#'   \describe{
#'     \item{`fractions`}{Data frame of the individual fractions
#'       (`vegan::varpart()` `indfract`): degrees of freedom,
#'       adjusted R-squared and whether the fraction is testable.}
#'     \item{`combined`}{Data frame of the combined tables
#'       (`vegan::varpart()` `fract`): degrees of freedom, R-squared,
#'       adjusted R-squared and testability.}
#'     \item{`tests`}{Data frame with one row per pure fraction:
#'       fraction label, degrees of freedom, F, permutation p-value,
#'       Monte Carlo standard error, number of permutations and
#'       `testable`. Shared fractions and the residual appear with
#'       `NA` statistics and `testable = FALSE`.}
#'     \item{`n_sets`, `set_names`}{Number of explanatory tables and
#'       their names (`X1`, `X2`, ...).}
#'     \item{`permutations`, `seed`}{Settings used.}
#'     \item{`transform_note`}{Character string stating that the
#'       partitioning is on `Y` as supplied.}
#'     \item{`fit`}{The fitted `vegan::varpart()` object.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Borcard D, Legendre P, Drapeau P (1992). Partialling out the
#' spatial component of ecological variation. *Ecology* 73: 1045-1055.
#' \doi{10.2307/1940179}
#'
#' Peres-Neto PR, Legendre P, Dray S, Borcard D (2006). Variation
#' partitioning of species data matrices: estimation and comparison of
#' fractions. *Ecology* 87: 2614-2625.
#' \doi{10.1890/0012-9658(2006)87[2614:VPOSDM]2.0.CO;2}
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: dune meadow vegetation, Management vs A1
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_varpart(dune, ~ Management, ~ A1, data = dune.env,
#'                     permutations = 99, seed = 1)
#'   eo
#'   eo$tests
#' }
#'
#' # Agronomic example: soil microbiota (DBC), cropping system vs
#' # block, simulated with a fixed seed
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' env_soil <- data.frame(
#'   System = factor(rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)),
#'   Block = factor(rep(1:4, 3)))
#' eo_soil <- EO_varpart(x_soil, ~ System, ~ Block, data = env_soil,
#'                        permutations = 99, seed = 1)
#' eo_soil$fractions
#'
#' # Diagnostic example: gradient vs Zone, simulated with known truth
#' # (the shared fraction dominates because Zone is defined by
#' # gradient terciles)
#' sim <- EcoOrd:::eo_sim_varpart(seed = 20261213)
#' eo_v <- EO_varpart(sim$x, ~ gradient, ~ Zone, data = sim$env,
#'                    permutations = 99, seed = 1)
#' eo_v$fractions
#' eo_v$tests
#'
#' @export
EO_varpart <- function(Y, ..., data, permutations = 999, seed = NULL) {
  call <- match.call()
  permutations <- eo_validate_permutations(permutations)
  Y <- eo_validate_community(Y, "Y")
  eo_check_no_empty(Y)
  formulas <- list(...)
  if (length(formulas) < 2L || length(formulas) > 4L) {
    stop("`EO_varpart()` requires 2 to 4 explanatory tables (formulas).",
         call. = FALSE)
  }
  term_list <- lapply(formulas, eo_rhs_terms)
  data <- eo_validate_env(data, nrow(Y), "data", rownames(Y))
  args <- c(list(Y = Y), formulas, list(data = data,
                                        permutations = permutations))
  fit <- do.call(vegan::varpart, args)
  ## vegan::varpart() names the adjusted-R2 column "Adj.R.squared"
  ## for two tables but "Adj.R.square" for three or four tables
  ## (and likewise "R.square" vs "R.squared"); normalise so the
  ## object always uses the same names.
  eo_normalise_varpart_names <- function(df) {
    names(df) <- sub("^Adj[.]R[.]square$", "Adj.R.squared", names(df))
    names(df) <- sub("^R[.]square$", "R.squared", names(df))
    df
  }
  fractions <- eo_normalise_varpart_names(fit$part$indfract)
  combined <- eo_normalise_varpart_names(fit$part$fract)
  ## Tests of the pure fractions: partial RDA of table i conditioned
  ## on all other tables. The pure fractions are the first
  ## `n_sets` rows of `indfract`, in table order.
  n_sets <- length(formulas)
  eo_set_seed(seed)
  tests <- do.call(rbind, lapply(seq_len(nrow(fractions)), function(i) {
    label <- rownames(fractions)[i]
    testable <- isTRUE(fractions$Testable[i])
    if (!testable || i > n_sets) {
      return(data.frame(
        fraction = label,
        df = fractions$Df[i],
        adj_r_squared = fractions$Adj.R.squared[i],
        F = NA_real_, p_value = NA_real_, mc_se = NA_real_,
        nperm = permutations, testable = FALSE,
        stringsAsFactors = FALSE
      ))
    }
    others <- unlist(term_list[-i])
    fml_env <- new.env(parent = parent.frame())
    fml_env[[".EO_Y"]] <- Y
    fml <- eo_build_formula(term_list[[i]], response = ".EO_Y",
                            condition = others)
    environment(fml) <- fml_env
    partial <- vegan::rda(fml, data = data)
    an <- stats::anova(partial, permutations = permutations)
    r <- eo_anova_row(an, "Model")
    data.frame(
      fraction = label,
      df = fractions$Df[i],
      adj_r_squared = fractions$Adj.R.squared[i],
      F = r$F, p_value = r$p,
      mc_se = eo_mc_se(r$p, permutations),
      nperm = permutations, testable = TRUE,
      stringsAsFactors = FALSE
    )
  }))
  rownames(tests) <- NULL
  out <- list(
    fractions = fractions,
    combined = combined,
    tests = tests,
    n_sets = n_sets,
    set_names = paste0("X", seq_len(n_sets)),
    permutations = permutations,
    seed = seed,
    transform_note = paste0(
      "Partitioning is an RDA partitioning of Y as supplied. ",
      "Transform Y beforehand (e.g. Hellinger) if required."),
    fit = fit,
    call = call
  )
  class(out) <- "EO_varpart"
  out
}

#' @rdname EO_varpart
#' @param x An object of class `"EO_varpart"`.
#' @param ... Ignored.
#' @export
print.EO_varpart <- function(x, ...) {
  cat("EcoOrd variation partitioning\n")
  cat("  Explanatory tables:", x$n_sets, "\n")
  print(x$fractions)
  cat("  Pure fractions tested by partial RDA (shared fractions and\n")
  cat("  the residual are not testable; see x$tests).\n")
  invisible(x)
}
