# Spreadsheet exports operate on copies of prepared columns, not on the fit.
eo_sheet_plain <- function(x) {
  if (inherits(x,"POSIXct")) return(format(x,tz="UTC",format="%Y-%m-%dT%H:%M:%OS6Z"))
  if (inherits(x,"Date") || is.factor(x) || is.character(x)) return(as.vector(as.character(x),mode="character"))
  if (is.logical(x) && !is.object(x)) return(as.logical(x))
  if (is.numeric(x) && !is.object(x) && !is.complex(x)) return(as.double(x))
  stop("Unsupported spreadsheet column type; normalize explicitly.",call.=FALSE)
}

eo_csv_check_text <- function(x) {
  # Reject rather than mutate text; include leading controls and full-width prefixes.
  x <- enc2utf8(x)
  bad <- !is.na(x) & grepl("^([[:space:][:cntrl:]]*[=+@\uff1d\uff0b\uff0d\uff20-]|[[:space:]]*[\\t\\r\\n])",x,perl=TRUE)
  # Reject leading Unicode format characters before a formula prefix too.
  invisible_prefix <- grepl("^[[:space:]\\p{Cf}]*[=+@\uff1d\uff0b\uff0d\uff20-]",x,perl=TRUE)
  bad <- bad | (!is.na(x) & invisible_prefix)
  if (any(bad)) stop("CSV contains potentially formula-like text. Use XLSX for literal text.",call.=FALSE)
  invisible(TRUE)
}

eo_csv_quote <- function(x) paste0('"',gsub('"','""',x,fixed=TRUE),'"')

eo_csv_number <- function(x,decimal_mark=".") {
  out <- rep("NA",length(x))
  out[is.nan(x)] <- "NaN"; out[is.infinite(x)&x>0] <- "Inf"; out[is.infinite(x)&x<0] <- "-Inf"
  ok <- is.finite(x)
  if(any(ok)) out[ok] <- trimws(formatC(x[ok],digits=17L,format="g",decimal.mark=decimal_mark,big.mark=""))
  out
}

eo_export_csv <- function(t,target,locale="international",bom=FALSE) {
  if (!is.character(locale) || length(locale)!=1L || is.na(locale) || !locale %in% c("international","br"))
    stop("CSV locale must be international or br.",call.=FALSE)
  if (!is.logical(bom) || length(bom)!=1L || is.na(bom)) stop("CSV bom must be a logical scalar.",call.=FALSE)
  sep <- if(locale=="br") ";" else ","; dec <- if(locale=="br") "," else "."
  eo_csv_check_text(names(t$data))
  cols <- lapply(t$data,function(x) {
    x <- eo_sheet_plain(x)
    if (is.numeric(x)) return(eo_csv_number(x,dec))
    if (is.logical(x)) return(ifelse(is.na(x),"NA",ifelse(x,"TRUE","FALSE")))
    eo_csv_check_text(x)
    ifelse(is.na(x),"NA",eo_csv_quote(x))
  })
  # Quote headers and each literal text cell, including embedded separators and quotes.
  lines <- c(paste(eo_csv_quote(names(t$data)),collapse=sep),
    vapply(seq_len(nrow(t$data)),function(i) paste(vapply(cols,`[`,character(1L),i),collapse=sep),character(1L)))
  con <- file(target,"wb"); on.exit(close(con))
  if (bom) writeBin(as.raw(c(239,187,191)),con)
  writeLines(enc2utf8(lines),con,sep="\r\n",useBytes=TRUE)
  invisible(TRUE)
}

eo_xlsx_metadata <- function(t) {
  pt <- t$settings$lang=="pt"
  text <- function(x) if(is.null(x)) "" else paste(as.character(x),collapse="; ")
  meta <- c(title=text(t$title),class=text(t$source$class),view=text(t$source$view),
    language=t$settings$lang,decimal_mark=t$settings$decimal_mark,digits=as.character(t$settings$digits),
    notation=t$settings$notation,rows=as.character(nrow(t$data)),columns=as.character(ncol(t$data)),
    numeric_precision=if(pt) "Excel usa precis\u00e3o limitada; CSV fornece 17 algarismos significativos." else "Excel has limited precision; CSV provides 17 significant digits.",
    exceptional_cells=if(pt) "Consulte a aba Ocorrencias para aus\u00eancias, NaN, infinitos e n\u00fameros fora do intervalo do Excel." else "See Exceptions for missing values, NaN, infinities and numbers outside Excel range.",
    date_storage=if(pt) "Datas e instantes s\u00e3o textos ISO (instantes em UTC, at\u00e9 seis casas de segundos)." else "Dates and timestamps are ISO text (timestamps UTC, up to six fractional seconds).")
  extra <- t$source$metadata
  for (k in names(extra)) if(is.atomic(extra[[k]]) && length(extra[[k]])<=100L) meta[paste0("source.",k)] <- text(extra[[k]])
  if(length(t$notes)) meta <- c(meta,stats::setNames(t$notes,paste0("note.",seq_along(t$notes))))
  data.frame(key=names(meta),value=unname(meta),stringsAsFactors=FALSE)
}

eo_export_xlsx <- function(t,target) {
  if (!requireNamespace("openxlsx",quietly=TRUE) || utils::packageVersion("openxlsx") < "4.2.5")
    stop("XLSX export requires optional openxlsx (>= 4.2.5).",call.=FALSE)
  pt <- t$settings$lang=="pt"
  raw <- lapply(t$data,eo_sheet_plain)
  # Excel cannot represent all R doubles; keep the exception and exact text.
  exceptions <- lapply(seq_along(raw),function(j) {
    x <- raw[[j]]; numeric <- is.numeric(x)
    outside <- if(numeric) is.finite(x) & x!=0 & (abs(x)<2.2250738585072014e-308 | abs(x)>9.99999999999999e307) else rep(FALSE,length(x))
    bad <- is.na(x) | outside | (if(numeric) is.infinite(x) else FALSE)
    i <- which(bad)
    if (!length(i)) return(NULL)
    code <- rep("missing",length(i)); value <- rep("NA",length(i))
    if(numeric) {
      value <- eo_csv_number(x[i]); code[is.nan(x[i])] <- "NaN"
      code[is.infinite(x[i]) & x[i]>0] <- "Inf"; code[is.infinite(x[i]) & x[i]<0] <- "-Inf"
      code[outside[i]] <- "excel_range"
    }
    raw[[j]][i] <<- NA
    data.frame(row_index=i,key=names(raw)[j],status=code,value=value,stringsAsFactors=FALSE)
  })
  exc <- do.call(rbind,exceptions)
  if(is.null(exc)) exc <- data.frame(row_index=integer(),key=character(),status=character(),value=character())
  raw <- as.data.frame(raw,optional=TRUE,stringsAsFactors=FALSE); names(raw) <- names(t$data)
  editorial <- as.data.frame(lapply(t$display,as.character),optional=TRUE,stringsAsFactors=FALSE)
  names(editorial) <- eo_export_headers(t)
  # Original keys remain in data/schema even if editorial headings coincide.
  ids <- data.frame(row_index=seq_len(nrow(t$data)),row_id=as.character(rownames(t$data)),stringsAsFactors=FALSE)
  sheets <- list(raw,editorial,t$schema,eo_xlsx_metadata(t),ids,exc)
  names(sheets) <- if(pt) c("Dados","Apresentacao","Dicionario","Metadados","Linhas","Ocorrencias") else c("Data","Display","Dictionary","Metadata","Rows","Exceptions")
  # Excel cell lengths are measured conservatively in UTF-16 units.
  too_long <- function(x) {
    x <- enc2utf8(x)
    n <- nchar(x,type="chars",allowNA=TRUE,keepNA=TRUE)
    if(any(n>32767,na.rm=TRUE)) return(TRUE)
    candidates <- which(!is.na(n) & n>16383)
    any(vapply(x[candidates],function(v) {
      cp <- utf8ToInt(v); length(cp)+sum(cp>65535)>32767
    },logical(1L)))
  }
  for(d in sheets) {
    if(nrow(d)>1048575L || ncol(d)>16384L) stop("XLSX sheet exceeds Excel dimensions.",call.=FALSE)
    invalid <- function(x) any(grepl("[\\x01-\\x08\\x0B\\x0C\\x0E-\\x1F]",x,perl=TRUE),na.rm=TRUE)
    if(invalid(names(d)) || any(vapply(d,function(x) is.character(x)&&invalid(x),logical(1L))))
      stop("XLSX contains XML-incompatible control characters.",call.=FALSE)
    if(too_long(names(d)) || any(vapply(d,function(x) is.character(x)&&too_long(x),logical(1L))))
      stop("XLSX cell text exceeds Excel length limit.",call.=FALSE)
  }
  wb <- openxlsx::createWorkbook()
  header <- openxlsx::createStyle(fontColour="#FFFFFF",fgFill="#234A63",textDecoration="bold",wrapText=TRUE, valign="center")
  general <- openxlsx::createStyle(numFmt="GENERAL")
  sci <- openxlsx::createStyle(numFmt="0.000000E+00")
  for (k in seq_along(sheets)) {
    d <- sheets[[k]]; nm <- names(sheets)[k]
    # Remove special classes (formula, hyperlink, etc.) from all text columns.
    d[] <- lapply(d,eo_sheet_plain)
    openxlsx::addWorksheet(wb,nm,gridLines=FALSE)
    openxlsx::writeData(wb,nm,d,headerStyle=header,rowNames=FALSE,withFilter=nrow(d)>0L,keepNA=FALSE)
    openxlsx::freezePane(wb,nm,firstRow=TRUE)
    widths <- vapply(seq_along(d),function(j) {
      x <- utils::head(as.character(d[[j]]),100L)
      min(55,max(12,nchar(names(d)[j],type="width")+2,nchar(x,type="width")+2,na.rm=TRUE))
    },numeric(1L))
    openxlsx::setColWidths(wb,nm,cols=seq_along(d),widths=widths)
    if(k==1L && nrow(d)) for(j in which(vapply(d,is.numeric,logical(1L)))) {
      openxlsx::addStyle(wb,nm,general,rows=seq_len(nrow(d))+1L,cols=j,gridExpand=TRUE,stack=TRUE)
      x <- d[[j]]; small <- which(is.finite(x)&x!=0&abs(x)<1e-4)
      if(length(small)) openxlsx::addStyle(wb,nm,sci,rows=small+1L,cols=j,gridExpand=TRUE,stack=TRUE)
    }
  }
  openxlsx::saveWorkbook(wb,target,overwrite=TRUE)
  invisible(TRUE)
}
