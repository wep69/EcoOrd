#' Permutation tests of community differences (PERMANOVA, ANOSIM, Mantel)
#'
#' @description
#' `EO_test()` is the single dispatch point for the permutation tests
#' of the package: PERMANOVA (`vegan::adonis2()`), ANOSIM
#' (`vegan::anosim()`), the Mantel test and the partial Mantel test
#' (`vegan::mantel()`, `vegan::mantel.partial()`). The test is chosen
#' with `test =`, and every p-value is reported with its Monte Carlo
#' standard error `sqrt(p * (1 - p) / nperm)`.
#'
#' @details
#' **Which test.** PERMANOVA (Anderson 2001) tests whether the
#' centroids of *a priori* groups differ, on a dissimilarity, by
#' partitioning sums of squares; it is sensitive to differences in
#' dispersion as well as in location. ANOSIM tests whether the
#' between-group dissimilarities are larger than the within-group
#' ones, on the ranks of the dissimilarities. The Mantel test tests
#' the correlation between two dissimilarity matrices; the partial
#' Mantel test correlates two matrices while controlling for a third.
#' The three answer different questions and are not interchangeable.
#'
#' **Arguments per test.** `test = "permanova"` needs `formula` and
#' `data` (e.g. `dune ~ Management`), or `x` (community matrix or
#' dissimilarity) with `grouping`. `test = "anosim"` needs `x` and
#' `grouping`. `test = "mantel"` needs `x` and `y` (dissimilarity
#' objects, symmetric matrices, or community matrices, in which case
#' `distance` is applied to both). `test = "mantel_partial"` needs
#' `x`, `y` and `z`. `strata` restricts the permutations within
#' blocks (e.g. the blocks of a randomised block design); `by` is
#' passed to `vegan::adonis2()` for sequential (`"terms"`) or
#' marginal (`"margin"`) tests.
#'
#' @param test Which test: `"permanova"`, `"anosim"`, `"mantel"` or
#'   `"mantel_partial"`.
#' @param x For `"permanova"` and `"anosim"`, a community matrix
#'   (sites x species) or a `"dist"` object; for `"mantel"` and
#'   `"mantel_partial"`, the first dissimilarity object, symmetric
#'   matrix or community matrix.
#' @param y Second dissimilarity object, symmetric matrix or community
#'   matrix (Mantel tests only).
#' @param z Third dissimilarity object, symmetric matrix or community
#'   matrix (partial Mantel only).
#' @param grouping A factor (or vector coerced to a factor) with the
#'   group of each site (PERMANOVA without `formula`, ANOSIM).
#' @param formula A formula such as `dune ~ Management` (PERMANOVA).
#'   The response is looked up in `data`.
#' @param data A data frame with the variables of `formula`.
#' @param distance Dissimilarity method passed to `vegan::vegdist()`
#'   when `x` (or `y`, `z`) is a community matrix (e.g. `"bray"`).
#' @param method Correlation method for the Mantel tests
#'   (`"pearson"`, `"spearman"` or `"kendall"`).
#' @param permutations Number of permutations.
#' @param seed Seed for the random number generator (reproducibility
#'   of the permutation tests). If `NULL`, the global RNG state is
#'   used.
#' @param strata A factor (or vector) restricting permutations within
#'   blocks, or `NULL`.
#' @param by For PERMANOVA, `NULL` (overall test) or `"terms"` /
#'   `"margin"` for sequential / marginal tests (passed to
#'   `vegan::adonis2()`).
#' @param ... Further arguments passed to the engine
#'   (`vegan::adonis2()`, `vegan::anosim()`, `vegan::mantel()` or
#'   `vegan::mantel.partial()`).
#'
#' @return An object of class `"EO_test"`, a list with:
#'   \describe{
#'     \item{`test`}{Test run (`"permanova"`, `"anosim"`, `"mantel"`
#'       or `"mantel_partial"`).}
#'     \item{`statistic`}{Named test statistic (F for PERMANOVA, R
#'       for ANOSIM, r for the Mantel tests). For PERMANOVA with
#'       `by = "terms"` / `"margin"`, the table holds one F per term
#'       and `statistic` is `NA`.}
#'     \item{`p_value`}{Permutation p-value (for PERMANOVA with
#'       `by`, the p-values are in `table`).}
#'     \item{`mc_se`}{Monte Carlo standard error of `p_value`.}
#'     \item{`nperm`}{Number of permutations.}
#'     \item{`table`}{For PERMANOVA, the `vegan::adonis2()` table
#'       (with `mc_se` added per row); otherwise `NULL`.}
#'     \item{`perm`}{Permuted statistics, when the engine returns
#'       them (ANOSIM, Mantel), otherwise `NULL`.}
#'     \item{`seed`}{Seed used.}
#'     \item{`fit`}{The fitted engine object.}
#'     \item{`call`}{The matched call.}
#'   }
#'
#' @references
#' Anderson MJ (2001). A new method for non-parametric multivariate
#' analysis of variance. *Austral Ecology* 26: 32-46.
#' \doi{10.1111/j.1442-9993.2001.01070.pp.x}
#'
#' Legendre P, Legendre L (2012). *Numerical Ecology*. 3rd English ed.
#' Elsevier. ISBN 978-0-444-53868-0.
#'
#' @examples
#' # Ecological example: PERMANOVA of the dune meadow vegetation
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_test("permanova", formula = dune ~ Management,
#'                 data = dune.env, permutations = 99, seed = 1)
#'   eo
#'   eo$table
#' }
#'
#' # Agronomic example: ANOSIM of the weed flora under three
#' # management systems (DIC), simulated with a fixed seed
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' grp_weed <- factor(rep(c("Convencional", "Plantio_direto", "Organico"),
#'                         each = 4))
#' eo_a <- EO_test("anosim", x = x_weed, grouping = grp_weed,
#'                 distance = "bray", permutations = 99, seed = 1)
#' eo_a$statistic
#'
#' # Diagnostic example: Mantel test on the 2 x 2 factorial with known
#' # effects; community dissimilarity against the dissimilarity of the
#' # grouping (sites of the same combination should be similar)
#' sim <- EcoOrd:::eo_sim_factorial(seed = 20261212)
#' d_comm <- vegan::vegdist(sim$x, method = "bray")
#' d_group <- stats::dist(as.numeric(sim$env$group))
#' eo_m <- EO_test("mantel", x = d_comm, y = d_group,
#'                 permutations = 99, seed = 1)
#' eo_m$statistic
#' eo_m$p_value
#'
#' @export
EO_test <- function(test = c("permanova", "anosim", "mantel",
                             "mantel_partial"),
                    x = NULL, y = NULL, z = NULL, grouping = NULL,
                    formula = NULL, data = NULL, distance = "bray",
                    method = c("pearson", "spearman", "kendall"),
                    permutations = 999, seed = NULL, strata = NULL,
                    by = NULL, ...) {
  call <- match.call()
  test <- match.arg(test)
  method <- match.arg(method)
  permutations <- eo_validate_permutations(permutations)
  eo_set_seed(seed)
  statistic <- NA_real_
  p_value <- NA_real_
  table <- NULL
  perm <- NULL
  fit <- NULL
  if (test == "permanova") {
    if (!is.null(formula)) {
      fit <- vegan::adonis2(formula, data = data,
                            permutations = permutations, method = distance,
                            by = by, strata = strata, ...)
    } else {
      if (is.null(x) || is.null(grouping)) {
        stop("PERMANOVA needs `formula` + `data`, or `x` + `grouping`.",
             call. = FALSE)
      }
      grouping <- factor(grouping)
      d <- eo_as_dist(x, distance = distance, what = "x")
      dat <- data.frame(.EO_g = grouping)
      fit <- vegan::adonis2(d ~ .EO_g, data = dat,
                            permutations = permutations, method = distance,
                            by = by, strata = strata, ...)
    }
    table <- as.data.frame(fit)
    table$mc_se <- eo_mc_se(table[["Pr(>F)"]], permutations)
    if (is.null(by)) {
      statistic <- c(F = table["Model", "F"])
      p_value <- table["Model", "Pr(>F)"]
    } else {
      statistic <- NA_real_
      p_value <- NA_real_
    }
  } else if (test == "anosim") {
    if (is.null(x) || is.null(grouping)) {
      stop("ANOSIM needs `x` and `grouping`.", call. = FALSE)
    }
    grouping <- factor(grouping)
    fit <- vegan::anosim(x, grouping, permutations = permutations,
                         distance = distance, strata = strata, ...)
    statistic <- c(R = fit$statistic)
    p_value <- fit$signif
    perm <- fit$perm
  } else if (test %in% c("mantel", "mantel_partial")) {
    if (is.null(x) || is.null(y)) {
      stop("The Mantel tests need `x` and `y`.", call. = FALSE)
    }
    xd <- eo_as_dist(x, distance = if (inherits(x, "dist")) NULL else distance,
                      what = "x")
    yd <- eo_as_dist(y, distance = if (inherits(y, "dist")) NULL else distance,
                      what = "y")
    if (test == "mantel") {
      fit <- vegan::mantel(xd, yd, method = method,
                           permutations = permutations, strata = strata, ...)
    } else {
      if (is.null(z)) {
        stop("The partial Mantel test needs `z`.", call. = FALSE)
      }
      zd <- eo_as_dist(z, distance = if (inherits(z, "dist")) NULL else distance,
                         what = "z")
      fit <- vegan::mantel.partial(xd, yd, zd, method = method,
                                   permutations = permutations,
                                   strata = strata, ...)
    }
    statistic <- c(r = fit$statistic)
    p_value <- fit$signif
    perm <- fit$perm
  }
  out <- list(
    test = test,
    statistic = statistic,
    p_value = p_value,
    mc_se = if (is.na(p_value)) NA_real_ else eo_mc_se(p_value, permutations),
    nperm = permutations,
    table = table,
    perm = perm,
    seed = seed,
    fit = fit,
    call = call
  )
  class(out) <- "EO_test"
  out
}

#' @rdname EO_test
#' @param x An object of class `"EO_test"`.
#' @param ... Ignored.
#' @export
print.EO_test <- function(x, ...) {
  cat(sprintf("EcoOrd permutation test: %s\n", x$test))
  if (!is.na(x$statistic[1L])) {
    cat(sprintf("  Statistic (%s): %.4f\n", names(x$statistic)[1L],
                x$statistic[1L]))
  }
  if (!is.na(x$p_value[1L])) {
    cat(sprintf("  p = %.4f (Monte Carlo SE %.4f, %d permutations)\n",
                x$p_value, x$mc_se, x$nperm))
  } else {
    cat("  Per-term p-values are in x$table (see the `by` argument).\n")
  }
  invisible(x)
}
