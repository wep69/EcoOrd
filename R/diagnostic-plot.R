#' Compare explicitly fitted ordination configurations
#' @param reference Fitted EcoOrd ordination used as reference.
#' @param alternatives Named list of independently fitted EcoOrd ordinations.
#' @param axes Common axis positions, two or more. NMDS must use its complete configuration.
#' @param allow_subset Permit alternatives with a strict subset of reference site IDs.
#' @param lang English or Brazilian Portuguese.
#' @return An EO_sensitivity object with a comparison table, site residuals,
#'   standardized aligned coordinates, provenance and cautions.
#' @details Center each configuration on the matched sites and normalize its
#'   Frobenius norm to one. Align by orthogonal rotation/reflection. The sum
#'   of singular values of the cross-product is symmetric Procrustes similarity.
#'   Squared aligned residuals sum to twice one minus that similarity; they are
#'   not the symmetric scaled Procrustes sum of squares. Uses plotting site
#'   scores (WA for constrained ordinations; scaling 1 where supported). Comparisons involving
#'   different matched subsets need not be comparable. Omission is not performed
#'   by this function. No test, model fitting or automatic choice is performed.
#' @examples
#' data(dune, package="vegan")
#' a <- EO_pcoa(dune, distance="bray", correction="lingoes")
#' b <- EO_pcoa(dune, distance="jaccard", correction="lingoes")
#' s <- EO_sensitivity_compare(a, list(Jaccard=b))
#' s$summary
#' @export
EO_sensitivity_compare <- function(reference, alternatives, axes=1:2,
                                   allow_subset=FALSE, lang=c("en","pt")) {
  lang <- match.arg(lang)
  tr <- function(en,pt) if(lang=="pt") pt else en
  if (!is.list(alternatives) || !length(alternatives) || is.null(names(alternatives)) ||
      anyNA(names(alternatives)) || any(!nzchar(names(alternatives))) || anyDuplicated(names(alternatives)))
    stop("alternatives must be a nonempty uniquely named list.",call.=FALSE)
  if (!is.numeric(axes) || length(axes)<2L || any(!is.finite(axes)) ||
      any(axes<1 | axes!=floor(axes)) || anyDuplicated(axes)) stop("Invalid common axes.",call.=FALSE)
  if (!is.logical(allow_subset) || length(allow_subset)!=1L || is.na(allow_subset)) stop("Invalid allow_subset.",call.=FALSE)
  extract <- function(o) {
    if (inherits(o,"EO_nmds") && !setequal(axes,seq_len(ncol(o$site_scores))))
      stop("NMDS comparisons require its complete configuration.",call.=FALSE)
    z <- eo_plot_site_scores(o,axes,scaling=1)
    if (!is.numeric(z) || ncol(z)!=length(axes) || any(!is.finite(z)) || is.null(rownames(z)))
      stop("Finite named site scores required.",call.=FALSE)
    eo_validate_ids(rownames(z),"site IDs",nrow(z))
    z
  }
  meta <- function(o) {
    scalar <- function(v) if (is.character(v) && length(v)==1L) v else NA_character_
    data.frame(method=class(o)[1L],transform=scalar(o$transform),
      distance=scalar(o$distance_method),correction=scalar(o$correction_applied),
      requested_correction=scalar(o$correction),stringsAsFactors=FALSE)
  }
  norm <- function(z) {
    z <- sweep(z,2,colMeans(z),`-`)
    m <- max(abs(z))
    if (!is.finite(m) || m==0) stop("Degenerate configuration.",call.=FALSE)
    z <- z/m
    if (qr(z)$rank<ncol(z)) stop("Rank-deficient matched configuration.",call.=FALSE)
    z/sqrt(sum(z^2))
  }
  X <- extract(reference); ids <- rownames(X)
  summary <- residuals <- aligned <- omitted <- vector("list",length(alternatives))
  names(aligned) <- names(omitted) <- names(alternatives)
  for (i in seq_along(alternatives)) {
    o <- alternatives[[i]]; Y <- extract(o); nm <- names(alternatives)[i]
    if (!all(rownames(Y) %in% ids) || (!allow_subset && !setequal(rownames(Y),ids)))
      stop("Alternative site IDs differ from reference; explicit subset permission is required.",call.=FALSE)
    common <- ids[ids %in% rownames(Y)]
    if (length(common)<=length(axes)) stop("Too few matched sites for the requested dimension.",call.=FALSE)
    a <- norm(X[common,,drop=FALSE]); b <- norm(Y[common,,drop=FALSE])
    sv <- svd(crossprod(b,a)); rot <- sv$u %*% t(sv$v); fit <- b %*% rot
    r <- min(1,max(0,sum(sv$d)))
    d <- sqrt(rowSums((a-fit)^2))
    omitted[[i]] <- setdiff(ids,common)
    summary[[i]] <- cbind(data.frame(scenario=nm,n_matched=length(common),n_omitted=length(omitted[[i]]),
      similarity=r,unit_norm_ss=sum(d^2),symmetric_scaled_ss=1-r^2,
      omitted_id=if(length(omitted[[i]])==1L) omitted[[i]] else NA_character_,stringsAsFactors=FALSE),meta(o))
    residuals[[i]] <- data.frame(scenario=nm,id=common,residual=d,stringsAsFactors=FALSE)
    aligned[[i]] <- list(reference=a,alternative=fit,rotation=rot,site_ids=common)
  }
  structure(list(summary=do.call(rbind,summary),residuals=do.call(rbind,residuals),aligned=aligned,
    omitted=omitted,reference=meta(reference),axes=axes,lang=lang,
    cautions=c(tr("Shape similarity removes translation and scale; it is not agreement of individual axes or a significance test. Verify that IDs refer to the same sites.",
      "A similaridade de forma remove transla\u00e7\u00e3o e escala; n\u00e3o \u00e9 concord\u00e2ncia de eixos individuais nem teste de signific\u00e2ncia."),
      tr("Alternative fits and omissions must be explicitly supplied. Residuals are descriptive, not formal influence statistics. Compare deletion scenarios only with due regard for different matched subsets and experimental units.",
      "Os ajustes alternativos e as exclus\u00f5es devem ser fornecidos explicitamente. Res\u00edduos s\u00e3o descritivos, n\u00e3o estat\u00edsticas formais de influ\u00eancia. Compare cen\u00e1rios de exclus\u00e3o considerando os diferentes subconjuntos e unidades experimentais."))),class="EO_sensitivity")
}

#' Auditable diagnostic and sensitivity plots
#' @param object Fitted EcoOrd object, EO_metric_bootstrap or EO_sensitivity result.
#' @param view Diagnostic view; see details.
#' @param max_axes Maximum number of axes in spectral plots (display only).
#' @param scenario Name of scenario for aligned Procrustes display; mandatory for alignment.
#' @param vif_reference Positive descriptive VIF reference, not a test.
#' @param lang English or Brazilian Portuguese.
#' @param decimal_mark Point or comma; defaults to language.
#' @param preset Graphic theme.
#' @return ggplot with eo_diagnostic_data audit and alternative text.
#' @details Views are scree (CA, DCA, PCoA, RDA, dbRDA, CCA), spectrum
#'   (PCoA, dbRDA), shepard and shepard_residuals and stress (NMDS), vif
#'   (RDA, dbRDA, CCA), similarity, residuals, alignment and omission
#'   (EO_sensitivity), stability and rank_frequency (EO_metric_bootstrap).
#'   No refit or resampling. Missing values are not imputed. VIF infinite
#'   values are recorded in the audit and indicated in the caption, not capped.
#' @examples
#' data(dune, package="vegan")
#' fit <- EO_pcoa(dune, distance="bray", correction="lingoes")
#' EO_diagnostic_plot(fit,"scree",lang="pt")
#' @export
EO_diagnostic_plot <- function(object, view=c("scree","spectrum","shepard","shepard_residuals",
    "stress","vif","similarity","residuals","alignment","omission","stability","rank_frequency"),
    max_axes=10L, scenario=NULL, vif_reference=10, lang=c("en","pt"),decimal_mark=NULL,
    preset=c("publication","minimal","presentation")) {
  view <- match.arg(view); lang <- match.arg(lang); preset <- match.arg(preset)
  tr <- function(en,pt) if(lang=="pt") pt else en
  if (is.null(decimal_mark)) decimal_mark <- tr(".",",")
  decimal_mark <- match.arg(decimal_mark,c(".",","))
  if (!is.numeric(max_axes) || length(max_axes)!=1L || !is.finite(max_axes) || max_axes<1 || max_axes!=floor(max_axes)) stop("Invalid max_axes.",call.=FALSE)
  if (!is.numeric(vif_reference) || length(vif_reference)!=1L || !is.finite(vif_reference) || vif_reference<=0) stop("Invalid VIF reference.",call.=FALSE)
  cls <- class(object)[1L]; source <- d <- overlay <- NULL; cap <- ""; discrete <- FALSE; equal <- FALSE
  restricted <- cls %in% c("EO_rda","EO_dbrda","EO_cca")
  if (view=="scree") {
    if (!restricted && !cls %in% c("EO_ca","EO_dca","EO_pcoa")) stop("Scree unavailable for this class.",call.=FALSE)
    source <- if(restricted) EO_table(object,"constrained_axes") else EO_table(object,"eigenvalues")
    d <- source; d$value <- if(restricted) d$pct_constrained else d$pct_inertia
    valid <- is.finite(d$value)
    if (cls=="EO_pcoa") valid <- valid & d$eigenvalue>sqrt(.Machine$double.eps)
    if (!any(valid)) stop("No available inertia shares.",call.=FALSE)
    # A mean line is admissible only for a complete, positive spectrum with a verified criterion.
    kg <- if (all(!is.na(d$retained_kaiser_guttman[valid])) && all(d$eigenvalue[valid]>0) &&
      abs(sum(d$value[valid])-100)<1e-6) mean(d$value[valid]) else NA_real_
    d <- utils::head(d[valid,,drop=FALSE],max_axes); d$axis <- factor(d$axis,levels=unique(d$axis)); discrete <- TRUE
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$axis,.data$value)) + ggplot2::geom_col(fill="#0072B2")
    bs <- d[is.finite(d$broken_stick_pct),,drop=FALSE]
    if(nrow(bs)) p <- p + ggplot2::geom_line(data=bs,ggplot2::aes(y=.data$broken_stick_pct,group=1),colour="#D55E00") + ggplot2::geom_point(data=bs,ggplot2::aes(y=.data$broken_stick_pct),colour="#D55E00")
    if(is.finite(kg)) p <- p + ggplot2::geom_hline(yintercept=kg,linetype=2)
    cap <- paste(tr("Broken-stick (orange); Kaiser-Guttman (dashed) only when available. Heuristics, not tests.","Broken-stick (laranja); Kaiser-Guttman (tracejado) somente quando dispon\u00edveis. Heur\u00edsticas, n\u00e3o testes."),
      if(cls=="EO_pcoa") tr("Positive spectrum denominator.","Denominador do espectro positivo.") else if(restricted) tr("Constrained inertia denominator; signed shares possible.","Denominador da in\u00e9rcia restrita; parcelas com sinal poss\u00edveis.") else if(cls=="EO_dca") tr("Additive DCA shares of total inertia.","Parcelas aditivas da DCA em rela\u00e7\u00e3o \u00e0 in\u00e9rcia total.") else tr("Total inertia denominator.","Denominador da in\u00e9rcia total."))
    p <- p + ggplot2::labs(x=tr("Axis","Eixo"),y=tr("Inertia share (%)","Parcela da in\u00e9rcia (%)"))
    attr(d,"kaiser_reference") <- kg
  } else if(view=="spectrum") {
    if(cls=="EO_pcoa") {
      make <- function(e,s) data.frame(axis=seq_along(e),eigenvalue=as.numeric(e),stage=rep(s,length(e)))
      source <- rbind(make(object$eigenvalues_uncorrected,tr("Before","Antes")),make(object$eigenvalues,tr("After","Depois")))
    } else if(cls=="EO_dbrda") {
      make <- function(e,s) data.frame(axis=seq_along(e),eigenvalue=as.numeric(e),stage=rep(s,length(e)))
      source <- rbind(make(object$eigenvalues_constrained,tr("Constrained","Restrita")),make(object$eigenvalues_unconstrained,tr("Residual","Residual")))
    } else stop("Signed spectrum requires PCoA or dbRDA.",call.=FALSE)
    # Keep the full signed spectrum, including negative tail; no max_axes truncation.
    d <- source; d$stage <- factor(d$stage,levels=unique(d$stage)); d$sign <- ifelse(d$eigenvalue<0,"negative","nonnegative")
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$axis,.data$eigenvalue,fill=.data$sign)) + ggplot2::geom_col() + ggplot2::facet_wrap(~stage) + ggplot2::scale_fill_manual(values=c(negative="#D55E00",nonnegative="#0072B2"),guide="none") + ggplot2::geom_hline(yintercept=0)
    p <- p + ggplot2::labs(x=tr("Axis index within panel","\u00cdndice do eixo no painel"),y=tr("Signed eigenvalue","Autovalor com sinal"))
    cap <- tr("Full signed spectrum. Negative eigenvalues are not real coordinate axes.","Espectro completo com sinal. Autovalores negativos n\u00e3o s\u00e3o eixos de coordenadas reais.")
  } else if(view %in% c("shepard","shepard_residuals","stress")) {
    if(cls!="EO_nmds") stop("NMDS diagnostic requires EO_nmds.",call.=FALSE)
    if(view=="stress") {
      source <- object$stress_table; if(!is.data.frame(source) || !nrow(source)) stop("No stress screen.",call.=FALSE)
      d <- source
      p <- ggplot2::ggplot(d,ggplot2::aes(.data$k,.data$stress_median)) + ggplot2::geom_linerange(ggplot2::aes(ymin=.data$stress_min,ymax=.data$stress_max),colour="#0072B2",na.rm=TRUE) + ggplot2::geom_point(colour="#0072B2",na.rm=TRUE)
      if(isTRUE(object$stress_screen_comparable) && isTRUE(object$stress1_proportion) && is.finite(object$stress)) {
        overlay <- data.frame(k=object$k,stress=object$stress)
        p <- p + ggplot2::annotate("point",x=overlay$k,y=overlay$stress,shape=4,colour="#D55E00",size=3)
      }
      cap <- tr("Median and min-max across independent screen starts, not confidence intervals. Orange cross: final fit only when comparable.","Mediana e m\u00ednimo-m\u00e1ximo das inicializa\u00e7\u00f5es da triagem, n\u00e3o intervalos de confian\u00e7a. Cruz laranja: ajuste final somente se compar\u00e1vel.")
      p <- p + ggplot2::labs(x=tr("Dimensions","Dimens\u00f5es"),y=tr("Screen stress","Estresse da triagem"))
    } else {
      source <- object$shepard; if(!is.data.frame(source) || !nrow(source)) stop("No Shepard data.",call.=FALSE)
      d <- source
      if(view=="shepard") {
        p <- ggplot2::ggplot(d,ggplot2::aes(.data$dissimilarity,.data$ordination_distance)) + ggplot2::geom_point(colour="#0072B2",alpha=.65) + ggplot2::geom_step(data=d[order(d$dissimilarity),,drop=FALSE],ggplot2::aes(y=.data$dhat),colour="#D55E00") + ggplot2::labs(y=tr("Ordination distance","Dist\u00e2ncia na ordena\u00e7\u00e3o"))
        cap <- tr("Stored disparities (orange); R-squared, when shown, is nonmetric fit (1 - stress-1 squared), not regression or prediction.","Disparidades armazenadas (laranja); R\u00b2, quando exibido, \u00e9 ajuste n\u00e3o m\u00e9trico (1 menos estresse tipo 1 ao quadrado), n\u00e3o regress\u00e3o nem previs\u00e3o.")
        if(isTRUE(object$stress1_proportion) && is.finite(object$stress) && object$stress>=0 && object$stress<=1)
          p <- p + ggplot2::labs(subtitle=EO_plot_math("r2",1-object$stress^2,decimal_mark))
      } else {
        d$residual <- d$ordination_distance-d$dhat
        p <- ggplot2::ggplot(d,ggplot2::aes(.data$dissimilarity,.data$residual)) + ggplot2::geom_hline(yintercept=0,linetype=2) + ggplot2::geom_point(colour="#0072B2",alpha=.65) + ggplot2::labs(y=tr("Distance minus disparity","Dist\u00e2ncia menos disparidade"))
        cap <- tr("Pair residuals, not per-site influence or independent observations.","Res\u00edduos dos pares, n\u00e3o influ\u00eancia por s\u00edtio nem observa\u00e7\u00f5es independentes.")
      }
      p <- p + ggplot2::labs(x=tr("Observed dissimilarity","Dissimilaridade observada"))
    }
  } else if(view=="vif") {
    if(!restricted) stop("VIF requires RDA, dbRDA or CCA.",call.=FALSE)
    source <- EO_table(object,"vif"); if(!nrow(source)) stop("No VIF available.",call.=FALSE)
    d <- source[is.finite(source$vif),,drop=FALSE]; discrete <- TRUE
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$variable,.data$vif)) + ggplot2::geom_point(colour="#0072B2") + ggplot2::geom_hline(yintercept=vif_reference,linetype=2) + ggplot2::labs(x=tr("Model column","Coluna do modelo"),y="VIF")
    cap <- paste0(tr("Descriptive threshold; infinite VIF: ","Limiar descritivo; VIF infinito: "),paste(source$variable[is.infinite(source$vif)],collapse=", "),tr("; missing: ","; ausentes: "),sum(is.na(source$vif)),".")
  } else if(view %in% c("similarity","residuals","alignment","omission")) {
    if(cls!="EO_sensitivity") stop("Supply EO_sensitivity_compare result.",call.=FALSE)
    if(view=="alignment") {
      if(!is.character(scenario) || length(scenario)!=1L || !scenario %in% names(object$aligned) || length(object$axes)!=2L) stop("Choose a scenario with a two-dimensional comparison.",call.=FALSE)
      source <- object$aligned[[scenario]]; d <- data.frame(id=source$site_ids,x=source$reference[,1],y=source$reference[,2],xend=source$alternative[,1],yend=source$alternative[,2])
      p <- ggplot2::ggplot(d,ggplot2::aes(.data$x,.data$y)) + ggplot2::geom_segment(ggplot2::aes(xend=.data$xend,yend=.data$yend),colour="grey60") + ggplot2::geom_point(colour="#0072B2") + ggplot2::geom_point(ggplot2::aes(x=.data$xend,y=.data$yend),colour="#D55E00",shape=1) + ggplot2::coord_equal() + ggplot2::labs(x=tr("Reference coordinate 1","Coordenada 1 da refer\u00eancia"),y=tr("Reference coordinate 2","Coordenada 2 da refer\u00eancia"))
      cap <- tr("Unit-norm reference (filled) and rotated alternative (open).","Refer\u00eancia de norma unit\u00e1ria (cheio) e alternativa rotacionada (vazio).")
    } else if(view=="residuals") {
      source <- d <- object$residuals; discrete <- TRUE
      p <- ggplot2::ggplot(d,ggplot2::aes(.data$id,.data$residual)) + ggplot2::geom_point(colour="#0072B2") + ggplot2::facet_wrap(~scenario) + ggplot2::labs(x=tr("Matched site","S\u00edtio comum"),y=tr("Aligned residual norm","Norma do res\u00edduo alinhado"))
      cap <- tr("Descriptive point discrepancy after shape normalization.","Discrep\u00e2ncia descritiva por ponto ap\u00f3s normaliza\u00e7\u00e3o da forma.")
    } else {
      source <- object$summary; d <- source; discrete <- TRUE
      if(view=="omission") { d <- d[d$n_omitted==1L,,drop=FALSE]; if(!nrow(d)) stop("No explicit single-site omission scenario.",call.=FALSE); d$discrepancy <- 1-d$similarity }
      p <- if(view=="omission") ggplot2::ggplot(d,ggplot2::aes(.data$scenario,.data$discrepancy)) + ggplot2::labs(y=tr("1 - shape similarity","1 - similaridade de forma")) else ggplot2::ggplot(d,ggplot2::aes(.data$scenario,.data$similarity)) + ggplot2::labs(y=tr("Shape similarity","Similaridade de forma"))
      p <- p + ggplot2::geom_point(colour="#0072B2") + ggplot2::labs(x=tr("Scenario","Cen\u00e1rio"))
      cap <- tr("Matched subsets may differ. No formal influence test or automatic selection.","Os subconjuntos comuns podem diferir. Sem teste formal de influ\u00eancia nem sele\u00e7\u00e3o autom\u00e1tica.")
    }
  } else {
    if(cls!="EO_metric_bootstrap") stop("Supply EO_metric_bootstrap result.",call.=FALSE)
    if(view=="stability") {
      source <- d <- object$audit; if(!nrow(d)) stop("No bootstrap audit.",call.=FALSE)
      p <- ggplot2::ggplot(d,ggplot2::aes(.data$draw,.data$procrustes_similarity)) + ggplot2::geom_point(ggplot2::aes(shape=.data$status),colour="#0072B2",na.rm=TRUE) + ggplot2::labs(x=tr("Attempt","Tentativa"),y=tr("Stored Procrustes similarity","Similaridade Procrustes armazenada"),shape=tr("Status","Estado"))
      cap <- paste0(tr("Unavailable similarities: ","Similaridades indispon\u00edveis: "),sum(!is.finite(d$procrustes_similarity)),tr("; attempts by status: ","; tentativas por estado: "),paste(names(table(d$status)),as.integer(table(d$status)),sep="=",collapse=", "),".")
    } else {
      source <- d <- object$summary; discrete <- TRUE
      # Frequency is conditional on rank-valid replicates; retain audit even for unavailable values.
      d$eligible_frequency <- ifelse(d$rank_threshold_met,d$top_frequency,NA_real_)
      p <- ggplot2::ggplot(d,ggplot2::aes(.data$id,.data$eligible_frequency)) + ggplot2::geom_point(colour="#0072B2",na.rm=TRUE) + ggplot2::facet_wrap(~axis) + ggplot2::labs(x=tr("Entity","Entidade"),y=tr("Top-N frequency among valid rankings","Frequ\u00eancia Top N nos rankings v\u00e1lidos"))
      cap <- tr("Frequencies below the validity threshold are withheld; inspect rank_valid and B_attempted.","Frequ\u00eancias abaixo do limiar de validade s\u00e3o omitidas; examine rank_valid e B_attempted.")
    }
  }
  alt <- paste(tr("Diagnostic","Diagn\u00f3stico"),view,cls,cap)
  p <- p + EO_plot_theme(preset) + ggplot2::labs(caption=cap,alt=alt) + ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark))
  if(discrete) p <- p + ggplot2::theme(axis.text.x=ggplot2::element_text(angle=45,hjust=1)) else p <- p + ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark))
  attr(p,"eo_alt_text") <- alt
  attr(p,"eo_diagnostic_data") <- list(view=view,source=source,plot_data=d,overlay=overlay,scenario=scenario,caption=cap)
  p
}
