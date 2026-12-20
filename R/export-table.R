#' Export a prepared scientific table
#'
#' Export a prepared EO_publication_table to HTML, LaTeX, Word, XLSX or CSV.
#' @param table An object from EO_publication_table().
#' @param file Destination ending in .html, .htm, .tex, .docx, .xlsx or .csv.
#' @param format NULL to infer from extension, or html, latex, docx, xlsx or csv.
#' @param standalone For HTML, include the document wrapper. For LaTeX,
#'   include a document preamble for LuaLaTeX or XeLaTeX.
#' @param longtable For LaTeX, repeat headers across pages using longtable.
#'   FALSE uses a nonfloating tabular, suitable for short tables.
#' @param overwrite Allow replacing an existing file. Default FALSE.
#' @param docx_options Named list of Word options: template (existing DOCX),
#'   orientation (portrait or landscape; new documents only), table_number
#'   (positive integer or NULL), font_family, font_size, caption_style,
#'   notes_style, and table_width (inches, optional). See details.
#' @param csv_options Named list with locale (international or br) and bom
#'   (logical, default FALSE). CSV exports original column keys and values.
#' @return Invisibly, the normalized path to the written file.
#' @details A consistency check rejects stale editorial strings and missing-value
#'   counts before export. Date/time strings are not regenerated. Numbered
#'   collections use literal captions in LaTeX without a second visible number.
#'   No numeric values, display strings, row order or notes are changed
#'   in the source object. Literal text is escaped; arbitrary markup is not
#'   accepted. Numeric scientific notation is displayed as a power of ten in
#'   LaTeX, retaining the displayed mantissa and decimal separator. HTML
#'   preserves the original editorial strings. Explicit unit labels appear in
#'   headers. Longtable breaks across pages, not across columns; very wide
#'   tables may require a landscape layout or explicit column selection.
#'   LaTeX fragments require booktabs, longtable (if enabled), and textcomp;
#'   use a Unicode-capable engine and suitable fonts. Literal line breaks and
#'   tabs in LaTeX text are replaced by spaces. No compiler is invoked.
#'   Word requires optional officer and flextable. Word tables are editable,
#'   with repeated headers and three horizontal rules. Numeric scientific
#'   notation uses superscript runs. Word requires standalone=TRUE; longtable
#'   is ignored. Template content is retained and the table appended; template
#'   orientation and margins are not overridden. Explicit caption and notes
#'   styles must exist in the template. table_number is literal, not a SEQ
#'   field. Complex template layouts and very wide tables need visual review.
#'   XLSX requires optional openxlsx (>= 4.2.5) and creates six sheets for
#'   numeric data, editorial display, schema, metadata, row IDs and exceptional
#'   cells. Excel numeric precision is limited; display text is independent.
#'   CSV exports raw data with 17 significant digits, UTF-8 and CRLF. The br
#'   locale uses semicolons and decimal commas. Potential formula-like text
#'   in CSV headers or cells is rejected, not modified; use XLSX instead.
#'   CSV has no embedded schema, row names or metadata, and spreadsheet import
#'   may coerce identifiers or missing tokens. Both formats require standalone.
#'   Dates are text; timestamps use UTC with up to six fractional seconds.
#' @examples
#' t <- EO_publication_table(data.frame(term=c("A & B", "C"),
#'   p_raw=c(0.01234,1e-9), r2=c(.3,.5)), lang="pt")
#' h <- EO_export_table(t, tempfile(fileext=".html"))
#' x <- EO_export_table(t, tempfile(fileext=".tex"))
#' unlink(c(h,x))
#' @export
EO_export_table <- function(table, file, format=NULL, standalone=TRUE,
                            longtable=TRUE, overwrite=FALSE, docx_options=list(),
                            csv_options=list()) {
  eo_export_validate(table)
  flag <- function(x) is.logical(x) && length(x)==1L && !is.na(x)
  if (!all(vapply(list(standalone,longtable,overwrite),flag,logical(1L))))
    stop("standalone, longtable and overwrite must be logical scalars.",call.=FALSE)
  if (!is.character(file) || length(file)!=1L || is.na(file) || !nzchar(file))
    stop("file must be a nonempty path.",call.=FALSE)
  file <- path.expand(file)
  ext <- tolower(tools::file_ext(file))
  expected <- if (ext %in% c("html","htm")) "html" else if (ext=="tex") "latex" else if (ext %in% c("docx","xlsx","csv")) ext else NA_character_
  if (is.null(format)) format <- expected
  if (!is.character(format) || length(format)!=1L || is.na(format) ||
      !format %in% c("html","latex","docx","xlsx","csv") || is.na(expected) || format!=expected)
    stop("Use a matching .html, .htm, .tex, .docx, .xlsx or .csv extension and format.",call.=FALSE)
  if (!dir.exists(dirname(file)) || dir.exists(file)) stop("Destination directory must exist and file must not be a directory.",call.=FALSE)
  if (file.exists(file) && !overwrite) stop("Destination exists; set overwrite=TRUE to replace it.",call.=FALSE)
  if (!is.list(docx_options) || (length(docx_options) &&
      (is.null(names(docx_options)) || anyNA(names(docx_options)) ||
       any(!nzchar(names(docx_options))) || anyDuplicated(names(docx_options)))))
    stop("docx_options must be a uniquely named list.",call.=FALSE)
  if (format!="docx" && length(docx_options)) stop("docx_options applies only to DOCX.",call.=FALSE)
  if (!is.list(csv_options) || (length(csv_options) &&
      (is.null(names(csv_options)) || anyNA(names(csv_options)) ||
       any(!nzchar(names(csv_options))) || anyDuplicated(names(csv_options)))))
    stop("csv_options must be a uniquely named list.",call.=FALSE)
  if (format!="csv" && length(csv_options)) stop("csv_options applies only to CSV.",call.=FALSE)
  if (length(setdiff(names(csv_options),c("locale","bom")))) stop("Unknown csv_options.",call.=FALSE)
  if (format %in% c("xlsx","csv") && !standalone) stop("Spreadsheet exports require standalone=TRUE.",call.=FALSE)
  tmp <- tempfile("eo-table-",tmpdir=dirname(file),fileext=if(format %in% c("docx","xlsx")) paste0(".",format) else "")
  on.exit(unlink(tmp),add=TRUE)
  if (format=="docx") {
    if (!standalone) stop("DOCX requires standalone=TRUE.",call.=FALSE)
    allowed <- c("template","orientation","table_number","font_family","font_size",
                 "caption_style","notes_style","table_width")
    if (length(setdiff(names(docx_options),allowed))) stop("Unknown docx_options.",call.=FALSE)
    if (!is.null(docx_options$template) && is.character(docx_options$template) &&
        length(docx_options$template)==1L && !is.na(docx_options$template) &&
        file.exists(docx_options$template) &&
        identical(normalizePath(docx_options$template,winslash="/"),normalizePath(file,winslash="/",mustWork=FALSE)))
      stop("Destination must differ from template.",call.=FALSE)
    do.call(eo_export_docx,c(list(t=table,target=tmp),docx_options))
  } else if (format=="xlsx") {
    eo_export_xlsx(table,tmp)
  } else if (format=="csv") {
    do.call(eo_export_csv,c(list(t=table,target=tmp),csv_options))
  } else {
    out <- if (format=="html") eo_export_html(table,standalone) else eo_export_latex(table,standalone,longtable)
    writeLines(enc2utf8(out),tmp,useBytes=TRUE)
  }
  # Copy with explicit overwrite policy, including a second existence check.
  if (!file.copy(tmp,file,overwrite=overwrite)) stop("Could not write destination.",call.=FALSE)
  invisible(normalizePath(file,winslash="/",mustWork=TRUE))
}

eo_export_validate <- function(t) {
  if (!inherits(t,"EO_publication_table") || !is.data.frame(t$data) ||
      !is.data.frame(t$display) || !is.data.frame(t$schema) ||
      !ncol(t$data) || !identical(dim(t$data),dim(t$display)) ||
      !identical(names(t$data),names(t$display)) ||
      !identical(rownames(t$data),rownames(t$display)) ||
      !identical(names(t$data),t$schema$key) ||
      !all(c("header","unit_label") %in% names(t$schema)) ||
      !all(vapply(t$display,function(x) is.character(x) && !anyNA(x),logical(1L))) ||
      !is.character(t$schema$header) || anyNA(t$schema$header) ||
      !is.character(t$schema$unit_label) || anyNA(t$schema$unit_label) ||
      !is.character(t$notes) || anyNA(t$notes) ||
      !(is.null(t$title) || (is.character(t$title) && length(t$title)==1L && !is.na(t$title))) ||
      !is.character(t$settings$lang) || length(t$settings$lang)!=1L || !t$settings$lang %in% c("pt","en"))
    stop("A consistent EO_publication_table with at least one column is required.",call.=FALSE)
  # Verify the prepared display against the stored numeric values and settings.
  # Do not repair stale tables silently or infer a new statistical result.
  s <- t$settings
  if (!is.character(s$decimal_mark) || length(s$decimal_mark)!=1L ||
      is.na(s$decimal_mark) || !s$decimal_mark %in% c(".",",") ||
      !is.numeric(s$digits) || length(s$digits)!=1L || !is.finite(s$digits) ||
      s$digits!=floor(s$digits) || s$digits<1 || s$digits>15 ||
      !is.character(s$notation) || length(s$notation)!=1L || is.na(s$notation) ||
      !s$notation %in% c("fixed","significant","scientific") ||
      !is.character(t$schema$role) || anyNA(t$schema$role) ||
      anyNA(names(t$data)) || anyDuplicated(names(t$data)) || any(!nzchar(names(t$data))))
    stop("Invalid publication formatting settings or column schema.",call.=FALSE)
  for (j in seq_along(t$data)) {
    x <- t$data[[j]]
    # Date/time labels can depend on timezone; verify other supported columns.
    if (!inherits(x,c("Date","POSIXct"))) {
      expected <- eo_pub_format(x,t$schema$role[j],s$digits,s$notation,s$decimal_mark,s$lang)
      if (!identical(unname(expected),unname(t$display[[j]])))
        stop("Stale editorial display; recreate with EO_publication_table(). Column: ",names(t$data)[j],call.=FALSE)
    }
  }
  missing <- vapply(t$data,function(x) as.double(sum(is.na(x))),numeric(1L))
  if (!identical(unname(missing),as.double(t$schema$missing)))
    stop("Stale missing-value counts; recreate with EO_publication_table().",call.=FALSE)
  invisible(TRUE)
}

eo_export_numeric <- function(t) vapply(t$data,function(x) is.numeric(x) && !inherits(x,c("Date","POSIXt")),logical(1L))

eo_export_headers <- function(t) {
  h <- t$schema$header; u <- t$schema$unit_label
  # Avoid a second identical percent marker in a header such as Inertia (%).
  add <- nzchar(u) & !(u=="%" & grepl("(%)",h,fixed=TRUE))
  h[add] <- paste0(h[add]," (",u[add],")")
  h
}

eo_export_html_escape <- function(x) {
  x <- gsub("&","&amp;",x,fixed=TRUE)
  x <- gsub("<","&lt;",x,fixed=TRUE)
  x <- gsub(">","&gt;",x,fixed=TRUE)
  x <- gsub('"',"&quot;",x,fixed=TRUE)
  gsub("'","&#39;",x,fixed=TRUE)
}

eo_export_html <- function(t,standalone) {
  e <- eo_export_html_escape
  pt <- t$settings$lang=="pt"
  title <- if (is.null(t$title) || !nzchar(t$title)) if(pt) "Tabela cient\u00edfica" else "Scientific table" else t$title
  cl <- ifelse(eo_export_numeric(t),"eo-num","eo-text")
  header <- paste0('<th scope="col" class="',cl,'">',e(eo_export_headers(t)),"</th>",collapse="")
  rows <- vapply(seq_len(nrow(t$display)),function(i) paste0("<tr>",paste0('<td class="',cl,'">',e(vapply(t$display,`[`,character(1L),i)),"</td>",collapse=""),"</tr>"),character(1L))
  if (!length(rows)) rows <- paste0('<tr><td colspan="',ncol(t$data),'">',if(pt) "Sem linhas armazenadas." else "No stored rows.","</td></tr>")
  css <- paste0("<style>",
    ".eo-pub{font-family:system-ui,sans-serif;color:#202020;background:#fff;line-height:1.45;max-width:100%;}",
    ".eo-pub .eo-scroll{overflow-x:auto;max-width:100%;}",
    ".eo-pub table{border-collapse:collapse;width:100%;font-size:.92rem;}",
    ".eo-pub caption{text-align:left;font-weight:600;padding:.5rem 0;}",
    ".eo-pub th,.eo-pub td{padding:.45rem .65rem;vertical-align:top;white-space:pre-wrap;overflow-wrap:anywhere;}",
    ".eo-pub thead{border-top:2px solid #333;border-bottom:1px solid #555;background:#f5f5f5;}",
    ".eo-pub tbody{border-bottom:2px solid #333;}",
    ".eo-pub tbody tr:nth-child(even){background:#fafafa;}",
    ".eo-pub .eo-num{text-align:right;font-variant-numeric:tabular-nums;}",
    ".eo-pub .eo-text{text-align:left;}.eo-pub .eo-notes{font-size:.86rem;}",
    "@media print{.eo-pub .eo-scroll{overflow:visible;}.eo-pub thead{display:table-header-group;}.eo-pub tr{break-inside:avoid;}}",
    "</style>")
  body <- c(paste0('<section class="eo-pub" lang="',t$settings$lang,'">'),
    paste0('<div class="eo-scroll" tabindex="0" role="region" aria-label="',e(title),'">'),
    '<table>',paste0("<caption>",e(title),"</caption>"),paste0("<thead><tr>",header,"</tr></thead>"),
    "<tbody>",rows,"</tbody></table></div>",
    if(length(t$notes)) c('<div class="eo-notes">',paste0("<p><strong>",if(pt) "Notas" else "Notes","</strong></p><ul>"),paste0("<li>",e(t$notes),"</li>"),"</ul></div>"),"</section>")
  if (!standalone) return(c(css,body))
  c("<!doctype html>",paste0('<html lang="',t$settings$lang,'"><head>'),
    '<meta charset="UTF-8">','<meta name="viewport" content="width=device-width, initial-scale=1">',
    paste0("<title>",e(title),"</title>"),css,"</head><body>",body,"</body></html>")
}

eo_export_tex_escape <- function(x) {
  # One pass over original characters, so inserted commands are not re-escaped.
  map <- c("\\"="\\textbackslash{}", "{"="\\{", "}"="\\}", "$"="\\$", "&"="\\&", "#"="\\#",
    "%"="\\%", "_"="\\_", "^"="\\textasciicircum{}", "~"="\\textasciitilde{}", "<"="\\textless{}", ">"="\\textgreater{}",
    "|"="\\textbar{}", "\u00b2"="\\ensuremath{{}^{2}}", "\u00b3"="\\ensuremath{{}^{3}}", "\u03b1"="\\ensuremath{\\alpha}",
    "\u03b2"="\\ensuremath{\\beta}", "\u03b3"="\\ensuremath{\\gamma}", "\u03c7"="\\ensuremath{\\chi}", "\u03bb"="\\ensuremath{\\lambda}",
    "\u03c1"="\\ensuremath{\\rho}", "\u2264"="\\ensuremath{\\leq}", "\u2265"="\\ensuremath{\\geq}", "\u00b1"="\\ensuremath{\\pm}",
    "\u00d7"="\\ensuremath{\\times}", "\u2212"="\\ensuremath{-}", "\u221e"="\\ensuremath{\\infty}",
    "\n"=" ","\r"=" ","\t"=" ")
  vapply(strsplit(enc2utf8(x),"",fixed=TRUE),function(chars) {
    hit <- match(chars,names(map)); ok <- !is.na(hit)
    chars[ok] <- unname(map[hit[ok]]); paste0(chars,collapse="")
  },character(1L),USE.NAMES=FALSE)
}

eo_export_tex_cell <- function(x,numeric) {
  out <- eo_export_tex_escape(x)
  ix <- which(numeric & grepl("^[+-]?[0-9]+([.,][0-9]+)?[eE][+-]?[0-9]+$",x))
  for (i in ix) {
    bits <- strsplit(x[i],"[eE]")[[1L]]
    mantissa <- gsub(",","{,}",bits[1L],fixed=TRUE)
    exponent <- suppressWarnings(as.integer(bits[2L]))
    if (!is.na(exponent)) out[i] <- paste0("\\ensuremath{",mantissa,"\\times 10^{",exponent,"}}")
  }
  out
}

eo_export_latex <- function(t,standalone,longtable) {
  pt <- t$settings$lang=="pt"; e <- eo_export_tex_escape
  title <- if (is.null(t$title) || !nzchar(t$title)) if(pt) "Tabela cient\u00edfica" else "Scientific table" else t$title
  num <- eo_export_numeric(t); cols <- paste0(ifelse(num,"r","l"),collapse="")
  endrow <- " \\\\"
  header <- paste0(paste(e(eo_export_headers(t)),collapse=" & "),endrow)
  rows <- vapply(seq_len(nrow(t$display)),function(i) paste0(paste(eo_export_tex_cell(vapply(t$display,`[`,character(1L),i),num),collapse=" & "),endrow),character(1L))
  if (!length(rows)) rows <- paste0("\\multicolumn{",ncol(t$data),"}{l}{",if(pt) "Sem linhas armazenadas." else "No stored rows.","}",endrow)
  if (longtable) {
    body <- c(paste0("\\begin{longtable}{@{}",cols,"@{}}"),
      paste0(if(is.null(t$settings$collection_number)) "\\caption{" else "\\caption*{",e(title),"}",endrow),"\\toprule",header,"\\midrule","\\endfirsthead",
      "\\toprule",header,"\\midrule","\\endhead","\\midrule","\\endfoot","\\bottomrule","\\endlastfoot",rows,"\\end{longtable}")
  } else {
    body <- c(paste0("\\noindent\\textbf{",e(title),"}\\par\\medskip"),"\\noindent",
      paste0("\\begin{tabular}{@{}",cols,"@{}}"),"\\toprule",header,"\\midrule",rows,"\\bottomrule","\\end{tabular}\\par")
  }
  if (length(t$notes)) body <- c(body,"\\begingroup\\small",paste0("\\noindent\\textbf{",if(pt) "Notas" else "Notes","}\\par"),
    paste0("\\noindent ",e(t$notes),"\\par"),"\\endgroup")
  if (!standalone) return(c("% Requires booktabs, textcomp and longtable when enabled; use LuaLaTeX or XeLaTeX.",body))
  c("\\documentclass{article}","\\usepackage{fontspec}","\\usepackage{booktabs}","\\usepackage{longtable}","\\usepackage{textcomp}","\\begin{document}",body,"\\end{document}")
}
