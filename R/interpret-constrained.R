#' Additional diagnostics for constrained ordination
#'
#' Explicitly request new permutation tests and, for CCA, permutation-adjusted
#' R-squared. The original fit and historical test tables are retained.
#' @param object Fitted EO_rda, EO_dbrda or EO_cca object.
#' @param permutations Positive number or EO_permutation_plan; NULL performs
#'   no new inference. A numeric count assumes unrestricted exchangeability.
#' @param seed Optional seed for new tests.
#' @param adjust Multiplicity adjustment within each test family.
#' @return A copy of the fitted object with constrained_diagnostics, containing
#'   tests, adjusted R-squared provenance and descriptive collinearity diagnostics.
#' @examples
#' data(dune, package = "vegan")
#' data(dune.env, package = "vegan")
#' f <- EO_cca(dune, ~ Management + A1, dune.env, permutations = 19, seed = 1)
#' f <- EO_constrained_diagnostics(f, permutations = 19, seed = 1)
#' EO_interpret(f, lang = "pt")$ordination$inertia
#' @export
EO_constrained_diagnostics <- function(object, permutations = NULL, seed = NULL,
                                       adjust = c("holm", "BH", "BY", "none")) {
  adjust <- match.arg(adjust)
  if (!inherits(object, c("EO_rda", "EO_dbrda", "EO_cca")) || is.null(object$fit))
    stop("A fitted RDA, dbRDA or canonical correspondence object is required.", call. = FALSE)
  fit <- object$fit
  d <- eo_constrained_summary(object)
  if (is.null(permutations) && !is.null(object$constrained_diagnostics)) return(object)
  d$tests <- list()
  d$adjust <- adjust
  d$r2_adjustment <- if (inherits(object, "EO_cca")) "not_requested" else "vegan_analytical"
  d$r2_permutations_requested <- NA_integer_
  d$r2_permutations_effective <- NA_integer_
  d$seed <- seed
  d$permutation_plan <- NULL
  if (!is.null(permutations)) {
    permutations <- eo_perm_input(permutations)
    # Do not silently discard a previous restriction.
    if (!is.null(object$permutation_plan) && !inherits(permutations, "EO_permutation_plan"))
      stop("The original fit used a permutation plan; supply an explicit plan for additional inference.", call. = FALSE)
    ids <- if (inherits(object, "EO_dbrda")) attr(object$Y, "Labels") else rownames(object$x)
    n <- if (inherits(object, "EO_dbrda")) attr(object$Y, "Size") else nrow(object$x)
    arg <- eo_perm_arg(permutations, n, ids)
    d$permutation_plan <- if (inherits(permutations, "EO_permutation_plan")) permutations else NULL
    eo_set_seed(seed)
    if (length(object$eigenvalues_constrained)) {
      for (family in c("global", "sequential_terms", "marginal_terms", "axes")) {
        by <- switch(family, global = NULL, sequential_terms = "terms", marginal_terms = "margin", axes = "axis")
        # Explicitly disable early stopping below p=1. Vegan may still stop at 1;
        # noncomputed rows stay unavailable. Never substitute the requested B.
        tab <- if (is.null(by)) stats::anova(fit, permutations = arg) else
          if (family == "axes") stats::anova(fit, by = by, permutations = arg, cutoff = 1) else
          stats::anova(fit, by = by, permutations = arg)
        d$tests[[family]] <- eo_constrained_anova(tab, family, permutations, adjust)
      }
    }
    if (inherits(object, "EO_cca")) {
      d$r2_permutations_requested <- eo_perm_requested(permutations)
      r2 <- vegan::RsquareAdj(fit, permutations = arg)
      d$adjusted_r2 <- eo_constrained_scalar(r2$adj.r.squared)
      d$r2_adjustment <- "vegan_permutation"
      # RsquareAdj does not expose a valid replicate count or its MC error.
      object$adj_r_squared <- d$adjusted_r2
    }
  }
  object$constrained_diagnostics <- d
  object
}

eo_constrained_scalar <- function(x) {
  if (is.numeric(x) && length(x) == 1L && is.finite(x)) as.numeric(x) else NA_real_
}

eo_constrained_anova <- function(tab, family, plan, adjust) {
  ids <- setdiff(rownames(tab), "Residual")
  ids <- if (family == "global") intersect(ids, "Model") else setdiff(ids, "Model")
  ans <- lapply(ids, function(id) {
    get <- function(k) if (k %in% names(tab)) eo_constrained_scalar(tab[id, k, drop = TRUE]) else NA_real_
    ss <- intersect(c("SumOfSqs", "Variance", "ChiSquare"), names(tab))
    p <- if ("Pr(>F)" %in% names(tab)) get("Pr(>F)") else NA_real_
    if (!is.finite(p) || p <= 0 || p > 1) p <- NA_real_
    b <- if (is.na(p)) NA_integer_ else eo_anova_nperm(tab, plan, id)
    data.frame(hypothesis = id, df = get("Df"), sumsq = if (length(ss)) get(ss[1L]) else NA_real_,
      F = get("F"), p_value = p, mc_se = eo_perm_se(p, b, plan), nperm = b,
      stringsAsFactors = FALSE)
  })
  if (!length(ans)) return(data.frame(hypothesis=character(), df=numeric(), sumsq=numeric(), F=numeric(), p_value=numeric(), mc_se=numeric(), nperm=integer(), p_adjusted=numeric()))
  ans <- do.call(rbind, ans)
  ans$p_adjusted <- if (family == "global" || adjust == "none") rep(NA_real_, nrow(ans)) else
    stats::p.adjust(ans$p_value, method = adjust, n = nrow(ans))
  ans
}

eo_constrained_summary <- function(object) {
  fit <- object$fit
  val <- function(z) if (is.null(z)) 0 else eo_constrained_scalar(z)
  total <- eo_constrained_scalar(fit$tot.chi)
  cnd <- val(fit$pCCA$tot.chi)
  con <- val(fit$CCA$tot.chi)
  res <- val(fit$CA$tot.chi)
  ratio <- function(x, y) if (is.finite(y) && y > 0) x/y else rep(NA_real_, length(x))
  inertia <- data.frame(component = c("conditioned", "constrained", "residual"), inertia = c(cnd, con, res))
  inertia$pct_total <- 100 * ratio(inertia$inertia, total)
  e <- object$eigenvalues_constrained
  nm <- names(e); if (is.null(nm)) nm <- if (length(e)) paste0("axis", seq_along(e)) else character()
  axes <- data.frame(axis = nm, eigenvalue = as.numeric(e), pct_total = 100*ratio(e,total), pct_constrained = 100*ratio(e,con), stringsAsFactors=FALSE)
  geo <- eo_spectrum_geometry(c(e, object$eigenvalues_unconstrained))
  valid <- isTRUE(geo$n_negative == 0L) && length(e)>0L && all(is.finite(e) & e>0) && is.finite(con) && con>0 && abs(sum(e)-con) <= 1e-7*max(abs(con), .Machine$double.eps)
  axes$broken_stick_pct <- rep(NA_real_, length(e))
  axes$retained_broken_stick <- axes$retained_kaiser_guttman <- rep(NA, length(e))
  if (valid) {
    k <- length(e)
    axes$broken_stick_pct <- 100*vapply(seq_len(k), function(j) sum(1/seq.int(j,k))/k, numeric(1))
    axes$retained_broken_stick <- axes$pct_constrained > axes$broken_stick_pct
    axes$retained_kaiser_guttman <- e > mean(e)
  }
  vif <- if (length(e)) tryCatch(vegan::vif.cca(fit), error = function(e) numeric()) else numeric()
  vif_table <- data.frame(variable=if (is.null(names(vif))) rep("",length(vif)) else names(vif), vif=as.numeric(vif))
  list(inertia=inertia, total_inertia=total, balance_error=total-sum(inertia$inertia),
    r2_total=ratio(con,total), r2_after_conditioning=ratio(con,total-cnd),
    adjusted_r2=eo_constrained_scalar(object$adj_r_squared), axes=axes, spectrum=geo,
    vif=vif_table, constraint_rank=val(fit$CCA$qrank), condition_rank=val(fit$pCCA$rank),
    residual_df=tryCatch(eo_constrained_scalar(stats::df.residual(fit)), error=function(e) NA_real_))
}

eo_constrained_3d <- function(object, axes = 1:3) {
  d <- eo_constrained_summary(object); a <- d$axes
  j <- if (any(axes > nrow(a))) NA_integer_ else axes
  if (!anyNA(j)) {
    sc <- tryCatch(eo_plot_site_scores(object, axes), error=function(e) NULL)
    if (is.null(sc) || ncol(sc) != 3L || any(!is.finite(sc))) j <- NA_integer_
  }
  ok <- length(j)==3L && !anyNA(j) && all(is.finite(a$broken_stick_pct[j])) && isTRUE(d$spectrum$n_negative==0L)
  list(justified=isTRUE(ok && (a$pct_total[j[3L]] >= 5 || a$retained_broken_stick[j[3L]])),
    criterion="Three real constrained axes; third axis >= 5% of total inertia or above constrained broken-stick expectation",
    pct3=if(ok) a$pct_total[j[3L]] else NA_real_, pct3_constrained=if(ok) a$pct_constrained[j[3L]] else NA_real_, broken_stick3=if(ok) a$broken_stick_pct[j[3L]] else NA_real_)
}

eo_constrained_detail <- function(object, lang, fmt) {
  tr <- function(en,pt) if (lang=="pt") pt else en
  d <- eo_constrained_summary(object)
  d$additional <- object$constrained_diagnostics
  d$dimension3 <- tryCatch(eo_constrained_3d(object), error=function(e) list(justified=FALSE, criterion="Unavailable"))
  text <- c(paste0(tr("Total inertia: ","In\u00e9rcia total: "),fmt(d$total_inertia),"."),
    paste0(tr("Conditioned / constrained / residual (% of total): ","Condicionada / restrita / residual (% do total): "),paste(vapply(d$inertia$pct_total,fmt,character(1)),collapse=" / "),"."),
    paste0(tr("Constrained R-squared relative to remaining inertia: ","R\u00b2 restrito relativo \u00e0 in\u00e9rcia ap\u00f3s condicionamento: "),fmt(d$r2_after_conditioning),"."),
    paste0(tr("Residual degrees of freedom: ","Graus de liberdade residuais: "),fmt(d$residual_df),"."))
  cautions <- c(tr("Axis shares use two denominators: total and constrained inertia. The conditional fraction is not residual inertia.","As fra\u00e7\u00f5es dos eixos usam dois denominadores: in\u00e9rcia total e restrita. A fra\u00e7\u00e3o condicionada n\u00e3o \u00e9 in\u00e9rcia residual."),
    tr("Marginal effects need not sum to the global effect; sequential terms depend on order. Axis tests condition on previous axes. Multiplicity families are distinct.","Efeitos marginais n\u00e3o precisam somar o efeito global; termos sequenciais dependem da ordem. Testes por eixo condicionam nos eixos anteriores. Fam\u00edlias de multiplicidade s\u00e3o distintas."),
    tr("VIF measures collinearity; high VIF, aliased predictors or few residual degrees of freedom warrant scrutiny. Adjusted R-squared is not predictive validation; negative estimates are retained.","VIF mede colinearidade; VIF elevado, preditores linearmente dependentes ou poucos graus de liberdade residuais exigem aten\u00e7\u00e3o. R\u00b2 ajustado n\u00e3o \u00e9 valida\u00e7\u00e3o preditiva; estimativas negativas s\u00e3o preservadas."),
    tr("Broken-stick and mean eigenvalue comparisons use only the complete positive constrained spectrum; no automatic retention.","Broken-stick e autovalor m\u00e9dio usam apenas o espectro restrito positivo completo; sem reten\u00e7\u00e3o autom\u00e1tica."))
  if (nrow(d$axes)) text <- c(text, paste0(tr("First constrained axis (% total / % constrained): ", "Primeiro eixo restrito (% total / % restrita): "), fmt(d$axes$pct_total[1L]), " / ", fmt(d$axes$pct_constrained[1L]), "."))
  if (nrow(d$vif)) {
    flagged <- d$vif$variable[which(is.infinite(d$vif$vif) | d$vif$vif > 10)]
    if (length(flagged)) cautions <- c(cautions, paste0(tr("VIF above 10 (heuristic): ", "VIF acima de 10 (heur\u00edstica): "), paste(flagged, collapse=", "), "."))
    if (anyNA(d$vif$vif)) cautions <- c(cautions,tr("Some VIF values are unavailable; inspect linear dependencies.","Alguns VIF est\u00e3o indispon\u00edveis; examine depend\u00eancias lineares."))
  }
  if (is.finite(d$residual_df) && d$residual_df <= 5) cautions <- c(cautions,tr("At most five residual degrees of freedom; estimates may be unstable.","No m\u00e1ximo cinco graus de liberdade residuais; as estimativas podem ser inst\u00e1veis."))
  if (inherits(object,"EO_dbrda")) cautions <- c(cautions,tr("Signed inertia and negative spectral mass are not ordinary variance; correction changes distances.","In\u00e9rcia assinada e massa espectral negativa n\u00e3o s\u00e3o vari\u00e2ncia ordin\u00e1ria; a corre\u00e7\u00e3o altera as dist\u00e2ncias."))
  if (inherits(object,"EO_cca")) cautions <- c(cautions,tr("Adjusted CCA R-squared requires explicit permutation diagnostics; the engine does not report effective draws or computational error for this estimate.","R\u00b2 ajustado da CCA exige diagn\u00f3stico expl\u00edcito por permuta\u00e7\u00e3o; o motor n\u00e3o informa r\u00e9plicas efetivas nem erro computacional dessa estimativa."))
  list(ordination=d,text=text,cautions=cautions)
}

# New views leave legacy eigenvalue tables unchanged.
eo_constrained_table <- function(object, what) {
  d <- eo_constrained_summary(object)
  if (what == "inertia") return(d$inertia)
  if (what == "constrained_axes") return(d$axes)
  if (what == "vif") return(d$vif)
  EO_interpret(object)$tests
}
