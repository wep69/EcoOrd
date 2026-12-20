#' Plot declared ordination metrics
#'
#' @param table Unranked data frame from an explicit EO_table metric view.
#' @param metric Numeric metric from EO_metric_dictionary.
#' @param style Lollipop, bar, heatmap, cumulative, Pareto or LC correlation circle.
#' @param top_n,ties,min_cos2,min_prevalence,min_r2,rarity,absolute Display ranking
#'   arguments passed to EO_rank_table. Circle disallows these filters; cumulative and Pareto
#'   allow only top_n and ties, with signed ranking on nonnegative shares.
#' @param lang Language of titles, captions and alternative text.
#' @param base_size Base theme font size in points.
#' @return A ggplot with the displayed source rows in attribute eo_metric_data,
#'   ranking metadata in eo_metric_ranking and alternative text in eo_alt_text.
#' @details Values are never renormalized or replaced by ranks. For a Pareto
#'   plot, each input axis must have finite nonnegative relative shares summing
#'   to one. The bars and cumulative points use the same proportion scale;
#'   exact ties can share the end-of-tie cumulative value. A circle requires
#'   two paired LC correlation columns and verified weighted orthogonality
#'   from EO_table(object, "environment_associations"). It plots design columns,
#'   including contrasts, not native biplot scores or independent effects.
#'   Cumulative plots use finite nonnegative additive metrics within axes and
#'   preserve input totals even if the input is incomplete.
#'   Heatmap blanks denote undisplayed cells, not zero values. No inference,
#'   fitting or transformation of the original data is performed.
#' @examples
#' data(dune, package="vegan")
#' f <- EO_ca(dune)
#' d <- EO_table(f, "contributions", entity="species", axes=1:2)
#' EO_metric_plot(d, "contribution_relative", top_n=5, lang="pt")
#' @export
EO_metric_plot <- function(table, metric, style=c("lollipop", "bar", "heatmap", "cumulative", "pareto", "circle"),
                           top_n=NULL, ties=c("include", "first"), min_cos2=NULL,
                           min_prevalence=NULL, min_r2=NULL, rarity=c("all", "rare", "nonrare"),
                           absolute=FALSE, lang=c("en", "pt"), base_size=11) {
  style <- match.arg(style); ties <- match.arg(ties); rarity <- match.arg(rarity); lang <- match.arg(lang)
  tr <- function(en,pt) if(lang=="pt") pt else en
  if (!is.numeric(base_size) || length(base_size)!=1L || !is.finite(base_size) || base_size<=0)
    stop("base_size must be positive and finite.",call.=FALSE)
  filters <- !is.null(min_cos2) || !is.null(min_prevalence) || !is.null(min_r2) || rarity!="all"
  # Use the same validation and ranking contract as the table interface.
  d <- EO_rank_table(table,metric,top_n=top_n,ties=ties,min_cos2=min_cos2,
    min_prevalence=min_prevalence,min_r2=min_r2,rarity=rarity,absolute=absolute,lang=lang)
  if (!nrow(d)) stop(tr("No finite rows meet the display criteria.","Nenhuma linha finita atende aos crit\u00e9rios de exibi\u00e7\u00e3o."),call.=FALSE)
  ranking <- attr(d,"ranking",exact=TRUE)
  id_col <- intersect(c("id","variable","label","hypothesis","term","species"),names(d))[1L]
  axis_col <- intersect(c("axis_index","axis"),names(d))[1L]
  groups <- if(is.na(axis_col)) rep(tr("All","Todos"),nrow(d)) else as.character(d[[axis_col]])
  panel <- if("axis" %in% names(d)) as.character(d$axis) else groups
  if (anyNA(panel) || any(!nzchar(panel)) || anyDuplicated(unique(data.frame(groups,panel))$groups) ||
      anyDuplicated(unique(data.frame(groups,panel))$panel)) stop("Ambiguous axis labels.",call.=FALSE)
  dict <- EO_metric_dictionary(lang)
  entry <- dict[dict$metric==metric,,drop=FALSE]
  value_label <- paste0(entry$description," (",metric,")")
  # DCA has descriptive shares only; never label them as inertia.
  if (metric=="contribution_relative" && "metric_kind" %in% names(d) && any(d$metric_kind=="descriptive",na.rm=TRUE))
    value_label <- tr("Relative weighted squares (descriptive)","Quadrados ponderados relativos (descritivos)")
  fraction <- entry$unit %in% c("proportion","signed_share")
  if(entry$unit=="correlation" && any(abs(d[[metric]])>1))
    stop("Correlation values must be in [-1,1].",call.=FALSE)
  fmt <- function(x) EO_plot_number(x,tr(".",","),digits=6,percent=fraction)
  caption <- paste(tr("Original values; no renormalization.","Valores originais; sem renormaliza\u00e7\u00e3o."),
    sprintf(tr("Displayed %d of %d input rows.","Exibidas %d de %d linhas da entrada."),nrow(d),nrow(table)))
  if (absolute) caption <- paste(caption,tr("Ranked by magnitude; signed values plotted.","Classifica\u00e7\u00e3o por magnitude; valores com sinal."))
  title <- switch(style,lollipop=tr("Metric ranking","Classifica\u00e7\u00e3o da m\u00e9trica"),
    bar=tr("Metric bars","Barras da m\u00e9trica"),heatmap=tr("Metric heatmap","Mapa de calor da m\u00e9trica"),
    cumulative=tr("Cumulative metric","M\u00e9trica acumulada"),
    pareto=tr("Pareto of relative shares","Pareto das parcelas relativas"),
    circle=tr("LC correlation circle","C\u00edrculo de correla\u00e7\u00f5es LC"))
  # Keep audit rows intact; use separate plotting data to avoid overwriting
  # any caller columns. Unique display keys allow independent facet order.
  pd <- data.frame(label=as.character(d[[id_col]]),panel=factor(panel,levels=unique(panel)),
                   value=d[[metric]],key=factor(seq_len(nrow(d)),levels=rev(seq_len(nrow(d)))),
                   cumulative=d$cumulative_input,stringsAsFactors=FALSE)
  label_key <- stats::setNames(pd$label,as.character(pd$key))
  has_line <- duplicated(pd$panel) | duplicated(pd$panel,fromLast=TRUE)
  if (style=="circle") {
    if (metric!="lc_correlation" || filters || !is.null(top_n) || absolute)
      stop("Circle requires LC correlations without rank filters.",call.=FALSE)
    meta <- attr(table,"metric_metadata",exact=TRUE)
    g <- meta$geometry
    if (is.null(g$lc_correlation_gram) || is.null(g$axes) ||
        !all(c("axis_index","axis","variable") %in% names(table)))
      stop("Circle requires verified LC geometry from environment_associations.",call.=FALSE)
    k <- unique(table$axis_index)
    if(length(k)!=2L || any(!is.finite(k)) || any(k!=floor(k) | k<1 | k>length(g$axes)) ||
       !identical(dim(g$lc_correlation_gram),rep(length(g$axes),2L)))
      stop("Circle requires exactly two valid LC axes.",call.=FALSE)
    gram <- g$lc_correlation_gram[k,k,drop=FALSE]
    if(any(!is.finite(gram)) || max(abs(gram-diag(2)))>1e-7)
      stop("LC axes are not verified weighted orthogonal.",call.=FALSE)
    a <- table[table$axis_index==k[1],,drop=FALSE]; b <- table[table$axis_index==k[2],,drop=FALSE]
    if(!setequal(a$variable,b$variable)) stop("Circle requires paired variable identities.",call.=FALSE)
    j <- match(a$variable,b$variable)
    if(!all(a$axis==g$axes[k[1]]) || !all(b$axis==g$axes[k[2]])) stop("Circle axis labels differ from geometry.",call.=FALSE)
    cd <- data.frame(variable=a$variable,x=a[[metric]],y=b[[metric]][j],stringsAsFactors=FALSE)
    cd <- cd[is.finite(cd$x)&is.finite(cd$y),,drop=FALSE]
    if(!nrow(cd) || any(cd$x^2+cd$y^2>1+1e-7)) stop("Invalid paired LC correlations for a unit circle.",call.=FALSE)
    # The actual plotted pairs, with both original rows retained for audit.
    d <- table[table$variable %in% cd$variable,,drop=FALSE]
    theta <- seq(0,2*pi,length.out=361)
    unit_circle <- data.frame(x=cos(theta),y=sin(theta))
    p <- ggplot2::ggplot(cd,ggplot2::aes(x=.data$x,y=.data$y)) +
      ggplot2::geom_path(data=unit_circle,colour="grey45",linewidth=.45) +
      ggplot2::geom_hline(yintercept=0,colour="grey65",linewidth=.35) +
      ggplot2::geom_vline(xintercept=0,colour="grey65",linewidth=.35) +
      ggplot2::geom_segment(ggplot2::aes(x=0,y=0,xend=.data$x,yend=.data$y),
        arrow=ggplot2::arrow(length=ggplot2::unit(.14,"cm")),colour="#0072B2",linewidth=.5) +
      ggplot2::geom_point(colour="#0072B2",size=1.7) +
      ggplot2::geom_text(ggplot2::aes(label=.data$variable),vjust=-.6,size=3,check_overlap=FALSE) +
      ggplot2::coord_fixed(xlim=c(-1.1,1.1),ylim=c(-1.1,1.1)) +
      ggplot2::labs(x=g$axes[k[1]],y=g$axes[k[2]])
    caption <- paste(tr("Weighted orthogonal LC axes; unscaled correlations of design columns, not native biplot arrows.",
      "Eixos LC ortogonais ponderados; correla\u00e7\u00f5es das colunas do modelo sem reescala, n\u00e3o setas nativas de biplot."),
      sprintf(tr("Displayed %d of %d pairs.","Exibidos %d de %d pares."),nrow(cd),nrow(a)))
    ranking <- list(metric=metric,style="circle",n_input=nrow(table),n_returned=nrow(d),lang=lang)
  } else if(style=="cumulative") {
    if(filters || absolute || is.na(axis_col) || entry$additive_scope!="within_axis" ||
       any(!is.finite(table[[metric]]) | table[[metric]]<0))
      stop("Cumulative display requires finite nonnegative additive metrics within each axis and no filters other than top_n.",call.=FALSE)
    pd$key <- factor(as.character(pd$key),levels=as.character(seq_len(nrow(pd))))
    p <- ggplot2::ggplot(pd,ggplot2::aes(x=.data$key,y=.data$cumulative,group=1)) +
      ggplot2::geom_point(colour="#0072B2",size=2) +
      ggplot2::facet_wrap(~panel,scales="free_x") + ggplot2::scale_x_discrete(labels=label_key) +
      ggplot2::scale_y_continuous(labels=fmt) + ggplot2::expand_limits(y=0) +
      ggplot2::labs(x=tr("Ranked entity","Entidade classificada"),
        y=paste(tr("Cumulative","Acumulado"),value_label))
    if(any(has_line)) p <- p+ggplot2::geom_line(data=pd[has_line,,drop=FALSE],colour="#0072B2",linewidth=.6)
    caption <- paste(caption,tr("Cumulative values refer to the input table, which may be incomplete.",
      "Os valores acumulados referem-se \u00e0 tabela de entrada, que pode estar incompleta."),
      if(ties=="include") tr("Ties share the end-of-tie cumulative value.","Empates compartilham o acumulado ao final do grupo."))
  } else if(style=="pareto") {
    if (filters || absolute || is.na(axis_col) || !metric %in% c("contribution_relative","relative_lc_squared"))
      stop("Pareto requires axis-wise relative shares without display filters other than top_n.",call.=FALSE)
    all_values <- table[[metric]]
    if(any(!is.finite(all_values) | all_values<0) ||
       any(abs(tapply(all_values,as.character(table[[axis_col]]),sum)-1)>1e-7))
      stop("Pareto requires finite nonnegative input shares summing to one per axis.",call.=FALSE)
    pd$key <- factor(as.character(pd$key),levels=as.character(seq_len(nrow(pd))))
    p <- ggplot2::ggplot(pd,ggplot2::aes(x=.data$key,y=.data$value)) +
      ggplot2::geom_col(fill="#0072B2",width=.72) +
      ggplot2::geom_point(ggplot2::aes(y=.data$cumulative),shape=17,colour="#D55E00",size=2) +
      ggplot2::facet_wrap(~panel,scales="free_x") +
      ggplot2::scale_x_discrete(labels=label_key) +
      ggplot2::scale_y_continuous(labels=fmt,limits=c(0,1+1e-7),breaks=seq(0,1,.25)) +
      ggplot2::labs(x=tr("Ranked entity","Entidade classificada"),y=value_label)
    if(any(has_line)) p <- p+ggplot2::geom_line(data=pd[has_line,,drop=FALSE],ggplot2::aes(y=.data$cumulative,group=1),colour="#D55E00",linewidth=.6)
    caption <- paste(caption,tr("Blue bars: original shares; orange triangles: input cumulative shares.",
      "Barras azuis: parcelas originais; tri\u00e2ngulos laranja: acumulado da entrada."),
      if(ties=="include") tr("Ties share the end-of-tie cumulative value.","Empates compartilham o acumulado ao final do grupo."))
  } else if(style=="heatmap") {
    if(is.na(axis_col)) stop("Heatmap requires an axis column.",call.=FALSE)
    pd$label <- factor(pd$label,levels=rev(sort(unique(pd$label),method="radix")))
    p <- ggplot2::ggplot(pd,ggplot2::aes(x=.data$panel,y=.data$label,fill=.data$value)) +
      ggplot2::geom_tile(colour="grey85",linewidth=.25) + ggplot2::labs(x=tr("Axis","Eixo"),y=NULL,fill=value_label)
    if(entry$unit=="correlation" || any(pd$value<0)) {
      lim <- if(entry$unit=="correlation") 1 else max(abs(pd$value))
      p <- p+ggplot2::scale_fill_gradient2(low="#D55E00",mid="#F2F2F2",high="#0072B2",midpoint=0,limits=c(-lim,lim),labels=fmt)
    } else p <- p+ggplot2::scale_fill_gradient(low="#F2F2F2",high="#0072B2",labels=fmt,limits=c(0,if(fraction && all(pd$value<=1)) 1 else max(pd$value,1e-15)))
    caption <- paste(caption,tr("Blank cells are not displayed, not zeros.","C\u00e9lulas vazias n\u00e3o s\u00e3o exibidas, n\u00e3o representam zeros."))
  } else {
    p <- ggplot2::ggplot(pd,ggplot2::aes(x=.data$value,y=.data$key))
    if(style=="bar") p <- p+ggplot2::geom_col(orientation="y",fill="#0072B2",width=.7)
    else p <- p+ggplot2::geom_segment(ggplot2::aes(x=0,xend=.data$value,yend=.data$key),colour="#0072B2",linewidth=.65)+
      ggplot2::geom_point(colour="#0072B2",size=2.4)
    p <- p+ggplot2::facet_wrap(~panel,scales="free_y")+
      ggplot2::scale_y_discrete(labels=label_key)+ggplot2::scale_x_continuous(labels=fmt)+
      ggplot2::expand_limits(x=0)+ggplot2::labs(x=value_label,y=NULL)
  }
  # Preserve the native metric and values in the plot object for audit.
  alt <- paste(title,caption,tr("Metric","M\u00e9trica"),metric,
    if(style!="circle") paste(tr("Displayed range","Amplitude exibida"),paste(fmt(range(if(style=="cumulative") d$cumulative_input else d[[metric]])),collapse=" / ")) else "")
  p <- p+eo_theme_publication(base_size)+ggplot2::labs(title=title,caption=paste(strwrap(caption,width=95),collapse="\n"),alt=alt)+
    ggplot2::theme(plot.caption=ggplot2::element_text(hjust=0,size=base_size*.8))
  if(style %in% c("pareto","cumulative")) p <- p+ggplot2::theme(axis.text.x=ggplot2::element_text(angle=45,hjust=1))
  attr(p,"eo_metric_data") <- d
  ranking$style <- style
  attr(p,"eo_metric_ranking") <- ranking
  attr(p,"eo_alt_text") <- alt
  if(style=="circle") attr(p,"eo_circle_data") <- cd
  p
}
