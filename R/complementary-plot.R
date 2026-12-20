#' Auditable graphics for complementary ecological methods
#' @param object A fitted complementary EcoOrd object.
#' @param view Optional display name; defaults to a method-specific view.
#' @param axes Two distinct axes for RLQ or latent score panels.
#' @param selected Explicit MEM names for a spatial map.
#' @param top_n Positive integer limiting selected species in association displays.
#' @param alpha Threshold for marking stored fourth-corner p-values and a reference line in species-level tests.
#' @param lang Language of titles, axes and explanatory captions.
#' @param decimal_mark Decimal separator; defaults to comma in Portuguese.
#' @param preset Publication, minimal or presentation theme.
#' @return An editable ggplot with an eo_complementary_data audit attribute.
#' @details No model is refitted and no test is performed. Negative adjusted
#'   fractions and signed coefficients are retained. Missing numeric values
#'   remain missing. Association, dispersion and residual graphics are descriptive.
#' @examples
#' data(dune, package = "vegan")
#' data(dune.env, package = "vegan")
#' z <- EO_permdisp(dune, dune.env$Management, permutations = 19, seed = 1)
#' EO_complementary_plot(z, lang = "pt")
#' @export
EO_complementary_plot <- function(object, view = NULL, axes = 1:2,
    selected = NULL, top_n = 15L, alpha = 0.05, lang = c("en", "pt"),
    decimal_mark = NULL, preset = c("publication", "minimal", "presentation")) {
  lang <- match.arg(lang); preset <- match.arg(preset)
  pt <- lang == "pt"
  tr <- function(en, br) if (pt) br else en
  if (is.null(decimal_mark)) decimal_mark <- tr(".", ",")
  decimal_mark <- match.arg(decimal_mark, c(".", ","))
  if (!is.numeric(top_n) || length(top_n) != 1L || !is.finite(top_n) ||
      top_n < 1 || top_n != floor(top_n)) stop("top_n must be a positive integer.", call. = FALSE)
  if (!is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) || alpha <= 0 || alpha >= 1)
    stop("alpha must be in (0,1).", call. = FALSE)
  views <- list(EO_prc=c("curves","species","inertia","axes"),
    EO_permdisp="dispersion", EO_permanova_diagnostic="dispersion",
    EO_dbmem=c("spectrum","moran","map"), EO_spatial_rda=c("fractions","moran","combined"),
    EO_rlq=c("axes","environment","traits","sites","species"), EO_fourthcorner="heatmap",
    EO_indicator=c("components","lollipop","bar","heatmap"),
    EO_simper=c("cumulative","lollipop","bar","heatmap"),
    EO_gllvm=c("residuals","qq","sites","species","observed"),
    EO_mvabund=c("residuals","qq","observed","coefficients","species_p"),
    EO_varpart="fractions")
  cls <- intersect(class(object), names(views))
  if (length(cls) != 1L) stop("Supply a supported complementary EcoOrd object.", call. = FALSE)
  if (is.null(view)) view <- views[[cls]][1L]
  view <- match.arg(view, views[[cls]])
  p <- NULL; xnum <- FALSE; ynum <- FALSE; fillnum <- FALSE; colournum <- FALSE
  note <- ""; source <- NULL; omitted <- 0L
  p_label <- function(adjustment) {
    if (length(adjustment) && all(!is.na(adjustment) & adjustment == "none"))
      tr("Unadjusted p", "P bruto") else if (length(adjustment) && all(!is.na(adjustment) & adjustment != "none"))
      tr("Adjusted p", "P ajustado") else tr("Stored p", "P armazenado")
  }
  # Preserve the original table and its identifiers even where the plot needs a long form.
  dot <- function(d, title, xlab, ylab) {
    ggplot2::ggplot(d, ggplot2::aes(x=.data$value, y=.data$id)) +
      ggplot2::geom_vline(xintercept=0, colour="grey65") +
      ggplot2::geom_point(colour="#0072B2", size=2.5, na.rm=TRUE) +
      ggplot2::labs(title=title, x=xlab, y=ylab)
  }
  ordered_id <- function(x) factor(x, levels=rev(unique(as.character(x))))
  if (cls %in% c("EO_varpart", "EO_spatial_rda") && view %in% c("fractions","combined")) {
    source <- object[[view]]
    if (cls == "EO_varpart") {
      d <- data.frame(id=rownames(source), value=source$Adj.R.squared,
                      testable_in_principle=source$Testable)
    } else if (view == "fractions") {
      d <- data.frame(id=source$fraction,value=source$adj_r_squared,
                      testable_in_principle=source$testable_in_principle)
    } else d <- data.frame(id=source$model, value=source$adj_r_squared)
    d$id <- ordered_id(d$id)
    note <- tr("Negative adjusted fractions are retained; shared fractions are not causal effects.",
               "Fra\u00e7\u00f5es ajustadas negativas s\u00e3o mantidas; fra\u00e7\u00f5es compartilhadas n\u00e3o s\u00e3o efeitos causais.")
    p <- dot(d,tr("Variation partitioning","Parti\u00e7\u00e3o da varia\u00e7\u00e3o"),
      tr("Adjusted R\u00b2","R\u00b2 ajustado"),NULL) +
      ggplot2::geom_segment(ggplot2::aes(x=0,xend=.data$value,yend=.data$id), colour="#0072B2",na.rm=TRUE)
    xnum <- TRUE
  } else if (cls == "EO_spatial_rda") {
    source <- object$moran
    fields <- c("observed_I","environment_residual_I","joint_residual_I")
    d <- do.call(rbind,lapply(fields,function(k) data.frame(species=source$species,
      model=k,value=source[[k]],stringsAsFactors=FALSE)))
    d$model <- factor(d$model,levels=fields,labels=tr(c("Observed","Environment residual","Joint residual"),
      c("Observado","Res\u00edduo ambiental","Res\u00edduo conjunto")))
    d$species <- ordered_id(d$species)
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$value,.data$species,colour=.data$model,shape=.data$model)) +
      ggplot2::geom_vline(xintercept=0,colour="grey65") + ggplot2::geom_point(size=2.5,na.rm=TRUE) +
      ggplot2::scale_colour_manual(values=EO_plot_palette(3)$colours) +
      ggplot2::labs(title=tr("Spatial autocorrelation","Autocorrela\u00e7\u00e3o espacial"),x=tr("Moran's I","I de Moran"),y=NULL,
        colour=tr("Model","Modelo"),shape=tr("Model","Modelo"))
    note <- tr("Descriptive I; reduced residual autocorrelation does not establish independence.",
      "I descritivo; menor autocorrela\u00e7\u00e3o residual n\u00e3o demonstra independ\u00eancia.")
    xnum <- TRUE
  } else if (cls == "EO_dbmem" && view != "map") {
    source <- object$spectrum
    d <- data.frame(id=ordered_id(source$mem),value=source[[if(view=="spectrum") "eigenvalue" else "moran_I"]])
    p <- dot(d,tr("Spatial eigenfunctions","Autovetores espaciais"),
      if(view=="spectrum") tr("Eigenvalue","Autovalor") else tr("Moran's I","I de Moran"),NULL)
    note <- tr("Descriptive spatial basis; no MEM selected and no significance test.",
      "Base espacial descritiva; nenhum MEM selecionado e nenhum teste de signific\u00e2ncia.")
    xnum <- TRUE
  } else if (cls == "EO_dbmem") {
    if (is.null(selected)) stop("Supply explicit MEM names in selected.",call.=FALSE)
    p <- EO_plot_mem(object, selected, lang=lang); source <- p$data
    note <- tr("Observed Cartesian sites only; no interpolation; arbitrary eigenvector sign.",
      "Somente s\u00edtios cartesianos observados; sem interpola\u00e7\u00e3o; sinal arbitr\u00e1rio do autovetor.")
    xnum <- ynum <- colournum <- TRUE
  } else if (cls == "EO_prc" && view %in% c("inertia","axes")) {
    source <- object[[view]]
    d <- if(view=="inertia") data.frame(id=ordered_id(source$component),value=source$pct_total) else
      data.frame(id=ordered_id(source$axis),value=source$pct_constrained)
    p <- dot(d,tr("PRC inertia","In\u00e9rcia da PRC"),if(view=="inertia")
      tr("Total inertia (%)","In\u00e9rcia total (%)") else tr("Constrained inertia (%)","In\u00e9rcia restrita (%)"),NULL)
    note <- tr("Denominator is identified on the axis; no new test.","O denominador est\u00e1 identificado no eixo; nenhum novo teste.")
    xnum <- TRUE
  } else if (cls == "EO_prc") {
    source <- object[[view]]
    p <- EO_plot_prc(object,what=view,top_n=top_n,lang=lang)
    ynum <- TRUE
    note <- if(view=="curves") tr("Reference treatment is zero; lines connect ordered time categories, not a fitted continuous curve.",
      "Tratamento de refer\u00eancia igual a zero; linhas conectam categorias temporais, n\u00e3o uma curva cont\u00ednua ajustada.") else
      tr("Signed species weights for the selected PRC axis; not independent treatment effects.",
      "Pesos de esp\u00e9cies com sinal para o eixo PRC selecionado; n\u00e3o s\u00e3o efeitos independentes de tratamento.")
  } else if (cls %in% c("EO_permdisp","EO_permanova_diagnostic")) {
    z <- if(cls=="EO_permanova_diagnostic") object$dispersion else object
    source <- z$sites; p <- EO_plot_dispersion(z,lang=lang); ynum <- TRUE
    note <- tr("Observed distances and boxplots; dispersion is a distinct hypothesis, not a pretest for PERMANOVA.",
      "Dist\u00e2ncias observadas e boxplots; dispers\u00e3o \u00e9 hip\u00f3tese distinta, n\u00e3o um pr\u00e9-teste da PERMANOVA.")
  } else if (cls == "EO_rlq" && view == "axes") {
    source <- object$axes
    d <- data.frame(axis=source$axis,value=source$pct_coinertia,retained=source$retained)
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$axis,.data$value,shape=.data$retained)) +
      ggplot2::geom_point(colour="#0072B2",size=3) +
      ggplot2::labs(title=tr("RLQ spectrum","Espectro RLQ"),x=tr("Axis","Eixo"),
        y=tr("Co-inertia (%)","Coin\u00e9rcia (%)"),shape=tr("Retained","Retido"))
    xnum <- ynum <- TRUE
    note <- tr("Co-inertia shares, not explained abundance variance.","Parcelas de coin\u00e9rcia, n\u00e3o vari\u00e2ncia explicada da abund\u00e2ncia.")
  } else if (cls == "EO_rlq") {
    source <- object[[view]]; p <- EO_plot_rlq(object,what=view,axes=axes,lang=lang)
    xnum <- ynum <- TRUE
    note <- tr("Native panel coordinates; distinct RLQ panels are not superimposed.",
      "Coordenadas nativas do painel; pain\u00e9is RLQ distintos n\u00e3o s\u00e3o sobrepostos.")
  } else if (cls == "EO_fourthcorner") {
    source <- object$tests; d <- source
    ok <- !is.na(d$status) & d$status=="ok"
    d$strength <- ifelse(ok & is.finite(d$statistic),d$statistic,NA_real_)
    d$display_p <- ifelse(ok & is.finite(d$p_adjusted) & d$p_adjusted>=0 & d$p_adjusted<=1,d$p_adjusted,NA_real_)
    d$mark <- ifelse(is.na(d$display_p),"?",ifelse(d$display_p<=alpha,"*",""))
    d$label <- paste0(ifelse(is.na(d$strength),"NA",EO_plot_number(d$strength,decimal_mark,4)),d$mark)
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$environment,.data$trait,fill=.data$display_p)) +
      ggplot2::geom_tile(colour="white") + ggplot2::geom_text(ggplot2::aes(label=.data$label),size=3) +
      ggplot2::facet_wrap(ggplot2::vars(.data$statistic_type)) +
      ggplot2::scale_fill_gradient(low="#E69F00",high="#F5F5F5",limits=c(0,1),na.value="grey70",
        labels=eo_plot_tick_labels(decimal_mark)) +
      ggplot2::labs(title=tr("Fourth corner","Quarto canto"),x=tr("Environment","Ambiente"),y=tr("Trait","Atributo"),
        fill=p_label(d$adjustment))
    note <- paste(tr("Unsigned statistics; * stored p at or below alpha; ? unavailable. Alpha =",
      "Estat\u00edsticas sem sinal; * P armazenado menor ou igual a alfa; ? indispon\u00edvel. Alfa ="),EO_plot_number(alpha,decimal_mark))
    if ("adjustment" %in% names(d)) note <- paste(note,tr("Adjustment:","Ajuste:"),paste(unique(d$adjustment),collapse=", "))
  } else if (cls == "EO_indicator" && view=="components") {
    source <- object$table
    ix <- utils::head(order(-source$indval,as.character(source$species),na.last=NA),top_n)
    z <- source[ix,,drop=FALSE]
    d <- do.call(rbind,lapply(c("specificity","fidelity","indval"),function(k)
      data.frame(species=z$species,pattern=z$pattern,component=k,value=z[[k]])))
    d$id <- ordered_id(paste(d$species,d$pattern,sep=" / "))
    d$component <- factor(d$component,levels=c("specificity","fidelity","indval"),
      labels=tr(c("Specificity A","Fidelity B","IndVal A \u00d7 B"),c("Especificidade A","Fidelidade B","IndVal A \u00d7 B")))
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$value,.data$id,colour=.data$component,shape=.data$component)) +
      ggplot2::geom_point(size=2.5,position=ggplot2::position_dodge(width=.5),na.rm=TRUE) +
      ggplot2::scale_colour_manual(values=EO_plot_palette(3)$colours) +
      ggplot2::labs(title=tr("Indicator species components","Componentes das esp\u00e9cies indicadoras"),
        x=tr("Proportion","Propor\u00e7\u00e3o"),y=NULL,colour=NULL,shape=NULL)
    note <- tr("Selected group combinations; top species by stored IndVal; no separate tests of A and B.",
      "Combina\u00e7\u00f5es selecionadas; esp\u00e9cies classificadas pelo IndVal armazenado; sem testes separados de A e B.")
    xnum <- TRUE
  } else if (cls == "EO_simper" && view=="cumulative") {
    source <- object$table
    d <- source[is.finite(source$rank) & source$rank<=top_n,,drop=FALSE]
    d$panel <- paste(d$pair_id,d$pair)
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$rank,.data$cumulative_percent)) +
      ggplot2::geom_point(colour="#0072B2",na.rm=TRUE) +
      ggplot2::facet_wrap(ggplot2::vars(.data$panel)) +
      ggplot2::labs(title=tr("SIMPER cumulative contribution","Contribui\u00e7\u00e3o acumulada SIMPER"),
        x=tr("Original rank","Posi\u00e7\u00e3o original"),y=tr("Cumulative contribution (%)","Contribui\u00e7\u00e3o acumulada (%)"))
    if (top_n > 1L && any(table(d$panel[is.finite(d$cumulative_percent)]) > 1L))
      p <- p + ggplot2::geom_line(colour="#0072B2",na.rm=TRUE)
    xnum <- ynum <- TRUE
    note <- tr("Original within-pair denominator; no renormalization after Top N; not a differential abundance effect.",
      "Denominador original de cada par; sem renormaliza\u00e7\u00e3o ap\u00f3s Top N; n\u00e3o \u00e9 efeito de abund\u00e2ncia diferencial.")
  } else if (cls %in% c("EO_indicator","EO_simper")) {
    source <- if(cls=="EO_indicator" && view=="heatmap") object$patterns else object$table
    p <- EO_plot_species_association(object,type=view,top_n=top_n,lang=lang)
    xnum <- view!="heatmap"; fillnum <- view=="heatmap"
    note <- tr("Descriptive association or contribution; original values retained, selection is display only.",
      "Associa\u00e7\u00e3o ou contribui\u00e7\u00e3o descritiva; valores originais mantidos, sele\u00e7\u00e3o somente visual.")
  } else if (view=="observed") {
    source <- object$observed
    d <- source
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$mean,.data$variance,label=.data$species)) +
      ggplot2::geom_point(colour="#0072B2",na.rm=TRUE) + ggplot2::geom_text(check_overlap=TRUE,vjust=-.6,na.rm=TRUE) +
      ggplot2::labs(title=tr("Observed mean and variance","M\u00e9dia e vari\u00e2ncia observadas"),x=tr("Mean","M\u00e9dia"),y=tr("Variance","Vari\u00e2ncia"))
    note <- tr("Observed response moments; not a formal dispersion test.","Momentos observados da resposta; n\u00e3o \u00e9 teste formal de dispers\u00e3o.")
    xnum <- ynum <- TRUE
  } else if (cls=="EO_mvabund" && view %in% c("coefficients","species_p")) {
    source <- if(view=="coefficients") object$coefficients else object$species
    if (!nrow(source)) stop("No stored results for this view.",call.=FALSE)
    d <- source
    d$id <- ordered_id(d$species)
    d$value <- d[[if(view=="coefficients") "estimate" else "p_adjusted"]]
    p <- dot(d,if(view=="coefficients") tr("Species coefficients","Coeficientes por esp\u00e9cie") else tr("Species tests","Testes por esp\u00e9cie"),
      if(view=="coefficients") tr("Coefficient (link scale)","Coeficiente (escala do elo)") else p_label(object$adjust),NULL)
    if(view=="coefficients") p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$term))
    note <- if(view=="coefficients") tr("Stored point estimates; no confidence intervals or term-specific tests.",
      "Estimativas pontuais armazenadas; sem intervalos de confian\u00e7a ou testes por termo.") else
      tr("Stored p for the global hypothesis by species; missing values are not zero.",
      "P armazenado para a hip\u00f3tese global por esp\u00e9cie; valores ausentes n\u00e3o s\u00e3o zero.")
    if(view=="species_p") {
      p <- p + ggplot2::geom_vline(xintercept=alpha, linetype=2, colour="#D55E00")
      note <- paste(note,tr("Dashed line is alpha, not a new test. Alpha =",
        "Linha tracejada indica alfa, n\u00e3o um novo teste. Alfa ="), EO_plot_number(alpha,decimal_mark))
      if (!is.null(object$adjust)) note <- paste(note,tr("Adjustment:","Ajuste:"),object$adjust)
    }
    if(view=="species_p" && !any(is.finite(d$value))) note <- paste(note,tr("No finite p-values.","Nenhum valor-P finito."))
    xnum <- TRUE
  } else {
    source <- if(view %in% c("residuals","qq")) object$residuals else
      EO_table(object,view)
    p <- EO_plot_model(object,type=view,axes=axes,lang=lang)
    xnum <- ynum <- TRUE
    note <- if(view %in% c("residuals","qq")) paste(tr("Randomized quantile residuals; descriptive, not a formal test. Stored predictor scale:",
      "Res\u00edduos quant\u00edlicos aleatorizados; diagn\u00f3stico descritivo, n\u00e3o teste formal. Escala armazenada do preditor:"),
      paste(unique(source$fitted_scale),collapse=", ")) else
      tr("Latent scores or loadings are not classical inertia axes; convergence is not identification.",
        "Escores ou cargas latentes n\u00e3o s\u00e3o eixos de in\u00e9rcia cl\u00e1ssica; converg\u00eancia n\u00e3o implica identifica\u00e7\u00e3o.")
  }
  if (is.null(p)) stop("No plot available.",call.=FALSE)
  plotted <- p$data
  # ggplot data are pre-statistic values; boxplots, jitter and Q-Q are rendered transformations.
  if (!is.data.frame(plotted) || !nrow(plotted)) stop("No stored rows available for this view.",call.=FALSE)
  if (is.data.frame(source) && all(c("residual","fitted") %in% names(source)) && view %in% c("residuals","qq"))
    omitted <- sum(!is.finite(source$residual) | !is.finite(source$fitted))
  if (omitted) note <- paste(note,tr("Nonfinite rows omitted:","Linhas n\u00e3o finitas omitidas:"),omitted)
  old_alt <- EO_plot_alt_text(p)
  alt <- paste(p$labels$title,note,tr("Input rows in graphic:","Linhas de entrada no gr\u00e1fico:"),nrow(plotted),
    if(is.null(old_alt)) "" else old_alt)
  p <- p + EO_plot_theme(preset) + ggplot2::labs(caption=note,alt=alt)
  if (xnum) p <- p + ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark))
  if (ynum) p <- p + ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark))
  # Edit the labels of existing continuous scales without replacing their limits.
  if (colournum) {
    sc <- p$scales$get_scales("colour")
    sc$labels <- eo_plot_tick_labels(decimal_mark)
  }
  if (fillnum) {
    sc <- p$scales$get_scales("fill")
    sc$labels <- eo_plot_tick_labels(decimal_mark)
  }
  if (cls %in% c("EO_permdisp","EO_permanova_diagnostic")) p <- p + ggplot2::theme(legend.position="none")
  if (view=="heatmap") p <- p + ggplot2::theme(axis.text.x=ggplot2::element_text(angle=45,hjust=1))
  attr(p,"eo_alt_text") <- alt
  attr(p,"eo_complementary_data") <- list(class=cls,view=view,source=source,plot_data=plotted,
    omitted_nonfinite_residual_rows=omitted,top_n=top_n,alpha=alpha,axes=axes,selected=selected,
    note=note,lang=lang,decimal_mark=decimal_mark,statistic_transform="ggplot layers may compute summaries or positions")
  p
}
