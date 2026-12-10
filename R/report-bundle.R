## Self-contained HTML report bundle for an EcoOrd ordination ------------------
##
## EO_report_bundle() collects, in one HTML file, everything needed to read,
## check and reproduce an ordination: the method, distance and corrections,
## the consolidated EO_table() (eigenvalues, broken-stick, species
## contributions), the EO_plot() figure and the EO_scree() figure, the
## permutation tests, the bootstrap intervals, the environmental fit, the
## pre-flight diagnostic, sessionInfo() and reproducibility metadata
## (package version, seed, B.used).
##
## The HTML is self-contained: figures are embedded as base64 PNG data URIs
## (encoded by a small dependency-free encoder in this file, so no extra
## package is needed), and the stylesheet is inline. No external file is
## required to read the report, and no external URL is referenced.
##
## Raw data are NEVER exported by default. They are embedded only when the
## caller explicitly opts in with include.raw = TRUE *and* supplies the data
## frame in raw.data; the report records that choice and the dimensions.
##
## Computational failures are recorded, never fatal: a failed figure, scree
## plot or bootstrap leaves a note in the report instead of aborting it.
## Only an invalid ordination object, an invalid output path, a missing
## raw.data under an explicit opt-in, or a refused overwrite stops the
## function with an error.
##
## Modelled on SK_report_bundle() of ScottKnottX (Phase 6F).

#' @keywords internal
#' @noRd
eo_report_escape <- function(x) {
  x <- as.character(x)
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub('"', "&quot;", x, fixed = TRUE)
  x
}

## Dependency-free base64 encoder for raw vectors (RFC 4648, standard
## alphabet with "=" padding). Checked against the known vectors
## charToRaw("Man") -> "TWFu" and charToRaw("Ma") -> "TWE=" in the
## test suite (test-report-bundle.R).
#' @keywords internal
#' @noRd
eo_report_b64 <- function(raw) {
  if (!length(raw)) return("")
  b64 <- strsplit("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/",
                  "", fixed = TRUE)[[1L]]
  x <- as.integer(raw)
  n <- length(x)
  pad <- (3L - n %% 3L) %% 3L
  if (pad) x <- c(x, rep(0L, pad))
  m <- matrix(x, nrow = 3L)
  v <- m[1L, ] * 65536 + m[2L, ] * 256 + m[3L, ]
  idx <- rbind(v %/% 262144, (v %/% 4096) %% 64, (v %/% 64) %% 64, v %% 64) + 1L
  out <- paste0(b64[as.vector(idx)], collapse = "")
  if (pad) {
    substr(out, nchar(out) - pad + 1L, nchar(out)) <-
      paste(rep("=", pad), collapse = "")
  }
  out
}

#' @keywords internal
#' @noRd
eo_report_fmt_num <- function(x, digits = 4L) {
  vapply(x, function(v) {
    if (is.na(v)) return("NA")
    if (!is.finite(v)) return(if (v > 0) "Inf" else "-Inf")
    formatC(v, format = "g", digits = digits)
  }, character(1L))
}

## A data frame as an HTML table. Numeric columns are formatted with
## eo_report_fmt_num(); every cell is HTML-escaped. Rows are capped so a
## large table cannot blow up the report.
#' @keywords internal
#' @noRd
eo_report_table_html <- function(df, caption = NULL, max_rows = 200L) {
  if (is.null(df) || !is.data.frame(df) || !nrow(df)) return("<p>No rows.</p>")
  truncated <- nrow(df) > max_rows
  if (truncated) df <- utils::head(df, max_rows)
  fmt <- function(col) {
    if (is.numeric(col)) eo_report_fmt_num(col)
    else eo_report_escape(as.character(col))
  }
  cells <- lapply(df, fmt)
  head <- paste0("<th>", eo_report_escape(names(df)), "</th>", collapse = "")
  rows <- vapply(seq_len(nrow(df)), function(i) {
    paste0("<tr>", paste0("<td>", vapply(cells, function(cc) cc[i],
                                         character(1L)), "</td>", collapse = ""),
           "</tr>")
  }, character(1L))
  cap <- if (!is.null(caption) && nzchar(caption))
    paste0("<caption>", eo_report_escape(caption), "</caption>") else ""
  out <- paste0("<table>", cap, "<thead><tr>", head, "</tr></thead><tbody>",
                paste(rows, collapse = "\n"), "</tbody></table>")
  if (truncated) {
    out <- paste0(out, "<p>Table truncated to the first ", max_rows, " rows.</p>")
  }
  out
}

## A ggplot as an embedded base64 PNG data URI (or an error string).
#' @keywords internal
#' @noRd
eo_report_plot_png <- function(plot, width = 7, height = 5, dpi = 150) {
  if (!inherits(plot, "ggplot")) return(list(uri = NULL, alt = NULL,
                                             error = "Not a ggplot object."))
  f <- tempfile(fileext = ".png")
  on.exit(unlink(f), add = TRUE)
  ok <- tryCatch({
    ggplot2::ggsave(filename = f, plot = plot, width = width, height = height,
                    units = "in", dpi = dpi)
    TRUE
  }, error = function(e) conditionMessage(e))
  if (!isTRUE(ok)) return(list(uri = NULL, alt = NULL, error = as.character(ok)))
  raw <- readBin(f, "raw", file.info(f)$size)
  alt <- tryCatch(EO_plot_alt_text(plot), error = function(e) NULL)
  list(uri = paste0("data:image/png;base64,", eo_report_b64(raw)),
       alt = if (is.character(alt) && length(alt) == 1L) alt else NULL,
       error = NULL)
}

#' @keywords internal
#' @noRd
eo_report_pre_html <- function(x) {
  txt <- paste(utils::capture.output(x), collapse = "\n")
  paste0("<pre>", eo_report_escape(txt), "</pre>")
}

## Method, distance and correction details extracted from an ordination
## object. Only fields that exist are reported; nothing is invented.
#' @keywords internal
#' @noRd
eo_report_method_rows <- function(object) {
  cls <- class(object)[1L]
  info <- tryCatch(eo_axis_info(object, c(1L, 2L)),
                   error = function(e) list(method = cls))
  rows <- list(
    c("Object class", cls),
    c("Method", if (!is.null(info$method)) info$method else cls)
  )
  add <- function(label, value) {
    if (!is.null(value) && length(value) == 1L && !is.na(value)) {
      rows <<- c(rows, list(c(label, as.character(value))))
    }
  }
  if (!is.null(object$distance_method)) add("Dissimilarity", object$distance_method)
  if (!is.null(object$distance)) {
    dm <- attr(object$distance, "method")
    if (!is.null(dm)) add("Dissimilarity", dm)
  }
  if (!is.null(object$correction)) add("Negative-eigenvalue correction", object$correction)
  if (!is.null(object$n_negative_before)) {
    add("Negative eigenvalues before correction", object$n_negative_before)
  }
  if (!is.null(object$correction_constant)) {
    add("Correction constant", eo_report_fmt_num(object$correction_constant))
  }
  if (!is.null(object$correction_effect$procrustes_correlation)) {
    add("Procrustes correlation (uncorrected vs corrected)",
        eo_report_fmt_num(object$correction_effect$procrustes_correlation))
  }
  if (!is.null(object$stress)) add("NMDS stress", eo_report_fmt_num(object$stress))
  if (!is.null(object$k)) add("NMDS dimensions (k)", object$k)
  if (!is.null(object$transform)) add("Data transformation", object$transform)
  if (!is.null(object$m)) add("CAP axes retained (m)", object$m)
  if (!is.null(object$functions)) {
    add("Nonlinear functions", paste(object$functions, collapse = ", "))
  }
  if (!is.null(object$alpha)) add("Screening alpha", object$alpha)
  if (!is.null(object$lambda_choice)) {
    add("LASSO lambda", object$lambda_choice)
  }
  if (!is.null(object$biplot_strategy)) {
    add("Biplot strategy", object$biplot_strategy)
  }
  if (!is.null(object$var_explained) && !is.null(object$tot_variance)) {
    add("Explained variance (share of total)",
        paste0(eo_report_fmt_num(object$var_explained), " (",
               sprintf("%.1f%%", 100 * object$var_explained /
                         object$tot_variance), ")"))
  }
  if (!is.null(object$perm_test)) {
    add("Permutation test p-value (eq. 14)",
        paste0(eo_report_fmt_num(object$perm_test$p_value), " (",
               object$perm_test$nperm_done, " permutations)"))
  }
  if (!is.null(object$comparison)) {
    add("Difference test vs linear CCA p-value (eq. 15)",
        paste0(eo_report_fmt_num(object$comparison$p_value), "; ",
               object$comparison$conclusion))
  }
  if (!is.null(object$loo_percent)) {
    add("CAP leave-one-out accuracy (%)", eo_report_fmt_num(object$loo_percent))
  }
  if (!is.null(object$r_squared)) add("R-squared", eo_report_fmt_num(object$r_squared))
  if (!is.null(object$adj_r_squared)) {
    add("Adjusted R-squared", eo_report_fmt_num(object$adj_r_squared))
  }
  if (!is.null(object$trace_statistic)) {
    add("CAP trace statistic", eo_report_fmt_num(object$trace_statistic))
  }
  n_sites <- tryCatch(nrow(eo_plot_site_scores(object, 1L)), error = function(e) NA_integer_)
  if (!is.na(n_sites)) add("Sites", n_sites)
  if (!is.null(object$x)) add("Species (columns of the community matrix)", ncol(object$x))
  data.frame(
    item = vapply(rows, function(r) r[1L], character(1L)),
    value = vapply(rows, function(r) r[2L], character(1L)),
    stringsAsFactors = FALSE
  )
}

#' Self-contained HTML report bundle for an ordination
#'
#' @description
#' `EO_report_bundle()` writes a single self-contained HTML file with
#' everything needed to read, check and reproduce an ordination: the
#' method, dissimilarity and negative-eigenvalue correction, the
#' consolidated `EO_table()` (eigenvalues, percentage of inertia,
#' broken-stick and Kaiser-Guttman criteria, and species contributions
#' for CA/DCA), the `EO_plot()` figure and the `EO_scree()` figure
#' embedded as PNG data URIs, the permutation tests, the bootstrap
#' intervals, the environmental fit, the pre-flight diagnostic,
#' `sessionInfo()` and reproducibility metadata (package version, seed,
#' `B.used`).
#'
#' The HTML is self-contained: figures are embedded as base64 PNG data
#' URIs and the stylesheet is inline. No external file is required to
#' read the report and no external URL is referenced.
#'
#' @details
#' **Raw data are never exported by default.** They are embedded only
#' when the caller explicitly opts in with `include.raw = TRUE` *and*
#' supplies the data frame in `raw.data`; `include.raw = TRUE` without
#' `raw.data` is an error. The report records whether raw data were
#' included, and with how many rows and columns.
#'
#' **Bootstrap.** When `bootstrap` is `NULL` and the ordination class
#' supports `EO_bootstrap()` (PCoA, NMDS, CA, DCA, dbRDA, RDA, CCA), the
#' intervals are computed with `context = "sites"`, `B` replicates of
#' type `type` at `level`, with `seed`. Pass an `EO_bootstrap` object
#' to reuse intervals already computed, or `FALSE` to skip the
#' bootstrap section (the report records the skip). CAP objects have
#' no bootstrap support in `EO_bootstrap()` and are reported without
#' intervals.
#'
#' **Tests, environmental fit and pre-flight.** Pass `EO_test()`,
#' `EO_envfit()` and `EO_preflight()` objects in `test`, `envfit` and
#' `preflight` to include them. For dbRDA, RDA and CCA objects the global
#' and by-term permutation tests stored in the object are also
#' reported, even without `test`.
#'
#' **Computational failures are recorded, never fatal.** A failed
#' figure, scree plot or bootstrap leaves a note in the
#' "Computational failures" section instead of aborting the report.
#' Only an invalid ordination object, an invalid output path, a
#' missing `raw.data` under an explicit opt-in, or a refused
#' overwrite stops the function with an error.
#'
#' The user's random-number state is preserved: `.Random.seed` is
#' saved on entry and restored on exit.
#'
#' @param object An ordination object of class `"EO_pcoa"`,
#'   `"EO_nmds"`, `"EO_ca"`, `"EO_dca"`, `"EO_dbrda"`, `"EO_cap"`,
#'   `"EO_rda"`, `"EO_cca"` or `"EO_cca_nonlinear"`.
#' @param test An `"EO_test"` object from `EO_test()`, or `NULL`
#'   (default: no separate test section).
#' @param bootstrap An `"EO_bootstrap"` object from `EO_bootstrap()`
#'   to reuse, `NULL` (default: compute it with `B`, `type`, `level`
#'   and `seed`, when the class supports it) or `FALSE` (skip the
#'   bootstrap section).
#' @param envfit An `"EO_envfit"` object from `EO_envfit()`, or `NULL`.
#' @param preflight An `"EO_preflight"` object from `EO_preflight()`,
#'   or `NULL`.
#' @param group Optional grouping factor (one label per site) used for
#'   the colours of the `EO_plot()` figure.
#' @param B Number of bootstrap replicates when `bootstrap` is `NULL`
#'   (default 99).
#' @param type Bootstrap interval type: `"percentile"` (default),
#'   `"normal"` or `"bca"`.
#' @param level Confidence level for the bootstrap intervals
#'   (default 0.95).
#' @param seed Optional seed for the bootstrap computation.
#' @param file Output file path. When `NULL` (default), the file
#'   `EcoOrd-report-bundle.html` is created in `dir`.
#' @param dir Directory used when `file` is `NULL` (default
#'   `tempdir()`).
#' @param title Report title (default: "EcoOrd report bundle").
#' @param include.raw Logical: embed the raw data (default `FALSE`).
#'   Requires `raw.data`.
#' @param raw.data Data frame with the raw data to embed when
#'   `include.raw = TRUE`.
#' @param overwrite Logical: allow overwriting an existing output file
#'   (default `FALSE`).
#' @param width,height Figure width and height in inches (default 7 x 5).
#' @param dpi Figure resolution in dots per inch (default 150).
#'
#' @return Invisibly, the path of the HTML file written, of class
#'   `"EO_report_bundle"`, with attributes `file`,
#'   `package.version`, `seed`, `B.used` and `failures`, and the
#'   `generated` (UTC) timestamp. The file itself is the deliverable.
#'
#' @examples
#' # Ecological example: PCoA of the dune meadow vegetation, with a
#' # small bootstrap (B = 19) so the example stays fast
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   bt <- EO_bootstrap(eo, context = "sites", B = 19, seed = 1)
#'   f <- EO_report_bundle(eo, bootstrap = bt,
#'                         group = dune.env$Management,
#'                         file = file.path(tempdir(), "eo-report-pcoa.html"),
#'                         overwrite = TRUE)
#'   file.exists(f)
#' }
#'
#' # Agronomic example: RDA of the soil microbiota (DBC), with the
#' # permutation test and the environmental fit included
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' env_soil <- data.frame(
#'   System = factor(rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)),
#'   Block = factor(rep(1:4, 3))
#' )
#' eo_rda <- EO_rda(x_soil, ~ System + Block, data = env_soil)
#' tst <- EO_test("permanova", x = x_soil,
#'                grouping = env_soil$System, permutations = 99, seed = 1)
#' f <- EO_report_bundle(eo_rda, test = tst, bootstrap = FALSE,
#'                       file = file.path(tempdir(), "eo-report-rda.html"),
#'                       overwrite = TRUE)
#' file.exists(f)
#'
#' # Diagnostic example: DCA of the community simulated along a known
#' # gradient, without bootstrap, showing the overwrite protection
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_dca <- EO_dca(sim$x)
#' f <- EO_report_bundle(eo_dca, bootstrap = FALSE,
#'                       file = file.path(tempdir(), "eo-report-dca.html"),
#'                       overwrite = TRUE)
#' try(EO_report_bundle(eo_dca, bootstrap = FALSE, file = f))
#'
#' @export
EO_report_bundle <- function(object,
                             test = NULL, bootstrap = NULL, envfit = NULL,
                             preflight = NULL, group = NULL,
                             B = 99, type = c("percentile", "normal", "bca"),
                             level = 0.95, seed = NULL,
                             file = NULL, dir = NULL, title = NULL,
                             include.raw = FALSE, raw.data = NULL,
                             overwrite = FALSE,
                             width = 7, height = 5, dpi = 150) {
  allowed <- c("EO_pcoa", "EO_nmds", "EO_ca", "EO_dca", "EO_dbrda",
               "EO_cap", "EO_rda", "EO_cca", "EO_cca_nonlinear")
  if (!inherits(object, allowed)) {
    stop("`EO_report_bundle()` accepts ordination objects of class ",
         paste0('"', allowed, '"', collapse = ", "), "; got ",
         paste(class(object), collapse = ", "), ".",
         call. = FALSE)
  }
  type <- match.arg(type)
  B <- as.integer(B)
  if (length(B) != 1L || is.na(B) || B < 1L) {
    stop("`B` must be a positive integer.", call. = FALSE)
  }
  if (length(level) != 1L || is.na(level) || level <= 0 || level >= 1) {
    stop("`level` must be between 0 and 1.", call. = FALSE)
  }
  if (!is.null(test) && !inherits(test, "EO_test")) {
    stop("`test` must be an \"EO_test\" object from `EO_test()`.", call. = FALSE)
  }
  if (!is.null(bootstrap) && !identical(bootstrap, FALSE) &&
      !inherits(bootstrap, "EO_bootstrap")) {
    stop("`bootstrap` must be an \"EO_bootstrap\" object, `NULL` or `FALSE`.",
         call. = FALSE)
  }
  if (!is.null(envfit) && !inherits(envfit, "EO_envfit")) {
    stop("`envfit` must be an \"EO_envfit\" object from `EO_envfit()`.",
         call. = FALSE)
  }
  if (!is.null(preflight) && !inherits(preflight, "EO_preflight")) {
    stop("`preflight` must be an \"EO_preflight\" object from `EO_preflight()`.",
         call. = FALSE)
  }
  if (isTRUE(include.raw) && is.null(raw.data)) {
    stop("`include.raw = TRUE` requires `raw.data` (a data frame).",
         call. = FALSE)
  }
  if (!is.null(raw.data) && !is.data.frame(raw.data)) {
    stop("`raw.data` must be a data frame.", call. = FALSE)
  }
  if (is.null(title)) title <- "EcoOrd report bundle"
  if (is.null(file)) {
    if (is.null(dir)) dir <- tempdir()
    file <- file.path(dir, "EcoOrd-report-bundle.html")
  }
  file <- normalizePath(file, mustWork = FALSE)
  if (file.exists(file) && !isTRUE(overwrite)) {
    stop("Output file already exists: ", file,
         ". Pass `overwrite = TRUE` to replace it.", call. = FALSE)
  }
  parent <- dirname(file)
  if (!dir.exists(parent)) {
    stop("Output directory does not exist: ", parent, ".", call. = FALSE)
  }

  ## Preserve the user's RNG state.
  had_seed <- exists(".Random.seed", envir = .GlobalEnv)
  old_seed <- if (had_seed) get(".Random.seed", envir = .GlobalEnv) else NULL
  on.exit({
    if (had_seed) assign(".Random.seed", old_seed, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv)) rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)

  failures <- character()
  note <- function(step, e) {
    failures <<- c(failures, paste0(step, ": ", conditionMessage(e)))
  }
  pkg_version <- as.character(utils::packageVersion("EcoOrd"))
  generated <- format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC")
  info <- tryCatch(eo_axis_info(object, c(1L, 2L)),
                   error = function(e) list(method = class(object)[1L]))
  method_label <- if (!is.null(info$method)) info$method else class(object)[1L]

  sec <- list()
  sec$head <- paste0(
    "<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n<meta charset=\"utf-8\">\n",
    "<title>", eo_report_escape(title), "</title>\n",
    "<style>body{font-family:sans-serif;max-width:900px;margin:2em auto;",
    "padding:0 1em;color:#222}h1{font-size:1.6em}h2{font-size:1.25em;",
    "border-bottom:1px solid #ccc;padding-bottom:.2em}table{border-collapse:",
    "collapse;margin:.5em 0}th,td{border:1px solid #ccc;padding:.25em .5em;",
    "text-align:left}th{background:#eee}caption{font-weight:bold;text-align:left}",
    "img{max-width:100%}pre{background:#f6f6f6;padding:.5em;overflow:auto}",
    "details{margin:.5em 0}</style>\n</head>\n<body>\n",
    "<h1>", eo_report_escape(title), "</h1>\n"
  )

  ## -- metadata -----------------------------------------------------------
  meta <- data.frame(
    item = c("Package", "Package version", "R version", "Generated (UTC)",
             "Method", "Bootstrap seed", "Bootstrap B (requested)",
             "Bootstrap level", "Bootstrap interval type"),
    value = c("EcoOrd", pkg_version, R.version.string, generated,
              method_label,
              if (is.null(seed)) "NULL (not fixed)" else as.character(seed),
              as.character(B), as.character(level), type),
    stringsAsFactors = FALSE
  )
  sec$meta <- paste0("<h2>Metadata</h2>\n", eo_report_table_html(meta))

  ## -- method, distance, corrections --------------------------------------
  sec$method <- paste0("<h2>Method, dissimilarity and corrections</h2>\n",
                       eo_report_table_html(eo_report_method_rows(object)))

  ## -- consolidated table ---------------------------------------------------
  tab <- tryCatch(EO_table(object), error = function(e) e)
  if (inherits(tab, "error")) {
    note("EO_table()", tab)
    sec$table <- "<h2>Consolidated table</h2>\n<p>EO_table() failed; see Computational failures.</p>"
  } else {
    sec$table <- paste0("<h2>Consolidated table</h2>\n",
                        eo_report_table_html(tab, caption = "EO_table(): eigenvalues and retention criteria"))
  }
  if (inherits(object, c("EO_ca", "EO_dca", "EO_cca_nonlinear"))) {
    sp_tab <- tryCatch(EO_table(object, what = "species"),
                       error = function(e) e)
    if (inherits(sp_tab, "error")) {
      note("EO_table(what = \"species\")", sp_tab)
    } else {
      sec$species <- paste0("<h2>Species contributions</h2>\n",
                            eo_report_table_html(sp_tab, caption = "Species contributions (ctr) and quality of representation (cos2), axes 1-2"))
    }
  }

  ## -- figures --------------------------------------------------------------
  plot.png <- tryCatch({
    p <- EO_plot(object, group = group)
    eo_report_plot_png(p, width = width, height = height, dpi = dpi)
  }, error = function(e) e)
  if (inherits(plot.png, "error")) {
    note("EO_plot()", plot.png)
    plot.png <- list(uri = NULL, alt = NULL, error = conditionMessage(plot.png))
  }
  fig_html <- "<h2>Figures</h2>\n"
  if (!is.null(plot.png$uri)) {
    fig_html <- paste0(fig_html, "<h3>Ordination plot</h3>\n",
                       "<img src=\"", plot.png$uri, "\" alt=\"",
                       eo_report_escape(if (!is.null(plot.png$alt)) plot.png$alt else "Ordination plot"),
                       "\">\n")
    if (!is.null(plot.png$alt)) {
      fig_html <- paste0(fig_html, "<p>Alt text: ",
                         eo_report_escape(plot.png$alt), "</p>\n")
    }
  } else {
    fig_html <- paste0(fig_html, "<p>Ordination plot failed: ",
                       eo_report_escape(plot.png$error), "</p>\n")
  }
  scree.png <- tryCatch({
    sp <- EO_scree(object)
    eo_report_plot_png(sp, width = width, height = height, dpi = dpi)
  }, error = function(e) e)
  if (inherits(scree.png, "error")) {
    note("EO_scree()", scree.png)
    scree.png <- list(uri = NULL, alt = NULL, error = conditionMessage(scree.png))
  }
  if (!is.null(scree.png$uri)) {
    fig_html <- paste0(fig_html, "<h3>Scree plot</h3>\n",
                       "<img src=\"", scree.png$uri, "\" alt=\"",
                       eo_report_escape(if (!is.null(scree.png$alt)) scree.png$alt else "Scree plot"),
                       "\">\n")
  } else {
    fig_html <- paste0(fig_html, "<p>Scree plot not available: ",
                       eo_report_escape(scree.png$error), "</p>\n")
  }
  sec$figures <- fig_html

  ## -- bootstrap --------------------------------------------------------------
  B.used <- NA_integer_
  boot_note <- NULL
  bt <- NULL
  if (identical(bootstrap, FALSE)) {
    boot_note <- "Bootstrap skipped at the caller's request (bootstrap = FALSE)."
  } else if (!is.null(bootstrap)) {
    bt <- bootstrap
    B.used <- suppressWarnings(as.integer(bt$B.used))
    if (length(B.used) != 1L || is.na(B.used)) B.used <- NA_integer_
    boot_note <- bt$bca_note
  } else if (inherits(object, c("EO_pcoa", "EO_nmds", "EO_ca", "EO_dca",
                                "EO_dbrda", "EO_rda", "EO_cca",
                                "EO_cca_nonlinear"))) {
    bt <- tryCatch(
      EO_bootstrap(object, context = "sites", B = B, type = type,
                   level = level, seed = seed),
      error = function(e) e
    )
    if (inherits(bt, "error")) {
      note("EO_bootstrap()", bt)
      bt <- NULL
    } else {
      B.used <- suppressWarnings(as.integer(bt$B.used))
      if (length(B.used) != 1L || is.na(B.used)) B.used <- NA_integer_
      boot_note <- bt$bca_note
    }
  } else {
    boot_note <- paste0("No bootstrap support in EO_bootstrap() for objects of class ",
                        class(object)[1L], "; intervals are not reported.")
  }
  boot_html <- "<h2>Bootstrap uncertainty</h2>\n"
  if (!is.null(boot_note) && nzchar(boot_note)) {
    boot_html <- paste0(boot_html, "<p>", eo_report_escape(boot_note), "</p>\n")
  }
  if (!is.null(bt)) {
    boot_html <- paste0(boot_html,
                        "<p>Context: ", eo_report_escape(bt$context),
                        "; type: ", eo_report_escape(bt$type),
                        "; level: ", eo_report_escape(as.character(bt$level)),
                        "; B requested: ", eo_report_escape(as.character(bt$B)),
                        "; B used: ", eo_report_escape(as.character(bt$B.used)),
                        "; B failed: ", eo_report_escape(as.character(bt$B.failed)),
                        "; seed: ", eo_report_escape(if (is.null(bt$seed)) "NULL" else as.character(bt$seed)),
                        ".</p>\n")
    if (!is.null(bt$ci_eigenvalues)) {
      boot_html <- paste0(boot_html,
                          eo_report_table_html(bt$ci_eigenvalues,
                                               caption = "Bootstrap intervals for the eigenvalues"))
    }
  }
  sec$bootstrap <- boot_html

  ## -- permutation tests ------------------------------------------------------
  test_html <- "<h2>Permutation tests</h2>\n"
  if (!is.null(test)) {
    test_html <- paste0(test_html,
                        "<p>Test: ", eo_report_escape(test$test),
                        "; statistic (", eo_report_escape(names(test$statistic)[1L]),
                        "): ", eo_report_escape(eo_report_fmt_num(test$statistic[1L])),
                        "; p-value: ", eo_report_escape(eo_report_fmt_num(test$p_value)),
                        "; Monte Carlo SE: ", eo_report_escape(eo_report_fmt_num(test$mc_se)),
                        "; permutations: ", eo_report_escape(as.character(test$nperm)),
                        "; seed: ", eo_report_escape(if (is.null(test$seed)) "NULL" else as.character(test$seed)),
                        ".</p>\n")
    if (!is.null(test$table)) {
      test_html <- paste0(test_html,
                          eo_report_table_html(test$table, caption = "Permutation test table"))
    }
  } else if (!is.null(object$perm_test)) {
    pt <- data.frame(
      statistic = "pseudo-F (eq. 14)",
      F = object$perm_test$F,
      p_value = object$perm_test$p_value,
      mc_se = object$perm_test$mc_se,
      nperm = object$perm_test$nperm_done,
      stringsAsFactors = FALSE)
    test_html <- paste0(test_html,
                        "<p>Permutation test stored in the ordination object (nonlinear CCA, eq. 14).</p>\n",
                        eo_report_table_html(pt, caption = "Permutation test (eq. 14)"))
    if (!is.null(object$comparison)) {
      ct <- data.frame(
        statistic = "pseudo-F of the difference (eq. 15)",
        F = object$comparison$F,
        p_value = object$comparison$p_value,
        mc_se = object$comparison$mc_se,
        nperm = object$comparison$nperm_done,
        conclusion = object$comparison$conclusion,
        stringsAsFactors = FALSE)
      test_html <- paste0(test_html,
                          eo_report_table_html(ct, caption = "Difference test vs linear CCA (eq. 15)"))
    }
  } else if (!is.null(object$global_test)) {
    test_html <- paste0(test_html,
                        "<p>Global permutation test stored in the ordination object.</p>\n",
                        eo_report_table_html(object$global_test, caption = "Global permutation test"))
    if (!is.null(object$terms_table)) {
      test_html <- paste0(test_html,
                          eo_report_table_html(object$terms_table, caption = "Permutation test by term"))
    }
  } else if (!is.null(object$tests)) {
    test_html <- paste0(test_html,
                        "<p>Permutation tests stored in the ordination object.</p>\n",
                        eo_report_pre_html(object$tests))
  } else {
    test_html <- paste0(test_html,
                        "<p>No permutation test supplied (pass an `EO_test()` object in `test`).</p>\n")
  }
  sec$tests <- test_html

  ## -- environmental fit --------------------------------------------------------
  if (!is.null(envfit)) {
    env_html <- "<h2>Environmental fit</h2>\n"
    env_html <- paste0(env_html, "<p>Multiplicity adjustment: ",
                       eo_report_escape(envfit$p.adjust.method),
                       "; permutations: ",
                       eo_report_escape(as.character(envfit$permutations)), ".</p>\n")
    if (!is.null(envfit$vectors)) {
      env_html <- paste0(env_html,
                         eo_report_table_html(envfit$vectors, caption = "Environmental vectors"))
    }
    if (!is.null(envfit$factors)) {
      env_html <- paste0(env_html,
                         eo_report_table_html(envfit$factors, caption = "Environmental factors"))
    }
    sec$envfit <- env_html
  }

  ## -- pre-flight -----------------------------------------------------------------
  if (!is.null(preflight)) {
    pf <- data.frame(
      item = c("Sites", "Species", "Zeros (%)", "Rare species (< 5% of sites)",
               "Empty sites", "Empty species", "DCA axis 1 length (SD)",
               "Negative eigenvalues (Bray-Curtis PCoA)"),
      value = c(as.character(preflight$n_sites),
                as.character(preflight$n_species),
                eo_report_fmt_num(preflight$pct_zeros),
                as.character(preflight$n_rare),
                as.character(preflight$n_empty_sites),
                as.character(preflight$n_empty_species),
                eo_report_fmt_num(preflight$gradient_length),
                as.character(preflight$n_negative_bray)),
      stringsAsFactors = FALSE
    )
    sec$preflight <- paste0("<h2>Pre-flight diagnostic</h2>\n",
                            eo_report_table_html(pf))
  }

  ## -- raw data ---------------------------------------------------------------------
  if (isTRUE(include.raw)) {
    raw_csv <- paste(utils::capture.output(
      utils::write.csv(raw.data, row.names = FALSE)), collapse = "\n")
    sec$raw <- paste0(
      "<h2>Raw data</h2>\n",
      "<p>Raw data were included at the caller's explicit request ",
      "(`include.raw = TRUE`): ", nrow(raw.data), " rows x ",
      ncol(raw.data), " columns.</p>\n",
      "<details><summary>Raw data (CSV)</summary><pre>",
      eo_report_escape(raw_csv), "</pre></details>\n"
    )
  } else {
    sec$raw <- paste0(
      "<h2>Raw data</h2>\n",
      "<p>Raw data are not included in this report (default). ",
      "Re-run with `include.raw = TRUE` and `raw.data` to embed them.</p>\n"
    )
  }

  ## -- failures -----------------------------------------------------------------------
  if (length(failures)) {
    sec$failures <- paste0(
      "<h2>Computational failures</h2>\n<ul><li>",
      paste(eo_report_escape(failures), collapse = "</li>\n<li>"),
      "</li></ul>\n"
    )
  } else {
    sec$failures <- paste0("<h2>Computational failures</h2>\n<p>None.</p>\n")
  }

  ## -- reproducibility ------------------------------------------------------------------
  sec$session <- paste0("<h2>Reproducibility</h2>\n",
                        eo_report_pre_html(utils::sessionInfo()))

  html <- paste0(
    sec$head, sec$meta, sec$method, sec$table,
    if (!is.null(sec$species)) sec$species else "",
    sec$figures, sec$bootstrap, sec$tests,
    if (!is.null(sec$envfit)) sec$envfit else "",
    if (!is.null(sec$preflight)) sec$preflight else "",
    sec$raw, sec$failures, sec$session,
    "\n</body>\n</html>\n"
  )
  writeLines(html, con = file, useBytes = TRUE)

  out <- file
  class(out) <- "EO_report_bundle"
  attr(out, "file") <- file
  attr(out, "package.version") <- pkg_version
  attr(out, "seed") <- seed
  attr(out, "B.used") <- B.used
  attr(out, "n.analyses") <- 1L
  attr(out, "failures") <- failures
  attr(out, "generated") <- generated
  invisible(out)
}
