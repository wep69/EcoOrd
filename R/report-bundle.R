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
eo_report_fmt_num <- function(x, digits = 4L, lang = "en") {
  vapply(x, function(v) {
    if (is.na(v)) return("NA")
    if (!is.finite(v)) return(if (v > 0) "Inf" else "-Inf")
    formatC(v, format = "g", digits = digits, decimal.mark = if (lang == "pt") "," else ".")
  }, character(1L))
}

## A data frame as an HTML table. Numeric columns are formatted with
## eo_report_fmt_num(); every cell is HTML-escaped. Rows are capped so a
## large table cannot blow up the report.
#' @keywords internal
#' @noRd
eo_report_table_html <- function(df, caption = NULL, max_rows = 200L,
                                 digits = 4L, lang = "en") {
  if (is.null(df) || !is.data.frame(df) || !nrow(df)) return(if (lang == "pt") "<p>Sem linhas.</p>" else "<p>No rows.</p>")
  truncated <- nrow(df) > max_rows
  if (truncated) df <- utils::head(df, max_rows)
  fmt <- function(col) {
    if (is.numeric(col)) eo_report_fmt_num(col, digits, lang)
    else eo_report_escape(as.character(col))
  }
  cells <- lapply(df, fmt)
  # Counts must not be rounded to the narrative precision.
  for (k in intersect(c("n_resamples", "B_valid", "B_attempted", "rank_valid", "draw", "n_rows", "n_valid", "n_evaluable", "n_pass", "n_unknown", "n_axis_identified", "n_axis_evaluable", "n_matched", "rank", "axis_index", "rank_input", "rank_eligible"), names(df))) {
    if (is.numeric(df[[k]])) cells[[k]] <- vapply(df[[k]], function(v) {
      if (!is.finite(v)) "NA" else format(v, scientific = FALSE, trim = TRUE)
    }, character(1L))
  }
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
    out <- paste0(out, if (lang == "pt") "<p>Tabela limitada \u00e0s primeiras " else "<p>Table truncated to the first ", max_rows, if (lang == "pt") " linhas.</p>" else " rows.</p>")
  }
  out
}

## A ggplot as an embedded base64 PNG data URI (or an error string).
#' @keywords internal
#' @noRd
eo_report_plot_png <- function(plot, width = 7, height = 5, dpi = 150) {
  if (!inherits(plot, c("ggplot", "EO_plot_panel"))) return(list(uri = NULL, alt = NULL,
                                             error = "Not a static ggplot or panel object."))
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
  if (!is.null(object$correction)) add("Requested negative-eigenvalue correction", object$correction)
  add("Applied correction", object$correction_applied)
  add("Square-root distance", object$sqrt_distance)
  if (!is.null(object$geometry)) {
    for (part in names(object$geometry)) {
      g <- object$geometry[[part]]
      add(paste("Negative eigenvalues", part), g$n_negative)
      add(paste("Negative absolute inertia fraction", part),
          eo_report_fmt_num(g$negative_fraction_abs))
    }
  }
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
    add("Stored permutation result (eq. 14; verify mode)",
        paste0(eo_report_fmt_num(object$perm_test$p_value), " (",
               object$perm_test$nperm_done, " permutations)"))
  }
  if (!is.null(object$comparison)) {
    add("Stored global-null comparison vs linear CCA (eq. 15; verify mode)",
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
    if (!is.null(object$dimension_selection)) add("CAP dimension selection", object$dimension_selection)
    if (!is.null(object$prediction_caution)) add("CAP prediction caution", object$prediction_caution)
    if (!is.null(object$tests)) {
      for (i in seq_len(nrow(object$tests))) {
        t <- object$tests[i, , drop = FALSE]
        add(paste("CAP permutation", t$statistic),
            paste0("p = ", eo_report_fmt_num(t$p_value), "; MC SE = ",
                   eo_report_fmt_num(t$mc_se), "; valid draws = ", t$nperm))
      }
    }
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

# Render only the public interpretation contract, not the fitted object or raw data.
eo_report_scientific_html <- function(object, label, lang, alpha, digits, max_rows) {
  z <- EO_interpret(object, lang = lang, alpha = alpha, digits = digits,
                    max_rows = max_rows)
  tr <- function(en, pt) if (lang == "pt") pt else en
  paste0('<section lang="', if (lang == "pt") "pt-BR" else "en", '">',
    "<h3>", eo_report_escape(label), " (", eo_report_escape(z$method), ")</h3>",
    "<p>", tr("Reference alpha", "Alfa de refer\u00eancia"), " = ",
    eo_report_escape(format(alpha, decimal.mark = tr(".", ","), trim = TRUE)), "</p>",
    "<p>", tr("Stored results only; no new statistical tests.",
              "Somente resultados armazenados; nenhum novo teste estat\u00edstico."), "</p>",
    eo_report_table_html(z$metrics, tr("Descriptive metrics", "M\u00e9tricas descritivas"),
                         max_rows = max_rows, digits = digits, lang = lang),
    eo_report_table_html(z$tests, tr("Reported inference and count provenance", "Infer\u00eancia informada e proced\u00eancia das contagens"),
                         max_rows = max_rows, digits = digits, lang = lang),
    "<h4>", tr("Scientific interpretation", "Interpreta\u00e7\u00e3o cient\u00edfica"), "</h4><ul><li>",
    paste(eo_report_escape(z$text), collapse = "</li><li>"), "</li></ul></section>")
}

# Recommendations are supplied by the caller, never recomputed or used to fit.
eo_report_recommendation_html <- function(z, max_rows, digits) {
  lang <- match.arg(z$lang, c("en", "pt"))
  tr <- function(en, pt) if (lang == "pt") pt else en
  profile <- data.frame(item = names(z$profile), value = vapply(z$profile,
    function(v) if (length(v) == 1L && !is.na(v)) as.character(v) else "NA",
    character(1L)), stringsAsFactors = FALSE)
  paste0('<section lang="', if (lang == "pt") "pt-BR" else "en", '">',
    "<h2>", tr("Method guidance supplied by caller", "Orienta\u00e7\u00e3o metodol\u00f3gica fornecida pelo usu\u00e1rio"), "</h2>",
    "<p>", tr("Goal", "Objetivo"), ": ", eo_report_escape(z$goal),
    "; ", tr("Design status", "Estado do delineamento"), ": ", eo_report_escape(z$design_status), "</p>",
    "<p>", tr("Conditional guidance only. The report does not certify that these data or design match the fitted analysis. No recommendation was applied automatically.",
              "Orienta\u00e7\u00e3o apenas condicional. O relat\u00f3rio n\u00e3o certifica a correspond\u00eancia destes dados ou delineamento com o ajuste. Nenhuma recomenda\u00e7\u00e3o foi aplicada automaticamente."), "</p>",
    eo_report_table_html(profile, tr("Data profile", "Perfil dos dados"), max_rows, digits, lang),
    eo_report_table_html(z$methods, tr("Candidate methods", "M\u00e9todos candidatos"), max_rows, digits, lang),
    eo_report_table_html(z$distances, tr("Distance alternatives", "Alternativas de dist\u00e2ncia"), max_rows, digits, lang),
    "<h3>", tr("Cautions and next steps", "Advert\u00eancias e pr\u00f3ximos passos"), "</h3><ul><li>",
    paste(eo_report_escape(c(z$cautions, z$next_steps)), collapse = "</li><li>"), "</li></ul></section>")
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
#' Invalid inputs, unavailable output paths and refused overwrites
#' stop the function with an error. Other I/O failures may also stop it.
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
#' @param lang Language of the new scientific sections (`"en"` or `"pt"`).
#'   Existing report headings, native tables and plots retain their original language.
#' @param recommendation Optional result of `EO_recommend()`; displayed in its
#'   stored language. The caller must verify correspondence with the analysis.
#' @param supplementary List of additional fitted EcoOrd objects supported by
#'   `EO_interpret()`. Only interpretation tables and text are added; no new fits,
#'   tests, figures or bootstrap are run for these objects.
#' @param alpha Reference threshold passed to `EO_interpret()`, not a new test.
#' @param digits Significant digits for the new scientific sections (2 to 10).
#' @param max_rows Maximum displayed rows per new table and narrative summary.
#' @param metric_sections List of named specifications: unranked `table`,
#'   `metric` and optional named EO_metric_plot arguments (except lang).
#'   Use style = 'table' for EO_rank_table without a figure.
#' @param metric_bootstraps List of existing EO_metric_bootstrap results.
#' @param metric_bootstrap_top_n Display limit per axis for bootstrap figures,
#'   or NULL for all finite estimates. Does not change stored Top N frequencies.
#'   Original objects retain all rows; truncation is disclosed.
#' @param figure_sections List of existing static ggplot or EO_plot_panel objects.
#'   Figures are embedded as PNG, with alternative text and separate captions.
#'   Interactive widgets must be saved separately with EO_save_plot.
#' @param figure_audit Logical; explicitly include available stored display tables.
#'   They may contain observation identifiers and coordinates. No raw model matrix
#'   is collected by this route; audit data are not a reconstruction of layers.
#' @param publication_tables List of prepared EO_publication_table objects.
#' @param stability_sections List of stored subspace, sensitivity batch or third-axis stability results.
#'   Stored language, precision and notes are retained. Numbered captions and
#'   max_rows truncation apply only to report copies. No export files or tests
#'   are created by this argument. Verify provenance against the primary fit.
#' @details Scientific sections keep sources separate and report count provenance.
#'   The legacy report may still compute a site bootstrap when `bootstrap = NULL`;
#'   explicitly use `bootstrap = FALSE` to avoid resampling. Derived labels may
#'   identify sites or species even when the raw-data option is disabled.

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
                             width = 7, height = 5, dpi = 150,
                             lang = "en", recommendation = NULL,
                             supplementary = list(), alpha = 0.05,
                             digits = 4L, max_rows = 200L,
                             metric_sections = list(), metric_bootstraps = list(),
                             metric_bootstrap_top_n = NULL,
                             figure_sections = list(), figure_audit = FALSE,
                             publication_tables = list(), stability_sections = list()) {
  allowed <- c("EO_pcoa", "EO_nmds", "EO_ca", "EO_dca", "EO_dbrda",
               "EO_cap", "EO_rda", "EO_cca", "EO_cca_nonlinear")
  if (!inherits(object, allowed)) {
    stop("`EO_report_bundle()` accepts ordination objects of class ",
         paste0('"', allowed, '"', collapse = ", "), "; got ",
         paste(class(object), collapse = ", "), ".",
         call. = FALSE)
  }
  lang <- match.arg(lang, c("en", "pt"))
  if (!is.null(recommendation) && !inherits(recommendation, "EO_recommend"))
    stop("`recommendation` must be an EO_recommend object or NULL.", call. = FALSE)
  if (!is.list(supplementary) || inherits(supplementary, "EO_interpretation") ||
      any(!vapply(supplementary, function(x) is.list(x) && !is.null(eo_interpret_notes(class(x)[1L], lang)), logical(1L))))
    stop("`supplementary` must be a list of supported fitted EcoOrd objects.", call. = FALSE)
  if (!is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) || alpha <= 0 || alpha >= 1)
    stop("`alpha` must be between 0 and 1.", call. = FALSE)
  if (!is.numeric(digits) || length(digits) != 1L || !is.finite(digits) || digits != floor(digits) || digits < 2 || digits > 10)
    stop("`digits` must be an integer between 2 and 10.", call. = FALSE)
  if (!is.numeric(max_rows) || length(max_rows) != 1L || !is.finite(max_rows) || max_rows != floor(max_rows) || max_rows < 1)
    stop("`max_rows` must be a positive integer.", call. = FALSE)
  eo_report_metric_inputs(metric_sections, metric_bootstraps, metric_bootstrap_top_n)
  if (!is.list(figure_sections) || inherits(figure_sections,c("ggplot","plotly","EO_plot_panel")) ||
      !all(vapply(figure_sections,inherits,logical(1),what=c("ggplot","EO_plot_panel"))))
    stop("figure_sections must be a list of static ggplot or EO_plot_panel objects.",call.=FALSE)
  if (!is.logical(figure_audit) || length(figure_audit)!=1L || is.na(figure_audit))
    stop("figure_audit must be TRUE or FALSE.",call.=FALSE)
  eo_collection_validate(publication_tables)
  stability_classes <- c("EO_subspace_stability","EO_sensitivity_batch","EO_third_axis_stability")
  if(!is.list(stability_sections)||!all(vapply(stability_sections,inherits,logical(1),what=stability_classes)))
    stop("stability_sections must contain stored stability results.",call.=FALSE)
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
  method_rows <- tryCatch(eo_report_method_rows(object), error = function(e) e)
  if (inherits(method_rows, "error")) {
    note("Method metadata", method_rows)
    method_rows <- NULL
  }
  sec$method <- paste0("<h2>Method, dissimilarity and corrections</h2>\n",
                       eo_report_table_html(method_rows))

  ## -- consolidated table ---------------------------------------------------
  tab <- tryCatch(EO_table(object), error = function(e) e)
  if (inherits(tab, "error")) {
    note("EO_table()", tab)
    sec$table <- "<h2>Consolidated table</h2>\n<p>EO_table() failed; see Computational failures.</p>"
  } else {
    sec$table <- paste0("<h2>Consolidated table</h2>\n",
                        eo_report_table_html(tab, caption = "EO_table() native summary"))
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
  if (is.null(plot.png$uri) && !any(startsWith(failures, "EO_plot():")))
    failures <- c(failures, paste0("EO_plot rendering: ", plot.png$error))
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
  if (is.null(scree.png$uri) && !any(startsWith(failures, "EO_scree():")))
    failures <- c(failures, paste0("EO_scree rendering: ", scree.png$error))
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
  boot_html <- "<h2>Bootstrap uncertainty</h2>\n<p>Site resampling requires independent experimental units. Supplied intervals and automatic legacy site bootstrap do not certify the design. Use bootstrap = FALSE or a scientifically justified precomputed object for dependent data.</p>\n"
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
    if (inherits(test, "EO_permanova_diagnostic") || inherits(test, "EO_permdisp")) {
      disp <- if (inherits(test, "EO_permdisp")) test else test$dispersion
      if (!is.null(test$joint_table)) test_html <- paste0(test_html,
        eo_report_table_html(test$joint_table, caption = "Location and dispersion tests"))
      test_html <- paste0(test_html,
        eo_report_table_html(disp$table, caption = "Dispersion permutation test"),
        eo_report_table_html(disp$groups, caption = "Group dispersion summaries"),
        "<p>", paste(eo_report_escape(c(test$interpretation, disp$caution)), collapse = "<br>"), "</p>\n",
        "<p>Centre: ", eo_report_escape(disp$type), "; bias adjustment: ", disp$bias.adjust,
        "; square root distance: ", disp$sqrt.dist, "; additive correction requested: ",
        eo_report_escape(as.character(disp$add)), ".</p>\n")
    } else if (identical(test$test, "permanova")) {
      test_html <- paste0(test_html, "<p>Dispersion was not assessed by this test object. Location and dispersion may both affect PERMANOVA.</p>\n")
    }
  }
  if (!is.null(object$perm_test) || !is.null(object$comparison)) {
    if (!is.null(object$perm_test)) {
    pt <- data.frame(
      statistic = "pseudo-F (eq. 14)",
      F = object$perm_test$F,
      p_value = object$perm_test$p_value,
      mc_se = object$perm_test$mc_se,
      nperm = object$perm_test$nperm_done,
      mode = if (is.null(object$perm_test$mode)) "historical object" else object$perm_test$mode,
      failed = if (is.null(object$perm_test$nperm_failed)) NA_integer_ else object$perm_test$nperm_failed,
      legacy_frequency = if (is.null(object$perm_test$legacy_frequency)) NA_real_ else object$perm_test$legacy_frequency,
      legacy_mc_se = if (is.null(object$perm_test$legacy_mc_se)) NA_real_ else object$perm_test$legacy_mc_se,
      stringsAsFactors = FALSE)
    test_html <- paste0(test_html,
                        "<p>Permutation test stored in the ordination object (nonlinear CCA, eq. 14). Global exchangeability does not establish conditional nonlinearity. Historical or unverified frequencies are not calibrated; use the scientific interpretation section to identify usable inference.</p>\n",
                        eo_report_table_html(pt, caption = "Permutation test (eq. 14)"))
    }
    if (!is.null(object$comparison)) {
      ct <- data.frame(
        statistic = "pseudo-F of the difference (eq. 15)",
        F = object$comparison$F,
        p_value = object$comparison$p_value,
        mc_se = object$comparison$mc_se,
        nperm = object$comparison$nperm_done,
        mode = if (is.null(object$comparison$mode)) "historical object" else object$comparison$mode,
        legacy_frequency = if (is.null(object$comparison$legacy_frequency)) NA_real_ else object$comparison$legacy_frequency,
        legacy_mc_se = if (is.null(object$comparison$legacy_mc_se)) NA_real_ else object$comparison$legacy_mc_se,
        conclusion = object$comparison$conclusion,
        stringsAsFactors = FALSE)
      test_html <- paste0(test_html,
                          eo_report_table_html(ct, caption = "Difference test vs linear CCA (eq. 15)"))
    }
  } else if (!is.null(object$global_test)) {
    test_html <- paste0(test_html,
                        "<p>Original global permutation test stored at fit time. Explicit additional diagnostics, if present, are in the scientific section and may use different draws.</p>\n",
                        eo_report_table_html(object$global_test, caption = "Global permutation test"))
    if (!is.null(object$terms_table)) {
      test_html <- paste0(test_html,
                          eo_report_table_html(object$terms_table, caption = "Permutation test by term"))
    }
  } else if (!is.null(object$tests)) {
    test_html <- paste0(test_html,
                        "<p>Permutation tests stored in the ordination object.</p>\n",
                        eo_report_pre_html(object$tests))
  } else if (is.null(test)) {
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

  ## -- scientific reading of stored results ---------------------------------
  tr <- function(en, pt) if (lang == "pt") pt else en
  inputs <- c(list(object), if (!is.null(test)) list(test) else list(),
              if (!is.null(envfit)) list(envfit) else list(), supplementary)
  labels <- c(tr("Primary analysis", "An\u00e1lise principal"),
              if (!is.null(test)) tr("Supplied test", "Teste fornecido"),
              if (!is.null(envfit)) tr("Supplied environmental fit", "Ajuste ambiental fornecido"),
              if (length(supplementary)) paste(tr("Supplementary analysis", "An\u00e1lise complementar"), seq_along(supplementary)))
  n_interpreted <- 0L
  sec$science <- paste0('<div lang="', if (lang == "pt") "pt-BR" else "en", '">',
    "<h2>", tr("Scientific reading of stored results", "Leitura cient\u00edfica dos resultados armazenados"), "</h2>",
    "<p>", tr("Each section refers to a distinct supplied object. Compatibility between objects, design and hypotheses must be checked by the caller. Use count_basis and status to assess Monte Carlo precision; legacy tables below are not a substitute for these fields.",
              "Cada se\u00e7\u00e3o se refere a um objeto fornecido distinto. A compatibilidade entre objetos, delineamento e hip\u00f3teses deve ser conferida pelo usu\u00e1rio. Consulte count_basis e status para avaliar a precis\u00e3o Monte Carlo; as tabelas hist\u00f3ricas abaixo n\u00e3o substituem esses campos."), "</p>",
    "<p>", tr("Tables are limited for display; inspect the original R objects for all rows. Derived results may identify sites or species even without raw data.",
              "As tabelas t\u00eam limite de exibi\u00e7\u00e3o; consulte os objetos R originais para todas as linhas. Resultados derivados podem identificar s\u00edtios ou esp\u00e9cies mesmo sem dados brutos."), "</p>")
  for (i in seq_along(inputs)) {
    section <- tryCatch(eo_report_scientific_html(inputs[[i]], labels[i], lang,
      alpha, digits, max_rows), error = function(e) e)
    if (inherits(section, "error")) {
      note(paste("EO_interpret", labels[i]), section)
      section <- paste0("<p>", eo_report_escape(labels[i]), ": ",
        tr("Interpretation unavailable; see computational failures.", "Interpreta\u00e7\u00e3o indispon\u00edvel; consulte as falhas computacionais."), "</p>")
    } else n_interpreted <- n_interpreted + 1L
    sec$science <- paste0(sec$science, section)
  }
  sec$science <- paste0(sec$science, "</div>")
  sec$recommendation <- ""
  if (!is.null(recommendation)) {
    rec <- tryCatch(eo_report_recommendation_html(recommendation, max_rows, digits), error = function(e) e)
    if (inherits(rec, "error")) {
      note("EO_recommend supplied guidance", rec)
      sec$recommendation <- paste0("<p>", tr("Guidance unavailable; see computational failures.", "Orienta\u00e7\u00e3o indispon\u00edvel; consulte as falhas computacionais."), "</p>")
    } else sec$recommendation <- rec
  }

  ## -- explicitly supplied metric tables and bootstrap results ----------------
  sec$metrics <- ""
  n_metric_sections <- 0L
  n_metric_bootstraps <- 0L
  if (length(metric_sections) || length(metric_bootstraps)) {
    sec$metrics <- paste0("<h2>", tr("Supplied ordination metrics", "M\u00e9tricas de ordena\u00e7\u00e3o fornecidas"), "</h2><p>",
      tr("These are separate user-supplied results, not automatically matched to the primary fit. Check provenance, scale and basis. Displayed values retain their original denominators. Tables may be truncated; the original R objects retain all rows. Derived labels and explicitly supplied table columns may identify observations. Stored cautions retain their language.",
         "S\u00e3o resultados fornecidos separadamente pelo usu\u00e1rio, sem v\u00ednculo autom\u00e1tico com o ajuste principal. Confira proced\u00eancia, escala e base. Os valores exibidos preservam seus denominadores originais. As tabelas podem ser limitadas; os objetos R originais conservam todas as linhas. R\u00f3tulos derivados e colunas fornecidas explicitamente podem identificar observa\u00e7\u00f5es. As advert\u00eancias armazenadas mant\u00eam seu idioma."), "</p>")
    for (i in seq_along(metric_sections)) {
      label <- eo_report_metric_title(metric_sections,i,tr("Metric section","Se\u00e7\u00e3o de m\u00e9tricas"))
      h <- tryCatch(eo_report_metric_section(metric_sections[[i]],label,lang,max_rows,digits,width,height,dpi,note), error=function(e)e)
      if (inherits(h,"error")) note(paste("Metric section",label),h) else {
        sec$metrics <- paste0(sec$metrics,h)
        n_metric_sections <- n_metric_sections+1L
      }
    }
    for (i in seq_along(metric_bootstraps)) {
      label <- eo_report_metric_title(metric_bootstraps,i,tr("Metric bootstrap","Bootstrap de m\u00e9tricas"))
      h <- tryCatch(eo_report_metric_boot_section(metric_bootstraps[[i]],label,metric_bootstrap_top_n,lang,max_rows,digits,width,height,dpi,note),error=function(e)e)
      if (inherits(h,"error")) note(paste("Metric bootstrap",label),h) else {
        sec$metrics <- paste0(sec$metrics,h)
        n_metric_bootstraps <- n_metric_bootstraps+1L
      }
    }
  }

  sec$supplied_figures <- ""
  n_figure_sections <- 0L
  if (length(figure_sections)) {
    sec$supplied_figures <- paste0("<h2>",tr("Supplied figures","Figuras fornecidas"),"</h2><p>",
      tr("Caller-supplied figures are not automatically matched to the primary fit. Stored audit tables are pre-statistic display data, not a reconstruction of rendered layers; subsequent plot edits may differ. Original figures retain their own language and scales. Explicit audit tables may identify observations.",
         "As figuras fornecidas n\u00e3o s\u00e3o vinculadas automaticamente ao ajuste principal. As tabelas de auditoria cont\u00eam dados anteriores \u00e0s estat\u00edsticas gr\u00e1ficas, n\u00e3o uma reconstru\u00e7\u00e3o das camadas renderizadas; edi\u00e7\u00f5es posteriores podem divergir. As figuras conservam idioma e escalas pr\u00f3prios. As tabelas explicitamente solicitadas podem identificar observa\u00e7\u00f5es."),"</p>")
    for (i in seq_along(figure_sections)) {
      label <- eo_report_metric_title(figure_sections,i,tr("Figure","Figura"))
      h <- tryCatch(eo_report_figure_html(figure_sections[[i]],label,i,figure_audit,lang,max_rows,digits,width,height,dpi),error=function(e)e)
      if (inherits(h,"error")) note(paste("Supplied figure",label),h) else {
        sec$supplied_figures <- paste0(sec$supplied_figures,h)
        n_figure_sections <- n_figure_sections+1L
      }
    }
  }

  sec$publication <- eo_report_publication_html(publication_tables,lang,max_rows)
  sec$stability <- ""
  n_stability_sections <- 0L
  if(length(stability_sections)) {
    sec$stability <- paste0("<h2>",tr("Joint ordination stability","Estabilidade conjunta das ordena\u00e7\u00f5es"),"</h2><p>",
      tr("Stored results supplied by the caller; provenance is not automatically matched to the primary fit.","Resultados armazenados fornecidos pelo usu\u00e1rio; a proveni\u00eancia n\u00e3o \u00e9 vinculada automaticamente ao ajuste principal."),"</p>")
    for(i in seq_along(stability_sections)) {
      label <- eo_report_metric_title(stability_sections,i,tr("Stability","Estabilidade"))
      h <- tryCatch(eo_report_stability_html(stability_sections[[i]],label,lang,max_rows,digits,width,height,dpi),error=function(e)e)
      if(inherits(h,"error")) note(paste("Stability",label),h) else {
        sec$stability <- paste0(sec$stability,h)
        n_stability_sections <- n_stability_sections+1L
      }
    }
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
    sec$head, sec$meta, sec$science, sec$recommendation, sec$metrics, sec$method, sec$table,
    if (!is.null(sec$species)) sec$species else "",
    sec$figures, sec$supplied_figures, sec$publication, sec$stability, sec$bootstrap, sec$tests,
    if (!is.null(sec$envfit)) sec$envfit else "",
    if (!is.null(sec$preflight)) sec$preflight else "",
    sec$raw, sec$failures, sec$session,
    "\n</body>\n</html>\n"
  )
  writeLines(enc2utf8(html), con = file, useBytes = TRUE)

  out <- file
  class(out) <- "EO_report_bundle"
  attr(out, "file") <- file
  attr(out, "package.version") <- pkg_version
  attr(out, "seed") <- seed
  attr(out, "B.used") <- B.used
  attr(out, "n.analyses") <- 1L
  attr(out, "n.interpreted") <- n_interpreted
  attr(out, "n.metric.sections") <- n_metric_sections
  attr(out, "n.metric.bootstraps") <- n_metric_bootstraps
  attr(out, "n.figure.sections") <- n_figure_sections
  attr(out, "n.stability.sections") <- n_stability_sections
  attr(out, "n.publication.tables") <- length(publication_tables)
  attr(out, "interpretation.lang") <- lang
  attr(out, "interpretation.alpha") <- alpha
  attr(out, "failures") <- failures
  attr(out, "generated") <- generated
  invisible(out)
}
