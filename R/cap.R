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
#' profile. Only axes with positive eigenvalues are candidates.
#'
#' **Canonical scores and correlations.** The final discriminant
#' analysis (without cross-validation) on the first `m` axes gives
#' the canonical scores (`predict(lda)$x`) and the singular values
#' `svd` of `MASS::lda()`. The canonical correlations are
#' `sqrt(svd^2 / (1 + svd^2))`. The trace statistic is the sum of
#' the squared canonical correlations.
#'
#' **Permutation tests.** Group labels are permuted `permutations`
#' times. For each permutation the whole `m`-selection is repeated
#' (as in the reference implementation) and the best leave-one-out
#' classification success is recorded; the p-value of the observed
#' success is `(1 + N_ge) / (1 + nperm)`, where `N_ge` is the number
#' of permutations with a success at least as large as the observed
#' one. The trace statistic is tested the same way, at the chosen
#' `m`. Every
#' p-value is reported with its Monte Carlo standard error
#' `sqrt(p * (1 - p) / nperm)`. A multivariate analysis of variance
#' of the first `m` axes on the grouping (Pillai's trace) is also
#' reported, as in the reference implementation.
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
#'   chosen automatically. Default: the smaller of 10 and the number
#'   of positive eigenvalues.
#' @param correction Correction for negative eigenvalues in the PCoA:
#'   `"lingoes"` (default), `"none"` or `"cailliez"`. Passed to
#'   `EO_pcoa()`; the Cailliez warning of class
#'   `"EO_cailliez_warning"` applies.
#' @param distance Dissimilarity method passed to `vegan::vegdist()`
#'   when `d` is a community matrix (e.g. `"bray"`).
#' @param permutations Number of permutations for the tests of the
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
#'     \item{`variance_explained_m`}{Percentage of the total PCoA
#'       eigenvalue sum carried by the first `m` axes.}
#'     \item{`tests`}{Data frame with the permutation tests of the
#'       classification success and of the trace statistic: observed
#'       statistic, p-value, Monte Carlo standard error and number of
#'       permutations.}
#'     \item{`manova_pillai_p`}{P-value of Pillai's trace from the
#'       MANOVA of the first `m` axes on the grouping (supplementary;
#'       `NA` if it cannot be computed).}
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
  permutations <- eo_validate_permutations(permutations)
  pc <- EO_pcoa(d, correction = correction, distance = distance)
  X_all <- pc$site_scores
  eig <- pc$eigenvalues
  eps <- sqrt(.Machine$double.eps)
  n_pos <- sum(eig > eps)
  if (n_pos < 1L) stop("PCoA has no positive eigenvalue.", call. = FALSE)
  X <- X_all[, seq_len(n_pos), drop = FALSE]
  n <- nrow(X)
  grouping <- factor(grouping)
  if (length(grouping) != n) {
    stop("`grouping` must have one entry per site.", call. = FALSE)
  }
  if (nlevels(grouping) < 2L) {
    stop("`grouping` must have at least two levels.", call. = FALSE)
  }
  if (any(table(grouping) < 2L)) {
    stop("Every group must have at least two sites for leave-one-out ",
         "cross-validation.", call. = FALSE)
  }
  if (is.null(m_max)) m_max <- min(10L, n_pos)
  m_max <- as.integer(m_max)
  if (m_max < 1L || m_max > n_pos) {
    stop("`m_max` must be between 1 and the number of positive PCoA axes (",
         n_pos, ").", call. = FALSE)
  }
  ## Leave-one-out classification success for one value of m.
  loo_accuracy <- function(Xm, g) {
    ld_cv <- MASS::lda(Xm, grouping = g, CV = TRUE, tol = 1e-25)
    mean(ld_cv$class == g)
  }
  acc_by_m <- vapply(seq_len(m_max), function(mm) {
    loo_accuracy(X[, seq_len(mm), drop = FALSE], grouping)
  }, numeric(1))
  accuracy_by_m <- data.frame(
    m = seq_len(m_max),
    accuracy = acc_by_m,
    percent = 100 * acc_by_m,
    stringsAsFactors = FALSE
  )
  if (is.null(m)) {
    m_chosen <- which.max(acc_by_m)  ## smallest m on ties
  } else {
    m_chosen <- as.integer(m)
    if (length(m_chosen) != 1L || is.na(m_chosen) ||
        m_chosen < 1L || m_chosen > n_pos) {
      stop("`m` must be between 1 and the number of positive PCoA axes (",
           n_pos, ").", call. = FALSE)
    }
  }
  Xm <- X[, seq_len(m_chosen), drop = FALSE]
  ld_cv <- MASS::lda(Xm, grouping = grouping, CV = TRUE, tol = 1e-25)
  ld <- MASS::lda(Xm, grouping = grouping, tol = 1e-25)
  loo_accuracy_chosen <- mean(ld_cv$class == grouping)
  confusion <- table(True = grouping, Predicted = ld_cv$class)
  per_class <- 100 * diag(prop.table(confusion, margin = 1L))
  names(per_class) <- rownames(confusion)
  canonical_scores <- stats::predict(ld, Xm)$x
  rownames(canonical_scores) <- rownames(Xm)
  svd <- ld$svd
  ## At most (n_groups - 1) discriminant axes exist; MASS::lda() with
  ## a very small tolerance can return extra numerically-zero singular
  ## values, which are dropped here.
  n_canonical <- min(nlevels(grouping) - 1L, m_chosen)
  svd <- svd[seq_len(n_canonical)]
  canonical_correlations <- sqrt(svd^2 / (1 + svd^2))
  trace_statistic <- sum(canonical_correlations^2)
  variance_explained_m <- 100 * sum(eig[seq_len(m_chosen)]) / sum(eig)
  ## MANOVA of the first m axes on the grouping (supplementary).
  manova_p <- tryCatch({
    mv <- stats::manova(Xm ~ grouping)
    sm <- summary(mv, test = "Pillai")
    sm$stats["grouping", "Pr(>F)"]
  }, error = function(e) NA_real_)
  ## Permutation tests: whole m-selection repeated per permutation,
  ## as in BiodiversityR::CAPdiscrim(); trace tested at chosen m.
  eo_set_seed(seed)
  perm_acc <- numeric(permutations)
  perm_trace <- numeric(permutations)
  for (j in seq_len(permutations)) {
    g_perm <- grouping[sample.int(n)]
    acc_p <- vapply(seq_len(m_max), function(mm) {
      loo_accuracy(X[, seq_len(mm), drop = FALSE], g_perm)
    }, numeric(1))
    perm_acc[j] <- max(acc_p)
    ld_p <- tryCatch(
      MASS::lda(Xm, grouping = g_perm, tol = 1e-25),
      error = function(e) NULL)
    perm_trace[j] <- if (is.null(ld_p)) NA_real_ else {
      sum((ld_p$svd^2 / (1 + ld_p$svd^2)))
    }
  }
  p_acc <- (1 + sum(perm_acc >= loo_accuracy_chosen)) / (1 + permutations)
  p_trace <- (1 + sum(perm_trace >= trace_statistic, na.rm = TRUE)) /
    (1 + permutations)
  tests <- data.frame(
    statistic = c("loo_accuracy", "trace"),
    observed = c(loo_accuracy_chosen, trace_statistic),
    p_value = c(p_acc, p_trace),
    mc_se = eo_mc_se(c(p_acc, p_trace), permutations),
    nperm = permutations,
    stringsAsFactors = FALSE
  )
  out <- list(
    m = m_chosen,
    m_max = m_max,
    accuracy_by_m = accuracy_by_m,
    loo_accuracy = loo_accuracy_chosen,
    loo_percent = 100 * loo_accuracy_chosen,
    confusion = confusion,
    per_class_accuracy = per_class,
    canonical_scores = canonical_scores,
    canonical_correlations = canonical_correlations,
    trace_statistic = trace_statistic,
    variance_explained_m = variance_explained_m,
    tests = tests,
    manova_pillai_p = as.numeric(manova_p),
    pcoa = pc,
    permutations = permutations,
    seed = seed,
    method_note = paste0(
      "CAP of Anderson & Willis (2003): PCoA followed by linear ",
      "discriminant analysis on the first m axes, m chosen by ",
      "leave-one-out classification success. This is NOT dbRDA ",
      "(Legendre & Anderson 1999) and NOT vegan::capscale()."),
    call = call
  )
  class(out) <- "EO_cap"
  out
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
  cat(sprintf("  Permutation test (trace): p = %.4f; MANOVA (Pillai) p = %s\n",
              x$tests$p_value[2L],
              if (is.na(x$manova_pillai_p)) "NA" else sprintf("%.4f", x$manova_pillai_p)))
  if (x$m >= nrow(x$canonical_scores) / 2) {
    cat("  Caution: m is at least half the number of sites; the\n")
    cat("  classification success may be optimistic (overfitting).\n")
    cat("  Inspect x$accuracy_by_m before trusting a large m.\n")
  }
  invisible(x)
}
