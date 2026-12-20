# Read stored results only. Keep native tables and the scientific estimand.
eo_complementary_detail <- function(object, method, lang, fmt) {
  tr <- function(en, pt) if (lang == "pt") pt else en
  out <- list(); text <- cautions <- character()
  num <- function(x) if (is.numeric(x) && length(x) == 1L && is.finite(x)) as.numeric(x) else NA_real_
  rng <- function(x) {
    if (!is.numeric(x)) return(c(NA_real_, NA_real_))
    x <- x[is.finite(x)]; if (length(x)) range(x) else c(NA_real_, NA_real_)
  }
  show_range <- function(x) paste(vapply(rng(x), fmt, character(1)), collapse = " / ")
  count <- function(x) if (is.data.frame(x)) nrow(x) else NA_integer_
  if (method == "EO_prc") {
    out <- list(axes = object$axes, inertia = object$inertia, curves = object$curves,
      species = object$species, unit_counts = object$unit_counts, reference = object$reference,
      transform = object$transform, axis = object$axis, test_errors = object$test_errors)
    a <- object$axes; j <- match(object$axis, a$axis)
    if (length(j) == 1L && !is.na(j)) text <- c(text,
      paste0(tr("Displayed PRC axis share of constrained / total inertia: ", "Fra\u00e7\u00e3o do eixo PRC exibido na in\u00e9rcia restrita / total: "), fmt(num(a$pct_constrained[j])), "% / ", fmt(num(a$pct_total[j])), "%."))
    text <- c(text, paste(tr("Coefficient range relative to reference:", "Intervalo dos coeficientes em rela\u00e7\u00e3o \u00e0 refer\u00eancia:"), show_range(object$curves$coefficient)),
      tr("The curve multiplied by the signed species weight approximates the contrast on the transformed scale. Joint sign reversal does not alter that product.", "O produto da curva pelo peso assinado da esp\u00e9cie aproxima o contraste na escala transformada. A invers\u00e3o simult\u00e2nea dos sinais n\u00e3o altera esse produto."))
    cautions <- c(cautions, tr("The global test includes treatment and time interaction; the first-axis test is not a test of interaction alone. Blocks restrict permutations but are not fitted covariates. The two hypotheses are not multiplicity-adjusted.", "O teste global inclui tratamento e intera\u00e7\u00e3o com tempo; o teste do primeiro eixo n\u00e3o testa somente a intera\u00e7\u00e3o. Blocos restringem permuta\u00e7\u00f5es, mas n\u00e3o s\u00e3o covari\u00e1veis ajustadas. N\u00e3o h\u00e1 ajuste de multiplicidade entre essas hip\u00f3teses."))
    if (length(object$test_errors)) cautions <- c(cautions, tr("Engine test failures are stored in complementary$test_errors.", "Falhas dos testes do motor est\u00e3o em complementary$test_errors."))
  }
  if (method == "EO_dbmem") {
    s <- object$spectrum
    out <- list(spectrum = s, threshold = object$threshold, minimum_threshold = object$minimum_threshold,
      units = object$units, autocor = object$autocor, moran_range = rng(s$moran_I),
      near_tied = if (is.logical(s$near_tie)) sum(s$near_tie, na.rm = TRUE) else NA_integer_)
    text <- c(text, paste(tr("Descriptive Moran I range:", "Intervalo descritivo do I de Moran:"), show_range(s$moran_I)),
      paste(tr("Eigenfunctions flagged for near ties:", "Autovetores sinalizados por quase empates:"), fmt(out$near_tied)))
    cautions <- c(cautions, tr("No spatial predictor selection or significance test is performed. The threshold and weight matrix define the spatial geometry; near-tied axes should be interpreted as a subspace.", "N\u00e3o h\u00e1 sele\u00e7\u00e3o de preditores espaciais nem teste de signific\u00e2ncia. O limiar e a matriz de pesos definem a geometria espacial; eixos quase empatados devem ser interpretados como subespa\u00e7o."))
  }
  if (method == "EO_spatial_rda") {
    m <- object$moran; f <- object$fractions
    ok <- is.finite(m$environment_residual_I) & is.finite(m$joint_residual_I)
    out <- list(fractions = f, combined = object$combined, moran = m, selected = object$selected,
      residual_df = object$residual_df, transform = object$transform,
      comparable_species = sum(ok), reduced_absolute_I = sum(abs(m$joint_residual_I[ok]) < abs(m$environment_residual_I[ok])),
      negative_fractions = sum(is.finite(f$adj_r_squared) & f$adj_r_squared < 0))
    text <- c(text, paste(tr("Selected MEM predictors:", "Preditores MEM selecionados:"), paste(object$selected, collapse = ", ")),
      paste(tr("Species with reduced absolute residual Moran I (joint vs environment only):", "Esp\u00e9cies com redu\u00e7\u00e3o do I de Moran residual absoluto (conjunto versus somente ambiente):"), out$reduced_absolute_I, "/", out$comparable_species),
      paste(tr("Residual degrees of freedom:", "Graus de liberdade residuais:"), fmt(num(object$residual_df))))
    cautions <- c(cautions, tr("This comparison is descriptive, not a test of independence. Shared and negative adjusted fractions do not identify causal mechanisms. No spatially valid inference is certified.", "A compara\u00e7\u00e3o \u00e9 descritiva, n\u00e3o teste de independ\u00eancia. Fra\u00e7\u00f5es ajustadas compartilhadas e negativas n\u00e3o identificam mecanismos causais. N\u00e3o h\u00e1 certifica\u00e7\u00e3o de infer\u00eancia espacial v\u00e1lida."))
  }
  if (method == "EO_rlq") {
    a <- object$axes
    out <- list(axes = a, sites = object$sites, species = object$species, environment = object$environment, traits = object$traits)
    retained <- a$retained %in% TRUE
    pct <- if (any(retained) && all(is.finite(a$pct_coinertia[retained]))) sum(a$pct_coinertia[retained]) else NA_real_
    text <- c(text, paste0(tr("Co-inertia share of retained axes: ", "Fra\u00e7\u00e3o da coin\u00e9rcia dos eixos retidos: "), fmt(pct), "%."))
    cautions <- c(cautions, tr("Weighted score panels have distinct scales; an axis share is not variance explained in abundance, and a score is not a fourth-corner test.", "Pain\u00e9is ponderados t\u00eam escalas distintas; fra\u00e7\u00e3o do eixo n\u00e3o \u00e9 vari\u00e2ncia explicada da abund\u00e2ncia, e escore n\u00e3o \u00e9 teste de quarto canto."))
  }
  if (method == "EO_fourthcorner") {
    a <- object$tests
    out <- list(pairs = a, global = object$global, modeltype = object$modeltype, rationale = object$rationale,
      adjustment = unique(a$adjustment), n_pairs = count(a))
    text <- c(text, paste(tr("Environment-trait pair family size:", "Tamanho da fam\u00edlia de pares ambiente e atributo:"), fmt(out$n_pairs)),
      paste(tr("Multiplicity method:", "M\u00e9todo de multiplicidade:"), paste(out$adjustment, collapse = ", ")))
    cautions <- c(cautions, tr("Model 6 requires evidence against both component nulls; pair statistics are nonnegative and cannot indicate a positive or negative association. The global co-inertia test is a separate family. Combined MCSE is an approximation, not a standard error of adjusted p-values.", "O modelo 6 exige evid\u00eancia contra ambos os nulos componentes; estat\u00edsticas n\u00e3o negativas dos pares n\u00e3o indicam associa\u00e7\u00e3o positiva ou negativa. O teste global de coin\u00e9rcia constitui fam\u00edlia separada. O EP combinado \u00e9 aproximado, n\u00e3o erro padr\u00e3o de valores-P ajustados."))
  }
  if (method == "EO_indicator") {
    a <- object$table
    out <- list(species = a, patterns = object$patterns, index = object$func, max_order = object$max_order,
      adjustment = object$adjust, family_size = object$family_size)
    text <- c(text, paste(tr("IndVal range on original product scale:", "Intervalo do IndVal na escala original do produto:"), show_range(a$indval)),
      paste(tr("Specificity A range:", "Intervalo da especificidade A:"), show_range(a$specificity)),
      paste(tr("Fidelity B range:", "Intervalo da fidelidade B:"), show_range(a$fidelity)))
    cautions <- c(cautions, tr("The best combination is searched per species; adjustment is across species, not across every candidate combination. High specificity alone or high fidelity alone does not establish high IndVal.", "A melhor combina\u00e7\u00e3o \u00e9 buscada por esp\u00e9cie; o ajuste \u00e9 entre esp\u00e9cies, n\u00e3o entre todas as combina\u00e7\u00f5es candidatas. Alta especificidade ou alta fidelidade isolada n\u00e3o estabelece IndVal elevado."))
  }
  if (method == "EO_simper") {
    out <- list(species = object$table, pairs = object$pairs, adjustment = object$adjust, family_size = object$family_size)
    text <- c(text, paste(tr("Between-group mean Bray-Curtis dissimilarity range:", "Intervalo da dissimilaridade m\u00e9dia de Bray-Curtis entre grupos:"), show_range(object$pairs$overall)))
    cautions <- c(cautions, tr("Percentages are relative to each pair's overall dissimilarity; zero overall dissimilarity has no defined percentage. Optional tests concern contributions, not species-specific mean differences. Multiplicity spans all pair-species rows.", "Percentuais s\u00e3o relativos \u00e0 dissimilaridade total de cada par; dissimilaridade total zero n\u00e3o possui percentual definido. Testes opcionais avaliam contribui\u00e7\u00f5es, n\u00e3o diferen\u00e7as de m\u00e9dias por esp\u00e9cie. A multiplicidade abrange todas as linhas par e esp\u00e9cie."))
  }
  if (method %in% c("EO_gllvm", "EO_mvabund")) {
    d <- object$diagnostics
    out <- list(diagnostics = d, family = object$family, observed = object$observed,
      residuals = object$residuals, warnings = object$warnings, rationale = object$rationale)
    text <- c(text, paste(tr("Response family:", "Fam\u00edlia da resposta:"), object$family),
      paste(tr("Nonfinite residuals:", "Res\u00edduos n\u00e3o finitos:"), fmt(num(d$nonfinite_residuals))),
      paste(tr("Recorded warnings:", "Advert\u00eancias registradas:"), fmt(num(d$warnings))))
    cautions <- c(cautions, tr("Observed variance-to-mean ratios are descriptive, not conditional dispersion tests. Inspect residual diagnostics and sampling effort; no causal claim follows from residual association.", "Raz\u00f5es observadas entre vari\u00e2ncia e m\u00e9dia s\u00e3o descritivas, n\u00e3o testes de dispers\u00e3o condicional. Examine res\u00edduos e esfor\u00e7o amostral; associa\u00e7\u00e3o residual n\u00e3o implica causalidade."))
    if (method == "EO_gllvm") {
      out$site_scores <- object$site_scores; out$species_scores <- object$species_scores
      out$initializations <- object$engine_seed; out$method <- object$method
      text <- c(text, paste(tr("Latent dimensions:", "Dimens\u00f5es latentes:"), fmt(num(object$k))),
        paste(tr("Maximum absolute gradient:", "Gradiente absoluto m\u00e1ximo:"), fmt(num(d$max_abs_gradient))))
      cautions <- c(cautions, tr("An engine convergence flag is not sufficient to establish a well-identified optimum. Hessian certification and latent-axis uncertainty are not provided; signs and rotations may differ across fits.", "O indicador de converg\u00eancia do motor n\u00e3o basta para estabelecer um \u00f3timo identific\u00e1vel. N\u00e3o h\u00e1 certifica\u00e7\u00e3o da Hessiana nem incerteza dos eixos latentes; sinais e rota\u00e7\u00f5es podem variar entre ajustes."))
    } else {
      out$coefficients <- object$coefficients; out$species <- object$species; out$global <- object$tests; out$adjustment <- object$adjust
      text <- c(text, paste(tr("PIT-trap draws requested / reported completed:", "R\u00e9plicas PIT-trap solicitadas / informadas como conclu\u00eddas:"), fmt(num(d$B_requested)), "/", fmt(num(d$B_completed))),
        if (isTRUE(d$resampling_complete[1L])) tr("Engine resampling completeness checks passed.", "Verifica\u00e7\u00f5es de completude da reamostragem do motor satisfeitas.") else tr("Resampling completeness not established or inference not requested.", "Completude da reamostragem n\u00e3o estabelecida ou infer\u00eancia n\u00e3o solicitada."))
      cautions <- c(cautions, tr("The global nested comparison concerns all predictors versus intercept only; it is not a test for every term. Species convergence is not certified and no ordination is produced.", "A compara\u00e7\u00e3o global aninhada avalia todos os preditores versus apenas intercepto; n\u00e3o \u00e9 teste de cada termo. A converg\u00eancia por esp\u00e9cie n\u00e3o \u00e9 certificada e n\u00e3o h\u00e1 ordena\u00e7\u00e3o."))
    }
  }
  list(complementary = out, text = text, cautions = cautions)
}
