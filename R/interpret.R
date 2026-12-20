#' Bilingual scientific interpretation of fitted results
#'
#' Summarize stored results without refitting, performing tests, selecting axes
#' or changing the fitted object. Numerical values retain their original scale.
#' The interpretation separates descriptive metrics, raw and adjusted p-values,
#' Monte Carlo error and method-specific limitations.
#' @param object A fitted EcoOrd object (see `EO_capabilities()`), or an
#'   EO_test, EO_envfit or EO_cca_compare object.
#' @param lang Language, `"pt"` or `"en"`. Defaults to the stored language,
#'   when available, otherwise English.
#' @param alpha Reference threshold for interpreting reported p-values, not
#'   a new test or selection rule.
#' @param digits Significant digits for narrative display (2 to 10).
#' @param max_rows Maximum number of metrics and tests printed in each
#'   narrative section. All rows remain in the returned data frames.
#' @return An EO_interpretation list with method, language, alpha, metrics,
#'   tests, ordination, inference and complementary (method-specific diagnostics), cautions and text. `n_resamples` is not necessarily an effective
#'   count: see `count_basis`. `mc_se` refers to raw p-values only.
#' @examples
#' data(dune, package = "vegan")
#' fit <- EO_ca(dune)
#' result <- EO_interpret(fit, lang = "pt")
#' result$text
#' @export
EO_interpret <- function(object, lang = NULL, alpha = 0.05, digits = 4L,
                         max_rows = 10L) {
  if (!is.list(object)) stop("A fitted EcoOrd object is required.", call. = FALSE)
  if (is.null(lang)) lang <- if (is.null(object$lang)) "en" else object$lang
  lang <- match.arg(lang, c("en", "pt"))
  if (!is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) || alpha <= 0 || alpha >= 1)
    stop("alpha must be between 0 and 1.", call. = FALSE)
  if (!is.numeric(digits) || length(digits) != 1L || !is.finite(digits) ||
      digits != floor(digits) || digits < 2 || digits > 10)
    stop("digits must be an integer between 2 and 10.", call. = FALSE)
  if (!is.numeric(max_rows) || length(max_rows) != 1L || !is.finite(max_rows) ||
      max_rows != floor(max_rows) || max_rows < 1)
    stop("max_rows must be a positive integer.", call. = FALSE)
  tr <- function(en, pt) if (lang == "pt") pt else en
  method <- class(object)[1L]
  notes <- eo_interpret_notes(method, lang)
  if (is.null(notes)) stop("No interpretation contract for ", method, ".", call. = FALSE)
  metrics <- data.frame(metric = character(), label = character(), value = numeric(),
                        unit = character(), stringsAsFactors = FALSE)
  tests <- data.frame(family = character(), hypothesis = character(), p_raw = numeric(),
    p_adjusted = numeric(), mc_se = numeric(), n_resamples = numeric(),
    count_basis = character(), status = character(), stringsAsFactors = FALSE)
  scalar <- function(x) if (is.numeric(x) && length(x) == 1L && is.finite(x)) as.numeric(x) else NA_real_
  share <- function(a,b) if (is.finite(scalar(b)) && b > 0) 100 * scalar(a)/b else NA_real_
  add <- function(key, en, pt, value, unit = "") {
    metrics <<- rbind(metrics, data.frame(metric = key, label = tr(en, pt),
      value = scalar(value), unit = unit, stringsAsFactors = FALSE))
  }
  add_tests <- function(tab, family, id = NULL, p = "p_value", adj = NULL,
                        se = "mc_se", count = "nperm", basis = "engine_reported") {
    if (is.null(tab) || !is.data.frame(tab) || !nrow(tab)) return(invisible(NULL))
    get <- function(nm) if (!is.null(nm) && nm %in% names(tab)) as.numeric(tab[[nm]]) else rep(NA_real_, nrow(tab))
    ids <- if (!is.null(id) && id %in% names(tab)) as.character(tab[[id]]) else rep(family, nrow(tab))
    raw <- get(p); adjusted <- get(adj); err <- get(se); n <- get(count)
    raw[!is.finite(raw) | raw <= 0 | raw > 1] <- NA_real_
    adjusted[!is.finite(adjusted) | adjusted < 0 | adjusted > 1] <- NA_real_
    adjusted[is.na(raw)] <- NA_real_
    n[!is.finite(n) | n < 1 | n != floor(n)] <- NA_real_
    err[!is.finite(err) | err < 0 | is.na(raw) | is.na(n)] <- NA_real_
    if (basis == "requested_only") err[] <- NA_real_
    status <- ifelse(is.na(raw), "unavailable", ifelse(is.na(err), "precision_unavailable",
      ifelse(basis %in% c("generated_only", "engine_conditional"), "conditional_precision", "reported")))
    if ("mode" %in% names(tab)) {
      absent <- is.na(raw) & !is.na(tab$mode) & tab$mode %in% c("not_requested", "descriptive")
      status[absent] <- "not_requested"
    }
    if ("status" %in% names(tab)) {
      absent <- is.na(raw) & !is.na(tab$status) & tab$status == "descriptive"
      status[absent] <- "not_requested"
    }
    tests <<- rbind(tests, data.frame(family = family, hypothesis = ids, p_raw = raw,
      p_adjusted = adjusted, mc_se = err, n_resamples = n, count_basis = basis,
      status = status, stringsAsFactors = FALSE))
    invisible(NULL)
  }
  # Only metrics native to the fitted class; no synthetic eigenvalues or R2.
  if (method %in% c("EO_ca", "EO_dca", "EO_pcoa", "EO_rda", "EO_dbrda", "EO_cca")) {
    ax <- EO_table(object)
    if (nrow(ax)) {
      if (method == "EO_dca") {
        add("axis1_eigenvalue", "First legacy decorana value", "Primeiro valor hist\u00f3rico decorana", ax$eigenvalue[1L])
        add("axis1_additive", "First additive eigenvalue", "Primeiro autovalor aditivo", ax$additive_eigenvalue[1L])
      } else add("axis1_eigenvalue", "First axis eigenvalue", "Autovalor do primeiro eixo", ax$eigenvalue[1L])
      add("axis1_share", "First axis share (table denominator)", "Fra\u00e7\u00e3o do primeiro eixo (denominador da tabela)", ax$pct_inertia[1L], "%")
    }
  }
  if (method == "EO_dca") add("gradient1", "First gradient length", "Comprimento do primeiro gradiente", object$axis_lengths[1L],
    if (isTRUE(object$detrended) && isTRUE(object$rescaling > 0)) "SD" else tr("score units", "unidades dos escores"))
  if (method == "EO_pcoa") {
    add("negative_before", "Negative eigenvalues before correction", "Autovalores negativos antes da corre\u00e7\u00e3o", object$n_negative_before)
    add("negative_mass_before", "Absolute spectral mass negative before correction", "Massa espectral absoluta negativa antes da corre\u00e7\u00e3o", 100 * object$geometry$before$negative_fraction_abs, "%")
    notes <- c(notes, paste(tr("Correction actually applied:", "Corre\u00e7\u00e3o efetivamente aplicada:"), object$correction_applied))
  }
  if (method == "EO_nmds") {
    add("stress", "Stress", "Estresse", object$stress)
    add("dimensions", "Dimensions", "Dimens\u00f5es", object$k)
    add("repeated_best", "Repeated best solutions (engine)", "Repeti\u00e7\u00f5es da melhor solu\u00e7\u00e3o (motor)", object$n_best_repeated)
  }
  if (method %in% c("EO_rda", "EO_dbrda", "EO_cca")) {
    add("constrained_share", "Constrained share of total inertia", "Fra\u00e7\u00e3o restrita da in\u00e9rcia total", share(object$constrained_inertia, object$total_inertia), "%")
    residual <- if (method == "EO_cca") object$residual_inertia else object$unconstrained_inertia
    add("residual_share", "Residual share of total inertia", "Fra\u00e7\u00e3o residual da in\u00e9rcia total", share(residual, object$total_inertia), "%")
    add("conditioned_share", "Conditioned share of total inertia", "Fra\u00e7\u00e3o condicionada da in\u00e9rcia total", share(eo_constrained_summary(object)$inertia$inertia[1L], object$total_inertia), "%")
    add("r2", "Stored R-squared", "R\u00b2 armazenado", object$r_squared)
    add("adjusted_r2", "Stored adjusted R-squared", "R\u00b2 ajustado armazenado", object$adj_r_squared)
    if (length(object$constrained_diagnostics$tests)) {
      for (fam in names(object$constrained_diagnostics$tests))
        add_tests(object$constrained_diagnostics$tests[[fam]], fam, "hypothesis", adj="p_adjusted")
      notes <- c(notes, tr("The structured inference table uses the explicit additional diagnostics; original fit-time tests remain in the fitted object and may have used different draws.", "A tabela inferencial estruturada usa os diagn\u00f3sticos adicionais expl\u00edcitos; os testes do ajuste original permanecem no objeto ajustado e podem ter usado outras permuta\u00e7\u00f5es."))
    } else {
      add_tests(object$global_test, "global")
      add_tests(object$terms_table, "sequential_terms", "term")
      add_tests(object$axis_tests, "axes", "axis")
    }
  }
  if (method == "EO_dbrda") {
    add("negative_fitted", "Negative fitted eigenvalues", "Autovalores negativos do ajuste", object$geometry$fitted$n_negative)
    notes <- c(notes, paste(tr("Correction actually applied:", "Corre\u00e7\u00e3o efetivamente aplicada:"), object$correction_applied))
  }
  if (method %in% c("EO_cca_nonlinear", "EO_cca_compare")) {
    if (method == "EO_cca_nonlinear") {
      add("fitted_share", "Fitted variance share", "Fra\u00e7\u00e3o da vari\u00e2ncia ajustada", share(object$var_explained, object$tot_variance), "%")
      t <- object$perm_test
    } else {
      add("linear_share", "Linear fitted variance share", "Fra\u00e7\u00e3o ajustada linear", share(object$var_lcca, object$var_total), "%")
      add("nonlinear_share", "Nonlinear fitted variance share", "Fra\u00e7\u00e3o ajustada n\u00e3o linear", share(object$var_ncca, object$var_total), "%")
      t <- object
    }
    if (!is.null(t) && isTRUE(t$mode %in% c("exact", "monte_carlo")) && !identical(object$permutation_mode, "legacy")) {
      add_tests(data.frame(p_value = scalar(t$p_value), mc_se = scalar(t$mc_se), nperm = scalar(t$nperm_valid)), "global_null")
    } else if (!is.null(t)) notes <- c(notes, tr("Historical or unverified permutation mode: frequency excluded from inferential summary.", "Modo de permuta\u00e7\u00e3o hist\u00f3rico ou n\u00e3o verific\u00e1vel: frequ\u00eancia exclu\u00edda do resumo inferencial."))
    if (method == "EO_cca_nonlinear" && !is.null(object$comparison)) {
      ct <- object$comparison
      if (isTRUE(ct$mode %in% c("exact", "monte_carlo")) && !identical(object$permutation_mode, "legacy")) {
        add_tests(data.frame(p_value=scalar(ct$p_value),mc_se=scalar(ct$mc_se),nperm=scalar(ct$nperm_valid)), "global_null_comparison")
      } else notes <- c(notes,tr("Stored comparison has unverified or historical permutation mode.", "Compara\u00e7\u00e3o armazenada tem modo de permuta\u00e7\u00e3o hist\u00f3rico ou n\u00e3o verific\u00e1vel."))
    }
  }
  if (method == "EO_cap") {
    add("selected_m", "PCoA dimensions used", "Dimens\u00f5es PCoA utilizadas", object$m)
    add("loo_accuracy", "Internal LOO accuracy", "Acur\u00e1cia LOO interna", object$loo_percent, "%")
    add("trace", "CAP trace", "Tra\u00e7o CAP", object$trace_statistic)
    add_tests(object$tests, "CAP", "statistic")
  }
  if (method == "EO_varpart") {
    for (i in seq_len(nrow(object$fractions))) add(paste0("fraction_", i), rownames(object$fractions)[i], rownames(object$fractions)[i], object$fractions$Adj.R.squared[i])
    add_tests(object$tests, "pure_fractions", "fraction", basis = "requested_only")
  }
  if (method == "EO_forward_sel") {
    add("selected_count", "New selected terms", "Novos termos selecionados", length(object$selected))
    add_tests(object$steps, "selected_steps", "variable")
  }
  if (method == "EO_envfit") {
    add_tests(object$vectors, "vectors", "variable", adj = "p_adj", basis = "generated_only")
    add_tests(object$factors, "factors", "variable", adj = "p_adj", basis = "generated_only")
  }
  if (method %in% c("EO_test", "EO_permdisp")) {
    if (identical(object$test, "permanova") && is.data.frame(object$table) &&
        all(c("Pr(>F)", "F") %in% names(object$table))) {
      z <- object$table
      z$hypothesis <- rownames(z)
      z <- z[!z$hypothesis %in% c("Residual", "Total"), , drop=FALSE]
      add_tests(z, "permanova", "hypothesis", p="Pr(>F)")
      if ("R2" %in% names(z)) for (i in seq_len(nrow(z)))
        add(paste0("permanova_r2_", i), paste("R2", z$hypothesis[i]), paste("R\u00b2", z$hypothesis[i]), z$R2[i])
    } else add_tests(data.frame(p_value = scalar(object$p_value), mc_se = scalar(object$mc_se), nperm = scalar(object$nperm)), as.character(object$test))
    if (length(object$statistic)) add("statistic", "Test statistic", "Estat\u00edstica do teste", object$statistic[1L])
    if (identical(object$test, "permanova")) notes <- c(notes, tr("No integrated dispersion result: inspect PERMDISP before attributing differences to location.", "Sem resultado integrado de dispers\u00e3o: examine PERMDISP antes de atribuir diferen\u00e7as \u00e0 localiza\u00e7\u00e3o."))
  }
  if (method == "EO_permanova_diagnostic") {
    add_tests(object$joint_table, "joint_diagnostics", "test")
    if (is.data.frame(object$joint_table) && "R2" %in% names(object$joint_table))
      add("permanova_r2", "PERMANOVA R-squared", "R\u00b2 da PERMANOVA",
          object$joint_table$R2[match("PERMANOVA", object$joint_table$test)])
  }
  if (method == "EO_prc") {
    add("axis", "Displayed axis", "Eixo exibido", object$axis)
    notes <- c(notes, paste(tr("Reference treatment:", "Tratamento de refer\u00eancia:"), object$reference))
    add_tests(object$tests, "PRC", "test")
  }
  if (method == "EO_dbmem") {
    add("basis_size", "Spatial eigenfunctions", "Autovetores espaciais", ncol(object$basis))
    add("threshold", "Spatial threshold", "Limiar espacial", object$threshold, object$units)
  }
  if (method == "EO_spatial_rda") for (i in seq_len(nrow(object$fractions))) add(paste0("fraction_",i), object$fractions$fraction[i], object$fractions$fraction[i], object$fractions$adj_r_squared[i])
  if (method == "EO_rlq") add("coinertia1", "First axis co-inertia share", "Fra\u00e7\u00e3o de coin\u00e9rcia do primeiro eixo", object$axes$pct_coinertia[1L], "%")
  if (method == "EO_fourthcorner") {
    # Keep both component counts separately. No fictitious pooled denominator.
    for (nm in c("tests", "global")) {
      z <- object[[nm]]
      if (!is.null(z) && nrow(z)) {
        z$pair_label <- if (nm == "global") as.character(z$test) else apply(z[, setdiff(names(z), c("statistic","p_model2","p_model4","B_model2","B_model4","mcse_model2","mcse_model4","p_value","mcse","p_adjusted","adjustment","status")), drop=FALSE], 1, paste, collapse=" / ")
        add_tests(z, paste0(nm,"_model2"), "pair_label", p="p_model2", se="mcse_model2", count="B_model2")
        add_tests(z, paste0(nm,"_model4"), "pair_label", p="p_model4", se="mcse_model4", count="B_model4")
        z$B_each <- ifelse(z$B_model2 == z$B_model4, z$B_model2, NA_real_)
        add_tests(z, paste0(nm,"_model6"), "pair_label", adj="p_adjusted", se="mcse", count="B_each", basis="per_component")
      }
    }
  }
  if (method %in% c("EO_indicator", "EO_simper")) {
    add("rows", "Species association rows", "Linhas de associa\u00e7\u00e3o de esp\u00e9cies", nrow(object$table))
    z <- object$table
    z$label <- if (method == "EO_simper") paste(z$pair, z$species, sep=" / ") else as.character(z$species)
    add_tests(z, method, "label", adj="p_adjusted", basis="engine_conditional")
  }
  if (method == "EO_gllvm") {
    add("latent_dimension", "Latent dimensions", "Dimens\u00f5es latentes", object$k)
    add("max_gradient", "Maximum absolute gradient", "Gradiente absoluto m\u00e1ximo", object$diagnostics$max_abs_gradient)
    notes <- c(notes, if (isTRUE(object$diagnostics$engine_converged[1L])) tr("Engine convergence flag is true; this is not a Hessian check.", "Indicador de converg\u00eancia do motor verdadeiro; n\u00e3o equivale \u00e0 verifica\u00e7\u00e3o da Hessiana.") else tr("Engine convergence not confirmed.", "Converg\u00eancia do motor n\u00e3o confirmada."))
  }
  if (method == "EO_mvabund") {
    add_tests(object$tests, "PIT_trap_global", "hypothesis", count="B_completed", basis="engine_conditional")
    add_tests(object$species, "PIT_trap_species", "species", adj="p_adjusted", count="B_completed", basis="engine_conditional")
  }
  fmt <- function(x) if (!is.finite(x)) tr("unavailable", "indispon\u00edvel") else format(x, digits=digits, trim=TRUE, decimal.mark=tr(".", ","), scientific=NA)
  detail <- if (method %in% c("EO_rda", "EO_dbrda", "EO_cca")) eo_constrained_detail(object, lang, fmt) else eo_unrestricted_detail(object, method, lang, fmt)
  infer <- eo_inference_detail(object, method, lang, fmt, alpha, tests)
  comp <- eo_complementary_detail(object, method, lang, fmt)
  notes <- c(notes, detail$cautions, infer$cautions, comp$cautions)
  metrics_text <- if (nrow(metrics)) vapply(seq_len(min(nrow(metrics), max_rows)), function(i) paste0(metrics$label[i], ": ", fmt(metrics$value[i]), " ", metrics$unit[i]), character(1)) else tr("No scalar descriptive summary; inspect native tables.", "Sem resumo descritivo escalar; consulte as tabelas originais.")
  test_text <- if (nrow(tests)) vapply(seq_len(min(nrow(tests), max_rows)), function(i) {
    t <- tests[i, ]; p <- if (is.finite(t$p_adjusted)) t$p_adjusted else t$p_raw
    decision <- if (identical(t$status, "not_requested")) tr("not requested", "n\u00e3o solicitado") else if (is.na(p)) tr("unavailable", "indispon\u00edvel") else if (p <= alpha) tr("at or below reference threshold", "no limiar de refer\u00eancia ou abaixo") else tr("above reference threshold; not proof of equality", "acima do limiar de refer\u00eancia; n\u00e3o prova igualdade")
    paste0(t$family, " / ", t$hypothesis, ": p = ", fmt(t$p_raw), "; ", tr("adjusted p", "p ajustado"), " = ", fmt(t$p_adjusted), "; ", tr("raw MCSE", "EP Monte Carlo bruto"), " = ", fmt(t$mc_se), "; B = ", if (is.finite(t$n_resamples)) format(t$n_resamples, scientific=FALSE, trim=TRUE) else tr("unavailable", "indispon\u00edvel"), " (", t$count_basis, "); ", tr("comparison basis: ", "base da compara\u00e7\u00e3o: "), if (is.finite(t$p_adjusted)) tr("adjusted p; ", "p ajustado; ") else tr("raw p; ", "p bruto; "), decision, ".")
  }, character(1)) else tr("No test summarized; absence of a test is not a negative result.", "Nenhum teste resumido; aus\u00eancia de teste n\u00e3o constitui resultado negativo.")
  if (nrow(tests) > max_rows || nrow(metrics) > max_rows) notes <- c(notes, tr("Narrative truncated; all rows retained in tables.", "Narrativa limitada; todas as linhas permanecem nas tabelas."))
  notes <- c(notes, tr("Threshold comparisons are descriptive readings of reported tests, conditional on design and model assumptions. No automatic selection or causal conclusion.", "A compara\u00e7\u00e3o com o limiar \u00e9 uma leitura dos testes informados, condicionada ao delineamento e ao modelo. N\u00e3o implica sele\u00e7\u00e3o autom\u00e1tica nem causalidade."), tr("MCSE is computational uncertainty, not a confidence interval for an effect. Check count_basis; unavailable precision is not zero.", "EP Monte Carlo \u00e9 incerteza computacional, n\u00e3o intervalo de confian\u00e7a de efeito. Consulte count_basis; precis\u00e3o indispon\u00edvel n\u00e3o \u00e9 zero."))
  structure(list(method=method, lang=lang, alpha=alpha, metrics=metrics, tests=tests,
    ordination=detail$ordination, inference=infer$inference, complementary=comp$complementary, cautions=notes,
    text=c(tr("Descriptive results", "Resultados descritivos"), metrics_text, detail$text, infer$text, comp$text,
      tr("Reported inference", "Infer\u00eancia informada"), test_text, tr("Cautions", "Advert\u00eancias"), notes)), class="EO_interpretation")
}

# Method-specific text does not depend on the original fit language.
eo_interpret_notes <- function(method, lang) {
  notes <- switch(method,
    EO_ca = c(en = "Chi-square geometry; rare species can dominate. Axis criteria are descriptive heuristics.", pt = "Geometria qui-quadrado; esp\u00e9cies raras podem dominar. Crit\u00e9rios de eixos s\u00e3o heur\u00edsticas descritivas."),
    EO_dca = c(en = "Rescaled detrended gradient lengths approximate turnover SD units; they are not a formal test for choosing a method.", pt = "Comprimentos dos gradientes destendenciados e reescalonados aproximam unidades de DP de substitui\u00e7\u00e3o; n\u00e3o s\u00e3o testes formais de escolha do m\u00e9todo."),
    EO_pcoa = c(en = "Positive-spectrum percentages do not represent negative axes. Corrections change distances; inspect reconstruction.", pt = "Percentuais do espectro positivo n\u00e3o representam eixos negativos. Corre\u00e7\u00f5es alteram dist\u00e2ncias; examine a reconstru\u00e7\u00e3o."),
    EO_nmds = c(en = "Stress measures rank-distance distortion, not explained inertia. Review starts, Shepard plot and sample size.", pt = "Estresse mede distor\u00e7\u00e3o da ordem das dist\u00e2ncias, n\u00e3o in\u00e9rcia explicada. Examine inicializa\u00e7\u00f5es, diagrama de Shepard e tamanho amostral."),
    EO_rda = c(en = "RDA describes linear associations on the transformed response. Sequential term tests depend on term order.", pt = "RDA descreve associa\u00e7\u00f5es lineares na resposta transformada. Testes sequenciais dependem da ordem dos termos."),
    EO_dbrda = c(en = "Distance-based restricted inertia may be signed; imaginary axes are not real graphical dimensions. Sequential terms depend on order.", pt = "In\u00e9rcia restrita baseada em dist\u00e2ncias pode ser assinada; eixos imagin\u00e1rios n\u00e3o s\u00e3o dimens\u00f5es gr\u00e1ficas reais. Termos sequenciais dependem da ordem."),
    EO_cca = c(en = "Canonical correspondence, not canonical correlation. Conditioned inertia is distinct from residual inertia. Sequential tests depend on order; adjusted R-squared requires explicit additional diagnostics.", pt = "Correspond\u00eancia can\u00f4nica, n\u00e3o correla\u00e7\u00e3o can\u00f4nica. In\u00e9rcia condicionada \u00e9 distinta da residual. Testes sequenciais dependem da ordem; R\u00b2 ajustado requer diagn\u00f3stico adicional expl\u00edcito."),
    EO_cca_nonlinear = c(en = "Global-null inference does not specifically establish nonlinearity. Legacy frequencies are excluded from inferential summaries.", pt = "Infer\u00eancia sob nulo global n\u00e3o demonstra especificamente n\u00e3o linearidade. Frequ\u00eancias hist\u00f3ricas s\u00e3o exclu\u00eddas do resumo inferencial."),
    EO_cca_compare = c(en = "Global-null comparison is not a conditional test of nonlinearity. No model is selected automatically.", pt = "Compara\u00e7\u00e3o sob nulo global n\u00e3o \u00e9 teste condicional de n\u00e3o linearidade. Nenhum modelo \u00e9 selecionado automaticamente."),
    EO_cap = c(en = "Canonical principal coordinates, distinct from CCA. Internal LOO uses full-data PCoA and may include tuning; not nested or external validation.", pt = "Coordenadas principais can\u00f4nicas, distintas da CCA. LOO interna usa PCoA dos dados completos e pode incluir sele\u00e7\u00e3o; n\u00e3o \u00e9 valida\u00e7\u00e3o aninhada ou externa."),
    EO_varpart = c(en = "Negative adjusted fractions are retained; shared fractions are not identifiable causes. Stored counts are requested, not verified effective draws; MCSE withheld here.", pt = "Fra\u00e7\u00f5es ajustadas negativas s\u00e3o preservadas; fra\u00e7\u00f5es compartilhadas n\u00e3o s\u00e3o causas identific\u00e1veis. Contagens armazenadas s\u00e3o solicitadas, n\u00e3o efetivas verificadas; EP omitido aqui."),
    EO_forward_sel = c(en = "Selected-step tests do not control global type I error; candidate search and multiplicity matter.", pt = "Testes das etapas selecionadas n\u00e3o controlam o erro tipo I global; busca de candidatos e multiplicidade importam."),
    EO_envfit = c(en = "Association with selected axes is not causality. Adjustments are separate for vectors and factors; MCSE conditional on usable generated draws.", pt = "Associa\u00e7\u00e3o com eixos escolhidos n\u00e3o implica causalidade. Ajustes separados para vetores e fatores; EP condicionado a permuta\u00e7\u00f5es geradas utiliz\u00e1veis."),
    EO_test = c(en = "Inspect the native hypothesis, distance and exchangeability; no automatic inference about causality.", pt = "Examine hip\u00f3tese original, dist\u00e2ncia e permutabilidade; sem infer\u00eancia causal autom\u00e1tica."),
    EO_permdisp = c(en = "Dispersion test is not a pretest for PERMANOVA. Nonsignificance does not establish equal dispersion.", pt = "Teste de dispers\u00e3o n\u00e3o \u00e9 preteste da PERMANOVA. N\u00e3o signific\u00e2ncia n\u00e3o demonstra dispers\u00f5es iguais."),
    EO_permanova_diagnostic = c(en = "Location and dispersion hypotheses differ; shared permutation indices do not certify exchangeability for both. No joint multiplicity adjustment.", pt = "Hip\u00f3teses de localiza\u00e7\u00e3o e dispers\u00e3o diferem; \u00edndices compartilhados n\u00e3o certificam permutabilidade para ambas. Sem ajuste conjunto de multiplicidade."),
    EO_prc = c(en = "Curves compare treatments to reference over time. Species weights are descriptive; inference requires whole-profile exchangeability.", pt = "Curvas comparam tratamentos \u00e0 refer\u00eancia no tempo. Pesos das esp\u00e9cies s\u00e3o descritivos; infer\u00eancia exige permutabilidade dos perfis completos."),
    EO_dbmem = c(en = "Spatial basis and Moran I are descriptive; signs are arbitrary and tied eigenspaces may rotate.", pt = "Base espacial e I de Moran s\u00e3o descritivos; sinais arbitr\u00e1rios e autoespa\u00e7os empatados podem rotacionar."),
    EO_spatial_rda = c(en = "MEM subset explicitly supplied; negative adjusted fractions retained. Residual Moran I is descriptive, not proof of independence.", pt = "Subconjunto de MEM explicitamente fornecido; fra\u00e7\u00f5es ajustadas negativas preservadas. I de Moran residual \u00e9 descritivo, n\u00e3o prova independ\u00eancia."),
    EO_rlq = c(en = "Co-inertia is not ordinary inertia. Weighted panels have distinct geometries; no association test here.", pt = "Coin\u00e9rcia n\u00e3o \u00e9 in\u00e9rcia ordin\u00e1ria. Pain\u00e9is ponderados t\u00eam geometrias distintas; sem teste de associa\u00e7\u00e3o aqui."),
    EO_fourthcorner = c(en = "Model 6 uses the maximum of model 2 and 4 p-values; inspect site and species exchangeability. Combined MCSE is approximate, B is per component.", pt = "Modelo 6 usa o m\u00e1ximo dos valores-P dos modelos 2 e 4; examine permutabilidade de s\u00edtios e esp\u00e9cies. EP combinado aproximado, B por componente."),
    EO_indicator = c(en = "IndVal combines specificity and fidelity; the test searches the best group combination. Adjusted species-family results are not individual pattern tests.", pt = "IndVal combina especificidade e fidelidade; teste busca a melhor combina\u00e7\u00e3o de grupos. Resultados ajustados na fam\u00edlia de esp\u00e9cies n\u00e3o s\u00e3o testes individuais de padr\u00f5es."),
    EO_simper = c(en = "High contribution may reflect abundance or variability; not a species-specific treatment effect.", pt = "Contribui\u00e7\u00e3o elevada pode refletir abund\u00e2ncia ou variabilidade; n\u00e3o \u00e9 efeito de tratamento espec\u00edfico da esp\u00e9cie."),
    EO_gllvm = c(en = "Latent scores are not inertia axes or cos-squared. Inspect gradients, residuals and starts.", pt = "Escores latentes n\u00e3o s\u00e3o eixos de in\u00e9rcia nem cos\u00b2. Examine gradientes, res\u00edduos e inicializa\u00e7\u00f5es."),
    EO_mvabund = c(en = "PIT-trap is null resampling, not simple label permutation. Species convergence not certified.", pt = "PIT-trap \u00e9 reamostragem sob o nulo, n\u00e3o permuta\u00e7\u00e3o simples de r\u00f3tulos. Converg\u00eancia por esp\u00e9cie n\u00e3o certificada."),
    NULL)
  if (is.null(notes)) NULL else unname(notes[lang])
}
