#' Fit environmental vectors and factors onto an ordination
#'
#' @description
#' `EO_envfit()` fits environmental vectors (continuous variables)
#' and factors (classification variables) onto an ordination via
#' `vegan::envfit()`, and adds what the engine leaves dispersed: one
#' table per type with the goodness of fit, the permutation p-value
#' and its Monte Carlo standard error, and p-values adjusted for
#' multiplicity.
#'
#' @details
#' **What is fitted.** For a continuous variable, `envfit()` finds
#' the direction in the ordination space that maximises the
#' correlation with the variable; the goodness of fit is the squared
#' correlation `r2` and the fitted direction is returned as an arrow
#' (one coordinate per axis). For a factor, the centroids of the
#' levels are fitted and the goodness of fit is the squared
#' correlation ratio `r2`. The ordination can be any EcoOrd object
#' (site scores are extracted), any vegan ordination object, or a
#' numeric matrix of site scores.
#'
#' **Multiplicity.** One permutation test is run per variable, so
#' with many variables some small p-values are expected by chance.
#' `EO_envfit()` adjusts the p-values with
#' `stats::p.adjust()` within each type (vectors and factors
#' separately), using Holm's method by default
#' (`p.adjust.method = "holm"`); `p.adjust.method = "none"`
#' disables the adjustment, and any other method of
#' `stats::p.adjust()` can be chosen. Both the raw and the adjusted
#' p-values are returned, and the method used is recorded in the
#' object, so the correction is explicit rather than silent.
#'
#' **Monte Carlo error.** Every permutation p-value `p` from
#' `nperm` permutations is reported with its Monte Carlo standard
#' error `sqrt(p * (1 - p) / nperm)`.
#'
#' The generated permutation count is not a verified valid count per variable.
#' Monte Carlo errors for sampled plans assume all draws are usable; for exact
#' plans the error is NA because the engine does not return valid counts.
#'
#' @param object An EcoOrd ordination object, a vegan ordination
#'   object, or a numeric matrix of site scores.
#' @param env A data frame of environmental variables (numeric
#'   vectors and/or factors), with one row per site.
#' @param permutations Positive requested number or an explicit plan from
#'   `EO_permutation_plan()`. For numeric input, number of permutations.
#' @param seed Seed for the random number generator (reproducibility
#'   of the permutation tests). If `NULL`, the global RNG state is
#'   used.
#' @param choices Axes of the ordination used for the fit (default
#'   `1:2`).
#' @param p.adjust.method Multiplicity adjustment applied to the
#'   p-values within each type (see Details); passed to
#'   `stats::p.adjust()`.
#' @param strata Optional within-block restriction, supplied by name. Do not combine with a permutation plan.
#' @param ... Further arguments passed to `vegan::envfit()`.
#'
#' @return An object of class `"EO_envfit"`, a list with:
#'   \describe{
#'     \item{`vectors`}{Data frame with one row per continuous
#'       variable: `variable`, `r2`, `p_value`, `mc_se`, `p_adj`,
#'       and the arrow coordinates (one column per axis).}
#'     \item{`factors`}{Data frame with one row per factor:
#'       `variable`, `r2`, `p_value`, `mc_se`, `p_adj`.}
#'     \item{`centroids`}{Matrix of factor-level centroids (one row
#'       per level, one column per axis), or `NULL`.}
#'     \item{`p.adjust.method`}{Multiplicity method used.}
#'     \item{`permutations`, `seed`, `choices`}{Settings used.}
#'     \item{`fit`}{The fitted `vegan::envfit()` object.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: fit the dune environment onto a dbRDA
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
#'                   distance = "bray", permutations = 99, seed = 1)
#'   ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture", "Management")],
#'                    permutations = 99, seed = 1)
#'   ef$vectors
#'   ef$factors
#' }
#'
#' # Agronomic example: fit management onto a PCoA of the weed flora
#' # (DIC), simulated with a fixed seed
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' grp_weed <- factor(rep(c("Convencional", "Plantio_direto", "Organico"),
#'                         each = 4))
#' eo_weed <- EO_pcoa(x_weed, distance = "bray", correction = "lingoes")
#' env_weed <- data.frame(Management = grp_weed,
#'                        N1 = c(0.5, -0.3, 1.2, 0.1, -0.8, 0.4,
#'                               0.9, -1.1, 0.2, 0.7, -0.5, 0.3))
#' ef_weed <- EO_envfit(eo_weed, env_weed, permutations = 99, seed = 1)
#' ef_weed$vectors
#'
#' # Diagnostic example: fit the known gradient onto the CA of the
#' # community simulated along it; the gradient should fit strongly
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_ca(sim$x)
#' env_g <- data.frame(gradient = sim$gradient)
#' ef_g <- EO_envfit(eo_g, env_g, permutations = 99, seed = 1)
#' ef_g$vectors
#'
#' @export
EO_envfit <- function(object, env, permutations = 999, seed = NULL,
                      choices = 1:2, p.adjust.method = "holm", ..., strata = NULL) {
  call <- match.call()
  permutations <- eo_perm_input(permutations)
  if (is.null(env) || !is.data.frame(env)) {
    stop("`env` must be a data frame of environmental variables.",
         call. = FALSE)
  }
  check_scores <- eo_site_scores(object, choices = choices)
  if (nrow(env) != nrow(check_scores)) {
    stop("`env` has ", nrow(env), " rows but the ordination has ",
         nrow(check_scores), " sites.", call. = FALSE)
  }
  env <- eo_validate_env(env, nrow(check_scores), "env", rownames(check_scores))
  if (!is.null(strata)) strata <- eo_validate_strata(strata, nrow(check_scores), rownames(check_scores))
  perm_arg <- eo_perm_arg(permutations, nrow(check_scores), rownames(check_scores), strata)
  eo_set_seed(seed)
  if (inherits(object, c("cca", "rda", "dbrda", "capscale", "metaMDS",
                         "decorana"))) {
    fit <- vegan::envfit(object, env, permutations = perm_arg,
                         choices = choices, strata = strata, ...)
  } else {
    scores <- eo_site_scores(object, choices = choices)
    if (nrow(scores) != nrow(env)) {
      stop("`env` has ", nrow(env), " rows but the ordination has ",
           nrow(scores), " sites.", call. = FALSE)
    }
    fit <- vegan::envfit(scores, env, permutations = perm_arg, strata = strata, ...)
  }
  vectors <- NULL
  if (!is.null(fit$vectors)) {
    arrows <- fit$vectors$arrows
    r2 <- fit$vectors$r
    p <- fit$vectors$pvals
    vectors <- data.frame(
      variable = rownames(arrows),
      r2 = as.numeric(r2),
      p_value = as.numeric(p),
      mc_se = eo_envfit_se(as.numeric(p), fit$vectors$permutations, permutations),
      nperm = fit$vectors$permutations,
      nperm_basis = "generated_not_verified_per_variable",
      p_adj = stats::p.adjust(as.numeric(p), method = p.adjust.method),
      stringsAsFactors = FALSE
    )
    for (j in seq_len(ncol(arrows))) {
      vectors[[colnames(arrows)[j]]] <- arrows[, j]
    }
  }
  factors <- NULL
  centroids <- NULL
  if (!is.null(fit$factors)) {
    centroids <- fit$factors$centroids
    r2 <- fit$factors$r
    p <- fit$factors$pvals
    factors <- data.frame(
      variable = names(r2),
      r2 = as.numeric(r2),
      p_value = as.numeric(p),
      mc_se = eo_envfit_se(as.numeric(p), fit$factors$permutations, permutations),
      nperm = fit$factors$permutations,
      nperm_basis = "generated_not_verified_per_variable",
      p_adj = stats::p.adjust(as.numeric(p), method = p.adjust.method),
      stringsAsFactors = FALSE
    )
  }
  out <- list(
    vectors = vectors,
    factors = factors,
    centroids = centroids,
    p.adjust.method = p.adjust.method,
    permutations = eo_perm_requested(permutations),
    permutation_plan = if (inherits(permutations, "EO_permutation_plan")) permutations else NULL,
    seed = seed,
    choices = choices,
    fit = fit,
    call = call
  )
  class(out) <- "EO_envfit"
  out
}

#' @rdname EO_envfit
#' @param x An object of class `"EO_envfit"`.
#' @param ... Ignored.
#' @export
print.EO_envfit <- function(x, ...) {
  cat("EcoOrd environmental fit (envfit)\n")
  cat("  Multiplicity adjustment:", x$p.adjust.method, "\n")
  if (!is.null(x$vectors)) {
    cat("  Vectors:\n")
    print(x$vectors[, c("variable", "r2", "p_value", "p_adj")])
  }
  if (!is.null(x$factors)) {
    cat("  Factors:\n")
    print(x$factors[, c("variable", "r2", "p_value", "p_adj")])
  }
  invisible(x)
}
