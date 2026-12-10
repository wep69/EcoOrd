#' Forward selection of explanatory variables (Blanchet double criterion)
#'
#' @description
#' `EO_forward_sel()` performs forward selection of explanatory
#' variables for a redundancy analysis (RDA) or a distance-based RDA,
#' with the double stopping criterion of Blanchet et al. (2008):
#' selection stops when the permutation p-value of the best candidate
#' exceeds `alpha`, **or** when the adjusted R-squared of the model
#' with that candidate would exceed the adjusted R-squared of the
#' global model (all candidate variables).
#'
#' @details
#' **Own loop, not `vegan::ordiR2step()`.** The selection is
#' implemented as an explicit loop over `vegan::rda()` /
#' `vegan::dbrda()`, rather than by calling
#' `vegan::ordiR2step()`, for three reasons. First, the loop is the
#' same for RDA and dbRDA, while `ordiR2step()` needs a fitted
#' engine object of the matching class and its scope handling
#' differs between the two. Second, the loop records, for every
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
#' tested as a whole.
#'
#' **Monte Carlo error.** Every permutation p-value `p` from
#' `nperm` permutations is reported with its Monte Carlo standard
#' error `sqrt(p * (1 - p) / nperm)`.
#'
#' @param object A null (intercept-only) model: an `"EO_rda"` or
#'   `"EO_dbrda"` object, or a `vegan::rda()` / `vegan::dbrda()`
#'   object. Terms already in this model are the starting set.
#' @param scope Either a right-hand-side-only formula with all
#'   candidate variables (e.g. `~ Management + A1 + Moisture`), or
#'   a fitted full model (an `"EO_rda"` / `"EO_dbrda"` object or a
#'   `vegan::rda()` / `vegan::dbrda()` object) whose terms define
#'   the candidate set.
#' @param alpha Significance level for the permutation test of a
#'   candidate (default 0.05).
#' @param permutations Number of permutations for each candidate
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
#'       added).}
#'     \item{`global_r2adj`}{Adjusted R-squared of the global model
#'       (all candidate variables).}
#'     \item{`global_r2`}{R-squared of the global model.}
#'     \item{`stop_reason`}{Why the selection stopped:
#'       `"p_exceeds_alpha"`, `"R2adj_exceeds_global"` or
#'       `"all_selected"`.}
#'     \item{`engine`}{`"rda"` or `"dbrda"`.}
#'     \item{`alpha`, `permutations`, `seed`}{Settings used.}
#'     \item{`final_model`}{The selected model as an `"EO_rda"` or
#'       `"EO_dbrda"` object (refitted with the selected terms), or
#'       `NULL` if nothing was selected.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Blanchet FG, Legendre P, Borcard D (2008). Forward selection of
#' explanatory variables. *Ecology* 89: 2623-2632.
#' \doi{10.1890/07-0986.1}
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
#' @export
EO_forward_sel <- function(object, scope, alpha = 0.05,
                           permutations = 999, seed = NULL,
                           trace = TRUE, ...) {
  call <- match.call()
  permutations <- eo_validate_permutations(permutations)
  if (length(alpha) != 1L || is.na(alpha) || alpha <= 0 || alpha >= 1) {
    stop("`alpha` must be a single number between 0 and 1.", call. = FALSE)
  }
  info <- eo_forward_info(object)
  engine <- info$engine
  Y <- info$Y
  data <- info$data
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
  ## Global model: all scope terms.
  global_fit <- eo_forward_fit(engine, Y, scope_terms, data, info)
  global_r2 <- vegan::RsquareAdj(global_fit)
  global_r2adj <- as.numeric(global_r2$adj.r.squared)
  global_r2_val <- as.numeric(global_r2$r.squared)
  eo_set_seed(seed)
  selected <- start_terms
  steps <- data.frame(
    step = integer(0), variable = character(0), df = numeric(0),
    F = numeric(0), p_value = numeric(0), mc_se = numeric(0),
    r2 = numeric(0), r2adj = numeric(0), stringsAsFactors = FALSE
  )
  stop_reason <- "all_selected"
  step <- 0L
  remaining <- candidates
  while (length(remaining) > 0L) {
    ## Test each remaining candidate as the last term.
    cand_results <- lapply(remaining, function(cand) {
      trial_terms <- c(selected, cand)
      trial_fit <- eo_forward_fit(engine, Y, trial_terms, data, info)
      an <- stats::anova(trial_fit, by = "terms",
                         permutations = permutations)
      r <- eo_anova_row(an, cand)
      r2t <- vegan::RsquareAdj(trial_fit)
      list(candidate = cand, df = r$df, F = r$F, p = r$p,
           r2 = as.numeric(r2t$r.squared),
           r2adj = as.numeric(r2t$adj.r.squared))
    })
    p_vals <- vapply(cand_results, function(z) z$p, numeric(1))
    best <- which.min(p_vals)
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
      mc_se = eo_mc_se(best_res$p, permutations),
      r2 = best_res$r2, r2adj = best_res$r2adj,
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
    alpha = alpha,
    permutations = permutations,
    seed = seed,
    final_model = final_model,
    call = call
  )
  class(out) <- "EO_forward_sel"
  out
}

#' Extract the ingredients of a (null or full) constrained model
#'
#' @param object An `"EO_rda"` / `"EO_dbrda"` object or a vegan
#'   `rda` / `dbrda` object.
#' @return A list with `engine` (`"rda"` or `"dbrda"`), `Y`
#'   (response: transformed matrix for RDA, `"dist"` for dbRDA),
#'   `data` (environment data frame), `terms` (term labels of the
#'   model), `transform`, `distance`, `correction` and `x`
#'   (original community matrix, when available).
#' @keywords internal
#' @noRd
eo_forward_info <- function(object) {
  if (inherits(object, "EO_rda")) {
    return(list(
      engine = "rda",
      Y = object$transformed_data,
      data = object$data,
      terms = eo_rhs_terms_from_fit(object$fit),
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
      transform = NULL,
      distance = object$distance, correction = object$correction,
      x = NULL
    ))
  }
  if (inherits(object, c("rda", "dbrda"))) {
    engine <- if (inherits(object, "dbrda")) "dbrda" else "rda"
    mf <- tryCatch(stats::model.frame(object),
                   error = function(e) NULL)
    if (is.null(mf)) {
      stop("Cannot recover the data of a vegan `", engine,
           "` object; pass an `EO_rda()` / `EO_dbrda()` object instead.",
           call. = FALSE)
    }
    Y <- stats::model.response(mf)
    data <- as.data.frame(mf[, -1L, drop = FALSE])
    return(list(
      engine = engine, Y = Y, data = data,
      terms = eo_rhs_terms_from_fit(object),
      transform = NULL, distance = NULL, correction = NULL,
      x = NULL
    ))
  }
  stop("`object` must be an `EO_rda()` / `EO_dbrda()` object or a ",
       "vegan `rda()` / `dbrda()` object.", call. = FALSE)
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
#' @param engine `"rda"` or `"dbrda"`.
#' @param Y Response (transformed matrix for RDA, `"dist"` for dbRDA).
#' @param terms Character vector of term labels.
#' @param data Environment data frame.
#' @param info The list returned by `eo_forward_info()`.
#' @return A fitted `vegan::rda()` / `vegan::dbrda()` object.
#' @keywords internal
#' @noRd
eo_forward_fit <- function(engine, Y, terms, data, info) {
  fml_env <- new.env(parent = parent.frame())
  fml_env[[".EO_Y"]] <- Y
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
                 add = add)
  }
}

#' Refit the selected model as an EcoOrd object
#'
#' @param engine `"rda"` or `"dbrda"`.
#' @param info The list returned by `eo_forward_info()`.
#' @param fml Right-hand-side-only formula of the selected terms.
#' @param permutations,seed Settings for the refit.
#' @return An `"EO_rda"` or `"EO_dbrda"` object, or `NULL` when the
#'   original community data are not available (vegan input objects).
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
  invisible(x)
}
