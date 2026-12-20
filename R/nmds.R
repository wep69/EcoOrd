#' Non-metric multidimensional scaling (NMDS)
#'
#' @description
#' `EO_nmds()` runs non-metric multidimensional scaling (Kruskal 1964;
#' Legendre & Legendre 2012, section 9.4) via `vegan::metaMDS()` for the
#' reported solution, and adds the distribution of stress over random
#' starts (via `vegan::monoMDS()`) for each number of dimensions, so the
#' choice of `k` is documented rather than asserted.
#'
#' @details
#' NMDS preserves the rank order of the dissimilarities, not their
#' magnitudes, so it is appropriate for any dissimilarity, including
#' semimetric ones such as Bray-Curtis. The solution depends on the
#' random starts: `metaMDS()` tries `trymax` starts (here set to
#' `nstarts`) and keeps the best. `EO_nmds()` additionally runs its own
#' random starts with `vegan::monoMDS()` and records the distribution
#' of stress (minimum, median, maximum, number of convergences) for
#' `k = 1, 2, 3`, with fewer starts for `k > 2` to keep the cost down.
#' A start is counted as converged when `monoMDS()` terminates by a
#' stress criterion (`icause != 1`; `icause == 1` means the maximum
#' number of iterations was reached).
#'
#' As a rule of thumb (Kruskal 1964), stress below 0.05 is excellent,
#' 0.05-0.10 good, 0.10-0.20 usable with caution, and above 0.20 the
#' configuration may be a poor representation of the dissimilarities;
#' `EO_nmds()` warns when the final stress exceeds 0.20 on the known global monoMDS stress-1 scale. These thresholds are sample-size-dependent heuristics.
#'
#' Species scores are weighted averages of the site scores (as computed
#' by `vegan::metaMDS()`); they are only available when the input is a
#' community matrix with `distance`, not when the input is already a
#' dissimilarity object.
#'
#' @param d A `"dist"` object, a symmetric dissimilarity matrix, or a
#'   community matrix (sites x species). In the last case `distance`
#'   must be supplied.
#' @param k Number of dimensions of the reported solution.
#' @param nstarts Number of random starts. Passed as `trymax` to
#'   `vegan::metaMDS()` and used for the stress distribution (reduced
#'   to at least 3 starts for `k > 2`).
#' @param seed Seed for the random number generator (reproducibility).
#'   If `NULL`, the global RNG state is used.
#' @param distance Dissimilarity method passed to `vegan::vegdist()`
#'   when `d` is a community matrix (e.g. `"bray"`).
#' @param ... Further arguments passed to `vegan::metaMDS()`
#'   (e.g. `model`, `weakties`, `maxit`). `trymax` and
#'   `autotransform` may be overridden here; by default
#'   `autotransform = FALSE` so the dissimilarity is used as supplied.
#'
#' @return An object of class `"EO_nmds"`, a list with:
#'   \describe{
#'     \item{`site_scores`}{Site scores (configuration) in `k`
#'       dimensions.}
#'     \item{`species_scores`}{Species scores (weighted averages), or
#'       `NULL` when the input was a dissimilarity object.}
#'     \item{`stress`}{Final stress of the reported solution.}
#'     \item{`stress1_proportion`, `stress_screen_comparable`,
#'       `stress_screen_engine`, `n_sites`}{Metadata for interpretation
#'       and dimensional screening.}
#'     \item{`stress_table`}{Data frame with the stress distribution
#'       over random starts for `k = 1, 2, 3`: minimum, median and
#'       maximum stress and number of converged starts.}
#'     \item{`shepard`}{Shepard data: observed dissimilarity,
#'       ordination distance and fitted disparity (`dhat`) for every
#'       pair of sites.}
#'     \item{`converged`}{Whether the best solution was repeated in at
#'       least one other random start (stability indicator: in
#'       `vegan::metaMDS()` `converged` counts how many times the best
#'       solution was repeated among the tries).}
#'     \item{`n_best_repeated`}{How many times the best solution was
#'       repeated among the random starts (the `converged` count of
#'       `vegan::metaMDS()`).}
#'     \item{`k`, `nstarts`, `seed`}{Settings used.}
#'     \item{`x`}{The community matrix, when `d` was supplied as a
#'       community matrix with `distance`; `NULL` otherwise. Kept so
#'       `EO_bootstrap()` can resample species.}
#'     \item{`distance_method`}{The dissimilarity method used when `d`
#'       was a community matrix; `NULL` otherwise.}
#'     \item{`dist`}{The `"dist"` object analysed (kept so
#'       `EO_bootstrap()` can resample sites when the input was a
#'       dissimilarity object).}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Kruskal JB (1964). Nonmetric multidimensional scaling: a numerical
#' method. *Psychometrika* 29: 115-129.
#' \doi{10.1007/BF02289694}
#'
#' Kruskal JB (1964). Multidimensional scaling by optimizing goodness
#' of fit to a nonmetric hypothesis. *Psychometrika* 29: 1-27.
#' \doi{10.1007/BF02289565}
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: dune meadow vegetation, Bray-Curtis, k = 2
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
#'   eo
#'   EO_table(eo)
#' }
#'
#' # Agronomic example: weed flora under three management systems (DIC),
#' # simulated with a fixed seed
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' eo_weed <- EO_nmds(x_weed, distance = "bray", k = 2, nstarts = 5, seed = 1)
#' eo_weed$stress
#'
#' # Diagnostic example: community simulated along a known gradient;
#' # the first NMDS axis should recover the gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_nmds(sim$x, distance = "bray", k = 2, nstarts = 5, seed = 1)
#' cor(eo_g$site_scores[, 1], sim$gradient)
#' \dontrun{
#' # Heavier run: 50 random starts on the dune data (too slow for the
#' # routine check, so it is not executed by R CMD check)
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo_big <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 50, seed = 1)
#'   eo_big$stress_table
#' }
#' }
#'
#' @export
EO_nmds <- function(d, k = 2, nstarts = 20, seed = NULL, distance = NULL,
                    ...) {
  call <- match.call()
  d_orig <- d
  is_comm <- is.matrix(d_orig) || is.data.frame(d_orig)
  if (!is.null(distance) && !is_comm && !inherits(d_orig, "dist")) {
    stop("`distance` requires a community matrix as `d`.", call. = FALSE)
  }
  d <- eo_as_dist(d, distance = distance, what = "d")
  n <- attr(d, "Size")
  k <- as.integer(k)
  if (length(k) != 1L || is.na(k) || k < 1L || k >= n) {
    stop("`k` must be an integer between 1 and ", n - 1L, ".", call. = FALSE)
  }
  nstarts <- as.integer(nstarts)
  if (length(nstarts) != 1L || is.na(nstarts) || nstarts < 1L) {
    stop("`nstarts` must be a positive integer.", call. = FALSE)
  }
  if (!is.null(seed)) {
    if (length(seed) != 1L || is.na(seed)) {
      stop("`seed` must be a single number.", call. = FALSE)
    }
    set.seed(seed)
  }
  dots <- list(...)
  # Only the default global monoMDS stress-1 geometry on the stored
  # dissimilarities can be compared to the separate monoMDS screen.
  default_engine <- is.null(dots$engine) || identical(dots$engine, "monoMDS")
  stress1 <- default_engine && (is.null(dots$model) || identical(dots$model, "global")) &&
    (is.null(dots$stress) || identical(as.numeric(dots$stress), 1))
  comparable <- default_engine && all(names(dots) %in% c("try", "trymax", "trace", "autotransform", "engine", "wascores", "expand")) &&
    (is.null(dots$autotransform) || identical(dots$autotransform, FALSE))
  if (is.null(dots$trymax)) dots$trymax <- nstarts
  if (is.null(dots$autotransform)) dots$autotransform <- FALSE
  if (is.null(dots$trace)) dots$trace <- 0

  ## Reported solution. Species scores need the community matrix, so
  ## metaMDS is run on it when available.
  comm <- if (is_comm && !is.null(distance)) {
    eo_validate_community(d_orig, "d")
  } else {
    NULL
  }
  distance_method <- if (!is.null(comm)) distance else NULL
  fit <- NULL
  if (!is.null(comm)) {
    fit <- do.call(vegan::metaMDS,
                   c(list(comm, k = k, distance = distance), dots))
  } else {
    fit <- do.call(vegan::metaMDS, c(list(d, k = k), dots))
  }

  ## Stress distribution over random starts, for k = 1, 2, 3.
  stress_rows <- lapply(1:3, function(kk) {
    ns <- if (kk <= 2L) nstarts else max(3L, nstarts %/% 4L)
    stresses <- rep(NA_real_, ns)
    n_conv <- 0L
    for (i in seq_len(ns)) {
      m <- tryCatch(vegan::monoMDS(d, k = kk),
                    error = function(e) NULL)
      if (!is.null(m) && is.finite(m$stress)) {
        stresses[i] <- m$stress
        if (!is.null(m$icause) && m$icause != 1L) n_conv <- n_conv + 1L
      }
    }
    data.frame(
      k = kk,
      nstarts = ns,
      stress_min = suppressWarnings(min(stresses, na.rm = TRUE)),
      stress_median = suppressWarnings(stats::median(stresses, na.rm = TRUE)),
      stress_max = suppressWarnings(max(stresses, na.rm = TRUE)),
      n_converged = n_conv
    )
  })
  stress_table <- do.call(rbind, stress_rows)
  stress_table$stress_min[is.infinite(stress_table$stress_min)] <- NA_real_
  stress_table$stress_max[is.infinite(stress_table$stress_max)] <- NA_real_

  species_scores <- tryCatch(
    vegan::scores(fit, display = "species"),
    error = function(e) NULL
  )
  ## With a dissimilarity input there are no species scores: vegan
  ## returns an empty list rather than NULL, so normalise to NULL.
  if (!is.matrix(species_scores)) species_scores <- NULL
  shepard <- NULL
  if (!is.null(fit$diss) && !is.null(fit$dist) && !is.null(fit$dhat) &&
      length(fit$diss) == length(fit$dist) &&
      length(fit$diss) == length(fit$dhat)) {
    shepard <- data.frame(
      dissimilarity = fit$diss,
      ordination_distance = fit$dist,
      dhat = fit$dhat
    )
  }

  stress <- fit$stress
  if (stress1 && is.finite(stress) && stress > 0.2) {
    warning(sprintf(paste0(
      "Final stress is %.3f (> 0.20): the %d-dimensional configuration ",
      "may be a poor representation of the dissimilarities. Consider more ",
      "dimensions, a different dissimilarity, or checking for outliers."),
      stress, k), call. = FALSE)
  }

  out <- list(
    site_scores = fit$points,
    species_scores = species_scores,
    stress = stress,
    stress1_proportion = stress1,
    stress_screen_comparable = comparable,
    stress_screen_engine = "monoMDS default global stress-1",
    n_sites = n,
    stress_table = stress_table,
    shepard = shepard,
    converged = isTRUE(fit$converged > 0),
    n_best_repeated = as.integer(fit$converged),
    k = k,
    nstarts = nstarts,
    seed = seed,
    x = comm,
    distance_method = distance_method,
    dist = d,
    call = call
  )
  class(out) <- "EO_nmds"
  out
}

#' @rdname EO_nmds
#' @param x An object of class `"EO_nmds"`.
#' @param ... Ignored.
#' @export
print.EO_nmds <- function(x, ...) {
  cat("EcoOrd non-metric multidimensional scaling (NMDS)\n")
  cat("  Sites:", nrow(x$site_scores), " Dimensions:", x$k, "\n")
  cat(sprintf("  Final stress: %.4f (best solution repeated %d time(s))\n",
              x$stress, x$n_best_repeated))
  cat("  Stress by k (random starts):\n")
  print(x$stress_table, row.names = FALSE)
  invisible(x)
}
