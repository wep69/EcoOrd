# Geometry of group regions in the displayed coordinate system.
eo_2d_region <- function(z, level, type) {
  n <- nrow(z)
  if (n < 3L) return(list(status="too_few_sites", vertices=NULL, multiplier=NA_real_))
  S <- stats::cov(z)
  e <- eigen(S, symmetric=TRUE)
  if (any(!is.finite(e$values)) || max(e$values)<=0 || min(e$values)<=max(e$values)*1e-10)
    return(list(status="singular_covariance", vertices=NULL, multiplier=NA_real_))
  a <- if (type=="dispersion") stats::qchisq(level,2) else
    2*(n-1)/(n*(n-2))*stats::qf(level,2,n-2)
  angle <- seq(0,2*pi,length.out=121L)
  pts <- cbind(cos(angle),sin(angle)) %*% diag(sqrt(a*e$values),2L) %*% t(e$vectors)
  pts <- sweep(pts,2L,colMeans(z),`+`)
  list(status="drawn",vertices=pts,multiplier=a)
}

#' Auditable two-dimensional unconstrained ordination
#' @param object Fitted EO_ca, EO_dca, EO_pcoa or EO_nmds object.
#' @param axes Two distinct positive integer positions in the fitted basis.
#' @param group Optional site groups in score order; named vectors must match exactly.
#' @param species None, native stored scores, or unexpanded supplementary centroids (PCoA/NMDS only).
#' @param scaling CA scaling 1 or 2; ignored for other methods.
#' @param centroid Draw unweighted arithmetic group centroids.
#' @param region None, convex hull, normal dispersion ellipse, or conditional mean confidence ellipse.
#' @param level Nominal probability for ellipse construction.
#' @param design Explicit EO_design_audit result required for confidence ellipses.
#' @param trajectory Optional trajectory ID per site, in score order.
#' @param time Numeric or Date/POSIXct time per site; unique within trajectory.
#' @param labels Select labels for sites, species, both or neither.
#' @param label_metric Ranking by distance from plotted origin, intrinsic relative contribution or intrinsic cos2.
#' @param max_labels Maximum number of labels across both entities.
#' @param min_sep Minimum separation in units of the maximum plotted coordinate range.
#' @param lang Language of new plot labels and cautions.
#' @param decimal_mark Decimal separator; default follows lang.
#' @return A ggplot with an eo_2d_data attribute containing coordinates, regions, labels, trajectories and audit.
#' @details Group centroids are unweighted even for CA. Dispersion ellipses are
#'   fitted normal contours, not confidence intervals or empirical coverage.
#'   Confidence ellipses use Hotelling's mean formula assuming independent
#'   bivariate normal coordinates in a fixed map. Fitted ordination axes are
#'   treated as fixed, so this is only a conditional approximation and ignores
#'   uncertainty in the map. Neither region overlap nor separation tests groups.
#'   Non-independent designs are rejected for confidence ellipses. No new
#'   models, permutations or bootstrap are performed. Labels do not remove points.
#' @examples
#' data(dune, package="vegan")
#' data(dune.env, package="vegan")
#' f <- EO_pcoa(dune, distance="bray", correction="lingoes")
#' p <- EO_ordination_2d(f, group=dune.env$Management,
#'                       species="supplementary", region="hull", lang="pt")
#' attr(p,"eo_2d_data")$audit
#' @export
EO_ordination_2d <- function(object, axes=c(1,2), group=NULL,
  species=c("none","native","supplementary"), scaling=1,
  centroid=FALSE, region=c("none","hull","dispersion","confidence"),
  level=.95, design=NULL, trajectory=NULL, time=NULL,
  labels=c("none","sites","species","both"),
  label_metric=c("distance","contribution_relative","cos2"),
  max_labels=10, min_sep=.07, lang=c("en","pt"), decimal_mark=NULL) {
  cls <- class(object)[1L]
  if (!cls %in% c("EO_ca","EO_dca","EO_pcoa","EO_nmds")) stop("Only CA, DCA, PCoA and NMDS are supported.",call.=FALSE)
  species <- match.arg(species); region <- match.arg(region); labels <- match.arg(labels)
  label_metric <- match.arg(label_metric); lang <- match.arg(lang)
  tr <- function(en,pt) if (lang=="pt") pt else en
  if (is.null(decimal_mark)) decimal_mark <- tr(".",",")
  decimal_mark <- match.arg(decimal_mark,c(".",","))
  if (!is.numeric(axes) || length(axes)!=2L || any(!is.finite(axes)) || any(axes<1 | axes!=floor(axes)) || anyDuplicated(axes))
    stop("axes must be two distinct positive integers.",call.=FALSE)
  if (!is.numeric(scaling) || length(scaling)!=1L || !scaling %in% c(1,2)) stop("scaling must be 1 or 2.",call.=FALSE)
  if (!is.logical(centroid) || length(centroid)!=1L || is.na(centroid)) stop("centroid must be logical.",call.=FALSE)
  if (!is.numeric(level) || length(level)!=1L || !is.finite(level) || level<=0 || level>=1) stop("level must be in (0,1).",call.=FALSE)
  if (!is.numeric(max_labels) || length(max_labels)!=1L || !is.finite(max_labels) || max_labels<0 || max_labels!=floor(max_labels) ||
      !is.numeric(min_sep) || length(min_sep)!=1L || !is.finite(min_sep) || min_sep<0) stop("Invalid label limits.",call.=FALSE)
  z <- eo_plot_site_scores(object,axes,scaling)
  ids <- rownames(z); n <- nrow(z)
  if (is.null(ids) || any(!is.finite(z))) stop("Finite named site coordinates required.",call.=FALSE)
  eo_validate_ids(ids,"site IDs",n)
  strict_order <- function(v, what) {
    if (!is.null(names(v)) && !identical(as.character(names(v)),as.character(ids)))
      stop(what," names must match score order exactly.",call.=FALSE)
  }
  if (!is.null(group)) { strict_order(group,"group"); group <- eo_validate_site_factor(group,n,ids,"group") }
  if ((centroid || region!="none") && is.null(group)) stop("Group required for centroids or regions.",call.=FALSE)
  if (region=="confidence") {
    if (!is.list(design) || !identical(design$design,"independent") || !isTRUE(design$unrestricted_rows_candidate) ||
        !identical(as.character(design$identity$site_id),as.character(ids)) ||
        length(design$identity$unit_id)!=n || anyNA(design$identity$unit_id) || anyDuplicated(design$identity$unit_id))
      stop("Confidence region requires a matching independent-unit design audit.",call.=FALSE)
  }
  sites <- data.frame(id=ids,x=z[,1],y=z[,2],entity="sites",stringsAsFactors=FALSE,row.names=NULL)
  if (!is.null(group)) sites$group <- group
  sp <- NULL; sp_basis <- "none"
  if (species=="native") {
    s <- eo_plot_species_scores(object,axes,scaling)
    if (is.null(s)) stop("Native species scores unavailable; choose none or admissible supplementary scores.",call.=FALSE)
    if (is.null(rownames(s))) stop("Named species coordinates required.",call.=FALSE)
    eo_validate_ids(rownames(s),"species IDs",nrow(s))
    if (any(!is.finite(s))) stop("Native species coordinates must be finite.",call.=FALSE)
    sp <- data.frame(id=rownames(s),x=s[,1],y=s[,2],entity="species",stringsAsFactors=FALSE,row.names=NULL)
    sp_basis <- "stored_native"
  }
  omitted <- character()
  if (species=="supplementary") {
    pr <- EO_species_projection(object,axes=axes,lang=lang)
    a <- pr$axis[pr$axis$axis_index==axes[1],]; b <- pr$axis[pr$axis$axis_index==axes[2],]
    if (!identical(a$id,b$id)) stop("Species projection identities differ.",call.=FALSE)
    ok <- is.finite(a$weighted_centroid)&is.finite(b$weighted_centroid)
    omitted <- a$id[!ok]
    sp <- data.frame(id=a$id[ok],x=a$weighted_centroid[ok],y=b$weighted_centroid[ok],entity=rep("species",sum(ok)),stringsAsFactors=FALSE)
    sp_basis <- "unexpanded_supplementary_centroid"
  }
  regions <- centers <- audit <- NULL
  if (!is.null(group)) for (g in levels(group)) {
    zz <- z[group==g,,drop=FALSE]; m <- colMeans(zz)
    centers <- rbind(centers,data.frame(group=g,x=m[1],y=m[2],n=nrow(zz),row.names=NULL))
    result <- list(status="not_requested",vertices=NULL,multiplier=NA_real_)
    if (region=="hull") {
      ix <- if (nrow(zz)>=3L) grDevices::chull(zz[,1],zz[,2]) else integer()
      result$status <- "degenerate_hull"
      if (length(ix)>=3L && qr(sweep(zz,2,m,`-`))$rank==2L) {
        result$status <- "drawn"; result$vertices <- zz[c(ix,ix[1]),,drop=FALSE]
      }
    } else if (region!="none") result <- eo_2d_region(zz,level,region)
    if (!is.null(result$vertices)) regions <- rbind(regions,data.frame(group=g,x=result$vertices[,1],y=result$vertices[,2],row.names=NULL))
    audit <- rbind(audit,data.frame(group=g,n=nrow(zz),region=region,status=result$status,multiplier=result$multiplier,row.names=NULL))
  }
  paths <- NULL
  if (xor(is.null(trajectory),is.null(time))) stop("Supply trajectory and time together.",call.=FALSE)
  if (!is.null(trajectory)) {
    strict_order(trajectory,"trajectory"); strict_order(time,"time")
    trajectory <- eo_validate_site_factor(trajectory,n,ids,"trajectory")
    if (!(is.numeric(time)||inherits(time,c("Date","POSIXct"))) || !is.null(dim(time)) || length(time)!=n || any(!is.finite(as.numeric(time))))
      stop("time must be finite numeric, Date or POSIXct in score order.",call.=FALSE)
    paths <- sites[,c("id","x","y")]; paths$trajectory <- trajectory; paths$time <- time
    if (anyDuplicated(paths[,c("trajectory","time")])) stop("Time must be unique within each trajectory.",call.=FALSE)
    paths <- paths[order(paths$trajectory,paths$time),,drop=FALSE]
    paths <- paths[as.integer(table(trajectory)[as.character(paths$trajectory)])>=2L,,drop=FALSE]
  }
  candidates <- NULL
  if (labels %in% c("sites","both")) candidates <- sites[,c("id","x","y","entity")]
  if (labels %in% c("species","both") && !is.null(sp)) candidates <- rbind(candidates,sp)
  if (labels %in% c("species","both") && (is.null(sp)||!nrow(sp))) stop("Species labels require species coordinates.",call.=FALSE)
  labs <- candidates
  if (!is.null(candidates) && nrow(candidates)) {
    candidates$rank_value <- sqrt(candidates$x^2+candidates$y^2)
    if (label_metric!="distance") for (ent in unique(candidates$entity)) {
      if (ent=="species" && species=="supplementary") stop("Intrinsic metrics unavailable for supplementary species.",call.=FALSE)
      tab <- EO_contributions(object,entity=ent,axes=axes,lang=lang)
      score <- tapply(tab[[label_metric]],tab$id,function(v) if (all(is.finite(v))) sum(v) else NA_real_)
      ii <- candidates$entity==ent; candidates$rank_value[ii] <- unname(score[candidates$id[ii]])
    }
    ord <- order(-candidates$rank_value,candidates$entity,candidates$id,na.last=NA)
    coords <- rbind(sites[,c("x","y")],if (!is.null(sp)) sp[,c("x","y")])
    rng <- max(diff(range(coords$x)),diff(range(coords$y)))
    chosen <- integer()
    for (i in ord) {
      if (length(chosen)>=max_labels) break
      if (!length(chosen) || all(sqrt((candidates$x[i]-candidates$x[chosen])^2+(candidates$y[i]-candidates$y[chosen])^2)>=min_sep*rng)) chosen <- c(chosen,i)
    }
    labs <- candidates[chosen,,drop=FALSE]
  }
  info <- eo_axis_info(object,axes,decimal_mark)
  caution <- c(tr("Equal coordinate units; no axis rescaling.","Unidades dos eixos iguais; sem reescalonamento."))
  if (cls=="EO_pcoa") caution <- c(caution,tr("Percentages of positive fitted inertia.","Percentuais da in\u00e9rcia positiva ajustada."))
  if (cls=="EO_dca") caution <- c(caution,tr("DCA rescaled scores; descriptive geometry.","Escores reescalonados da DCA; geometria descritiva."))
  if (cls=="EO_nmds") caution <- c(caution,paste0(tr("Stress = ","Estresse = "),eo_plot_fixed(object$stress,4,decimal_mark),tr("; no axis inertia.","; sem in\u00e9rcia por eixo.")))
  if (cls=="EO_ca") caution <- c(caution,paste0(tr("CA scaling ","Escala CA "),scaling,"."))
  if (!is.null(sp)) caution <- c(caution,if (species=="supplementary") tr("Supplementary species centroids; not inertia contributions.","Centroides suplementares de esp\u00e9cies; n\u00e3o s\u00e3o contribui\u00e7\u00f5es de in\u00e9rcia.") else tr("Native species scores; method-specific scaling.","Escores nativos de esp\u00e9cies; escala espec\u00edfica do m\u00e9todo."))
  if (species=="native" && cls=="EO_nmds") caution <- c(caution,tr("Native NMDS species scores may be expanded.","Escores nativos de esp\u00e9cies no NMDS podem estar expandidos."))
  if (length(omitted)) caution <- c(caution,paste(length(omitted),tr("species without finite coordinates omitted.","esp\u00e9cies sem coordenadas finitas n\u00e3o exibidas.")))
  if (centroid) caution <- c(caution,tr("Unweighted group means.","M\u00e9dias de grupo sem pondera\u00e7\u00e3o."))
  lev <- EO_plot_number(level,decimal_mark,percent=TRUE)
  if (region=="dispersion") caution <- c(caution,paste(lev,tr("normal dispersion contour; not a confidence region.","contorno normal de dispers\u00e3o; n\u00e3o \u00e9 intervalo de confian\u00e7a.")))
  if (region=="confidence") caution <- c(caution,paste(lev,tr("conditional Hotelling mean region; fixed map and independent normal coordinates assumed. Axis uncertainty excluded.","regi\u00e3o de Hotelling da m\u00e9dia condicional; sup\u00f5e mapa fixo e coordenadas normais independentes. N\u00e3o inclui incerteza dos eixos.")))
  if (region=="hull") caution <- c(caution,tr("Observed convex hulls, not confidence regions.","Envolt\u00f3rias convexas observadas, n\u00e3o regi\u00f5es de confian\u00e7a."))
  if (!is.null(audit) && region!="none") caution <- c(caution,paste(sum(audit$status!="drawn"),tr("group regions unavailable.","regi\u00f5es de grupos indispon\u00edveis.")),tr("Region overlap is not a group test.","Sobreposi\u00e7\u00e3o das regi\u00f5es n\u00e3o testa grupos."))
  if (!is.null(paths)) caution <- c(caution,tr("Paths connect observations in supplied time order.","Trajet\u00f3rias conectam observa\u00e7\u00f5es na ordem temporal fornecida."))
  if (!is.null(labs) && nrow(labs)) caution <- c(caution,tr("Candidate labels may be suppressed on rendering; all points retained.","R\u00f3tulos candidatos podem ser suprimidos na renderiza\u00e7\u00e3o; todos os pontos s\u00e3o mantidos."))
  p <- ggplot2::ggplot(sites,ggplot2::aes(.data$x,.data$y)) +
    ggplot2::geom_hline(yintercept=0,colour="grey80",linewidth=.3) + ggplot2::geom_vline(xintercept=0,colour="grey80",linewidth=.3)
  if (!is.null(regions)) p <- p + ggplot2::geom_polygon(data=regions,ggplot2::aes(.data$x,.data$y,group=.data$group,colour=.data$group,fill=.data$group),inherit.aes=FALSE,alpha=.09,linewidth=.5,show.legend=FALSE)
  if (!is.null(paths) && nrow(paths)) p <- p + ggplot2::geom_path(data=paths,ggplot2::aes(.data$x,.data$y,group=.data$trajectory),inherit.aes=FALSE,colour="grey45",linewidth=.5)
  if (!is.null(group)) {
    lv <- levels(group); pal <- stats::setNames(eo_palette(length(lv)),lv)
    p <- p + ggplot2::geom_point(ggplot2::aes(colour=.data$group,shape=.data$group),size=2.4) +
      ggplot2::scale_colour_manual(values=pal,name=tr("Group","Grupo")) + ggplot2::scale_fill_manual(values=pal,guide="none") +
      ggplot2::scale_shape_manual(values=stats::setNames(eo_shapes(length(lv)),lv),name=tr("Group","Grupo"))
  } else p <- p + ggplot2::geom_point(colour="#0072B2",size=2.4)
  if (centroid) p <- p + ggplot2::geom_point(data=centers,ggplot2::aes(.data$x,.data$y,colour=.data$group),inherit.aes=FALSE,shape=8,size=4,show.legend=FALSE)
  if (!is.null(sp) && nrow(sp)) p <- p + ggplot2::geom_point(data=sp,ggplot2::aes(.data$x,.data$y),inherit.aes=FALSE,shape=4,colour="#D55E00",size=2)
  if (!is.null(labs) && nrow(labs)) p <- p + ggplot2::geom_text(data=labs,ggplot2::aes(.data$x,.data$y,label=.data$id),inherit.aes=FALSE,nudge_y=.02*max(diff(range(sites$y)),1e-12),size=3,check_overlap=TRUE)
  alt <- paste(tr("Ordination","Ordena\u00e7\u00e3o"),paste(info$labels,collapse=" / "),n,tr("sites;","s\u00edtios;"),if (is.null(sp)) 0 else nrow(sp),tr("species.","esp\u00e9cies."),paste(caution,collapse=" "))
  p <- p + ggplot2::coord_fixed(ratio=1) + EO_plot_theme() +
    ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark),expand=ggplot2::expansion(mult=.12)) +
    ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark),expand=ggplot2::expansion(mult=.12)) +
    ggplot2::labs(x=info$labels[1],y=info$labels[2],caption=paste(strwrap(paste(caution,collapse=" "),width=85),collapse="\n"),alt=alt)
  attr(p,"eo_alt_text") <- alt
  attr(p,"eo_2d_data") <- list(sites=sites,species=sp,centroids=centers,regions=regions,trajectories=paths,
    labels=labs,audit=audit,axes=axes,scaling=scaling,species_basis=sp_basis,omitted_species=omitted,
    region=region,level=level,label_metric=label_metric,cautions=caution,lang=lang)
  p
}
