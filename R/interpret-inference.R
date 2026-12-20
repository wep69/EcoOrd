# Read fitted objects only; never perform inference or select a model here.
eo_inference_detail <- function(object, method, lang, fmt, alpha, tests) {
  tr <- function(en, pt) if (lang == "pt") pt else en
  num <- function(x) if (is.numeric(x) && length(x) == 1L && is.finite(x)) as.numeric(x) else NA_real_
  show <- function(x) fmt(num(x))
  text <- cautions <- character(); out <- list()
  if (!method %in% c("EO_cap", "EO_cca_nonlinear", "EO_cca_compare", "EO_test",
      "EO_permdisp", "EO_permanova_diagnostic", "EO_envfit", "EO_forward_sel"))
    return(list(inference = NULL, text = text, cautions = cautions))
  if (method == "EO_cap") {
    r <- object$canonical_correlations
    if (is.numeric(r)) out$axes <- data.frame(axis=seq_along(r), correlation=r,
      squared_correlation=r^2, trace_share=if (all(is.finite(r)) && sum(r^2)>0) r^2/sum(r^2) else rep(NA_real_,length(r)))
    out$dimension_profile <- object$accuracy_by_m
    out$dimension_selection <- object$dimension_selection
    out$confusion <- object$confusion
    out$per_class_accuracy_pct <- object$per_class_accuracy
    out$permutation_diagnostics <- object$tests
    out$parametric_pillai_p <- num(object$manova_pillai_p)
    text <- c(text, paste0(tr("CAP trace (sum of squared canonical correlations): ", "Tra\u00e7o CAP (soma das correla\u00e7\u00f5es can\u00f4nicas ao quadrado): "), show(object$trace_statistic)),
      paste0(tr("Positive PCoA spectrum retained (%): ", "Espectro positivo da PCoA retido (%): "),show(object$variance_explained_m)),
      if (identical(object$dimension_selection,"fixed")) tr("Dimension fixed by the user.", "Dimens\u00e3o fixada pelo usu\u00e1rio.") else if (identical(object$dimension_selection,"loo_selected")) tr("Dimension selected by internal LOO accuracy and reselected under permutation.", "Dimens\u00e3o selecionada pela acur\u00e1cia LOO interna e novamente selecionada sob permuta\u00e7\u00e3o.") else tr("Dimension selection provenance unavailable.", "Proced\u00eancia da sele\u00e7\u00e3o dimensional indispon\u00edvel."))
    cautions <- c(cautions, tr("Squared canonical correlations describe group association, not percentages of community inertia. Inspect class-specific accuracy and dimension profile; internal accuracy can be optimistic, especially after tuning.", "Correla\u00e7\u00f5es can\u00f4nicas ao quadrado descrevem associa\u00e7\u00e3o com grupos, n\u00e3o percentuais de in\u00e9rcia comunit\u00e1ria. Examine acur\u00e1cia por classe e perfil dimensional; a acur\u00e1cia interna pode ser otimista, sobretudo ap\u00f3s sele\u00e7\u00e3o."))
    if (is.finite(out$parametric_pillai_p)) cautions <- c(cautions,tr("The supplementary parametric Pillai p-value is separate from permutation inference and requires its own assumptions.","O valor-P param\u00e9trico suplementar de Pillai \u00e9 separado da infer\u00eancia por permuta\u00e7\u00e3o e exige pressupostos pr\u00f3prios."))
  }
  if (method %in% c("EO_cca_nonlinear", "EO_cca_compare")) {
    compare <- method == "EO_cca_compare"
    t <- if (compare) object else object$perm_test
    fit <- if (compare) object$ncca else object
    total <- num(if (compare) object$var_total else object$tot_variance)
    nl <- num(if (compare) object$var_ncca else object$var_explained)
    lin <- if (compare) num(object$var_lcca) else NA_real_
    frac <- function(v) if (is.finite(total) && total>0) v/total else rep(NA_real_,length(v))
    out$fit <- data.frame(model=c("linear","nonlinear"), fitted=c(lin,nl), share_total=frac(c(lin,nl)))
    if (!compare) out$fit <- out$fit[2L,,drop=FALSE]
    out$increment_share_total <- frac(nl-lin)
    out$selected_terms <- fit$selected_terms
    out$lambda <- fit$lambda_used
    out$permutation <- list(mode=t$mode, statistic=num(t$F), requested=num(t$nperm_requested),
      generated=num(t$nperm_done), valid=num(t$nperm_valid), failed=num(t$nperm_failed), legacy_frequency=num(t$legacy_frequency))
    text <- c(text,paste0(tr("Nonlinear fitted share of total (%): ","Fra\u00e7\u00e3o ajustada n\u00e3o linear do total (%): "),show(100*frac(nl))))
    if (compare) text <- c(text,paste0(tr("Nonlinear minus linear fit (percentage points of total): ","Diferen\u00e7a do ajuste n\u00e3o linear e linear (pontos percentuais do total): "),show(100*out$increment_share_total)))
    if (identical(t$mode,"legacy") || identical(fit$permutation_mode,"legacy")) cautions <- c(cautions,tr("Historical frequency is not a calibrated p-value.","A frequ\u00eancia hist\u00f3rica n\u00e3o \u00e9 um valor-P calibrado."))
    if (isTRUE(out$permutation$failed>0)) cautions <- c(cautions,tr("Failed null refits: inference withheld by the corrected engine.","Reajustes nulos com falhas: infer\u00eancia suspensa pelo motor corrigido."))
    cautions <- c(cautions,tr("Screening, LASSO and interaction selection are data dependent. In-sample improvement is not predictive improvement. Global exchangeability is not a conditional null of linearity; independent validation is needed.","Triagem, LASSO e sele\u00e7\u00e3o de intera\u00e7\u00f5es dependem dos dados. Melhora do ajuste interno n\u00e3o \u00e9 melhora preditiva. Permutabilidade global n\u00e3o \u00e9 hip\u00f3tese nula condicional de linearidade; \u00e9 necess\u00e1ria valida\u00e7\u00e3o independente."))
  }
  if (method %in% c("EO_test","EO_permdisp","EO_permanova_diagnostic")) {
    kind <- object$test
    out$test <- kind
    out$statistic <- object$statistic
    out$native_table <- object$table
    out$permutation_mode <- object$permutation_mode
    out$by <- object$by
    if (identical(kind,"permanova")) {
      text <- c(text,tr("PERMANOVA evaluates distance-based pseudo-F; R\u00b2 is a share of total sums of squares, not predictive accuracy.","A PERMANOVA avalia o pseudo-F baseado em dist\u00e2ncias; R\u00b2 \u00e9 fra\u00e7\u00e3o da soma de quadrados total, n\u00e3o acur\u00e1cia preditiva."))
      if (identical(object$by,"margin")) cautions <- c(cautions,tr("Marginal R\u00b2 terms need not sum to one.","Os R\u00b2 marginais n\u00e3o precisam somar um."))
      if (identical(object$by,"terms") || identical(object$by,"onedf")) cautions <- c(cautions,tr("Sequential effects depend on term order.","Efeitos sequenciais dependem da ordem dos termos."))
      if (is.null(object$by) && is.data.frame(object$table) && !"Model" %in% rownames(object$table)) cautions <- c(cautions,tr("Term test type unavailable in this object; check the original call.","Tipo de teste por termo indispon\u00edvel neste objeto; confira a chamada original."))
    }
    if (identical(kind,"anosim")) text <- c(text,tr("ANOSIM R contrasts between-group and within-group dissimilarity ranks. Positive values indicate greater between-group ranks; negative values reverse that pattern. It is not R\u00b2 and can respond to dispersion.","O R do ANOSIM contrasta postos de dissimilaridade entre e dentro dos grupos. Valores positivos indicam postos maiores entre grupos; negativos invertem esse padr\u00e3o. N\u00e3o \u00e9 R\u00b2 e pode responder \u00e0 dispers\u00e3o."))
    if (isTRUE(kind %in% c("mantel","mantel_partial"))) {
      out$correlation_method <- object$fit$method
      text <- c(text,tr("Mantel compares dissimilarity matrices; its usual vegan test is upper-tailed. Pairwise distances are not independent replicates.","Mantel compara matrizes de dissimilaridade; o teste usual do vegan \u00e9 unilateral superior. Dist\u00e2ncias entre pares n\u00e3o s\u00e3o r\u00e9plicas independentes."))
      if (kind=="mantel_partial") cautions <- c(cautions,tr("Partial Mantel does not guarantee control of spatial autocorrelation or confounding.","Mantel parcial n\u00e3o garante controle da autocorrela\u00e7\u00e3o espacial ou de confundimento."))
    }
    disp <- if (method=="EO_permanova_diagnostic") object$dispersion else if (method=="EO_permdisp") object else NULL
    if (!is.null(disp)) {
      out$dispersion <- list(groups=disp$groups, centre=disp$type, bias_adjust=disp$bias.adjust,
        negative_eigenvalues=disp$negative_eigenvalues, degenerate=disp$degenerate, engine_warnings=disp$engine_warnings)
      text <- c(text,tr("PERMDISP compares distances to estimated group centres, not group centroid separation.","PERMDISP compara dist\u00e2ncias aos centros estimados dos grupos, n\u00e3o a separa\u00e7\u00e3o entre centroides."))
      if (isTRUE(disp$degenerate)) cautions <- c(cautions,tr("Degenerate dispersion residuals; inference unavailable.","Res\u00edduos de dispers\u00e3o degenerados; infer\u00eancia indispon\u00edvel."))
    }
    if (method=="EO_permanova_diagnostic") {
      p <- num(object$p_value); q <- num(disp$p_value)
      state <- if (!is.finite(p)||!is.finite(q)||p<=0||q<=0||p>1||q>1) "unavailable" else paste0(if(p<=alpha) "detected" else "not_detected", "_", if(q<=alpha) "detected" else "not_detected")
      out$joint_state <- state
      text <- c(text,switch(state,
        detected_detected=tr("Both tests detect differences; location and dispersion cannot be separated by these results alone.","Ambos os testes detectam diferen\u00e7as; localiza\u00e7\u00e3o e dispers\u00e3o n\u00e3o podem ser separadas apenas por esses resultados."),
        detected_not_detected=tr("PERMANOVA detects differences; dispersion differences were not detected, not proven absent.","PERMANOVA detecta diferen\u00e7as; diferen\u00e7as de dispers\u00e3o n\u00e3o foram detectadas, nem demonstradas ausentes."),
        not_detected_detected=tr("Dispersion differences detected; PERMANOVA did not detect differences.","Diferen\u00e7as de dispers\u00e3o detectadas; PERMANOVA n\u00e3o detectou diferen\u00e7as."),
        not_detected_not_detected=tr("Neither test detects differences; no equivalence established.","Nenhum teste detecta diferen\u00e7as; equival\u00eancia n\u00e3o demonstrada."),
        tr("Joint reading unavailable; inspect both tests separately.","Leitura conjunta indispon\u00edvel; examine os dois testes separadamente.")))
    }
  }
  if (method=="EO_envfit") {
    out$choices <- object$choices; out$adjustment <- object$p.adjust.method
    out$vectors <- object$vectors; out$factors <- object$factors; out$centroids <- object$centroids
    text <- c(text,tr("Vector R\u00b2 describes squared association with the selected ordination configuration; factor R\u00b2 describes separation of fitted group centroids relative to total variation in that configuration. Neither is a causal or marginal model effect.","O R\u00b2 de vetores descreve a associa\u00e7\u00e3o quadr\u00e1tica com a configura\u00e7\u00e3o selecionada; o R\u00b2 de fatores descreve a separa\u00e7\u00e3o dos centroides ajustados em rela\u00e7\u00e3o \u00e0 varia\u00e7\u00e3o total nessa configura\u00e7\u00e3o. Nenhum constitui efeito causal ou marginal de modelo."))
    cautions <- c(cautions,tr("Arrow lengths depend on scaling and plotting multipliers. Generated permutation counts are not verified per variable.","Comprimentos das setas dependem da escala e dos multiplicadores gr\u00e1ficos. Contagens de permuta\u00e7\u00f5es geradas n\u00e3o s\u00e3o verificadas por vari\u00e1vel."))
  }
  if (method=="EO_forward_sel") {
    out$steps <- object$steps; out$stop_reason <- object$stop_reason; out$selected <- object$selected
    out$global_adjusted_r2 <- num(object$global_r2adj)
    text <- c(text,tr("Selected step p-values are conditional on the candidate search, not confirmatory adjusted tests.","Os valores-P das etapas selecionadas dependem da busca de candidatos, n\u00e3o s\u00e3o testes confirmat\u00f3rios ajustados."))
  }
  plan <- object$permutation_plan
  if (is.null(plan) && method=="EO_cca_nonlinear" && inherits(object$nperm,"EO_permutation_plan")) plan <- object$nperm
  if (inherits(plan,"EO_permutation_plan")) {
    out$design <- list(declared=plan$design$design, n_sites=plan$design$n_sites,
      n_units=plan$design$n_units, repeated_units=plan$design$repeated_units, rationale=plan$rationale,
      requested=plan$n_requested, generated=plan$n_generated, mode=plan$mode)
    if (isTRUE(plan$design$repeated_units)) cautions <- c(cautions,tr("Repeated unit IDs: confirm the experimental unit and avoid row-wise pseudoreplication.","IDs de unidades repetidos: confirme a unidade experimental e evite pseudorrepeti\u00e7\u00e3o por linha."))
  } else out$design <- list(declared="unavailable")
  cautions <- c(cautions,tr("Stored permutation restrictions do not certify exchangeability; check the randomization unit, temporal/spatial dependence and null hypothesis.","Restri\u00e7\u00f5es de permuta\u00e7\u00e3o armazenadas n\u00e3o certificam permutabilidade; confira unidade de casualiza\u00e7\u00e3o, depend\u00eancia temporal/espacial e hip\u00f3tese nula."))
  # A one-MCSE proximity flag is descriptive, not a confidence interval or decision rule.
  out$mc_near_threshold <- with(tests, is.finite(p_raw) & is.finite(mc_se) & mc_se>0 & abs(p_raw-alpha)<=mc_se + 8*.Machine$double.eps)
  if (any(out$mc_near_threshold)) cautions <- c(cautions,tr("At least one raw p-value is within one reported MCSE of alpha; inspect computational precision. This is not a confidence interval or a selection rule.","Pelo menos um valor-P bruto est\u00e1 a at\u00e9 um EP Monte Carlo informado de alfa; examine a precis\u00e3o computacional. Isso n\u00e3o \u00e9 intervalo de confian\u00e7a nem regra de sele\u00e7\u00e3o."))
  list(inference=out,text=text,cautions=cautions)
}
