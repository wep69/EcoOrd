#' Canonical analysis of principal coordinates (CAP)
#'
#' @description
#' `EO_cap()` implements the original canonical analysis of principal
#' coordinates of Anderson & Willis (2003): a principal coordinates
#' analysis (PCoA), followed by a linear discriminant analysis
#' (`MASS::lda()`) on the first `m` principal coordinate axes, with
#' `m` chosen by leave-one-out cross-validated classification
#' success. This is the CAP of the article, and it is **not** the
#' method of `vegan::capscale()` / `vegan::dbrda()` (see Details).
#'
#' @details
#' **CAP is not dbRDA.** `vegan::capscale()` is distance-based
#' redundancy analysis (Legendre & Anderson 1999): it regresses the
#' principal coordinates on the predictors. CAP (Anderson & Willis
#' 2003) instead asks whether *a priori* groups differ, and does so
#' by discriminant analysis on the first `m` PCoA axes. The two
#' methods answer different questions, use different test statistics
#' and must not be confused; `EO_cap()` is the CAP of Anderson &
#' Willis (2003) and `EO_dbrda()` is dbRDA. The documentation of
#' `BiodiversityR::CAPdiscrim()` states the same distinction.
#'
#' **CAP is not CCA.** Canonical correspondence analysis
#' (`EO_cca()`, ter Braak 1986) is a direct gradient analysis for
#' long gradients with unimodal species responses: it extracts
#' synthetic gradients, linear combinations of the environmental
#' variables, that maximise the niche separation between species
#' under the chi-square geometry. CAP instead discriminates *a
#' priori* groups in PCoA space. The two share the word
#' "canonical" and nothing else: different geometry, different
#' question, different test. Canonical *correlation* analysis
#' (same initials again) is a third, different method and is not
#' implemented in EcoOrd (see `EO_cca()`).
#' `EO_cap()` follows the reference implementation
#' `BiodiversityR::CAPdiscrim()` (Kindt, BiodiversityR 2.18-1) in its
#' essentials: PCoA, then `MASS::lda()` with `CV = TRUE` for each
#' `m`, `m` chosen by the highest leave-one-out classification
#' success (smallest `m` on ties), and a permutation test of the
#' classification success. It differs from that implementation in
#' three documented respects: (1) the PCoA engine is `ape::pcoa()`
#' with the Lingoes correction by default (the reference uses
#' `stats::cmdscale()` with `add = FALSE`), so with
#' `correction = "none"` the two agree up to the PCoA engine; (2) the
#' permutation p-value uses the standard convention
#' `(1 + N_ge) / (1 + nperm)`, where `N_ge` is the number of
#' permutations with a statistic at least as large as the observed
#' one, while the reference uses `(1 + N_gt) / nperm` (with `N_gt`
#' the number strictly larger) and `nperm - 1` draws;
#' (3) `EO_cap()` also reports the canonical correlations and a
#' permutation test of the trace statistic (see below).
#'
#' **Choice of `m`.** For each `m` from 1 to `m_max`, the
#' leave-one-out classification success is computed with
#' `MASS::lda(..., CV = TRUE)`. The chosen `m` is the smallest one
#' attaining the maximum success. Classification success can keep
#' rising with `m` even when the extra axes carry no group signal
#' (overfitting: with few sites, a large `m` can separate the groups
#' by chance), so `EO_cap()` prints a caution when the chosen `m` is
#' at least half the number of sites, and the full
#' `accuracy_by_m` table is always returned so the user can see the
#' profile. Posterior ties use the first factor level deterministically.
#' Only positive axes with full within-group and leave-one-out
#' training rank are candidates. Invalid candidates are recorded in the profile.
#'
#' **Canonical scores and correlations.** The final discriminant
#' analysis (without cross-validation) on the first `m` axes gives
#' the canonical scores (`predict(lda)$x`) from `MASS::lda()`. Canonical correlations
#' are singular values of the cross-product of orthonormal bases of the
#' centered coordinate space and group indicator space. The trace is the
#' sum of squared canonical correlations (Pillai trace).
#'
#' **Permutation tests.** Group labels are permuted using the numeric count or supplied plan.
#' For automatic m, the whole selection is repeated per permutation
#' (as in the reference implementation) and the best leave-one-out
#' classification success is recorded; the p-value of the observed
#' success is `(1 + N_ge) / (1 + nperm)`, where `N_ge` is the number
#' of permutations with a success at least as large as the observed
#' one. Both statistics use the selected dimension of each permutation,
#' or the prespecified dimension if `m` is fixed. A permutation with no
#' estimable candidate makes the affected test unavailable. Monte Carlo SE
#' is `sqrt(p * (1 - p) / nperm)` for complete usable sampled draws,
#' zero for complete exact enumeration, and NA for incomplete tests.
#' The supplementary parametric Pillai p-value is only returned for
#' fixed m with numeric permutations, conditional on classical assumptions.
#' LOO accuracy uses full-data PCoA and is not nested or external validation.
#' The result also records dimension_selection, dimension_limit, permutation_plan,
#' permutation_null and prediction_caution; tests include counts of generated,
#' valid and failed draws and the sampling mode.
#'
#' @param d A `"dist"` object, a symmetric dissimilarity matrix, or a
#'   community matrix (sites x species). In the last case `distance`
#'   must be supplied.
#' @param grouping A factor (or vector coerced to a factor) with the
#'   *a priori* group of each site.
#' @param m Number of PCoA axes to use. If `NULL` (default), `m` is
#'   chosen by leave-one-out classification success over
#'   `1..m_max`.
#' @param m_max Maximum number of PCoA axes considered when `m` is
#'   chosen automatically. Default: at most 10 positive axes, bounded by n minus
#'   the number of groups minus one; extended to a supplied fixed m.
#' @param correction Correction for negative eigenvalues in the PCoA:
#'   `"lingoes"` (default), `"none"` or `"cailliez"`. Passed to
#'   `EO_pcoa()`; the Cailliez warning of class
#'   `"EO_cailliez_warning"` applies.
#' @param distance Dissimilarity method passed to `vegan::vegdist()`
#'   when `d` is a community matrix (e.g. `"bray"`).
#' @param permutations Number of permutations (or an EO_permutation_plan) for the tests of the
#'   classification success and of the trace statistic.
#' @param seed Seed for the random number generator (reproducibility
#'   of the permutation tests). If `NULL`, the global RNG state is
#'   used.
#'
#' @return An object of class `"EO_cap"`, a list with:
#'   \describe{
#'     \item{`m`, `m_max`}{Number of PCoA axes used and the maximum
#'       considered.}
#'     \item{`accuracy_by_m`}{Data frame with the leave-one-out
#'       classification success (proportion and percent) for each
#'       `m` from 1 to `m_max`.}
#'     \item{`loo_accuracy`, `loo_percent`}{Leave-one-out
#'       classification success at the chosen `m` (proportion and
#'       percent).}
#'     \item{`confusion`}{Confusion matrix of the leave-one-out
#'       classification at the chosen `m` (rows: true group, columns:
#'       predicted group).}
#'     \item{`per_class_accuracy`}{Leave-one-out classification
#'       success per group (percent).}
#'     \item{`canonical_scores`}{Canonical (discriminant) scores of
#'       the sites.}
#'     \item{`canonical_correlations`}{Canonical correlations of the
#'       discriminant axes.}
#'     \item{`trace_statistic`}{Sum of the squared canonical
#'       correlations.}
#'     \item{`variance_explained_m`}{Percentage of the positive PCoA
#'       eigenvalue sum carried by the first `m` axes.}
#'     \item{`tests`}{Data frame with the permutation tests of the
#'       classification success and of the trace statistic: observed
#'       statistic, p-value, Monte Carlo standard error and number of
#'       permutations.}
#'     \item{`manova_pillai_p`}{P-value of Pillai's trace from the
#'       MANOVA of the first `m` axes on the grouping (supplementary;
#'       `NA` for selected m, an explicit plan, or if it cannot be computed).}
#'     \item{`pcoa`}{The fitted `EO_pcoa()` object.}
#'     \item{`permutations`, `seed`}{Settings used.}
#'     \item{`method_note`}{Character string stating that this is the
#'       CAP of Anderson & Willis (2003), not dbRDA / `capscale()`.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Anderson MJ, Willis TJ (2003). Canonical analysis of principal
#' coordinates: a useful method of constrained ordination for ecology.
#' *Ecology* 84: 511-525.
#' \doi{10.1890/0012-9658(2003)084[0511:CAOPCA]2.0.CO;2}
#'
#' Legendre P, Anderson MJ (1999). Distance-based redundancy analysis:
#' testing multispecies responses in multifactorial ecological
#' experiments. *Ecological Monographs* 69: 1-24.
#' \doi{10.1890/0012-9615(1999)069[0001:DBRATM]2.0.CO;2}
#'
#' @examples
#' # Ecological example: dune meadow vegetation, groups = Management
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_cap(dune, grouping = dune.env$Management,
#'                 distance = "bray", permutations = 99, seed = 1)
#'   eo
#'   eo$accuracy_by_m
#' }
#'
#' # Agronomic example: weed flora under three management systems
#' # (DIC), simulated with a fixed seed
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' grp_weed <- factor(rep(c("Convencional", "Plantio_direto", "Organico"),
#'                         each = 4))
#' eo_weed <- EO_cap(x_weed, grouping = grp_weed, distance = "bray",
#'                    permutations = 99, seed = 1)
#' eo_weed$confusion
#'
#' # Diagnostic example: 2 x 2 factorial with known effects; the four
#' # combinations are well separated, so classification should be high
#' sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
#' eo_f <- EO_cap(sim$x, grouping = sim$env$group, distance = "bray",
#'                 permutations = 99, seed = 1)
#' eo_f$m
#' eo_f$loo_accuracy
#'
#' @export
EO_cap <- function(d, grouping, m = NULL, m_max = NULL,
                   correction = c("lingoes", "none", "cailliez"),
                   distance = NULL, permutations = 999, seed = NULL) {
  call <- match.call()
  correction <- match.arg(correction)
  plan <- eo_perm_input(permutations)
  pc <- EO_pcoa(d, correction = correction, distance = distance)
  eig <- pc$eigenvalues
  positive <- eig[is.finite(eig) & eig > sqrt(.Machine$double.eps)]
  n_pos <- min(length(positive), ncol(pc$site_scores))
  if (n_pos < 1L) stop("PCoA has no positive eigenvalue.", call. = FALSE)
  X <- pc$site_scores[, seq_len(n_pos), drop = FALSE]
  n <- nrow(X)
  grouping <- eo_validate_site_factor(grouping, n, rownames(X), "grouping")
  G <- nlevels(grouping)
  if (G < 2L) stop("`grouping` must have at least two levels.", call. = FALSE)
  if (any(table(grouping) < 2L)) {
    stop("Every group must have at least two sites for leave-one-out cross-validation.", call. = FALSE)
  }
  # One training observation is removed in each CV fold.
  upper <- min(n_pos, n - G - 1L)
  if (upper < 1L) stop("Insufficient residual degrees of freedom for CAP.", call. = FALSE)
  fixed <- !is.null(m)
  check_m <- function(v, name) {
    if (!is.numeric(v) || length(v) != 1L || !is.finite(v) ||
        v != floor(v) || v < 1L || v > upper) {
      stop("`", name, "` must be an integer between 1 and ", upper,
           " (positive axes and leave-one-out residual rank).", call. = FALSE)
    }
    as.integer(v)
  }
  if (fixed) m <- check_m(m, "m")
  if (is.null(m_max)) m_max <- max(min(10L, upper), if (fixed) m else 1L)
  m_max <- check_m(m_max, "m_max")
  # Preserve support for fixed m outside the diagnostic profile.
  candidates <- seq_len(m_max)
  indices <- eo_perm_arg(plan, n, rownames(X))
  # Dimension selection is deterministic given a grouping. Failed candidates
  # are recorded rather than promoted to zero accuracy.
  profile <- function(g, dims) {
    lapply(dims, function(mm) eo_cap_candidate(X[, seq_len(mm), drop = FALSE], g))
  }
  observed <- profile(grouping, candidates)
  acc <- vapply(observed, function(z) z$accuracy, numeric(1))
  accuracy_by_m <- data.frame(m = candidates, accuracy = acc, percent = 100 * acc,
    status = vapply(observed, function(z) z$status, character(1)))
  if (!fixed && !any(is.finite(acc))) stop("No estimable CAP dimension.", call. = FALSE)
  m_chosen <- if (fixed) m else which.max(acc)
  chosen <- if (m_chosen <= m_max) observed[[m_chosen]] else profile(grouping, m_chosen)[[1L]]
  if (!is.finite(chosen$accuracy)) stop("Selected CAP dimension is not estimable: ", chosen$status, call. = FALSE)
  Xm <- X[, seq_len(m_chosen), drop = FALSE]
  # Fit in the original coordinate units for compatibility with existing scores.
  ld <- MASS::lda(Xm, grouping = grouping, tol = sqrt(.Machine$double.eps))
  canonical_scores <- stats::predict(ld, Xm)$x
  rownames(canonical_scores) <- rownames(Xm)
  canonical_correlations <- eo_cap_correlations(Xm, grouping)
  trace_statistic <- sum(canonical_correlations^2)
  confusion <- table(True = grouping, Predicted = chosen$predicted)
  per_class <- 100 * diag(prop.table(confusion, margin = 1L))
  names(per_class) <- rownames(confusion)
  variance_explained_m <- 100 * sum(positive[seq_len(m_chosen)]) / sum(positive)
  # A classical parametric p-value is supplementary only for prespecified m
  # and independent rows. A plan is not a certificate of these assumptions.
  manova_p <- if (fixed && !inherits(plan, "EO_permutation_plan")) tryCatch({
    summary(stats::manova(Xm ~ grouping), test = "Pillai")$stats["grouping", "Pr(>F)"]
  }, error = function(e) NA_real_) else NA_real_
  eo_set_seed(seed)
  B <- if (is.matrix(indices)) nrow(indices) else indices
  perm_acc <- perm_trace <- rep(NA_real_, B)
  perm_m <- rep(NA_integer_, B)
  for (j in seq_len(B)) {
    g <- grouping[if (is.matrix(indices)) indices[j, ] else sample.int(n)]
    dims <- if (fixed) m_chosen else candidates
    prof <- profile(g, dims)
    ap <- vapply(prof, function(z) z$accuracy, numeric(1))
    if (!any(is.finite(ap))) next
    k <- which.max(ap)
    perm_m[j] <- dims[k]
    perm_acc[j] <- ap[k]
    perm_trace[j] <- tryCatch(sum(eo_cap_correlations(X[, seq_len(dims[k]), drop = FALSE], g)^2),
                              error = function(e) NA_real_)
  }
  mode <- if (inherits(plan, "EO_permutation_plan")) plan$mode else "monte_carlo"
  tests <- rbind(eo_cap_test("loo_accuracy", chosen$accuracy, perm_acc, mode),
                 eo_cap_test("trace", trace_statistic, perm_trace, mode))
  if (any(tests$n_failed > 0L)) warning("CAP permutation failures: affected p-values and MC SE are unavailable.", call. = FALSE)
  out <- list(m = m_chosen, m_max = m_max, accuracy_by_m = accuracy_by_m,
    loo_accuracy = chosen$accuracy, loo_percent = 100 * chosen$accuracy,
    confusion = confusion, per_class_accuracy = per_class,
    canonical_scores = canonical_scores, canonical_correlations = canonical_correlations,
    trace_statistic = trace_statistic, variance_explained_m = variance_explained_m,
    tests = tests, manova_pillai_p = as.numeric(manova_p), pcoa = pc,
    permutations = eo_perm_requested(plan), seed = seed,
    dimension_selection = if (fixed) "fixed" else "loo_selected",
    dimension_limit = upper, permutation_plan = if (inherits(plan, "EO_permutation_plan")) plan else NULL,
    permutation_null = data.frame(m = perm_m, loo_accuracy = perm_acc, trace = perm_trace),
    prediction_caution = paste("LOO classification is conditional on full-data PCoA and, when selected, m tuning.",
                               "It is not external or nested predictive validation."),
    method_note = paste0("Group CAP of Anderson & Willis (2003): PCoA followed by linear ",
      "discriminant analysis on the first m axes. This is NOT dbRDA ",
      "(Legendre & Anderson 1999) and NOT vegan::capscale()."), call = call)
  class(out) <- "EO_cap"
  out
}

# Check full within-group rank and all leave-one-out training ranks. The
# deletion of row i downdates the pooled scatter by n_g/(n_g-1) * r_i r_i'.
eo_cap_candidate <- function(X, g) {
  fail <- function(reason) list(accuracy = NA_real_, status = reason)
  tryCatch({
    Xc <- scale(X, center = TRUE, scale = FALSE)
    sc <- sqrt(colSums(Xc^2))
    if (any(!is.finite(sc) | sc <= 0)) return(fail("constant axis"))
    Z <- sweep(Xc, 2L, sc, "/")
    R <- Z
    for (lev in levels(g)) {
      at <- which(g == lev)
      R[at, ] <- sweep(Z[at, , drop = FALSE], 2L, colMeans(Z[at, , drop = FALSE]), "-")
    }
    q <- qr(R, tol = sqrt(.Machine$double.eps))
    if (q$rank < ncol(R)) return(fail("within-group rank deficiency"))
    h <- rowSums(qr.Q(q)^2)
    ng <- as.numeric(table(g)[as.character(g)])
    if (any(h * ng / (ng - 1) >= 1 - sqrt(.Machine$double.eps))) {
      return(fail("leave-one-out rank deficiency"))
    }
    cv <- MASS::lda(X, grouping = g, CV = TRUE, tol = sqrt(.Machine$double.eps))
    if (any(!is.finite(cv$posterior))) return(fail("non-finite posterior"))
    pred <- factor(colnames(cv$posterior)[max.col(cv$posterior, ties.method = "first")], levels = levels(g))
    if (anyNA(pred)) return(fail("missing prediction"))
    list(accuracy = mean(pred == g), status = "ok", predicted = pred)
  }, error = function(e) fail(conditionMessage(e)),
     warning = function(w) fail(conditionMessage(w)))
}

# Singular values of the cross-product of orthonormal bases are canonical
# correlations. The centered coordinate basis is orthogonal to the intercept.
# This avoids treating the MASS between/within mean-square ratio as H/E.
eo_cap_correlations <- function(X, g) {
  Z <- scale(X, center = TRUE, scale = FALSE)
  q <- qr(Z, tol = sqrt(.Machine$double.eps))
  if (q$rank != ncol(Z)) stop("Rank-deficient CAP coordinates.", call. = FALSE)
  H <- stats::model.matrix(~ g - 1)
  H <- sweep(H, 2L, sqrt(colSums(H)), "/")
  d <- svd(crossprod(qr.Q(q), H), nu = 0L, nv = 0L)$d
  pmin(1, pmax(0, d[seq_len(min(ncol(Z), nlevels(g) - 1L))]))
}

eo_cap_test <- function(name, observed, null, mode) {
  B <- length(null)
  valid <- sum(is.finite(null))
  # Conditioning on successful permutations may invalidate exchangeability.
  # Do not treat failures as non-exceedances or claim exactness on a subset.
  p <- if (B > 0L && valid == B) {
    (1 + sum(null >= observed - 64 * .Machine$double.eps * max(1, abs(observed)))) / (1 + B)
  } else NA_real_
  se <- if (is.na(p)) NA_real_ else if (identical(mode, "exact")) 0 else eo_mc_se(p, B)
  data.frame(statistic = name, observed = observed, p_value = p, mc_se = se,
    nperm = valid, n_generated = B, n_failed = B - valid,
    mode = if (valid == B) mode else "incomplete", stringsAsFactors = FALSE)
}

#' @rdname EO_cap
#' @param x An object of class `"EO_cap"`.
#' @param ... Ignored.
#' @export
print.EO_cap <- function(x, ...) {
  cat("EcoOrd canonical analysis of principal coordinates (CAP)\n")
  cat("  Anderson & Willis (2003); NOT dbRDA / vegan::capscale()\n")
  cat(sprintf("  Axes used (m): %d of %d considered; variance of the first m axes: %.1f%%\n",
              x$m, x$m_max, x$variance_explained_m))
  cat(sprintf("  Leave-one-out classification success: %.1f%%\n",
              x$loo_percent))
  cat(sprintf("  Permutation test (classification): p = %.4f (Monte Carlo SE %.4f, %d permutations)\n",
              x$tests$p_value[1L], x$tests$mc_se[1L], x$tests$nperm[1L]))
  cat(sprintf("  Permutation test (trace): p = %.4f (Monte Carlo SE %.4f, %d permutations); MANOVA (Pillai) p = %s\n",
              x$tests$p_value[2L], x$tests$mc_se[2L], x$tests$nperm[2L],
              if (is.na(x$manova_pillai_p)) "NA" else sprintf("%.4f", x$manova_pillai_p)))
  if (!is.null(x$prediction_caution)) cat("  ", x$prediction_caution, "\n", sep = "")
  if (!is.null(x$dimension_selection)) cat("  Dimension selection: ", x$dimension_selection, "\n", sep = "")
  if (x$m >= nrow(x$canonical_scores) / 2) {
    cat("  Caution: m is at least half the number of sites; the\n")
    cat("  classification success may be optimistic (overfitting).\n")
    cat("  Inspect x$accuracy_by_m before trusting a large m.\n")
  }
  invisible(x)
}
