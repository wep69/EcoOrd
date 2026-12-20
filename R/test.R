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
#'   `"mantel_partial"` or `"permdisp"` (see `EO_permdisp()`).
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
#' @param permutations Positive requested number or an explicit plan from
#'   `EO_permutation_plan()`. For numeric input, number of permutations.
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
                             "mantel_partial", "permdisp"),
                    x = NULL, y = NULL, z = NULL, grouping = NULL,
                    formula = NULL, data = NULL, distance = "bray",
                    method = c("pearson", "spearman", "kendall"),
                    permutations = 999, seed = NULL, strata = NULL,
                    by = NULL, ...) {
  call <- match.call()
  test <- match.arg(test)
  if (test == "permdisp") {
    if (!is.null(formula) || !is.null(data) || !is.null(y) || !is.null(z) || !is.null(by))
      stop("PERMDISP uses x and grouping only, not formula, data, y, z or by.", call. = FALSE)
    return(EO_permdisp(x, grouping, distance = distance, permutations = permutations,
                       seed = seed, strata = strata, ...))
  }
  method <- match.arg(method)
  permutations <- eo_perm_input(permutations)
  eo_set_seed(seed)
  statistic <- NA_real_
  p_value <- NA_real_
  table <- NULL
  perm <- NULL
  fit <- NULL
  nperm <- NA_integer_
  perm_arg <- permutations
  if (test == "permanova") {
    if (!is.null(formula)) {
      # Check identity for a simple response symbol without changing the formula.
      response <- NULL
      if (!is.null(data) && inherits(formula, "formula") && length(formula) == 3L &&
          is.symbol(formula[[2L]])) {
        response <- tryCatch(eval(formula[[2L]], data, environment(formula)),
                             error = function(e) NULL)
        if (inherits(response, "dist") || is.matrix(response) || is.data.frame(response)) {
          n <- if (inherits(response, "dist")) attr(response, "Size") else nrow(response)
          ids <- if (inherits(response, "dist")) attr(response, "Labels") else rownames(response)
          data <- eo_validate_env(data, n, "data", ids)
          if (!is.null(strata)) strata <- eo_validate_strata(strata, n, ids)
          perm_arg <- eo_perm_arg(permutations, n, ids, strata)
        }
      }
      if (inherits(perm_arg, "EO_permutation_plan")) {
        stop("A permutation plan requires a simple, labelled formula response.", call. = FALSE)
      }
      # adonis2 evaluates the response symbol in its calling frame, where this
      # function's formal argument `x` (NULL when only `formula` is supplied)
      # would mask the data. Bind the evaluated response in that frame.
      run_adonis <- function() {
        if (!is.null(response) && is.symbol(formula[[2L]]))
          assign(as.character(formula[[2L]]), response)
        vegan::adonis2(formula, data = data,
                       permutations = perm_arg, method = distance,
                       by = by, strata = strata, ...)
      }
      fit <- run_adonis()
    } else {
      if (is.null(x) || is.null(grouping)) {
        stop("PERMANOVA needs `formula` + `data`, or `x` + `grouping`.",
             call. = FALSE)
      }
      d <- eo_as_dist(x, distance = if (inherits(x, "dist")) NULL else distance, what = "x")
      n <- attr(d, "Size")
      ids <- attr(d, "Labels")
      grouping <- eo_validate_site_factor(grouping, n, ids, "grouping", min_levels = 2L)
      if (!is.null(strata)) strata <- eo_validate_strata(strata, n, ids)
      perm_arg <- eo_perm_arg(permutations, n, ids, strata)
      dat <- data.frame(.EO_g = grouping)
      fit <- vegan::adonis2(d ~ .EO_g, data = dat,
                            permutations = perm_arg, method = distance,
                            by = by, strata = strata, ...)
    }
    table <- as.data.frame(fit)
    table$nperm <- vapply(rownames(table), function(tr) {
      if (is.na(table[tr, "Pr(>F)"])) return(NA_integer_)
      eo_anova_nperm(fit, permutations, tr)
    }, integer(1))
    table$mc_se <- vapply(seq_len(nrow(table)), function(i) {
      eo_perm_se(table[["Pr(>F)"]][i], table$nperm[i], permutations)
    }, numeric(1))
    counts <- unique(stats::na.omit(table$nperm))
    nperm <- if (length(counts) == 1L) as.integer(counts) else NA_integer_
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
    d <- eo_as_dist(x, distance = if (inherits(x, "dist")) NULL else distance, what = "x")
    n <- attr(d, "Size")
    ids <- attr(d, "Labels")
    grouping <- eo_validate_site_factor(grouping, n, ids, "grouping", min_levels = 2L)
    if (!is.null(strata)) strata <- eo_validate_strata(strata, n, ids)
    perm_arg <- eo_perm_arg(permutations, n, ids, strata)
    fit <- vegan::anosim(x, grouping, permutations = perm_arg,
                         distance = distance, strata = strata, ...)
    statistic <- c(R = fit$statistic)
    p_value <- fit$signif
    perm <- fit$perm
    nperm <- eo_null_nperm(perm)
    if (inherits(permutations, "EO_permutation_plan") &&
        !isTRUE(nperm == permutations$n_generated)) nperm <- NA_integer_
  } else if (test %in% c("mantel", "mantel_partial")) {
    if (is.null(x) || is.null(y)) {
      stop("The Mantel tests need `x` and `y`.", call. = FALSE)
    }
    xd <- eo_as_dist(x, distance = if (inherits(x, "dist")) NULL else distance,
                      what = "x")
    yd <- eo_as_dist(y, distance = if (inherits(y, "dist")) NULL else distance,
                      what = "y")
    n <- attr(xd, "Size")
    ids <- attr(xd, "Labels")
    eo_check_distance_pair(xd, yd, "y")
    if (!is.null(strata)) strata <- eo_validate_strata(strata, n, ids)
    perm_arg <- eo_perm_arg(permutations, n, ids, strata)
    if (test == "mantel") {
      fit <- vegan::mantel(xd, yd, method = method,
                           permutations = perm_arg, strata = strata, ...)
    } else {
      if (is.null(z)) {
        stop("The partial Mantel test needs `z`.", call. = FALSE)
      }
      zd <- eo_as_dist(z, distance = if (inherits(z, "dist")) NULL else distance,
                         what = "z")
      eo_check_distance_pair(xd, zd, "z")
      eo_check_distance_pair(yd, zd, "z")
      fit <- vegan::mantel.partial(xd, yd, zd, method = method,
                                   permutations = perm_arg,
                                   strata = strata, ...)
    }
    statistic <- c(r = fit$statistic)
    p_value <- fit$signif
    perm <- fit$perm
    nperm <- eo_null_nperm(perm)
    if (inherits(permutations, "EO_permutation_plan") &&
        !isTRUE(nperm == permutations$n_generated)) nperm <- NA_integer_
  }
  out <- list(
    test = test,
    by = by,
    statistic = statistic,
    p_value = p_value,
    mc_se = eo_perm_se(p_value, nperm, permutations),
    nperm = nperm,
    nperm_requested = eo_perm_requested(permutations),
    permutation_mode = eo_perm_mode(permutations, nperm),
    permutation_plan = if (inherits(permutations, "EO_permutation_plan")) permutations else NULL,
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
  } else if (inherits(x, "EO_permdisp")) {
    cat("  Permutation inference unavailable.\n")
  } else {
    cat("  Per-term p-values are in x$table (see the `by` argument).\n")
  }
  if (!is.null(x$interpretation)) cat(paste(x$interpretation, collapse = "\n"), "\n")
  invisible(x)
}
