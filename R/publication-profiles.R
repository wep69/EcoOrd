#' Catalog of scientific publication table views
#' @param lang Language of titles and notes, en or pt.
#' @return Data frame of class, view, route, title and availability requirement.
#'   Catalog entries describe implemented routes, not the availability of results
#'   in any particular fit. No optional engines are loaded or models fitted.
#' @examples
#' catalog <- EO_publication_catalog("pt")
#' subset(catalog, class == "EO_cca")
#' @export
EO_publication_catalog <- function(lang=c("en","pt")) {
  lang <- match.arg(lang)
  reg <- utils::read.csv(system.file("validation","method-capabilities-02I.csv",
    package="EcoOrd",mustWork=TRUE),stringsAsFactors=FALSE)
  rows <- lapply(seq_len(nrow(reg)),function(i) {
    cls <- reg$class[i]
    views <- strsplit(reg$tables[i],",",fixed=TRUE)[[1L]]
    data.frame(class=cls,view=views,route="EO_table",requirement=ifelse(cls=="EO_dbmem" & views=="basis",
      "explicit_matrix_conversion","stored_or_descriptive"),stringsAsFactors=FALSE)
  })
  out <- do.call(rbind,rows)
  extra <- eo_pub_stored_catalog()
  out <- rbind(out,extra)
  interp <- expand.grid(class=c(reg$class,"EO_test","EO_envfit","EO_cca_compare"),
    view=c("interpretation_metrics","interpretation_tests"),stringsAsFactors=FALSE)
  interp$route <- "EO_interpret"; interp$requirement <- "stored_interpretation"
  bt <- data.frame(class="EO_metric_bootstrap",view=c("summary","audit"),route="stored",
    requirement="stored_result",stringsAsFactors=FALSE)
  out <- rbind(out,interp,bt)
  out$title <- mapply(eo_pub_title,out$class,out$view,MoreArgs=list(lang=lang),USE.NAMES=FALSE)
  rownames(out) <- NULL
  out
}

eo_pub_stored_catalog <- function() {
  x <- expand.grid(class=c("EO_rda","EO_dbrda","EO_cca"),view=c("fit_global","fit_sequential",
    "diagnostic_global","diagnostic_sequential","diagnostic_marginal","diagnostic_axes"),stringsAsFactors=FALSE)
  x <- rbind(x,data.frame(class=c("EO_cca","EO_varpart","EO_test"),
    view=c("fit_axes","fraction_tests","native_test"),stringsAsFactors=FALSE))
  x$route <- "stored"; x$requirement <- "stored_result"
  x
}

eo_pub_title <- function(cls,view,lang) {
  en <- c(eigenvalues="Eigenvalues and axis retention",species="Species results",contributions="Contributions and representation",
    stress="Stress by dimension",species_projection="Supplementary species projections",species_fit="Species fit quality",
    inertia="Inertia decomposition",constrained_axes="Constrained axes",vif="Collinearity diagnostics",inference="Consolidated inference",
    environment_associations="Environmental associations",environment_coefficients="Canonical coefficients",environment_biplot="Biplot scores",
    environment_centroids="Factor centroids",environment_sequential="Stored sequential effects",environment_marginal="Stored marginal effects",
    optima="Species optima and tolerances",terms="Selected nonlinear terms",accuracy_by_m="Internal accuracy by dimension",fractions="Variation fractions",
    steps="Selection steps",test="Dispersion test",joint="Location and dispersion tests",groups="Group summaries",sites="Site scores or observations",
    axes="Axis summary",curves="Response curves",tests="Stored tests",spectrum="Spectrum",basis="Spatial basis",combined="Combined models",
    moran="Descriptive Moran indices",environment="Environmental scores",traits="Trait scores",global="Global test",patterns="Association patterns",
    pairs="Group pairs",diagnostics="Model diagnostics",residuals="Residual diagnostics",observed="Observed response summaries",coefficients="Model coefficients",
    interpretation_metrics="Stored descriptive metrics",interpretation_tests="Consolidated reported tests",summary="Bootstrap estimates and intervals",audit="Bootstrap draw audit",
    fit_global="Original global test",fit_sequential="Original sequential tests",fit_axes="Original axis tests",diagnostic_global="Additional global test",
    diagnostic_sequential="Additional sequential tests",diagnostic_marginal="Additional marginal tests",diagnostic_axes="Additional axis tests",
    fraction_tests="Stored fraction tests",native_test="Native test table")
  pt <- c("Autovalores e reten\u00e7\u00e3o de eixos","Resultados das esp\u00e9cies","Contribui\u00e7\u00f5es e representa\u00e7\u00e3o","Estresse por dimens\u00e3o",
    "Proje\u00e7\u00f5es suplementares de esp\u00e9cies","Qualidade de ajuste das esp\u00e9cies","Decomposi\u00e7\u00e3o da in\u00e9rcia","Eixos restritos","Diagn\u00f3stico de colinearidade",
    "Infer\u00eancia consolidada","Associa\u00e7\u00f5es ambientais","Coeficientes can\u00f4nicos","Escores de biplot","Centroides dos fatores","Efeitos sequenciais armazenados",
    "Efeitos marginais armazenados","\u00d3timos e toler\u00e2ncias das esp\u00e9cies","Termos n\u00e3o lineares selecionados","Acur\u00e1cia interna por dimens\u00e3o","Fra\u00e7\u00f5es da varia\u00e7\u00e3o",
    "Etapas da sele\u00e7\u00e3o","Teste de dispers\u00e3o","Testes de localiza\u00e7\u00e3o e dispers\u00e3o","Resumos dos grupos","Escores ou observa\u00e7\u00f5es dos s\u00edtios","Resumo dos eixos",
    "Curvas de resposta","Testes armazenados","Espectro","Base espacial","Modelos combinados","\u00cdndices de Moran descritivos","Escores ambientais",
    "Escores de atributos","Teste global","Padr\u00f5es de associa\u00e7\u00e3o","Pares de grupos","Diagn\u00f3sticos do modelo","Diagn\u00f3stico dos res\u00edduos",
    "Resumos das respostas observadas","Coeficientes do modelo","M\u00e9tricas descritivas armazenadas","Testes informados consolidados",
    "Estimativas e intervalos bootstrap","Auditoria dos sorteios bootstrap","Teste global original","Testes sequenciais originais","Testes por eixo originais",
    "Teste global adicional","Testes sequenciais adicionais","Testes marginais adicionais","Testes por eixo adicionais","Testes das fra\u00e7\u00f5es armazenados","Tabela nativa do teste")
  names(pt) <- names(en)
  z <- if(lang=="pt") pt else en
  label <- if(view %in% names(z)) unname(z[view]) else view
  paste(sub("^EO_","",cls),label,sep=" | ")
}

eo_pub_stored <- function(object,view,args) {
  cls <- class(object)[1L]; cat <- eo_pub_stored_catalog()
  if (!any(cat$class==cls & cat$view==view)) stop("Stored view not supported for this class.",call.=FALSE)
  if(length(args)) stop("Stored views do not accept table_args.",call.=FALSE)
  field <- switch(view,fit_global="global_test",fit_sequential="terms_table",fit_axes="axis_tests",
    fraction_tests="tests",native_test="table",NULL)
  family <- switch(view,diagnostic_global="global",diagnostic_sequential="sequential_terms",
    diagnostic_marginal="marginal_terms",diagnostic_axes="axes",NULL)
  tab <- if(!is.null(field)) object[[field]] else object$constrained_diagnostics$tests[[family]]
  if(!is.data.frame(tab)) stop("Stored view unavailable; no tests were run by the table interface.",call.=FALSE)
  list(data=tab,metadata=list(origin=if(is.null(field)) "additional_diagnostics" else "original_fit",
    field=if(is.null(field)) family else field,adjustment=if(is.null(field)) object$constrained_diagnostics$adjust else NULL,
    permutation_mode=object$permutation_mode,requested=object$nperm_requested,by=object$by))
}

eo_pub_profile_notes <- function(cls,view,lang) {
  tr <- function(en,pt) if(lang=="pt") pt else en
  out <- eo_interpret_notes(cls,lang)
  if(view %in% c("eigenvalues","constrained_axes")) out <- c(out,tr(
    "Retention criteria are descriptive; missing flags indicate unavailable criteria. Check the inertia denominator.",
    "Crit\u00e9rios de reten\u00e7\u00e3o s\u00e3o descritivos; indicadores ausentes significam crit\u00e9rios indispon\u00edveis. Confira o denominador da in\u00e9rcia."))
  if(cls=="EO_dca" && view=="eigenvalues") out <- c(out,tr("Percentages use additive eigenvalues, not legacy decorana values; the truncated spectrum has no retention criteria.","Percentuais usam autovalores aditivos, n\u00e3o valores hist\u00f3ricos de decorana; o espectro truncado n\u00e3o recebe crit\u00e9rios de reten\u00e7\u00e3o."))
  if(view=="species" && cls %in% c("EO_ca","EO_dca","EO_rda","EO_cca","EO_cca_nonlinear")) out <- c(out,tr("Legacy ctr and cos2 fields retain their original score-based definitions; use contributions for the explicit geometric contract.","Campos hist\u00f3ricos ctr e cos2 mant\u00eam suas defini\u00e7\u00f5es originais baseadas nos escores; use contributions para o contrato geom\u00e9trico expl\u00edcito."))
  if(view=="contributions") out <- c(out,tr("Contribution denominators and reference basis are unchanged; consult metric metadata for intrinsic versus descriptive geometry.","Denominadores das contribui\u00e7\u00f5es e base de refer\u00eancia permanecem inalterados; consulte metadados para distinguir geometria intr\u00ednseca e descritiva."))
  if(view %in% c("species_projection","species_fit")) out <- c(out,tr("Supplementary coordinates and regression R\u00b2 are descriptive, not intrinsic inertia or external prediction.","Coordenadas suplementares e R\u00b2 de regress\u00e3o s\u00e3o descritivos, n\u00e3o in\u00e9rcia intr\u00ednseca ou previs\u00e3o externa."))
  if(grepl("sequential",view,fixed=TRUE)) out <- c(out,tr("Sequential effects depend on term order.","Efeitos sequenciais dependem da ordem dos termos."))
  if(grepl("marginal",view,fixed=TRUE)) out <- c(out,tr("Marginal tests condition on other terms; their fractions need not sum to the global fraction.","Testes marginais condicionam aos demais termos; suas fra\u00e7\u00f5es n\u00e3o precisam somar a fra\u00e7\u00e3o global."))
  if(view %in% c("fit_axes","diagnostic_axes")) out <- c(out,tr("Axis tests condition on preceding axes; missing tests are not nonsignificant results.","Testes por eixo condicionam aos eixos anteriores; testes ausentes n\u00e3o s\u00e3o resultados n\u00e3o significativos."))
  if(view=="fraction_tests") out <- c(tr("Historical table reproduced verbatim: nperm is requested, not verified; stored MCSE is not certified and must not be used as verified precision.","Tabela hist\u00f3rica reproduzida literalmente: nperm \u00e9 solicitado, n\u00e3o verificado; EP armazenado n\u00e3o \u00e9 certificado e n\u00e3o deve ser usado como precis\u00e3o verificada."))
  if(cls=="EO_test" && view=="native_test") out <- c(out,tr("Native table may omit per-row Monte Carlo counts; consult interpretation_tests. No global test is inferred from term rows.","Tabela nativa pode omitir contagens Monte Carlo por linha; consulte interpretation_tests. Nenhum teste global \u00e9 inferido das linhas de termos."))
  if(view=="summary" && cls=="EO_metric_bootstrap") out <- c(out,tr("Percentile intervals and Top N frequencies are conditional on their separate valid-draw denominators.","Intervalos percentis e frequ\u00eancias Top N s\u00e3o condicionais aos respectivos denominadores de sorteios v\u00e1lidos."))
  out
}

eo_pub_profile_schema <- function(schema,source,lang) {
  cls <- source$class[1L]; view <- source$view
  set <- function(k,en,pt,unit="",role="numeric") {
    i <- match(k,schema$key); ok <- !is.na(i)
    schema$header[i[ok]] <<- rep_len(if(lang=="pt") pt else en,length(k))[ok]
    schema$unit[i[ok]] <<- rep_len(unit,length(k))[ok]; schema$role[i[ok]] <<- role
  }
  if(identical(view,"supplied_data_frame")) return(schema)
  set(c("F","statistic","sumsq","SumOfSqs","ChiSquare","Variance","inertia","vif"),
      c("F","Statistic","Inertia or sum of squares","Sum of squares","Chi-square","Variance","Inertia","VIF"),
      c("F","Estat\u00edstica","In\u00e9rcia ou soma de quadrados","Soma de quadrados","Qui-quadrado","Vari\u00e2ncia","In\u00e9rcia","VIF"))
  set(c("retained_broken_stick","retained_kaiser_guttman","retained","testable","interval_available","rank_threshold_met"),
      c("Broken-stick retention","Kaiser-Guttman retention","Retained","Testable","Interval available","Ranking threshold met"),
      c("Reten\u00e7\u00e3o broken-stick","Reten\u00e7\u00e3o Kaiser-Guttman","Retido","Test\u00e1vel","Intervalo dispon\u00edvel","Limiar do ranking atingido"),role="indicator")
  set(c("R.squared","Adj.R.squared","share_constrained"),c("R\u00b2","Adjusted R\u00b2","Constrained share"),c("R\u00b2","R\u00b2 ajustado","Parcela restrita"),c("proportion","proportion","signed_share"))
  set(c("n_requested","n_generated","B_model2","B_model4","draw","n_rows","rank"),
      c("Requested draws","Generated draws","Model 2 draws","Model 4 draws","Draw","Rows","Rank"),
      c("Sorteios solicitados","Sorteios gerados","Sorteios modelo 2","Sorteios modelo 4","Sorteio","Linhas","Posi\u00e7\u00e3o"),"count","count")
  if(cls=="EO_nmds" && view=="stress") set(c("stress_min","stress_median","stress_max"),c("Minimum stress","Median stress","Maximum stress"),c("Estresse m\u00ednimo","Estresse mediano","Estresse m\u00e1ximo"))
  if(cls=="EO_cap" && view=="accuracy_by_m") {
    set("m","PCoA dimensions","Dimens\u00f5es PCoA","count","count")
    set("accuracy","Internal accuracy","Acur\u00e1cia interna","proportion")
    set("percent","Internal accuracy (%)","Acur\u00e1cia interna (%)","%")
  }
  if(cls=="EO_simper") set(c("percent","cumulative_percent"),c("Contribution (%)","Cumulative contribution (%)"),c("Contribui\u00e7\u00e3o (%)","Contribui\u00e7\u00e3o acumulada (%)"),"%")
  if(cls=="EO_indicator") set(c("specificity","fidelity","indval","sqrt_indval"),c("Specificity","Fidelity","IndVal","Square root IndVal"),c("Especificidade","Fidelidade","IndVal","Raiz de IndVal"),"proportion")
  if(cls %in% c("EO_dbmem","EO_spatial_rda")) set(c("moran_I","observed_I","environment_residual_I","joint_residual_I"),c("Moran I","Observed Moran I","Environmental residual Moran I","Joint residual Moran I"),c("I de Moran","I de Moran observado","I de Moran residual ambiental","I de Moran residual conjunto"))
  if(cls=="EO_prc") set("squared_weight_pct","Squared weight (%)","Peso quadr\u00e1tico (%)","%")
  if(view=="fraction_tests") {
    set("nperm","Requested permutations (historical)","Permuta\u00e7\u00f5es solicitadas (hist\u00f3rico)","count","count")
    set("mc_se","Unverified historical MCSE","EP Monte Carlo hist\u00f3rico n\u00e3o verificado","proportion","mcse")
  }
  if(view=="species" && cls %in% c("EO_ca","EO_dca","EO_rda","EO_cca","EO_cca_nonlinear"))
    set("ctr","Legacy relative contribution","Contribui\u00e7\u00e3o relativa hist\u00f3rica","proportion")
  schema
}
