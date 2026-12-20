#' Export a collection of prepared scientific tables
#'
#' @param tables Nonempty list of EO_publication_table objects, in publication order.
#'   Names are fallback titles only. No fitting or inference is performed.
#' @param directory New destination directory; its parent must exist.
#' @param formats Unique subset of html, latex, docx, xlsx and csv.
#' @param lang Language of fallback captions and numbering (en or pt).
#'   Each table retains its own language and decimal separator.
#' @param longtable Logical; use longtable for LaTeX.
#' @param docx_options Word options passed to EO_export_table, except table_number.
#' @param csv_options CSV options passed to EO_export_table.
#' @return Invisibly a list with directory, manifest and manifest_file.
#' @details Each table has one file per requested format, not a combined Word
#'   document or workbook. Numbered captions are created on copies. CSV has no
#'   caption; the metadata file records the correspondence. The manifest includes
#'   relative filenames, table numbers, dimensions, byte counts and MD5 checksums
#'   for all payload files. MD5 is an integrity check, not authentication.
#'   A session record and literal table metadata are included. Original data
#'   values and display strings are not recomputed. The metadata does not serialize
#'   model objects or complete source attributes. Explicit tables and notes may
#'   disclose identifiers. A failed export removes the staging directory; existing
#'   destinations are refused. Concurrent writes to the same path are unsupported.
#' @examples
#' a <- EO_publication_table(data.frame(term=c("A","B"), p_raw=c(.03,.2)))
#' d <- tempfile("eo-tables-")
#' z <- EO_export_collection(list(Results=a), d, formats=c("html","csv"))
#' z$manifest
#' unlink(d, recursive=TRUE)
#' @export
EO_export_collection <- function(tables, directory, formats="html", lang=c("en","pt"),
                                 longtable=TRUE, docx_options=list(), csv_options=list()) {
  lang <- match.arg(lang)
  eo_collection_validate(tables, empty=FALSE)
  if (!is.character(formats) || !length(formats) || anyNA(formats) ||
      anyDuplicated(formats) || !all(formats %in% c("html","latex","docx","xlsx","csv")))
    stop("formats must be a unique nonempty subset of supported formats.",call.=FALSE)
  if (!is.logical(longtable) || length(longtable)!=1L || is.na(longtable))
    stop("longtable must be TRUE or FALSE.",call.=FALSE)
  if (!is.list(docx_options) || !is.list(csv_options) ||
      "table_number" %in% names(docx_options))
    stop("Use option lists; collection numbering cannot be overridden.",call.=FALSE)
  if ((length(docx_options) && !"docx" %in% formats) || (length(csv_options) && !"csv" %in% formats))
    stop("Format-specific options require their corresponding format.",call.=FALSE)
  if (!is.character(directory) || length(directory)!=1L || is.na(directory) || !nzchar(directory))
    stop("directory must be a nonempty new path.",call.=FALSE)
  directory <- path.expand(directory)
  if (file.exists(directory) || dir.exists(directory) || !dir.exists(dirname(directory)))
    stop("Destination must be new, with an existing parent directory.",call.=FALSE)
  directory <- file.path(normalizePath(dirname(directory),winslash="/",mustWork=TRUE),basename(directory))
  stage <- tempfile("eo-collection-",tmpdir=dirname(directory))
  if (!dir.create(stage)) stop("Cannot create staging directory.",call.=FALSE)
  on.exit(unlink(stage,recursive=TRUE),add=TRUE)
  records <- list(); meta <- vector("list",length(tables))
  record <- function(name,number,format,nr=NA_integer_,nc=NA_integer_) {
    path <- file.path(stage,name)
    records[[length(records)+1L]] <<- data.frame(file=name,table_number=number,format=format,
      rows=nr,columns=nc,bytes=unname(file.info(path)$size),md5=unname(tools::md5sum(path)),
      stringsAsFactors=FALSE)
  }
  ext <- c(html="html",latex="tex",docx="docx",xlsx="xlsx",csv="csv")
  for (i in seq_along(tables)) {
    t <- eo_collection_number(tables,i,lang)
    meta[[i]] <- list(table_number=i,title=t$title,settings=t$settings,schema=t$schema,
      notes=t$notes,source_class=t$source$class,source_view=t$source$view,
      rows=nrow(t$data),columns=ncol(t$data))
    for (fmt in formats) {
      name <- sprintf("table-%03d.%s",i,ext[[fmt]])
      EO_export_table(t,file.path(stage,name),format=fmt,longtable=longtable,
        docx_options=if(fmt=="docx") docx_options else list(),
        csv_options=if(fmt=="csv") csv_options else list())
      record(name,i,fmt,nrow(t$data),ncol(t$data))
    }
  }
  # Text metadata is literal, not executable input to the exporter.
  export_settings <- list(formats=formats,lang=lang,longtable=longtable,
    csv_options=csv_options,docx_options=docx_options[setdiff(names(docx_options),"template")],
    docx_template_used=!is.null(docx_options$template))
  writeLines(enc2utf8(utils::capture.output(dput(list(export_settings=export_settings,tables=meta)))),
    file.path(stage,"table-metadata.txt"),useBytes=TRUE)
  record("table-metadata.txt",NA_integer_,"metadata")
  session <- c(paste("EcoOrd",as.character(utils::packageVersion("EcoOrd"))),
    paste("UTC",format(Sys.time(),tz="UTC",usetz=TRUE)),
    paste("Formats",paste(formats,collapse=", ")),
    utils::capture.output(utils::sessionInfo()))
  writeLines(enc2utf8(session),file.path(stage,"session-info.txt"),useBytes=TRUE)
  record("session-info.txt",NA_integer_,"session")
  manifest <- do.call(rbind,records)
  if (anyNA(manifest$md5) || anyNA(manifest$bytes) || any(manifest$bytes<=0))
    stop("Incomplete export payload.",call.=FALSE)
  utils::write.csv(manifest,file.path(stage,"manifest.csv"),row.names=FALSE,na="",fileEncoding="UTF-8")
  if (file.exists(directory) || dir.exists(directory) || !file.rename(stage,directory))
    stop("Could not publish collection to the new destination.",call.=FALSE)
  invisible(list(directory=directory,manifest=manifest,manifest_file=file.path(directory,"manifest.csv")))
}

eo_collection_validate <- function(tables,empty=TRUE) {
  if (!is.list(tables) || inherits(tables,"EO_publication_table") || is.data.frame(tables) ||
      (!empty && !length(tables))) stop("Supply a list of prepared publication tables.",call.=FALSE)
  for (t in tables) eo_export_validate(t)
  invisible(TRUE)
}

eo_collection_number <- function(tables,i,lang) {
  t <- tables[[i]]
  title <- t$title
  if (is.null(title) || !nzchar(title)) {
    title <- if (!is.null(names(tables))) names(tables)[i] else ""
    if (is.na(title)) title <- ""
  }
  prefix <- paste(if(lang=="pt") "Tabela" else "Table",i)
  t$title <- if(nzchar(title)) paste0(prefix,". ",title) else prefix
  t$settings$collection_number <- i
  t
}

eo_report_publication_html <- function(tables,lang,max_rows) {
  if (!length(tables)) return("")
  tr <- function(en,pt) if(lang=="pt") pt else en
  h <- c("<h2>",tr("Publication tables","Tabelas para publica\u00e7\u00e3o"),"</h2><p>",
    tr("Explicitly supplied tables retain their formatting and source values. The caller must verify their correspondence with the primary analysis, figures and interpretation. Identifiers may be disclosed. Numbering is local to this section.",
       "As tabelas fornecidas explicitamente conservam a formata\u00e7\u00e3o e os valores de origem. O usu\u00e1rio deve conferir a correspond\u00eancia com a an\u00e1lise principal, as figuras e a interpreta\u00e7\u00e3o. Identificadores podem ser divulgados. A numera\u00e7\u00e3o \u00e9 local a esta se\u00e7\u00e3o."),"</p>")
  for(i in seq_along(tables)) {
    t <- eo_collection_number(tables,i,lang)
    n <- nrow(t$data)
    if(n > max_rows) {
      t$data <- t$data[seq_len(max_rows),,drop=FALSE]
      t$display <- t$display[seq_len(max_rows),,drop=FALSE]
      t$notes <- c(t$notes, if(t$settings$lang=="pt") sprintf("Exibi\u00e7\u00e3o limitada a %d de %d linhas; a tabela original permanece completa.",max_rows,n) else sprintf("Display limited to %d of %d rows; the original table remains complete.",max_rows,n))
    }
    h <- c(h,eo_export_html(t,standalone=FALSE))
  }
  paste(h,collapse="\n")
}
