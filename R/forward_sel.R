#' Forward selection of explanatory variables (Blanchet double criterion)
#'
#' @description
#' `EO_forward_sel()` performs forward selection of explanatory
#' variables for a redundancy analysis (RDA), a distance-based RDA,
#' or a canonical correspondence analysis (CCA), with the double
#' stopping criterion of Blanchet et al. (2008):
#' selection stops when the permutation p-value of the best candidate
#' exceeds `alpha`, **or** when the adjusted R-squared of the model
#' with that candidate would exceed the adjusted R-squared of the
#' global model (all candidate variables).
#'
#' @details
#' **Own loop, not `vegan::ordiR2step()`.** The selection is
#' implemented as an explicit loop over `vegan::rda()` /
#' `vegan::dbrda()` / `vegan::cca()`, rather than by calling
#' `vegan::ordiR2step()`, for three reasons. First, the loop is the
#' same for RDA, dbRDA and CCA, while `ordiR2step()` needs a fitted
#' engine object of the matching class and its scope handling
#' differs between the engines. Second, the loop records, for every
#' step, the permutation p-value of the candidate *and* its Monte
#' Carlo standard error, which `ordiR2step()` does not report.
#' Third, the stopping reason is recorded explicitly (`"p_exceeds_alpha"`,
#' `"R2adj_exceeds_global"` or `"all_selected"`), so the user can
#' see which of the two Blanchet criteria stopped the selection.
#' The results were cross-checked against `vegan::ordiR2step()` on
#' the same data (see the tests): the two agree on the selected
#' variables whenever the same permutation draws are used.
#'
#' **How a step works.** At each step, every candidate variable not
#' yet selected is added, in turn, to the current model, and the
#' candidate is tested by the sequential (by-terms) permutation
#' ANOVA of the enlarged model, with the candidate as the last term.
#' The candidate with the smallest p-value is the best candidate.
#' It is added only if its p-value is at most `alpha` *and* the
#' adjusted R-squared of the enlarged model does not exceed the
#' adjusted R-squared of the global model. A candidate variable can
#' be a multi-degree-of-freedom term (e.g. a factor), which is
#' tested as a whole. For CCA the adjusted R-squared is the one
#' returned by `vegan::RsquareAdj()` for a `cca` fit, and
#' conditioning variables in `Condition()` stay in every trial
#' model (they are never candidates).
#'
#' **Marginal and conditional effects (CCA).** For CCA each step
#' also records, in the ter Braak & Verdonschot (1995, Table 3)
#' sense, the *marginal* effect of the selected variable -- the
#' sum of the constrained eigenvalues of the CCA with that
#' variable alone (plus the conditioning variables, if any) -- and
#' the *conditional* effect ("extra fit") -- the gain in the sum
#' of the constrained eigenvalues when the variable is added to
#' the model selected so far. The two columns are `NA` for RDA
#' and dbRDA, where the same information is carried by the
#' R-squared columns. For CCA the adjusted R-squared is vegan's
#' permutation-based estimate (`vegan::RsquareAdj.cca()`, 1000
#' permutations by default), not a closed-form adjustment, so it
#' depends on the random-number state; with `seed` set the whole
#' selection is reproducible, without it the adjusted R-squared
#' values (and, in borderline cases, the stopping decision) vary
#' between runs. The unadjusted R-squared of a CCA is
#' deterministic (constrained inertia over total inertia).
#'
#' **The tests do not control the global type I error rate.**
#' The permutation tests of forward selection do **not** control
#' the global type I error rate (Miller 1990, cited in ter Braak
#' & Verdonschot 1995): with many candidate variables,
#' irrelevant variables are easily judged significant. The
#' double stopping criterion mitigates, but does not remove,
#' this risk. The warning is stored in `type1_warning` (CCA
#' only, but the caveat applies to every engine) and printed by
#' `print.EO_forward_sel()`; report all candidates tested, not
#' only the selected ones.
#'
#' **Monte Carlo error.** Every permutation p-value `p` from
#' `nperm` permutations is reported with its Monte Carlo standard
#' error `sqrt(p * (1 - p) / nperm)`.
#'
#' @param object A null (intercept-only) model: an `"EO_rda"`,
#'   `"EO_dbrda"` or `"EO_cca"` object, or a `vegan::rda()` /
#'   `vegan::dbrda()` / `vegan::cca()` object. Terms already in
#'   this model are the starting set; `Condition()` terms of a
#'   CCA stay in every trial model and are never candidates.
#' @param scope Either a right-hand-side-only formula with all
#'   candidate variables (e.g. `~ Management + A1 + Moisture`), or
#'   a fitted full model (an `"EO_rda"` / `"EO_dbrda"` /
#'   `"EO_cca"` object or a `vegan::rda()` / `vegan::dbrda()` /
#'   `vegan::cca()` object) whose terms define
#'   the candidate set.
#' @param alpha Significance level for the permutation test of a
#'   candidate (default 0.05).
#' @param permutations Positive requested number or an explicit plan from
#'   `EO_permutation_plan()`. For numeric input, number of permutations for each candidate
#'   test.
#' @param seed Seed for the random number generator (reproducibility
#'   of the permutation tests). If `NULL`, the global RNG state is
#'   used.
#' @param trace Whether to report each step with a message.
#' @param ... Ignored.
#'
#' @return An object of class `"EO_forward_sel"`, a list with:
#'   \describe{
#'     \item{`selected`}{Character vector of the selected terms, in
#'       selection order.}
#'     \item{`steps`}{Data frame with one row per step: `step`,
#'       `variable`, `df`, `F`, `p_value`, `mc_se`, `r2`,
#'       `r2adj` (adjusted R-squared of the model with the variable
#'       added), `marginal_eigenvalue` (CCA only: sum of the
#'       constrained eigenvalues of the CCA with the variable
#'       alone, plus the conditioning variables) and
#'       `conditional_eigenvalue` (CCA only: gain in the sum of
#'       the constrained eigenvalues when the variable is added to
#'       the model selected so far -- the "extra fit").}
#'     \item{`global_r2adj`}{Adjusted R-squared of the global model
#'       (all candidate variables).}
#'     \item{`global_r2`}{R-squared of the global model.}
#'     \item{`stop_reason`}{Why the selection stopped:
#'       `"p_exceeds_alpha"`, `"R2adj_exceeds_global"` or
#'       `"all_selected"`.}
#'     \item{`engine`}{`"rda"`, `"dbrda"` or `"cca"`.}
#'     \item{`type1_warning`}{For CCA, the warning that the
#'       selection tests do not control the global type I error
#'       rate (Miller 1990); `NULL` for the other engines (the
#'       caveat applies there too, see Details).}
#'     \item{`alpha`, `permutations`, `seed`}{Settings used.}
#'     \item{`final_model`}{The selected model as an `"EO_rda"`,
#'       `"EO_dbrda"` or `"EO_cca"` object (refitted with the
#'       selected terms), or `NULL` if nothing was selected.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Blanchet FG, Legendre P, Borcard D (2008). Forward selection of
#' explanatory variables. *Ecology* 89: 2623-2632.
#' \doi{10.1890/07-0986.1}
#'
#' ter Braak CJF, Verdonschot PFM (1995). Canonical correspondence
#' analysis and related multivariate methods in aquatic ecology.
#' *Aquatic Sciences* 57: 255-289.
#'
#' Miller AJ (1990). *Subset Selection in Regression*. Chapman &
#' Hall. ISBN 978-0-412-35380-2.
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: forward selection for the dune meadow
#' # vegetation (Hellinger RDA)
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   null <- EO_rda(dune, ~ 1, data = dune.env,
#'                   transform = "hellinger", permutations = 99, seed = 1)
#'   eo <- EO_forward_sel(null, ~ Management + A1 + Moisture,
#'                         permutations = 99, seed = 1)
#'   eo
#'   eo$steps
#' }
#'
#' # Agronomic example: 2 x 2 factorial, simulated with a fixed seed;
#' # the two factors should be selected, the noise variables not
#' sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
#' null <- EO_rda(sim$x, ~ 1, data = sim$env,
#'                 transform = "hellinger", permutations = 99, seed = 1)
#' eo_f <- EO_forward_sel(null,
#'                         ~ Irrigation + Fertiliser + N1 + N2,
#'                         permutations = 99, seed = 1)
#' eo_f$selected
#'
#' # Diagnostic example: dbRDA forward selection on the weed flora
#' # (DIC); Management is the only candidate and should be selected
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' env_weed <- data.frame(
#'   Management = factor(rep(c("Convencional", "Plantio_direto", "Organico"),
#'                             each = 4)),
#'   N1 = c(0.4, -0.2, 0.9, -0.7, 0.1, 0.6, -0.3, 1.0,
#'          -0.5, 0.2, -0.9, 0.8))
#' null <- EO_dbrda(x_weed, ~ 1, data = env_weed,
#'                   distance = "bray", permutations = 99, seed = 1)
#' eo_w <- EO_forward_sel(null, ~ Management + N1,
#'                         permutations = 99, seed = 1)
#' eo_w$selected
#'
#' # CCA example: forward selection for the dune meadow vegetation;
#' # the steps carry the marginal and conditional eigenvalues
#' # (ter Braak & Verdonschot 1995, Table 3)
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   null_cca <- EO_cca(dune, ~ 1, data = dune.env,
#'                      permutations = 99, seed = 1)
#'   eo_cca <- EO_forward_sel(null_cca, ~ Management + A1 + Moisture,
#'                             permutations = 99, seed = 1, trace = FALSE)
#'   eo_cca$selected
#'   eo_cca$steps[, c("variable", "p_value",
#'                     "marginal_eigenvalue", "conditional_eigenvalue")]
#' }
#'
#' @export
EO_forward_sel <- function(object, scope, alpha = 0.05,
                           permutations = 999, seed = NULL,
                           trace = TRUE, ...) {
  call <- match.call()
  permutations <- eo_perm_input(permutations)
  if (length(alpha) != 1L || is.na(alpha) || alpha <= 0 || alpha >= 1) {
    stop("`alpha` must be a single number between 0 and 1.", call. = FALSE)
  }
  info <- eo_forward_info(object)
  engine <- info$engine
  Y <- info$Y
  data <- info$data
  ids <- if (inherits(Y, "dist")) attr(Y, "Labels") else rownames(Y)
  perm_arg <- eo_perm_arg(permutations, nrow(data), ids)
  start_terms <- info$terms
  if (inherits(scope, "formula")) {
    scope_terms <- eo_rhs_terms(scope)
  } else {
    scope_info <- eo_forward_info(scope)
    if (scope_info$engine != engine) {
      stop("`scope` and `object` must use the same engine (rda/dbrda).",
           call. = FALSE)
    }
    scope_terms <- scope_info$terms
  }
  candidates <- setdiff(scope_terms, start_terms)
  if (length(candidates) == 0L) {
    stop("No candidate variables: `scope` adds nothing to `object`.",
         call. = FALSE)
  }
  ## Seed first: for CCA the adjusted R-squared is vegan's
  ## permutation-based estimate (vegan::RsquareAdj.cca, 1000
  ## permutations by default), so it depends on the RNG state; seeding
  ## here makes the whole selection reproducible given `seed`.
  eo_set_seed(seed)
  ## Global model: all scope terms.
  global_fit <- eo_forward_fit(engine, Y, scope_terms, data, info)
  global_r2 <- if (engine == "cca" && inherits(permutations, "EO_permutation_plan"))
    vegan::RsquareAdj(global_fit, permutations = perm_arg) else vegan::RsquareAdj(global_fit)
  global_r2adj <- eo_num0(global_r2$adj.r.squared)
  global_r2_val <- eo_num0(global_r2$r.squared)
  ## CCA marginal effects (ter Braak & Verdonschot 1995, Table 3):
  ## sum of the constrained eigenvalues with the candidate alone
  ## (plus the conditioning variables). Computed once: the marginal
  ## effect does not depend on the step.
  marginal_eig <- NULL
  if (engine == "cca") {
    marginal_eig <- vapply(candidates, function(cand) {
      f <- eo_forward_fit(engine, Y, cand, data, info)
      sum(f$CCA$eig %||% numeric(0))
    }, numeric(1))
    names(marginal_eig) <- candidates
  }
  selected <- start_terms
  steps <- data.frame(
    step = integer(0), variable = character(0), df = numeric(0),
    F = numeric(0), p_value = numeric(0), mc_se = numeric(0), nperm = integer(0),
    r2 = numeric(0), r2adj = numeric(0),
    marginal_eigenvalue = numeric(0),
    conditional_eigenvalue = numeric(0),
    stringsAsFactors = FALSE
  )
  stop_reason <- "all_selected"
  step <- 0L
  remaining <- candidates
  while (length(remaining) > 0L) {
    ## Constrained inertia of the current model (CCA conditional
    ## effect is the gain over this).
    current_eig_sum <- if (engine == "cca") {
      cf <- eo_forward_fit(engine, Y, selected, data, info)
      sum(cf$CCA$eig %||% numeric(0))
    } else {
      NA_real_
    }
    ## Test each remaining candidate as the last term.
    cand_results <- lapply(remaining, function(cand) {
      trial_terms <- c(selected, cand)
      trial_fit <- eo_forward_fit(engine, Y, trial_terms, data, info)
      an <- stats::anova(trial_fit, by = "terms",
                         permutations = perm_arg)
      r <- eo_anova_row(an, cand)
      r2t <- if (engine == "cca" && inherits(permutations, "EO_permutation_plan"))
        vegan::RsquareAdj(trial_fit, permutations = perm_arg) else vegan::RsquareAdj(trial_fit)
      cond_eig <- if (engine == "cca") {
        sum(trial_fit$CCA$eig %||% numeric(0)) - current_eig_sum
      } else {
        NA_real_
      }
      list(candidate = cand, df = r$df, F = r$F, p = r$p,
           nperm = eo_anova_nperm(an, permutations, cand),
           r2 = eo_num0(r2t$r.squared),
           r2adj = eo_num0(r2t$adj.r.squared),
           marginal_eigenvalue = if (engine == "cca") {
             unname(marginal_eig[cand])
           } else {
             NA_real_
           },
           conditional_eigenvalue = cond_eig)
    })
    p_vals <- vapply(cand_results, function(z) z$p, numeric(1))
    if (all(!is.finite(p_vals))) {
      stop_reason <- "no_valid_candidate_p_value"
      break
    }
    best <- which.min(replace(p_vals, !is.finite(p_vals), Inf))
    best_res <- cand_results[[best]]
    if (trace) {
      message(sprintf("Step %d: best candidate %s, p = %.4f, R2adj = %.4f (global R2adj = %.4f)",
                      step + 1L, best_res$candidate, best_res$p,
                      best_res$r2adj, global_r2adj))
    }
    if (best_res$p > alpha) {
      stop_reason <- "p_exceeds_alpha"
      break
    }
    if (best_res$r2adj > global_r2adj) {
      stop_reason <- "R2adj_exceeds_global"
      break
    }
    step <- step + 1L
    selected <- c(selected, best_res$candidate)
    steps <- rbind(steps, data.frame(
      step = step, variable = best_res$candidate, df = best_res$df,
      F = best_res$F, p_value = best_res$p,
      mc_se = eo_perm_se(best_res$p, best_res$nperm, permutations),
      nperm = best_res$nperm,
      r2 = best_res$r2, r2adj = best_res$r2adj,
      marginal_eigenvalue = best_res$marginal_eigenvalue,
      conditional_eigenvalue = best_res$conditional_eigenvalue,
      stringsAsFactors = FALSE
    ))
    remaining <- setdiff(remaining, best_res$candidate)
  }
  if (length(remaining) == 0L && stop_reason == "all_selected") {
    stop_reason <- "all_selected"
  }
  selected_new <- setdiff(selected, start_terms)
  final_model <- NULL
  if (length(selected_new) > 0L) {
    fml <- stats::as.formula(paste("~", paste(selected, collapse = " + ")))
    final_model <- eo_forward_refit(engine, info, fml, permutations, seed)
  }
  out <- list(
    selected = selected_new,
    steps = steps,
    global_r2adj = global_r2adj,
    global_r2 = global_r2_val,
    stop_reason = stop_reason,
    engine = engine,
    type1_warning = if (engine == "cca") {
      paste0("Forward selection tests do not control the global type I ",
             "error rate (Miller 1990, cited in ter Braak & Verdonschot ",
             "1995): with many candidate variables, irrelevant variables ",
             "are easily judged significant. The double stopping ",
             "criterion mitigates, but does not remove, this risk; ",
             "report all candidates tested, not only the selected ones.")
    } else {
      NULL
    },
    alpha = alpha,
    permutations = eo_perm_requested(permutations),
    permutation_plan = if (inherits(permutations, "EO_permutation_plan")) permutations else NULL,
    seed = seed,
    final_model = final_model,
    call = call
  )
  class(out) <- "EO_forward_sel"
  out
}

#' Extract the ingredients of a (null or full) constrained model
#'
#' @param object An `"EO_rda"` / `"EO_dbrda"` / `"EO_cca"` object or
#'   a vegan `rda` / `dbrda` / `cca` object.
#' @return A list with `engine` (`"rda"`, `"dbrda"` or `"cca"`), `Y`
#'   (response: transformed matrix for RDA, `"dist"` for dbRDA, the
#'   community matrix for CCA), `data` (environment data frame),
#'   `terms` (term labels of the model, excluding `Condition()`
#'   terms), `condition_terms` (the `Condition()` term labels of a
#'   CCA, empty otherwise), `condition_vars` (the bare variable
#'   names inside `Condition()`, for `eo_build_formula()`),
#'   `transform`, `distance`, `correction`
#'   and `x` (original community matrix, when available).
#' @keywords internal
#' @noRd
eo_forward_info <- function(object) {
  if (inherits(object, "EO_rda")) {
    return(list(
      engine = "rda",
      Y = object$transformed_data,
      data = object$data,
      terms = eo_rhs_terms_from_fit(object$fit),
      condition_terms = character(0),
      transform = object$transform,
      distance = NULL, correction = NULL,
      x = object$x
    ))
  }
  if (inherits(object, "EO_dbrda")) {
    return(list(
      engine = "dbrda",
      Y = object$Y,
      data = object$data,
      terms = eo_rhs_terms_from_fit(object$fit),
      condition_terms = character(0),
      transform = NULL,
      distance = object$distance, correction = object$correction,
      sqrt_distance = isTRUE(object$fit$sqrt.dist),
      x = NULL
    ))
  }
  if (inherits(object, "EO_cca")) {
    terms_all <- eo_rhs_terms_from_fit(object$fit)
    cond <- terms_all[startsWith(terms_all, "Condition(")]
    return(list(
      engine = "cca",
      Y = object$x,
      data = object$data,
      terms = setdiff(terms_all, cond),
      condition_terms = cond,
      ## Bare variable names inside Condition(), for
      ## eo_build_formula() (which adds the Condition() wrapper
      ## itself -- passing the full labels would nest it).
      condition_vars = if (length(cond) == 0L) character(0) else
        sub("^Condition\\((.*)\\)$", "\\1", cond),
      transform = NULL,
      distance = NULL, correction = NULL,
      x = object$x
    ))
  }
  if (inherits(object, c("rda", "dbrda", "cca"))) {
    engine <- if (inherits(object, "dbrda")) "dbrda" else
      if (inherits(object, "cca")) "cca" else "rda"
    mf <- tryCatch(stats::model.frame(object),
                   error = function(e) NULL)
    if (is.null(mf)) {
      stop("Cannot recover the data of a vegan `", engine,
           "` object; pass an `EO_rda()` / `EO_dbrda()` / `EO_cca()` object instead.",
           call. = FALSE)
    }
    Y <- stats::model.response(mf)
    data <- as.data.frame(mf[, -1L, drop = FALSE])
    terms_all <- eo_rhs_terms_from_fit(object)
    cond <- if (engine == "cca") {
      terms_all[startsWith(terms_all, "Condition(")]
    } else {
      character(0)
    }
    return(list(
      engine = engine, Y = Y, data = data,
      terms = setdiff(terms_all, cond),
      condition_terms = cond,
      condition_vars = if (length(cond) == 0L) character(0) else
        sub("^Condition\\((.*)\\)$", "\\1", cond),
      transform = NULL, distance = NULL, correction = NULL,
      x = if (engine == "cca") Y else NULL
    ))
  }
  stop("`object` must be an `EO_rda()` / `EO_dbrda()` / `EO_cca()` object or a ",
       "vegan `rda()` / `dbrda()` / `cca()` object.", call. = FALSE)
}

#' Term labels of a fitted constrained model
#'
#' @param fit A fitted `vegan::rda()` / `vegan::dbrda()` object.
#' @return Character vector of term labels (empty for `~ 1`).
#' @keywords internal
#' @noRd
eo_rhs_terms_from_fit <- function(fit) {
  fml <- stats::formula(fit)
  tl <- attr(stats::terms(fml), "term.labels")
  if (is.null(tl)) character(0) else tl
}

#' Fit one constrained model on a response and a set of terms
#'
#' @param engine `"rda"`, `"dbrda"` or `"cca"`.
#' @param Y Response (transformed matrix for RDA, `"dist"` for dbRDA,
#'   community matrix for CCA).
#' @param terms Character vector of term labels.
#' @param data Environment data frame.
#' @param info The list returned by `eo_forward_info()`.
#' @return A fitted `vegan::rda()` / `vegan::dbrda()` / `vegan::cca()`
#'   object.
#' @keywords internal
#' @noRd
eo_forward_fit <- function(engine, Y, terms, data, info) {
  fml_env <- new.env(parent = parent.frame())
  fml_env[[".EO_Y"]] <- Y
  if (engine == "cca") {
    fml <- eo_build_formula(terms, response = ".EO_Y",
                            condition = info$condition_vars)
    environment(fml) <- fml_env
    return(vegan::cca(fml, data = data))
  }
  if (length(terms) == 0L) {
    fml <- stats::as.formula(".EO_Y ~ 1")
  } else {
    fml <- eo_build_formula(terms, response = ".EO_Y")
  }
  environment(fml) <- fml_env
  if (engine == "rda") {
    vegan::rda(fml, data = data)
  } else {
    add <- switch(info$correction %||% "lingoes",
                  none = FALSE, lingoes = "lingoes", cailliez = "cailliez")
    vegan::dbrda(fml, data = data, distance = info$distance %||% "bray",
                 add = add, sqrt.dist = isTRUE(info$sqrt_distance))
  }
}

#' Refit the selected model as an EcoOrd object
#'
#' @param engine `"rda"`, `"dbrda"` or `"cca"`.
#' @param info The list returned by `eo_forward_info()`.
#' @param fml Right-hand-side-only formula of the selected terms.
#' @param permutations,seed Settings for the refit.
#' @return An `"EO_rda"`, `"EO_dbrda"` or `"EO_cca"` object, or `NULL`
#'   when the original community data are not available (vegan input
#'   objects).
#' @keywords internal
#' @noRd
eo_forward_refit <- function(engine, info, fml, permutations, seed) {
  if (engine == "rda" && !is.null(info$x)) {
    return(EO_rda(info$x, fml, data = info$data,
                  transform = info$transform %||% "hellinger",
                  permutations = permutations, seed = seed))
  }
  if (engine == "dbrda" && !is.null(info$Y)) {
    return(EO_dbrda(info$Y, fml, data = info$data,
                    distance = NULL,
                    correction = info$correction %||% "lingoes",
                    sqrt.dist = isTRUE(info$sqrt_distance),
                    permutations = permutations, seed = seed))
  }
  if (engine == "cca" && !is.null(info$x)) {
    sel_terms <- eo_rhs_terms(fml)
    rhs <- c(sel_terms, info$condition_terms)
    fml_cca <- stats::as.formula(
      paste("~", paste(rhs, collapse = " + ")))
    return(EO_cca(info$x, fml_cca, data = info$data,
                  permutations = permutations, seed = seed))
  }
  NULL
}

#' `%||%` — default for `NULL`
#'
#' @param a Value.
#' @param b Default when `a` is `NULL`.
#' @return `a` or `b`.
#' @keywords internal
#' @noRd
`%||%` <- function(a, b) if (is.null(a)) b else a

#' @rdname EO_forward_sel
#' @param x An object of class `"EO_forward_sel"`.
#' @param ... Ignored.
#' @export
print.EO_forward_sel <- function(x, ...) {
  cat("EcoOrd forward selection (Blanchet double criterion)\n")
  cat("  Engine:", x$engine, "; alpha:", x$alpha, "\n")
  cat(sprintf("  Global adjusted R2: %.4f\n", x$global_r2adj))
  if (length(x$selected) > 0L) {
    cat("  Selected:", paste(x$selected, collapse = ", "), "\n")
  } else {
    cat("  Selected: (none)\n")
  }
  cat("  Stopped because:", x$stop_reason, "\n")
  if (!is.null(x$type1_warning)) {
    cat("  Warning:", x$type1_warning, "\n")
  }
  invisible(x)
}
