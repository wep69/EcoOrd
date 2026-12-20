# A single display basis, independent of the legacy plotting defaults.
eo_c2_frame <- function(m, type, required=FALSE) {
  if (is.null(m) || !length(m)) {
    if (required) stop("Required score matrix unavailable: ",type,call.=FALSE)
    return(data.frame(id=character(),x=numeric(),y=numeric(),entity=character()))
  }
  m <- as.matrix(m)
  if (!is.numeric(m) || ncol(m)!=2L || is.null(rownames(m)))
    stop("Expected two named score columns: ",type,call.=FALSE)
  eo_validate_ids(rownames(m),type,nrow(m))
  if (required && any(!is.finite(m))) stop("Nonfinite site scores: ",type,call.=FALSE)
  data.frame(id=rownames(m),x=m[,1L],y=m[,2L],entity=type,row.names=NULL,stringsAsFactors=FALSE)
}

# Only tests explicitly identifying the global model or CAP trace are used.
eo_c2_stats <- function(object) {
  cls <- class(object)[1L]; scalar <- eo_constrained_scalar
  r2 <- adj <- p <- se <- B <- trace <- loo <- NA_real_
  source <- "unavailable"
  if (cls %in% c("EO_rda","EO_dbrda","EO_cca")) {
    r2 <- scalar(object$r_squared); adj <- scalar(object$adj_r_squared)
    tab <- object$constrained_diagnostics$tests$global
    if (!is.null(tab) && nrow(tab)) {
      tab <- tab[tab$hypothesis=="Model",,drop=FALSE]; source <- "additional_global"
    } else { tab <- object$global_test; source <- "fit_global" }
  } else if (cls=="EO_cca_nonlinear") {
    if (is.finite(scalar(object$tot_variance)) && object$tot_variance>0)
      r2 <- scalar(object$var_explained)/object$tot_variance
    t <- object$perm_test; tab <- NULL
    if (isTRUE(t$mode %in% c("exact","monte_carlo")) && !identical(object$permutation_mode,"legacy")) {
      tab <- data.frame(p_value=scalar(t$p_value),mc_se=scalar(t$mc_se),nperm=scalar(t$nperm_valid))
      source <- "global_null"
    }
  } else {
    trace <- scalar(object$trace_statistic); loo <- scalar(object$loo_accuracy)
    tab <- object$tests
    if (!is.null(tab)) tab <- tab[tab$statistic=="trace",,drop=FALSE]
    source <- "CAP_trace"
  }
  if (is.data.frame(tab) && nrow(tab)==1L) {
    p <- scalar(tab$p_value); B <- scalar(tab$nperm); se <- scalar(tab$mc_se)
    if (!is.finite(p) || p<=0 || p>1) p <- NA_real_
    if (!is.finite(B) || B<1 || B!=floor(B)) B <- NA_real_
    if (!is.finite(se) || se<0 || is.na(p) || is.na(B)) se <- NA_real_
  }
  list(r2=r2,adjusted_r2=adj,p=p,mc_se=se,nperm=B,trace=trace,loo_accuracy=loo,source=source)
}

#' Auditable constrained ordination biplots and triplots
#' @param object Fitted RDA, dbRDA, CCA, nonlinear CCA or Anderson-Willis CAP.
#' @param axes Two distinct positions in the positive constrained basis, or CAP canonical basis.
#' @param site_scores Auto (LC, or canonical for CAP), LC, WA, both, or canonical (CAP only).
#' @param scaling Native scaling 1 or 2; NULL selects 2 for constrained methods. CAP requires NULL.
#' @param species Auto (native when available), none, native or supplementary (dbRDA/CAP only).
#' @param x Optional named nonnegative community matrix for supplementary species.
#' @param environment Auto, none or native. CAP has no native environmental scores.
#' @param arrow_multiplier Single positive display multiplier, applied only to signed environmental arrows.
#' @param env_top_n Optional number of arrows retained; NULL retains every finite arrow.
#' @param env_metric Arrow length, summed LC cos2, or summed relative LC squared association (linear methods only for LC metrics).
#' @param group Optional groups in exact site order.
#' @param labels None, sites, species or both; environmental labels are separate.
#' @param label_metric Distance to origin, summed intrinsic contribution or summed intrinsic cos2.
#' @param max_labels Maximum number of candidate site/species labels.
#' @param annotation Display stored global inference and descriptive fit in plotmath.
#' @param lang English or Brazilian Portuguese.
#' @param decimal_mark Decimal point or comma; defaults to language.
#' @return ggplot with eo_constrained_2d_data containing raw and displayed coordinates, rankings, omissions, inference and cautions.
#' @details Only real positive constrained axes are used. LC and WA are distinguished;
#'   paired segments are descriptive. Native scores are extracted with the same
#'   scaling. Supplementary centroids are weighted averages in the displayed
#'   single site basis and are not intrinsic species scores. No automatic arrow
#'   enlargement; the common multiplier is recorded. Nonlinear strategy 2
#'   magnitudes have no sign and are retained in the audit but never drawn as
#'   arrows. CAP uses discriminant coordinates, not inertia. No new tests or
#'   fits are executed. Labels are descriptive selections, not inference.
#' @examples
#' data(dune, package="vegan")
#' data(dune.env, package="vegan")
#' f <- EO_cca(dune, ~ Management + A1, dune.env, permutations=19, seed=1)
#' p <- EO_constrained_2d(f, site_scores="both", lang="pt")
#' attr(p,"eo_constrained_2d_data")$inference
#' @export
EO_constrained_2d <- function(object, axes=1:2,
  site_scores=c("auto","lc","wa","both","canonical"), scaling=NULL,
  species=c("auto","none","native","supplementary"), x=NULL,
  environment=c("auto","none","native"), arrow_multiplier=1,
  env_top_n=NULL, env_metric=c("length","lc_cos2","relative_lc_squared"),
  group=NULL, labels=c("species","none","sites","both"),
  label_metric=c("distance","contribution_relative","cos2"), max_labels=10,
  annotation=TRUE, lang=c("en","pt"), decimal_mark=NULL) {
  cls <- class(object)[1L]; linear <- cls %in% c("EO_rda","EO_dbrda","EO_cca")
  nl <- cls=="EO_cca_nonlinear"; cap <- cls=="EO_cap"
  if (!linear && !nl && !cap) stop("Unsupported constrained method.",call.=FALSE)
  site_scores <- match.arg(site_scores); species <- match.arg(species); environment <- match.arg(environment)
  env_metric <- match.arg(env_metric); labels <- match.arg(labels); label_metric <- match.arg(label_metric); lang <- match.arg(lang)
  tr <- function(en,pt) if (lang=="pt") pt else en
  if (is.null(decimal_mark)) decimal_mark <- tr(".",",")
  decimal_mark <- match.arg(decimal_mark,c(".",","))
  integer1 <- function(z) is.numeric(z)&&length(z)==1L&&is.finite(z)&&z>=0&&z==floor(z)
  if (!is.numeric(axes)||length(axes)!=2L||any(!is.finite(axes))||any(axes<1|axes!=floor(axes))||anyDuplicated(axes))
    stop("axes must be two distinct positive integers.",call.=FALSE)
  if (!integer1(max_labels)||(!is.null(env_top_n)&&!integer1(env_top_n))||!is.numeric(arrow_multiplier)||length(arrow_multiplier)!=1L||!is.finite(arrow_multiplier)||arrow_multiplier<=0||!is.logical(annotation)||length(annotation)!=1L||is.na(annotation)) stop("Invalid display settings.",call.=FALSE)
  if (site_scores=="auto") site_scores <- if(cap) "canonical" else "lc"
  if (cap && (site_scores!="canonical" || !is.null(scaling))) stop("CAP requires canonical scores and scaling=NULL.",call.=FALSE)
  if (!cap && site_scores=="canonical") stop("Canonical display is reserved for CAP.",call.=FALSE)
  if (!cap) {
    if (is.null(scaling)) scaling <- 2
    if (!integer1(scaling)||!scaling %in% c(1,2)) stop("scaling must be 1 or 2.",call.=FALSE)
  }
  if (species=="auto") species <- if (cls %in% c("EO_rda","EO_cca","EO_cca_nonlinear")) "native" else "none"
  if (!is.null(x)&&species!="supplementary") stop("x is only used with supplementary species.",call.=FALSE)
  if (species=="native" && (cap||cls=="EO_dbrda")) stop("Native species unavailable for this method.",call.=FALSE)
  if (species=="supplementary" && (!(cap||cls=="EO_dbrda")||site_scores=="both")) stop("Supplementary species require dbRDA or CAP and a single site basis.",call.=FALSE)
  if (environment=="auto") environment <- if(cap) "none" else "native"
  if (cap && environment!="none") stop("CAP has no native environmental arrows.",call.=FALSE)
  if (env_metric!="length" && (!linear || environment=="none")) stop("LC environmental ranking requires a linear constrained model and native arrows.",call.=FALSE)
  eig <- if(linear) object$eigenvalues_constrained else if(nl) object$eigenvalues else object$canonical_correlations^2
  pos <- if(cap) seq_along(eig) else which(is.finite(eig)&eig>0)
  if (max(axes)>length(pos)) stop("Two requested real constrained/canonical axes are not available.",call.=FALSE)
  j <- pos[axes]; ev <- eig[j]; ax <- names(eig)[j]
  if (any(!is.finite(ev))) stop("Nonfinite selected axis statistic.",call.=FALSE)
  if (is.null(ax)||anyNA(ax)||any(!nzchar(ax))) ax <- paste0(if(cap) "LD" else if(nl) "NCCA" else if(cls=="EO_cca") "CCA" else "RDA",j)
  get_native <- function(display) vegan::scores(object$fit,display=display,choices=j,scaling=scaling)
  select <- function(m) as.matrix(m)[,j,drop=FALSE]
  lc <- wa <- can <- NULL
  if (linear) {
    if(is.null(object$fit)) stop("Missing fitted engine.",call.=FALSE)
    if (site_scores %in% c("lc","both")) lc <- eo_c2_frame(get_native("lc"),"LC",TRUE)
    if (site_scores %in% c("wa","both")) wa <- eo_c2_frame(get_native("wa"),"WA",TRUE)
  } else if (nl) {
    if (site_scores %in% c("lc","both")) {
      m <- select(object$lc_scores1); if(scaling==2) m <- sweep(m,2,sqrt(ev),`/`)
      lc <- eo_c2_frame(m,"LC",TRUE)
    }
    if(site_scores %in% c("wa","both")) wa <- eo_c2_frame(select(if(scaling==1) object$site_scores1 else object$site_scores2),"WA",TRUE)
  } else can <- eo_c2_frame(select(object$canonical_scores),"CAP",TRUE)
  if (!is.null(lc)&&!is.null(wa)&&!identical(lc$id,wa$id)) stop("LC/WA site identities differ.",call.=FALSE)
  primary <- if(!is.null(lc)) lc else if(!is.null(wa)) wa else can
  ids <- primary$id
  sites <- rbind(lc,wa,can)
  if (!is.null(group)) {
    if (!is.null(names(group))&&!identical(as.character(names(group)),ids)) stop("group names must match site order exactly.",call.=FALSE)
    g <- eo_validate_site_factor(group,length(ids),ids,"group")
    sites$group <- g[match(sites$id,ids)]
  }
  sp <- eo_c2_frame(NULL,"species"); omitted_species <- character()
  if (species=="native") sp <- eo_c2_frame(if(linear) get_native("sp") else select(if(scaling==1) object$species_scores1 else object$species_scores2),"species")
  if (species=="supplementary") {
    if (is.null(x)) x <- if(cap) object$pcoa$x else object$x
    if (is.null(x)) stop("Supply a named supplementary community matrix.",call.=FALSE)
    x <- as.matrix(x)
    if (!is.numeric(x)||any(!is.finite(x)|x<0)||is.null(rownames(x))||is.null(colnames(x))||!identical(rownames(x),ids)) stop("Supplementary community must have finite nonnegative values and exact site order.",call.=FALSE)
    eo_validate_ids(colnames(x),"species IDs",ncol(x))
    mass <- colSums(x); ok <- is.finite(mass)&mass>0
    omitted_species <- colnames(x)[!ok]
    if(any(ok)) sp <- eo_c2_frame(sweep(crossprod(x[,ok,drop=FALSE],as.matrix(primary[,c("x","y")])),1,mass[ok],`/`),"species")
  }
  if(nrow(sp)) { ok <- is.finite(sp$x)&is.finite(sp$y); omitted_species <- c(omitted_species,sp$id[!ok]); sp <- sp[ok,,drop=FALSE] }
  bp <- cn <- magnitude <- eo_c2_frame(NULL,"environment")
  if(environment=="native") {
    if(linear) {
      bp <- eo_c2_frame(get_native("bp"),"environment")
      cn <- eo_c2_frame(get_native("cn"),"factor_centroid")
    } else {
      m <- select(if(scaling==1) object$env_scores1 else object$env_scores2)
      if(identical(object$biplot_strategy,"strategy1")) bp <- eo_c2_frame(m,"environment") else magnitude <- eo_c2_frame(m,"unsigned_magnitude")
    }
  }
  bp$length <- sqrt(bp$x^2+bp$y^2); bp$rank_value <- bp$length
  if (env_metric!="length" && nrow(bp)) {
    a <- EO_environment_importance(object,axes=axes,lang=lang)$associations
    s <- tapply(a[[env_metric]],a$variable,function(v) if(length(v)==2L&&all(is.finite(v))) sum(v) else NA_real_)
    bp$rank_value <- unname(s[match(bp$id,names(s))])
  }
  bp$status <- rep("displayed",nrow(bp)); bp$status[!is.finite(bp$length)|bp$length==0] <- "undefined_or_zero"
  if (!is.null(env_top_n)) {
    bp$status[bp$status=="displayed"&!is.finite(bp$rank_value)] <- "ranking_unavailable"
    ix <- which(bp$status=="displayed"); ix <- ix[order(-bp$rank_value[ix],bp$id[ix])]
    if(length(ix)>env_top_n) bp$status[ix[seq.int(env_top_n+1,length(ix))]] <- "not_selected"
  }
  arrows <- bp[bp$status=="displayed",,drop=FALSE]
  arrows$raw_x <- arrows$x; arrows$raw_y <- arrows$y
  arrows$x <- arrows$x*arrow_multiplier; arrows$y <- arrows$y*arrow_multiplier
  if(any(!is.finite(arrows$x)|!is.finite(arrows$y))) stop("Arrow multiplier overflows displayed coordinates.",call.=FALSE)
  omitted_centroids <- cn$id[!is.finite(cn$x)|!is.finite(cn$y)]
  cn <- cn[is.finite(cn$x)&is.finite(cn$y),,drop=FALSE]
  candidates <- rbind(if(labels %in% c("sites","both")) primary else primary[FALSE,,drop=FALSE],
                      if(labels %in% c("species","both")) sp else sp[FALSE,,drop=FALSE])
  candidates$rank_value <- sqrt(candidates$x^2+candidates$y^2)
  if (label_metric!="distance"&&nrow(candidates)) {
    for(ent in unique(candidates$entity)) {
      if(cap||(ent=="species"&&species=="supplementary")) stop("Intrinsic label metric unavailable in this basis.",call.=FALSE)
      a <- EO_contributions(object,entity=if(ent=="species") "species" else "sites",axes=axes,lang=lang)
      s <- tapply(a[[label_metric]],a$id,function(v) if(length(v)==2L&&all(is.finite(v))) sum(v) else NA_real_)
      at <- candidates$entity==ent; candidates$rank_value[at] <- unname(s[match(candidates$id[at],names(s))])
    }
  }
  k <- order(-candidates$rank_value,candidates$entity,candidates$id,na.last=NA)
  labs <- candidates[utils::head(k,max_labels),,drop=FALSE]
  pct <- rep(NA_real_,2L); denominator <- "none"
  if(!cap) {
    total <- eo_constrained_scalar(if(linear) object$fit$tot.chi else object$tot_variance)
    if(is.finite(total)&&total>0) pct <- 100*ev/total
    denominator <- if(nl) "total_chi_square" else if(cls=="EO_dbrda") "signed_total_inertia" else "total_inertia"
  }
  # CAP axis labels deliberately contain no inertia percentages.
  axis_labels <- if(cap) paste0("LD",j) else paste0(ax,ifelse(is.finite(pct),paste0(" (",eo_plot_fixed(pct,1,decimal_mark),"%)"),""))
  cautions <- c(tr("Equal coordinate units; site and species scores not enlarged.","Unidades dos eixos iguais; escores de s\u00edtios e esp\u00e9cies sem amplia\u00e7\u00e3o."))
  if(!cap) cautions <- c(cautions,paste(tr("Native scaling", "Escala nativa"),scaling,tr("; percentages of total inertia (signed for dbRDA).", "; percentuais da in\u00e9rcia total (com sinal na dbRDA).")))
  if(linear&&!is.null(object$fit$pCCA)) cautions <- c(cautions,tr("Partial model: conditioned inertia is included in the axis percentage denominator.","Modelo parcial: a in\u00e9rcia condicionada integra o denominador dos percentuais dos eixos."))
  if(site_scores=="both") cautions <- c(cautions,tr("LC/WA segments link the same sites; not residual tests.","Segmentos LC/WA unem os mesmos s\u00edtios; n\u00e3o s\u00e3o testes de res\u00edduos."))
  if(label_metric!="distance") cautions <- c(cautions,tr("Intrinsic site ranks use LC, even when WA is displayed; sums across axes are descriptive.","Rankings intr\u00ednsecos de s\u00edtios usam LC, mesmo com WA exibido; somas entre eixos s\u00e3o descritivas."))
  if(species=="supplementary") cautions <- c(cautions,tr("Supplementary abundance-weighted means in the displayed basis; not intrinsic contributions.","M\u00e9dias suplementares ponderadas por abund\u00e2ncia na base exibida; n\u00e3o s\u00e3o contribui\u00e7\u00f5es intr\u00ednsecas."))
  if(nrow(arrows)) cautions <- c(cautions,paste0(tr("Environmental arrows: common display multiplier = ","Vetores ambientais: multiplicador comum de exibi\u00e7\u00e3o = "),EO_plot_number(arrow_multiplier,decimal_mark),tr("; not causal effects.","; n\u00e3o s\u00e3o efeitos causais.")))
  if(nl) cautions <- c(cautions,tr("Nonlinear fitted share is in-sample; global-null test does not establish nonlinearity.","Fra\u00e7\u00e3o ajustada n\u00e3o linear \u00e9 interna; teste do nulo global n\u00e3o comprova n\u00e3o linearidade."))
  if(nl&&environment=="native") cautions <- c(cautions,if(identical(object$biplot_strategy,"strategy1")) tr("Strategy 1 arrows are signed WA correlations with expanded terms, even in an LC map.","Vetores da estrat\u00e9gia 1 s\u00e3o correla\u00e7\u00f5es WA assinadas com termos expandidos, mesmo no mapa LC.") else tr("Unsigned strategy 2 magnitudes are audited, not drawn as directions.","Magnitudes sem sinal da estrat\u00e9gia 2 s\u00e3o auditadas, n\u00e3o desenhadas como dire\u00e7\u00f5es."))
  if(cap) cautions <- c(cautions,tr("CAP discriminant coordinates; internal accuracy is not external validation.","Coordenadas discriminantes CAP; acur\u00e1cia interna n\u00e3o \u00e9 valida\u00e7\u00e3o externa."))
  if(length(omitted_species)||length(omitted_centroids)||any(bp$status!="displayed")) cautions <- c(cautions,tr("Omitted scores or arrows are listed in the audit.","Escores ou vetores n\u00e3o exibidos constam na auditoria."))
  stats <- eo_c2_stats(object)
  subtitle <- NULL
  if(annotation) {
    parts <- list()
    add <- function(key,value) if(is.finite(value)) parts[[length(parts)+1L]] <<- EO_plot_math(key,value,decimal_mark)[[1L]]
    if(nl&&is.finite(stats$r2)) parts[[length(parts)+1L]] <- bquote(I[fit]/I[total]==.(EO_plot_number(stats$r2,decimal_mark))) else add("r2",stats$r2)
    add("r2_adjusted",stats$adjusted_r2); add("p",stats$p); add("mcse",stats$mc_se)
    if(cap&&is.finite(stats$trace)) parts[[length(parts)+1L]] <- bquote(T[CAP]==.(EO_plot_number(stats$trace,decimal_mark)))
    if(cap&&is.finite(stats$loo_accuracy)) parts[[length(parts)+1L]] <- bquote(LOO==.(EO_plot_number(stats$loo_accuracy,decimal_mark,percent=TRUE)))
    if(length(parts)) {
      combine <- function(z) Reduce(function(a,b) bquote(paste(.(a),",  ",.(b))),z)
      lines <- lapply(split(parts,ceiling(seq_along(parts)/2)),combine)
      subtitle <- as.expression(list(Reduce(function(a,b) bquote(atop(.(a),.(b))),lines)))
    }
    if(is.finite(stats$p)) cautions <- c(cautions,paste(tr("Raw p-value source:","Fonte do valor-P bruto:"),switch(stats$source,additional_global=tr("additional global test","teste global adicional"),fit_global=tr("fit-time global test","teste global do ajuste"),global_null=tr("nonlinear global null","nulo global n\u00e3o linear"),CAP_trace=tr("CAP trace test","teste do tra\u00e7o CAP"),stats$source),if(is.finite(stats$nperm)) paste0("; B = ",stats$nperm) else tr("; B unavailable","; B indispon\u00edvel")))
  }
  p <- ggplot2::ggplot(sites,ggplot2::aes(.data$x,.data$y)) + ggplot2::geom_hline(yintercept=0,colour="grey80",linewidth=.3) + ggplot2::geom_vline(xintercept=0,colour="grey80",linewidth=.3)
  if(site_scores=="both") {
    pairs <- data.frame(x=lc$x,y=lc$y,xend=wa$x,yend=wa$y,id=ids)
    p <- p+ggplot2::geom_segment(data=pairs,ggplot2::aes(x=.data$x,y=.data$y,xend=.data$xend,yend=.data$yend),inherit.aes=FALSE,colour="grey60",linewidth=.35)
  } else pairs <- NULL
  if(!is.null(group)) {
    pal <- EO_plot_palette(nlevels(g))
    p <- p+ggplot2::geom_point(ggplot2::aes(colour=.data$group,shape=.data$entity),size=2.4)+ggplot2::scale_colour_manual(values=stats::setNames(pal$colours,levels(g)),name=tr("Group","Grupo"))
  } else p <- p+ggplot2::geom_point(ggplot2::aes(shape=.data$entity),colour="#0072B2",size=2.4)
  p <- p+ggplot2::scale_shape_manual(values=c(LC=16,WA=1,CAP=16),name=tr("Site scores","Escores dos s\u00edtios"))
  if(nrow(sp)) p <- p+ggplot2::geom_point(data=sp,ggplot2::aes(.data$x,.data$y),inherit.aes=FALSE,shape=4,colour="#D55E00",size=2.2)
  if(nrow(cn)) p <- p+ggplot2::geom_point(data=cn,ggplot2::aes(.data$x,.data$y),inherit.aes=FALSE,shape=23,fill="#009E73",size=3)+ggplot2::geom_text(data=cn,ggplot2::aes(.data$x,.data$y,label=.data$id),inherit.aes=FALSE,colour="#006644",vjust=-.8,size=3,check_overlap=TRUE)
  if(nrow(arrows)) p <- p+ggplot2::geom_segment(data=arrows,ggplot2::aes(xend=.data$x,yend=.data$y),x=0,y=0,inherit.aes=FALSE,colour="#006644",arrow=ggplot2::arrow(length=ggplot2::unit(2,"mm")),linewidth=.6)+ggplot2::geom_text(data=arrows,ggplot2::aes(.data$x,.data$y,label=.data$id),inherit.aes=FALSE,colour="#006644",vjust=-.6,size=3,check_overlap=TRUE)
  if(nrow(labs)) p <- p+ggplot2::geom_text(data=labs,ggplot2::aes(.data$x,.data$y,label=.data$id),inherit.aes=FALSE,vjust=-.7,size=3,check_overlap=TRUE)
  if(nrow(sp)) cautions <- c(cautions,tr("Crosses: species.","Cruzes: esp\u00e9cies."))
  if(nrow(cn)) cautions <- c(cautions,tr("Diamonds: factor centroids.","Losangos: centroides de fatores."))
  if(nrow(labs)||nrow(cn)||nrow(arrows)) cautions <- c(cautions,tr("Labels may overlap or be suppressed.","R\u00f3tulos podem sobrepor-se ou ser suprimidos."))
  alt <- paste(cls,paste(axis_labels,collapse=" / "),length(ids),tr("sites;","s\u00edtios;"),nrow(sp),tr("species;","esp\u00e9cies;"),nrow(arrows),tr("arrows.","vetores."),paste(cautions,collapse=" "))
  p <- p+ggplot2::coord_fixed(ratio=1)+EO_plot_theme()+ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark),expand=ggplot2::expansion(mult=.13))+ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark),expand=ggplot2::expansion(mult=.13))+ggplot2::labs(x=axis_labels[1],y=axis_labels[2],subtitle=subtitle,caption=paste(strwrap(paste(cautions,collapse=" "),width=90),collapse="\n"),alt=alt)
  attr(p,"eo_alt_text") <- alt
  attr(p,"eo_constrained_2d_data") <- list(sites=sites,paired=pairs,species=sp,species_basis=species,omitted_species=omitted_species,environment_native=bp,arrows=arrows,factor_centroids=cn,omitted_centroids=omitted_centroids,unsigned_magnitudes=magnitude,labels=labs,label_candidates=candidates,axes=axes,engine_axes=j,axis_pct=pct,denominator=denominator,scaling=scaling,site_basis=site_scores,arrow_multiplier=arrow_multiplier,env_metric=env_metric,inference=stats,cautions=cautions,lang=lang)
  p
}
