# Word-specific editorial backend. No model fits or numeric coercions.
eo_export_docx <- function(t,target,template=NULL,orientation=NULL,table_number=NULL,
                           font_family="Times New Roman",font_size=10,
                           caption_style=NULL,notes_style=NULL,table_width=NULL) {
  str1 <- function(x) is.character(x) && length(x)==1L && !is.na(x) && nzchar(x)
  num1 <- function(x) is.numeric(x) && length(x)==1L && is.finite(x)
  if (!is.null(template) && (!str1(template) || !file.exists(path.expand(template)) ||
      dir.exists(path.expand(template)) || tolower(tools::file_ext(template))!="docx"))
    stop("template must be an existing DOCX file.",call.=FALSE)
  if (!is.null(orientation) && (!str1(orientation) || !orientation %in% c("portrait","landscape")))
    stop("orientation must be portrait or landscape.",call.=FALSE)
  if (!is.null(template) && !is.null(orientation))
    stop("Template layout is retained; orientation must be NULL with template.",call.=FALSE)
  if (!is.null(table_number) && (!num1(table_number) || table_number<1 ||
      table_number> .Machine$integer.max || table_number!=floor(table_number)))
    stop("table_number must be a positive integer or NULL.",call.=FALSE)
  if (!str1(font_family) || !num1(font_size) || font_size<8 || font_size>24)
    stop("Specify a font family and font_size between 8 and 24 points.",call.=FALSE)
  if (!is.null(table_width) && (!num1(table_width) || table_width<=0))
    stop("table_width must be positive inches.",call.=FALSE)
  for (s in list(caption_style,notes_style)) if (!is.null(s) && !str1(s))
    stop("Caption and notes styles must be nonempty names or NULL.",call.=FALSE)
  if (!requireNamespace("officer",quietly=TRUE) || !requireNamespace("flextable",quietly=TRUE) ||
      utils::packageVersion("officer") < "0.6.8" || utils::packageVersion("flextable") < "0.9.8")
    stop("DOCX export requires officer >= 0.6.8 and flextable >= 0.9.8.",call.=FALSE)
  doc <- if(is.null(template)) officer::read_docx() else officer::read_docx(path.expand(template))
  if (is.null(template)) {
    if(is.null(orientation)) orientation <- "portrait"
    doc <- officer::body_set_default_section(doc,officer::prop_section(
      page_size=officer::page_size(orient=orientation),
      page_margins=officer::page_mar(top=1,bottom=1,left=1,right=1)))
  } else doc <- officer::cursor_end(doc)
  styles <- officer::styles_info(doc,type="paragraph")$style_name
  for(s in list(caption_style,notes_style)) if(!is.null(s) && !s %in% styles)
    stop("Requested paragraph style is not in document: ",s,call.=FALSE)
  dim <- officer::docx_dim(doc)
  usable <- unname(dim$page["width"]-sum(dim$margins[c("left","right")]))
  if (!is.finite(usable) || usable<=0) stop("Could not determine usable page width.",call.=FALSE)
  if(is.null(table_width)) table_width <- usable
  if(table_width>usable+1e-6) stop("table_width exceeds usable page width.",call.=FALSE)
  pt <- t$settings$lang=="pt"
  title <- if(is.null(t$title) || !nzchar(t$title)) if(pt) "Tabela cient\u00edfica" else "Scientific table" else t$title
  if(!is.null(table_number)) title <- paste0(if(pt) "Tabela " else "Table ",as.integer(table_number),". ",title)
  num <- eo_export_numeric(t)
  headers <- eo_export_headers(t)
  d <- t$display
  empty <- !nrow(d)
  # An explicit message row is editorial only; t$data stays empty.
  if(empty) {
    d <- as.data.frame(lapply(d,function(x) ""),check.names=FALSE,stringsAsFactors=FALSE)
    d[1L,1L] <- if(pt) "Sem linhas armazenadas." else "No stored rows."
  }
  # Reject unreadably narrow layouts instead of silently shrinking the font.
  minw <- ifelse(num,0.65,0.8)*max(1,font_size/10)
  if(sum(minw)>table_width) stop("Too many columns for page width; use landscape or select columns explicitly.",call.=FALSE)
  lens <- vapply(seq_along(d),function(j) max(nchar(c(headers[j],d[[j]]),type="width"),na.rm=TRUE),numeric(1L))
  w <- pmax(1,pmin(36,lens))
  widths <- minw+(table_width-sum(minw))*w/sum(w)
  ft <- flextable::flextable(d)
  ft <- flextable::set_header_labels(ft,values=stats::setNames(as.list(headers),names(d)))
  # Only numeric cells with exact scientific-notation strings get math runs.
  if(!empty) for(j in which(num)) {
    ix <- which(grepl("^[+-]?[0-9]+([.,][0-9]+)?[eE][+-]?[0-9]+$",d[[j]]))
    for(i in ix) {
      bits <- strsplit(d[[j]][i],"[eE]")[[1L]]
      exp <- suppressWarnings(as.integer(bits[2L]))
      if(!is.na(exp)) ft <- flextable::compose(ft,i=i,j=j,part="body",
        value=flextable::as_paragraph(flextable::as_chunk(paste0(bits[1L]," \u00d7 10")),
                                     flextable::as_sup(as.character(exp))))
    }
  }
  if(empty && ncol(d)>1L) ft <- flextable::merge_at(ft,i=1L,j=seq_along(d),part="body")
  ft <- flextable::border_remove(ft)
  ft <- flextable::theme_booktabs(ft)
  ft <- flextable::font(ft,fontname=font_family,part="all")
  ft <- flextable::fontsize(ft,size=font_size,part="all")
  ft <- flextable::bold(ft,bold=TRUE,part="header")
  ft <- flextable::align(ft,align="left",part="all")
  if(any(num)) ft <- flextable::align(ft,j=which(num),align="right",part="all")
  if(empty) ft <- flextable::align(ft,i=1L,j=1L,align="left",part="body")
  ft <- flextable::valign(ft,valign="top",part="all")
  ft <- flextable::padding(ft,padding.top=3,padding.bottom=3,padding.left=4,padding.right=4,part="all")
  ft <- flextable::width(ft,j=seq_along(d),width=widths)
  # flextable >= 0.9.8 requires a character description whenever a title is
  # supplied; use the caption plus any stored notes as Word alternative text.
  kept_notes <- t$notes[!is.na(t$notes) & nzchar(t$notes)]
  ft <- flextable::set_table_properties(ft,layout="fixed",align="center",
    opts_word=list(split=TRUE,keep_with_next=FALSE,repeat_headers=TRUE),
    word_title=title,word_description=paste(c(title,kept_notes),collapse=" "))
  ft <- flextable::paginate(ft,init=FALSE,hdr_ftr=TRUE)
  # Preserve requested paragraph styles, otherwise use explicit portable text properties.
  add_text <- function(doc,text,style,bold=FALSE,size=font_size) {
    if(!is.null(style)) return(officer::body_add_par(doc,text,style=style))
    officer::body_add_fpar(doc,officer::fpar(officer::ftext(text,
      officer::fp_text(font.family=font_family,font.size=size,bold=bold)),
      fp_p=officer::fp_par(keep_with_next=bold)))
  }
  doc <- add_text(doc,title,caption_style,bold=TRUE)
  doc <- flextable::body_add_flextable(doc,ft)
  if(length(t$notes)) {
    doc <- add_text(doc,if(pt) "Notas" else "Notes",notes_style,bold=TRUE,size=max(8,font_size-1))
    for(note in t$notes) doc <- add_text(doc,note,notes_style,size=max(8,font_size-1))
  }
  print(doc,target=target)
  invisible(target)
}
