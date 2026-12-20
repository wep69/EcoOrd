# Descriptive interpretation of unrestricted ordinations. No fit or test here.
eo_unrestricted_detail <- function(object, method, lang, fmt) {
  tr <- function(en, pt) if (lang == "pt") pt else en
  text <- cautions <- character()
  out <- NULL
  result <- function() list(ordination = out, text = text, cautions = cautions)
  if (!method %in% c("EO_ca", "EO_dca", "EO_pcoa", "EO_nmds")) return(result())
  numeric_scalar <- function(z) if (is.numeric(z) && length(z) == 1L && is.finite(z)) as.numeric(z) else NA_real_
  out <- list()
  if (method != "EO_nmds") {
    tab <- EO_table(object)
    out$axes <- tab
    out$axis_denominator <- switch(method, EO_ca = "total_chi_square_inertia",
      EO_dca = "total_inertia_additive_numerator", EO_pcoa = "positive_eigenvalue_sum")
    if (method == "EO_ca") {
      text <- c(text, tr("Axes summarize differences in weighted community profiles in chi-square geometry; axis signs are arbitrary.",
        "Os eixos sintetizam diferen\u00e7as entre perfis ponderados das comunidades na geometria qui-quadrado; seus sinais s\u00e3o arbitr\u00e1rios."))
      out$high_contribution_species <- object$rare_dominant
      cautions <- c(cautions, tr("The legacy rare_dominant field flags high contributions only; it does not test rarity. Check occupancy and abundance separately.",
        "O campo hist\u00f3rico rare_dominant identifica apenas contribui\u00e7\u00f5es elevadas; n\u00e3o testa raridade. Examine ocorr\u00eancia e abund\u00e2ncia separadamente."))
    }
    if (method %in% c("EO_ca", "EO_pcoa")) {
      selected <- function(z) {
        if (!length(z) || all(is.na(z))) return(tr("unavailable", "indispon\u00edvel"))
        v <- tab$axis[which(z)]
        if (length(v)) paste(v, collapse = ", ") else tr("none", "nenhum")
      }
      text <- c(text, paste0(tr("Axes exceeding broken-stick expectation: ", "Eixos acima da expectativa broken-stick: "), selected(tab$retained_broken_stick), "."),
        paste0(tr("Axes exceeding mean eigenvalue (Kaiser-Guttman): ", "Eixos acima do autovalor m\u00e9dio (Kaiser-Guttman): "), selected(tab$retained_kaiser_guttman), "."))
      cautions <- c(cautions, tr("These pointwise heuristic criteria can disagree; they are not significance tests or automatic decisions. The mean is over the analyzed positive spectrum for PCoA.",
        "Essas heur\u00edsticas por eixo podem discordar; n\u00e3o s\u00e3o testes de signific\u00e2ncia nem decis\u00f5es autom\u00e1ticas. Na PCoA, a m\u00e9dia considera o espectro positivo analisado."))
    }
    if (method == "EO_dca") {
      sd_units <- isTRUE(object$detrended) && isTRUE(object$rescaling > 0)
      g <- numeric_scalar(object$axis_lengths[1L]); band <- "unavailable"
      if (sd_units && is.finite(g) && g >= 0) band <- if (g < 3) "short" else if (g < 4) "intermediate" else "long"
      out$gradient <- list(lengths = object$axis_lengths, approximate_sd = sd_units, category = band)
      label <- switch(band, short = tr("short", "curto"), intermediate = tr("intermediate", "intermedi\u00e1rio"), long = tr("long", "longo"), tr("unavailable", "indispon\u00edvel"))
      text <- c(text, paste0(tr("First gradient length: ", "Comprimento do primeiro gradiente: "), fmt(g), if (sd_units) " SD" else tr(" score units", " unidades dos escores"), "; ", label, "."),
        tr("Legacy decorana values are not additive inertia. The additive values, when present, are reported relative to total inertia; four axes may not cover all inertia.",
           "Os valores hist\u00f3ricos decorana n\u00e3o s\u00e3o parcelas aditivas de in\u00e9rcia. Os valores aditivos, quando dispon\u00edveis, s\u00e3o apresentados em rela\u00e7\u00e3o \u00e0 in\u00e9rcia total; quatro eixos podem n\u00e3o cobrir toda a in\u00e9rcia."))
      cautions <- c(cautions, tr("The 3 and 4 SD boundaries are exploratory conventions, not evidence of linear or unimodal response. Rescaling and detrending can distort geometry; assess sensitivity.",
        "Os limites de 3 e 4 DP s\u00e3o conven\u00e7\u00f5es explorat\u00f3rias, n\u00e3o evid\u00eancia de resposta linear ou unimodal. O destendenciamento e o reescalonamento podem distorcer a geometria; avalie a sensibilidade."),
        tr("Broken-stick and Kaiser-Guttman are withheld for the truncated DCA spectrum. Older objects require refitting for additive eigenvalues.",
           "Broken-stick e Kaiser-Guttman s\u00e3o omitidos para o espectro truncado da DCA. Objetos antigos exigem novo ajuste para obter autovalores aditivos."))
    }
    if (method == "EO_pcoa") {
      before <- numeric_scalar(object$geometry$before$negative_fraction_abs)
      after <- numeric_scalar(object$geometry$after$negative_fraction_abs)
      error <- numeric_scalar(object$correction_effect$reconstruction_max_abs_error)
      out$geometry <- list(before = object$geometry$before, after = object$geometry$after,
        correction = object$correction_applied, constant = object$correction_constant,
        reconstruction_max_abs_error = error)
      text <- c(text, paste0(tr("Negative absolute spectral mass before/after correction (%): ", "Massa espectral absoluta negativa antes/depois da corre\u00e7\u00e3o (%): "), fmt(100 * before), " / ", fmt(100 * after), "."),
        paste0(tr("Maximum reconstruction error of corrected distances (when evaluated): ", "Erro m\u00e1ximo de reconstru\u00e7\u00e3o das dist\u00e2ncias corrigidas (quando avaliado): "), fmt(error), "."))
      cautions <- c(cautions, tr("Negative spectral mass describes non-Euclidean geometry; it is not an exact percentage of distance reconstruction error. Lingoes and Cailliez change the distances. Positive-axis shares are not shares of the signed trace.",
        "A massa espectral negativa descreve geometria n\u00e3o euclidiana; n\u00e3o \u00e9 um percentual exato de erro de reconstru\u00e7\u00e3o das dist\u00e2ncias. Lingoes e Cailliez alteram as dist\u00e2ncias. Fra\u00e7\u00f5es dos eixos positivos n\u00e3o s\u00e3o fra\u00e7\u00f5es do tra\u00e7o assinado."))
    }
  } else {
    s <- numeric_scalar(object$stress)
    known <- isTRUE(object$stress1_proportion)
    band <- if (!known || !is.finite(s) || s < 0) "unavailable" else if (s < .05) "very_low" else if (s < .10) "low" else if (s < .20) "moderate" else "high"
    label <- switch(band, very_low = tr("very low", "muito baixo"), low = tr("low", "baixo"), moderate = tr("moderate", "moderado"), high = tr("high", "alto"), tr("unavailable", "indispon\u00edvel"))
    n <- if (is.matrix(object$site_scores)) nrow(object$site_scores) else numeric_scalar(object$n_sites)
    k <- numeric_scalar(object$k)
    screen <- object$stress_table
    comparable <- isTRUE(object$stress_screen_comparable)
    delta <- NA_real_
    if (comparable && is.data.frame(screen)) {
      a <- numeric_scalar(screen$stress_median[screen$k == 2L]); b <- numeric_scalar(screen$stress_median[screen$k == 3L])
      if (is.finite(a) && a > 0 && is.finite(b) && b >= 0) delta <- 100 * (a-b)/a
    }
    out$stress <- list(value = s, stress1_proportion = known, category = band, n = n, k = k,
      comparable_screen = comparable, relative_median_reduction_pct = delta, screen = screen)
    text <- c(text, paste0(tr("Stress-1 heuristic category: ", "Categoria heur\u00edstica de estresse tipo 1: "), label, "."),
      paste0(tr("Relative reduction of median screen stress from two to three dimensions (%): ", "Redu\u00e7\u00e3o relativa do estresse mediano da triagem de duas para tr\u00eas dimens\u00f5es (%): "), fmt(delta), "."))
    cautions <- c(cautions, tr("Stress cutoffs depend on sample size, dimension, ties and algorithm. Axes are not ranked by explained inertia; near-zero stress may reflect insufficient information. The screen uses separate default monoMDS starts, not nested fits or a test.",
      "Os limites de estresse dependem do tamanho amostral, dimens\u00e3o, empates e algoritmo. Os eixos n\u00e3o s\u00e3o ordenados por in\u00e9rcia explicada; estresse pr\u00f3ximo de zero pode refletir informa\u00e7\u00e3o insuficiente. A triagem usa inicializa\u00e7\u00f5es separadas do monoMDS padr\u00e3o, n\u00e3o ajustes aninhados nem um teste."))
    if (!known || !comparable) cautions <- c(cautions, tr("Stress scale or comparability not verified; no automatic dimensional justification from this screen.", "Escala de estresse ou comparabilidade n\u00e3o verificada; sem justificativa dimensional autom\u00e1tica a partir desta triagem."))
    if (is.finite(n) && is.finite(k) && n <= 2*k+1) cautions <- c(cautions, tr("Few sites relative to dimensions (n <= 2k + 1); stress may be deceptively low.", "Poucos s\u00edtios em rela\u00e7\u00e3o \u00e0s dimens\u00f5es (n <= 2k + 1); o estresse pode ser enganosamente baixo."))
    if (!isTRUE(object$converged)) cautions <- c(cautions, tr("Repeated best solution not confirmed; examine starts and Shepard diagram.", "Repeti\u00e7\u00e3o da melhor solu\u00e7\u00e3o n\u00e3o confirmada; examine as inicializa\u00e7\u00f5es e o diagrama de Shepard."))
  }
  # Eligibility is about actual plotted axes, not merely an available spectrum.
  scores <- if (method == "EO_ca") object$site_scores1 else object$site_scores
  just <- if (is.matrix(scores) && ncol(scores) >= 3L) eo_justify_3d(object) else list(justified = FALSE, criterion = "Three stored score axes required")
  out$dimension3 <- just
  text <- c(text, if (isTRUE(just$justified)) tr("Three-dimensional display meets the registered exploratory criterion; the user decides whether to draw it.", "A visualiza\u00e7\u00e3o tridimensional atende ao crit\u00e9rio explorat\u00f3rio registrado; o usu\u00e1rio decide se deseja produzi-la.") else tr("Three-dimensional display is not automatically justified by the stored results.", "A visualiza\u00e7\u00e3o tridimensional n\u00e3o \u00e9 automaticamente justificada pelos resultados armazenados."))
  result()
}
