# Coordinate contract shared by the widget and orthogonal projections.
eo_3d_frame <- function(m, entity, required=FALSE) {
  empty <- data.frame(id=character(),x=numeric(),y=numeric(),z=numeric(),entity=character())
  if(is.null(m)||!length(m)) {
    if(required) stop("Required coordinates unavailable: ",entity,call.=FALSE)
    return(empty)
  }
  m <- as.matrix(m)
  if(!is.numeric(m)||ncol(m)!=3L||is.null(rownames(m))) stop("Expected three named coordinate columns: ",entity,call.=FALSE)
  eo_validate_ids(rownames(m),entity,nrow(m))
  if(required&&any(!is.finite(m))) stop("Nonfinite site coordinates.",call.=FALSE)
  data.frame(id=rownames(m),x=m[,1],y=m[,2],z=m[,3],entity=entity,row.names=NULL)
}

eo_3d_region <- function(z, level, region) {
  n <- nrow(z); center <- colMeans(z)
  bad <- function(status) list(status=status,center=center,covariance=NULL,multiplier=NA_real_,wire=NULL)
  if(n<=3L) return(bad("insufficient_units"))
  S <- stats::cov(z); ev <- eigen(S,symmetric=TRUE)
  if(any(!is.finite(ev$values))||max(ev$values)<=0||min(ev$values)<=max(ev$values)*1e-10) return(bad("singular_covariance"))
  h <- if(region=="confidence") 3*(n-1)/(n*(n-3))*stats::qf(level,3,n-3) else stats::qchisq(level,3)
  A <- ev$vectors %*% diag(sqrt(h*ev$values),3)
  t <- seq(0,2*pi,length.out=81L); wire <- NULL
  # Three principal great circles on the ellipsoid, not a filled surface.
  for(k in 1:3) {
    u <- matrix(0,length(t),3); u[,setdiff(1:3,k)] <- cbind(cos(t),sin(t))
    m <- sweep(u %*% t(A),2,center,`+`)
    wire <- rbind(wire,data.frame(x=m[,1],y=m[,2],z=m[,3],path=k))
  }
  list(status="drawn",center=center,covariance=S,multiplier=h,wire=wire)
}

#' Auditable three-dimensional ordination and orthogonal projections
#' @param object Fitted CA, DCA, PCoA, NMDS, RDA, dbRDA, CCA, nonlinear CCA or CAP.
#' @param axes Three distinct positive axis positions in increasing order.
#' @param output Static orthogonal projections or interactive Plotly widget.
#' @param camera Orthographic (default) or perspective camera for the widget.
#' @param require_justification Require the exploratory dimensionality criterion; FALSE warns and records override.
#' @param site_scores Auto, LC or WA for constrained methods; auto for other methods.
#' @param scaling Native scaling 1 or 2 for CA and constrained methods; NULL chooses defaults.
#' @param species Auto, none, native or supplementary species coordinates.
#' @param x Optional community matrix with exact site identity for supplementary coordinates.
#' @param environment Auto, none or native signed environmental scores.
#' @param arrow_multiplier Positive common display multiplier for environmental vectors.
#' @param group Optional groups in site order.
#' @param centroid Draw unweighted group centroids.
#' @param region None, projected hull (static only), dispersion or conditional confidence ellipsoid.
#' @param level Region level in (0,1).
#' @param design Matching independent-unit audit required for confidence regions.
#' @param labels None, sites, species or both.
#' @param label_metric Distance, intrinsic contribution relative or cos2; intrinsic metrics require a supported entity and basis.
#' @param max_labels Maximum number of site/species labels, not points.
#' @param lang English or Brazilian Portuguese.
#' @param decimal_mark Decimal point or comma; defaults to language.
#' @param hover_metrics Compute available intrinsic contributions and cos2 for the selected axes, for audit and optional widget hover. Never assign intrinsic metrics to supplementary species or WA sites.
#' @return A ggplot or plotly object with eo_3d_data and eo_justification audit attributes.
#' @details No refit or new test. Only positive constrained axes are eligible; CAP and NMDS do not have inertia percentages. The static view uses three orthogonal projections, with a common scale and no simulated depth. Confidence is conditional on a fixed map and assumes independent multivariate normal observations. The wireframe draws principal great circles; planar ellipses project the same 3D region. Projected hulls are not 3D hulls. Nonlinear unsigned magnitudes are never arrows.
#' @examples
#' data(dune, package="vegan")
#' f <- EO_pcoa(dune, distance="bray", correction="lingoes")
#' p <- suppressWarnings(EO_ordination_3d(f, require_justification=FALSE))
#' attr(p,"eo_3d_data")$justification
#' @export
EO_ordination_3d <- function(object, axes=1:3,
  output=c("projections","interactive"),camera=c("orthographic","perspective"),
  require_justification=TRUE,site_scores=c("auto","lc","wa"),scaling=NULL,
  species=c("auto","none","native","supplementary"),x=NULL,
  environment=c("auto","none","native"),arrow_multiplier=1,group=NULL,
  centroid=FALSE,region=c("none","hull","dispersion","confidence"),level=.95,design=NULL,
  labels=c("none","sites","species","both"),label_metric=c("distance","contribution_relative","cos2"),
  max_labels=10,lang=c("en","pt"),decimal_mark=NULL,hover_metrics=FALSE) {
  cls <- class(object)[1L]; linear <- cls %in% c("EO_rda","EO_cca","EO_dbrda")
  nl <- cls=="EO_cca_nonlinear"; cap <- cls=="EO_cap"; constrained <- linear||nl
  if(!constrained&&!cap&&!cls %in% c("EO_ca","EO_dca","EO_pcoa","EO_nmds")) stop("Unsupported method.",call.=FALSE)
  output <- match.arg(output); camera <- match.arg(camera); site_scores <- match.arg(site_scores)
  species <- match.arg(species); environment <- match.arg(environment); region <- match.arg(region)
  labels <- match.arg(labels); label_metric <- match.arg(label_metric); lang <- match.arg(lang)
  tr <- function(en,pt) if(lang=="pt") pt else en
  if(is.null(decimal_mark)) decimal_mark <- tr(".",",")
  decimal_mark <- match.arg(decimal_mark,c(".",","))
  flag <- function(v) is.logical(v)&&length(v)==1L&&!is.na(v)
  num <- function(v) is.numeric(v)&&length(v)==1L&&is.finite(v)
  if(!is.numeric(axes)||length(axes)!=3L||any(!is.finite(axes))||any(axes<1|axes!=floor(axes))||is.unsorted(axes,strictly=TRUE)) stop("axes must be three increasing positive integers.",call.=FALSE)
  if(!flag(require_justification)||!flag(centroid)||!flag(hover_metrics)||!num(level)||level<=0||level>=1||!num(arrow_multiplier)||arrow_multiplier<=0||!num(max_labels)||max_labels<0||max_labels!=floor(max_labels)) stop("Invalid display settings.",call.=FALSE)
  if(output=="interactive"&&region=="hull") stop("Hull is available only in the planar projections.",call.=FALSE)
  if(output=="interactive"&&!requireNamespace("plotly",quietly=TRUE)) stop("Install plotly or explicitly choose projections.",call.=FALSE)
  if(!constrained&&site_scores!="auto") stop("LC/WA require a constrained ordination.",call.=FALSE)
  if(site_scores=="auto") site_scores <- if(constrained) "lc" else if(cap) "canonical" else "native"
  if(is.null(scaling)) scaling <- if(constrained) 2 else 1
  if(!num(scaling)||!scaling %in% c(1,2)||(!constrained&&cls!="EO_ca"&&scaling!=1)) stop("Unsupported scaling.",call.=FALSE)
  if(species=="auto") species <- if(cls %in% c("EO_ca","EO_dca","EO_rda","EO_cca","EO_cca_nonlinear")) "native" else "none"
  if(environment=="auto") environment <- if(constrained) "native" else "none"
  if(environment=="native"&&!constrained) stop("Native environmental arrows unavailable.",call.=FALSE)
  if(!is.null(x)&&species!="supplementary") stop("x requires supplementary species.",call.=FALSE)
  if(species=="native"&&cls %in% c("EO_pcoa","EO_dbrda","EO_cap")) stop("Native species unavailable.",call.=FALSE)
  if(species=="supplementary"&&!cls %in% c("EO_pcoa","EO_nmds","EO_dbrda","EO_cap")) stop("Supplementary species unsupported for this method.",call.=FALSE)
  j <- axes; ev <- NULL
  if(constrained) {
    eig <- if(linear) object$eigenvalues_constrained else object$eigenvalues
    pos <- which(is.finite(eig)&eig>0)
    if(max(axes)>length(pos)) stop("Three requested positive constrained axes are unavailable.",call.=FALSE)
    j <- pos[axes]; ev <- eig[j]
  }
  select <- function(m) {if(is.null(m)||max(j)>ncol(as.matrix(m))) stop("Requested score axes unavailable.",call.=FALSE); as.matrix(m)[,j,drop=FALSE]}
  native <- function(d) vegan::scores(object$fit,display=d,choices=j,scaling=scaling)
  z <- if(linear) native(site_scores) else if(nl) {
    if(site_scores=="wa") select(if(scaling==1) object$site_scores1 else object$site_scores2) else {
      m <- select(object$lc_scores1); if(scaling==2) sweep(m,2,sqrt(ev),`/`) else m
    }
  } else eo_plot_site_scores(object,axes,scaling)
  sites <- eo_3d_frame(z,"sites",TRUE); ids <- sites$id
  if(qr(sweep(as.matrix(z),2,colMeans(z),`-`))$rank<3L) stop("Displayed site coordinates have rank below three.",call.=FALSE)
  just <- if(linear) eo_constrained_3d(object,axes) else eo_justify_3d(object,axes)
  # A reordered/subset view is not evidence that a third dimension is needed.
  if(!identical(as.integer(axes),1:3)) {just$justified <- FALSE; just$criterion <- "Automatic justification applies only to axes 1, 2 and 3."}
  if(!isTRUE(just$justified)) {
    msg <- paste(tr("3D criterion not met:","Crit\u00e9rio 3D n\u00e3o atendido:"),just$criterion)
    cond <- list(message=msg,call=NULL)
    if(require_justification) stop(structure(cond,class=c("EO_plot3d_not_justified","error","condition")))
    warning(structure(cond,class=c("EO_plot3d_not_justified","warning","condition")))
  }
  just$override <- !isTRUE(just$justified)&&!require_justification
  if(!is.null(group)&&!is.null(names(group))&&!identical(as.character(names(group)),ids)) stop("Group names must match site order.",call.=FALSE)
  g <- if(is.null(group)) factor(rep(tr("All sites","Todos os s\u00edtios"),length(ids))) else droplevels(eo_validate_site_factor(group,length(ids),ids,"group"))
  sites$group <- as.character(g)
  if((centroid||region!="none")&&is.null(group)) stop("Groups required for regions or centroids.",call.=FALSE)
  if(region=="confidence"&&(!is.list(design)||!identical(design$design,"independent")||!isTRUE(design$unrestricted_rows_candidate)||!identical(as.character(design$identity$site_id),ids)||length(design$identity$unit_id)!=length(ids)||anyNA(design$identity$unit_id)||anyDuplicated(design$identity$unit_id))) stop("Confidence requires matching independent-unit design audit.",call.=FALSE)
  sp <- bp <- cn <- unsigned <- eo_3d_frame(NULL,"species"); omitted <- list()
  if(species=="native") {
    sp <- eo_3d_frame(if(linear) native("sp") else if(nl) select(if(scaling==1) object$species_scores1 else object$species_scores2) else eo_plot_species_scores(object,axes,scaling),"species")
    if(!nrow(sp)) stop("Native species coordinates unavailable.",call.=FALSE)
  }
  if(species=="supplementary") {
    if(is.null(x)) x <- if(cap) object$pcoa$x else object$x
    if(is.null(x)) stop("Provide the named community matrix x.",call.=FALSE)
    x <- as.matrix(x)
    if(!is.numeric(x)||any(!is.finite(x)|x<0)||!identical(rownames(x),ids)||is.null(colnames(x))) stop("x must be finite nonnegative with exact site order and named species.",call.=FALSE)
    eo_validate_ids(colnames(x),"species IDs",ncol(x)); mass <- colSums(x); ok <- is.finite(mass)&mass>0
    omitted$species <- colnames(x)[!ok]
    if(any(ok)) sp <- eo_3d_frame(sweep(crossprod(x[,ok,drop=FALSE],as.matrix(sites[,c("x","y","z")])),1,mass[ok],`/`),"species")
  }
  if(environment=="native") {
    if(linear) {bp <- eo_3d_frame(native("bp"),"environment"); cn <- eo_3d_frame(native("cn"),"factor_centroid")} else {
      m <- select(if(scaling==1) object$env_scores1 else object$env_scores2)
      if(identical(object$biplot_strategy,"strategy1")) bp <- eo_3d_frame(m,"environment") else unsigned <- eo_3d_frame(m,"unsigned")
    }
  }
  xyz <- c("x","y","z"); finite <- function(d) rowSums(!is.finite(as.matrix(d[,xyz])))==0L
  omitted$species <- c(omitted$species,sp$id[!finite(sp)]); sp <- sp[finite(sp),,drop=FALSE]
  omitted$arrows <- bp$id[!finite(bp)]; omitted$centroids <- cn$id[!finite(cn)]
  bp <- bp[finite(bp),,drop=FALSE]; cn <- cn[finite(cn),,drop=FALSE]
  raw <- bp; bp[,xyz] <- bp[,xyz]*arrow_multiplier
  if(any(!finite(bp))) stop("Arrow multiplier overflows coordinates.",call.=FALSE)
  candidates <- rbind(if(labels %in% c("sites","both")) sites[,names(sp)] else sp[FALSE,],if(labels %in% c("species","both")) sp else sp[FALSE,])
  candidates$rank_value <- sqrt(rowSums(as.matrix(candidates[,xyz])^2))
  if(label_metric!="distance"&&nrow(candidates)) for(ent in unique(candidates$entity)) {
    if(cap||(ent=="species"&&species=="supplementary")||(ent=="sites"&&site_scores=="wa")) stop("Intrinsic rank unavailable in displayed basis.",call.=FALSE)
    a <- EO_contributions(object,entity=ent,axes=axes,lang=lang)
    v <- tapply(a[[label_metric]],a$id,function(t) if(length(t)==3L&&all(is.finite(t))) sum(t) else NA_real_)
    k <- candidates$entity==ent; candidates$rank_value[k] <- unname(v[match(candidates$id[k],names(v))])
  }
  labs <- candidates[utils::head(order(-candidates$rank_value,candidates$entity,candidates$id,na.last=NA),max_labels),,drop=FALSE]
  centers <- eo_3d_frame(NULL,"group_centroid"); regions <- list(); audit <- data.frame()
  for(k in levels(g)) {
    m <- as.matrix(sites[g==k,xyz]); c0 <- matrix(colMeans(m),1,dimnames=list(k,xyz))
    if(centroid) centers <- rbind(centers,eo_3d_frame(c0,"group_centroid"))
    if(region %in% c("dispersion","confidence")) {r <- eo_3d_region(m,level,region); regions[[k]] <- r; audit <- rbind(audit,data.frame(group=k,n=nrow(m),status=r$status,multiplier=r$multiplier))}
  }
  ax <- eo_axis_info(object,axes,decimal_mark)$labels
  if(constrained) {
    den <- if(linear) object$fit$tot.chi else object$tot_variance
    nm <- names(eig)[j]; if(is.null(nm)||anyNA(nm)||any(!nzchar(nm))) nm <- paste0(if(nl) "NCCA" else if(cls=="EO_cca") "CCA" else "RDA",j)
    pct <- if(length(den)==1L&&is.finite(den)&&den>0) 100*ev/den else rep(NA_real_,3)
    ax <- paste0(nm,ifelse(is.finite(pct),paste0(" (",eo_plot_fixed(pct,1,decimal_mark),"%)"),""))
  }
  if(cap) ax <- paste0("LD",axes)
  cautions <- c(tr("Equal coordinate units. No refit or new tests.","Unidades iguais nos eixos. Sem novos ajustes ou testes."),if(just$override) tr("Exploratory override: criterion not met.","Exibi\u00e7\u00e3o explorat\u00f3ria: crit\u00e9rio n\u00e3o atendido."),if(constrained) tr("Axis percentages use total inertia (signed for dbRDA).","Percentuais usam in\u00e9rcia total (com sinal na dbRDA)."),if(cls=="EO_pcoa") tr("Percentages use the positive inertia sum.","Percentuais usam a soma da in\u00e9rcia positiva."),if(nl&&nrow(bp)) tr("Strategy 1 arrows are signed WA correlations.","Vetores da estrat\u00e9gia 1 s\u00e3o correla\u00e7\u00f5es WA assinadas."),if(species=="supplementary") tr("Supplementary species are abundance-weighted centroids.","Esp\u00e9cies suplementares s\u00e3o m\u00e9dias ponderadas pela abund\u00e2ncia."),if(nrow(unsigned)) tr("Unsigned NCCA magnitudes are not drawn.","Magnitudes NCCA sem sinal n\u00e3o s\u00e3o desenhadas."),if(nrow(bp)) paste(tr("Arrow multiplier:","Multiplicador dos vetores:"),arrow_multiplier),if(region=="confidence") tr("Conditional mean region; fixed map, independent normal units; axis uncertainty excluded.","Regi\u00e3o condicional da m\u00e9dia; mapa fixo, unidades independentes normais; sem incerteza dos eixos."),if(region=="dispersion") tr("Descriptive normal dispersion region.","Regi\u00e3o normal descritiva de dispers\u00e3o."),if(region=="hull") tr("Planar hulls, not a 3D hull.","Envolt\u00f3rias planas, n\u00e3o uma envolt\u00f3ria 3D."))
  # Metric denominators belong to the contribution contract, not the display scaling.
  hm <- list(sites=NULL,species=NULL); hs <- c(sites="not_requested",species="not_requested")
  if(hover_metrics) {
    for(ent in c("sites","species")) {
      d <- if(ent=="sites") sites else sp
      eligible <- cls %in% c("EO_ca","EO_dca","EO_pcoa","EO_rda","EO_cca","EO_dbrda","EO_cca_nonlinear") &&
        !(ent=="sites" && site_scores=="wa") &&
        !(ent=="species" && (species!="native" || cls %in% c("EO_pcoa","EO_dbrda")))
      if(!nrow(d)) {hs[ent] <- "not_displayed"; next}
      if(!eligible) {hs[ent] <- "not_applicable"; next}
      v <- tryCatch(EO_contributions(object,entity=ent,axes=axes,lang=lang),error=function(e) e)
      if(inherits(v,"error")) {
        hs[ent] <- paste("unavailable",conditionMessage(v),sep=": ")
      } else {
        hm[[ent]] <- v[v$id %in% d$id,,drop=FALSE]
        hs[ent] <- "available"
      }
    }
    cautions <- c(cautions,tr("Hover metrics refer to the contribution contract, not display scaling; unavailable metrics are not imputed.","M\u00e9tricas interativas referem-se ao contrato de contribui\u00e7\u00f5es, n\u00e3o \u00e0 escala de exibi\u00e7\u00e3o; m\u00e9tricas indispon\u00edveis n\u00e3o s\u00e3o imputadas."))
    if(any(startsWith(hs,"unavailable"))) cautions <- c(cautions,tr("Some requested metrics could not be computed; see hover_status.","Algumas m\u00e9tricas solicitadas n\u00e3o puderam ser calculadas; consulte hover_status."))
  }
  # Render from the same numerical contract in both modes.
  out <- list(sites=sites,species=sp,arrows=bp,arrows_raw=raw,factor_centroids=cn,group_centroids=centers,unsigned=unsigned,omitted=omitted,labels=labs,axes=axes,engine_axes=j,axis_labels=ax,site_basis=site_scores,scaling=scaling,species_basis=species,arrow_multiplier=arrow_multiplier,regions=regions,region_audit=audit,region=region,level=level,justification=just,cautions=cautions,output=output,camera=camera,hover_metrics=hm,hover_status=hs)
  p <- if(output=="interactive") eo_3d_widget(out,decimal_mark,lang) else eo_3d_projections(out,decimal_mark,lang)
  attr(p,"eo_3d_data") <- out; attr(p,"eo_justification") <- just
  attr(p,"eo_alt_text") <- paste(c(tr("Three-dimensional ordination.","Ordena\u00e7\u00e3o tridimensional."),ax,cautions),collapse=" ")
  p
}

eo_3d_projections <- function(a, decimal_mark, lang) {
  tr <- function(en,pt) if(lang=="pt") pt else en
  pairs <- list(c("x","y"),c("x","z"),c("y","z")); titles <- vapply(list(c(1,2),c(1,3),c(2,3)),function(j) paste(a$axis_labels[j],collapse=" / "),character(1))
  project <- function(d) do.call(rbind,lapply(seq_along(pairs),function(i) {
    d$u <- d[[pairs[[i]][1]]]; d$v <- d[[pairs[[i]][2]]]; d$plane <- factor(rep(titles[i],nrow(d)),levels=titles); d
  }))
  sites <- project(a$sites); sp <- project(a$species); ar <- project(a$arrows)
  cn <- project(a$factor_centroids); ce <- project(a$group_centroids); la <- project(a$labels)
  reg <- NULL; region_audit <- a$region_audit
  for(i in seq_along(pairs)) for(g in unique(a$sites$group)) {
    m <- as.matrix(a$sites[a$sites$group==g,pairs[[i]],drop=FALSE]); b <- NULL
    if(a$region=="hull") {
      h <- if(nrow(m)>=3) grDevices::chull(m) else integer()
      ok <- length(h)>=3&&qr(sweep(m,2,colMeans(m),`-`))$rank==2L
      if(ok) b <- m[c(h,h[1]),,drop=FALSE]
      region_audit <- rbind(region_audit,data.frame(group=g,plane=titles[i],n=nrow(m),status=if(ok) "drawn" else "degenerate_hull"))
    } else if(!is.null(a$regions[[g]]$wire)) {
      r <- a$regions[[g]]; j <- match(pairs[[i]],c("x","y","z")); e <- eigen(r$covariance[j,j],symmetric=TRUE)
      t <- seq(0,2*pi,length.out=81L)
      b <- sweep(cbind(cos(t),sin(t)) %*% diag(sqrt(e$values*r$multiplier),2) %*% t(e$vectors),2,r$center[j],`+`)
    }
    if(!is.null(b)) reg <- rbind(reg,data.frame(u=b[,1],v=b[,2],group=g,plane=factor(titles[i],levels=titles)))
  }
  p <- ggplot2::ggplot(sites,ggplot2::aes(x=.data$u,y=.data$v)) + ggplot2::geom_hline(yintercept=0,colour="grey80",linewidth=.3)+ggplot2::geom_vline(xintercept=0,colour="grey80",linewidth=.3)
  if(!is.null(reg)) p <- p+ggplot2::geom_path(data=reg,ggplot2::aes(colour=.data$group,group=.data$group),linewidth=.6)
  p <- p+ggplot2::geom_point(ggplot2::aes(colour=.data$group,shape=.data$group),size=2)+ggplot2::scale_colour_manual(values=stats::setNames(eo_palette(length(unique(sites$group))),unique(sites$group)),name=tr("Group","Grupo"))+ggplot2::scale_shape_manual(values=stats::setNames(eo_shapes(length(unique(sites$group))),unique(sites$group)),name=tr("Group","Grupo"))
  if(nrow(sp)) p <- p+ggplot2::geom_point(data=sp,shape=18,colour="#CC79A7",size=2)
  if(nrow(cn)) p <- p+ggplot2::geom_point(data=cn,shape=17,colour="#009E73",size=3)+ggplot2::geom_text(data=cn,ggplot2::aes(label=.data$id),colour="#009E73",vjust=-.6,size=3,check_overlap=TRUE)
  if(nrow(ce)) p <- p+ggplot2::geom_point(data=ce,shape=4,colour="black",size=3)+ggplot2::geom_text(data=ce,ggplot2::aes(label=.data$id),vjust=-.6,size=3,check_overlap=TRUE)
  if(nrow(ar)) p <- p+ggplot2::geom_segment(data=ar,ggplot2::aes(x=0,y=0,xend=.data$u,yend=.data$v),colour="#009E73",arrow=ggplot2::arrow(length=ggplot2::unit(2,"mm")))+ggplot2::geom_text(data=ar,ggplot2::aes(label=.data$id),colour="#009E73",vjust=-.6,size=3,check_overlap=TRUE)
  if(nrow(la)) p <- p+ggplot2::geom_text(data=la,ggplot2::aes(label=.data$id),vjust=-.6,size=3,check_overlap=TRUE)
  p <- p+ggplot2::facet_wrap(~plane,nrow=1,scales="fixed")+ggplot2::coord_equal()+ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark))+ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark))+EO_plot_theme(legend_position="bottom")+ggplot2::labs(x=tr("Horizontal score","Escore horizontal"),y=tr("Vertical score","Escore vertical"),title=tr("Orthogonal projections","Proje\u00e7\u00f5es ortogonais"),caption=paste(strwrap(paste(a$cautions,collapse=" "),width=100),collapse="\n"))
  attr(p,"eo_3d_projection_data") <- list(sites=sites,species=sp,arrows=ar,centroids=ce,factor_centroids=cn,regions=reg,labels=la,region_audit=region_audit)
  p
}

eo_3d_widget <- function(a, decimal_mark, lang) {
  tr <- function(en,pt) if(lang=="pt") pt else en
  p <- plotly::plot_ly(); groups <- unique(a$sites$group); pal <- eo_palette(length(groups))
  # Use concrete vectors; do not inherit formula/data mappings across traces.
  markers <- function(p,d,name,color,symbol="circle",label=FALSE) {
    if(!nrow(d)) return(p)
    entity <- as.character(d$entity[1L])
    ht <- vapply(seq_len(nrow(d)),function(i) {
      lines <- c(eo_report_escape(d$id[i]),eo_report_escape(name))
      if(entity %in% c("sites","species")) {
        m <- a$hover_metrics[[entity]]
        if(!is.null(m)) {
          m <- m[m$id==d$id[i],,drop=FALSE]
          for(j in seq_len(nrow(m))) {
            val <- function(x,percent=FALSE) if(is.finite(x)) EO_plot_number(x,decimal_mark,digits=5,percent=percent) else tr("NA","ND")
            lines <- c(lines,paste0(eo_report_escape(m$axis[j]),": ",
              if(m$metric_kind[j]=="descriptive") tr("descriptive share = ","parcela descritiva = ") else tr("relative contribution = ","contribui\u00e7\u00e3o relativa = "),
              val(m$contribution_relative[j],TRUE),"; cos\u00b2 = ",val(m$cos2[j])))
          }
        }
      }
      paste(lines,collapse="<br>")
    },character(1))
    plotly::add_trace(p,x=d$x,y=d$y,z=d$z,type="scatter3d",mode=if(label) "markers+text" else "markers",text=eo_report_escape(d$id),hovertext=ht,hovertemplate="%{hovertext}<br>x: %{x}<br>y: %{y}<br>z: %{z}<extra></extra>",name=eo_report_escape(name),marker=list(color=color,size=4,symbol=symbol),textposition="top center",inherit=FALSE)
  }
  line <- function(p,d,name,color,legend=FALSE) plotly::add_trace(p,x=d$x,y=d$y,z=d$z,type="scatter3d",mode="lines",name=eo_report_escape(name),showlegend=legend,hoverinfo="skip",line=list(color=color,width=3),inherit=FALSE)
  for(i in seq_along(groups)) {
    g <- groups[i]; p <- markers(p,a$sites[a$sites$group==g,,drop=FALSE],g,pal[i])
    w <- a$regions[[g]]$wire
    if(!is.null(w)) for(k in unique(w$path)) p <- line(p,w[w$path==k,],g,pal[i])
  }
  p <- markers(p,a$species,tr("Species","Esp\u00e9cies"),"#CC79A7","diamond")
  p <- markers(p,a$factor_centroids,tr("Factor centroids","Centroides dos fatores"),"#009E73","square",TRUE)
  p <- markers(p,a$group_centroids,tr("Group centroids","Centroides dos grupos"),"#000000","cross",TRUE)
  if(nrow(a$arrows)) for(i in seq_len(nrow(a$arrows))) {
    d <- a$arrows[i,]; p <- line(p,rbind(data.frame(x=0,y=0,z=0),d[,c("x","y","z")]),d$id,"#009E73")
  }
  p <- markers(p,a$arrows,tr("Environmental endpoints","Extremidades ambientais"),"#009E73","diamond",TRUE)
  if(nrow(a$labels)) p <- plotly::add_trace(p,x=a$labels$x,y=a$labels$y,z=a$labels$z,text=eo_report_escape(a$labels$id),type="scatter3d",mode="text",textposition="top center",hoverinfo="skip",showlegend=FALSE,inherit=FALSE)
  p <- plotly::layout(p,separators=if(decimal_mark==",") ",." else ".,",scene=list(aspectmode="data",camera=list(projection=list(type=a$camera)),xaxis=list(title=a$axis_labels[1]),yaxis=list(title=a$axis_labels[2]),zaxis=list(title=a$axis_labels[3])),title=list(text=tr("3D ordination","Ordena\u00e7\u00e3o 3D")),annotations=list(list(text=paste(a$cautions,collapse="<br>"),xref="paper",yref="paper",x=0,y=-.12,showarrow=FALSE,xanchor="left",font=list(size=10))),margin=list(b=150))
  class(p) <- c("EO_plot_3d",class(p)); p
}
