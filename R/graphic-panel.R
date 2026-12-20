#' Compose a publication panel from existing static figures
#' @param plots Nonempty list of ggplot objects, in display order.
#' @param ncol Number of columns (positive integer).
#' @param tags Logical, or unique character tags, one per plot.
#' @param lang Language of generated alternative text.
#' @return EO_plot_panel object retaining the original plots and panel layout.
#' @details No fit, test, scale change or legend merging is performed. Panels
#'   retain their own scales, legends, aspect ratios and captions. Tags are
#'   placed outside the figures. Interactive widgets must be exported separately.
#'   The layout is rendered on the target device via EO_save_plot or print.
#' @examples
#' p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
#' panel <- EO_plot_panel(list(Scatter = p, Detail = p), ncol = 2)
#' panel$layout
#' EO_plot_alt_text(panel)
#' @export
EO_plot_panel <- function(plots, ncol = 2L, tags = TRUE, lang = c("en", "pt")) {
  lang <- match.arg(lang)
  if (!is.list(plots) || inherits(plots, c("ggplot", "plotly", "EO_plot_panel")) ||
      !length(plots) || !all(vapply(plots, inherits, logical(1), what="ggplot")))
    stop("plots must be a nonempty list of static ggplot objects.", call.=FALSE)
  if (!is.numeric(ncol) || length(ncol)!=1L || !is.finite(ncol) || ncol<1 || ncol!=floor(ncol))
    stop("ncol must be a positive integer.", call.=FALSE)
  n <- length(plots); ncol <- as.integer(min(ncol,n))
  if (isTRUE(tags)) {
    tags <- paste0("(",seq_len(n),")")
  } else if (identical(tags,FALSE)) {
    tags <- rep("",n)
  } else if (!is.character(tags) || length(tags)!=n || anyNA(tags) || any(!nzchar(tags)) || anyDuplicated(tags)) {
    stop("tags must be TRUE, FALSE or unique nonempty strings, one per plot.",call.=FALSE)
  }
  labels <- names(plots)
  if (is.null(labels)) labels <- rep("",n)
  missing <- is.na(labels) | !nzchar(labels)
  labels[missing] <- paste(if(lang=="pt") "Painel" else "Panel", which(missing))
  alts <- vapply(plots,function(p) {
    a <- EO_plot_alt_text(p)
    if (is.null(a) || length(a)!=1L || is.na(a) || !nzchar(a))
      if(lang=="pt") "Texto alternativo n\u00e3o fornecido." else "Alternative text not supplied."
    else as.character(a)
  },character(1))
  layout <- data.frame(index=seq_len(n), row=(seq_len(n)-1L)%/%ncol+1L,
    column=(seq_len(n)-1L)%%ncol+1L,tag=tags,label=labels,alt_text=unname(alts),stringsAsFactors=FALSE)
  out <- structure(list(plots=plots,layout=layout,ncol=ncol,nrow=max(layout$row),lang=lang),class="EO_plot_panel")
  attr(out,"eo_alt_text") <- paste(paste(tags,labels,alts),collapse="\n")
  out
}

# Convert to a grid tree with nested viewports. The plots are not modified.
eo_panel_grob <- function(panel) {
  d <- panel$layout
  children <- lapply(seq_along(panel$plots),function(i) {
    g <- ggplot2::ggplotGrob(panel$plots[[i]])
    cell <- grid::viewport(layout.pos.row=d$row[i],layout.pos.col=d$column[i])
    if (!nzchar(d$tag[i])) return(grid::grobTree(g,vp=cell))
    cell <- grid::viewport(layout.pos.row=d$row[i],layout.pos.col=d$column[i],
      layout=grid::grid.layout(2,1,heights=grid::unit.c(grid::unit(6,"mm"),grid::unit(1,"null"))))
    tag <- grid::textGrob(d$tag[i],x=grid::unit(2,"mm"),just="left",
      gp=grid::gpar(fontface="bold",fontsize=10),vp=grid::viewport(layout.pos.row=1))
    grid::grobTree(tag,grid::grobTree(g,vp=grid::viewport(layout.pos.row=2)),vp=cell)
  })
  grid::gTree(children=do.call(grid::gList,children),
    vp=grid::viewport(layout=grid::grid.layout(panel$nrow,panel$ncol)))
}

#' @export
print.EO_plot_panel <- function(x, ...) {
  grid::grid.newpage()
  grid::grid.draw(x)
  invisible(x)
}

#' @importFrom grid grid.draw
#' @export
grid.draw.EO_plot_panel <- function(x, recording=TRUE) {
  grid::grid.draw(eo_panel_grob(x),recording=recording)
}

# Retrieve only declared display/pre-statistic tables. No source table or raw
# model matrix is collected by default. The audit is not a layer reconstruction.
eo_figure_audit <- function(p) {
  out <- list()
  for (key in c("eo_metric_data","eo_circle_data","eo_2d_data","eo_constrained_2d_data",
                "eo_3d_projection_data","eo_complementary_data","eo_diagnostic_data")) {
    x <- attr(p,key,exact=TRUE)
    if (is.data.frame(x)) out[[key]] <- x else if (is.list(x)) {
      fields <- intersect(names(x),c("sites","species","arrows","centroids","factor_centroids",
        "regions","trajectories","labels","paired","plot_data","overlay","region_audit","inference"))
      for (nm in fields) if (is.data.frame(x[[nm]])) out[[paste(key,nm,sep=".")]] <- x[[nm]]
    }
  }
  out
}

eo_report_figure_html <- function(p, label, i, audit, lang, max_rows, digits, width,height,dpi) {
  tr <- function(en,pt) if(lang=="pt") pt else en
  fig <- eo_report_plot_png(p,width,height,dpi)
  if (!is.null(fig$error)) stop(fig$error,call.=FALSE)
  alt <- fig$alt
  if (is.null(alt)) alt <- tr("Alternative text not supplied.","Texto alternativo n\u00e3o fornecido.")
  out <- paste0('<figure><img style="max-width:100%;height:auto" src="',fig$uri,'" alt="',eo_report_escape(alt),
    '"><figcaption>',tr("Supplied figure ","Figura fornecida "),i,". ",eo_report_escape(label),"</figcaption></figure>")
  if (inherits(p,"EO_plot_panel")) out <- paste0(out,eo_report_table_html(p$layout,caption=tr("Panel layout","Composi\u00e7\u00e3o dos pain\u00e9is"),max_rows=max_rows,digits=digits,lang=lang))
  if (audit) {
    plots <- if(inherits(p,"EO_plot_panel")) p$plots else list(p)
    for (j in seq_along(plots)) {
      a <- eo_figure_audit(plots[[j]])
      out <- paste0(out,"<details><summary>",tr("Stored graphical data, panel ","Dados gr\u00e1ficos armazenados, painel "),j,"</summary>")
      if (!length(a)) out <- paste0(out,"<p>",tr("No supported audit table.","Sem tabela de auditoria compat\u00edvel."),"</p>")
      for (nm in names(a)) out <- paste0(out,eo_report_table_html(a[[nm]],caption=nm,max_rows=max_rows,digits=digits,lang=lang))
      out <- paste0(out,"</details>")
    }
  }
  out
}
