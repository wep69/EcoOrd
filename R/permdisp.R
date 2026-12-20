#' Multivariate dispersion and joint one-factor PERMANOVA diagnostics
#'
#' Wraps vegan's betadisper and permutest methods. Dispersion is a separate
#' hypothesis, not a pretest that authorizes or invalidates PERMANOVA.
#' @param x Community matrix or dist object.
#' @param grouping Group for each site, in site order.
#' @param distance Dissimilarity for community matrices.
#' @param type Spatial median (default) or centroid.
#' @param bias.adjust Apply the small-sample correction to distances.
#' @param sqrt.dist Take square roots of dissimilarities.
#' @param add FALSE, "lingoes" or "cailliez"; TRUE is equivalent to Lingoes.
#' @param permutations Positive count or EO_permutation_plan object.
#' @param seed Optional random seed.
#' @param strata Optional blocks for numeric permutation input. This does not
#' certify residual exchangeability.
#' @param lang Language of interpretation and figure labels, "en" or "pt".
#' @param alpha Descriptive significance threshold; no automatic decision.
#' @return EO_permdisp is an EO_test object with engine fit, site distances,
#' group summaries, permutation results and diagnostic notes. The joint
#' function returns an EO_test with its original PERMANOVA table, dispersion
#' object and a joint comparison table. No multiplicity adjustment is made
#' across the two distinct hypotheses. Full enumeration removes Monte Carlo
#' sampling error, not uncertainty about the scientific null hypothesis.
#' @references Anderson MJ (2006). Distance-based tests for homogeneity of
#' multivariate dispersions. Biometrics. \doi{10.1111/j.1541-0420.2005.00440.x}
#' @export
EO_permdisp <- function(x, grouping, distance = "bray",
                        type = c("median", "centroid"), bias.adjust = FALSE,
                        sqrt.dist = FALSE, add = FALSE, permutations = 999,
                        seed = NULL, strata = NULL, lang = c("en", "pt"),
                        alpha = 0.05) {
  call <- match.call()
  type <- match.arg(type)
  lang <- match.arg(lang)
  if (!is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) ||
      alpha <= 0 || alpha >= 1) stop("alpha must be between zero and one.", call. = FALSE)
  for (v in list(bias.adjust, sqrt.dist)) {
    if (!is.logical(v) || length(v) != 1L || is.na(v)) stop("Invalid logical option.", call. = FALSE)
  }
  if (identical(add, TRUE)) add <- "lingoes"
  if (!identical(add, FALSE) && !identical(add, "lingoes") && !identical(add, "cailliez")) {
    stop("add must be FALSE, TRUE, lingoes or cailliez.", call. = FALSE)
  }
  d <- eo_as_dist(x, if (inherits(x, "dist")) NULL else distance, "x")
  n <- attr(d, "Size")
  ids <- attr(d, "Labels")
  g <- eo_validate_site_factor(grouping, n, ids, "grouping", 2L)
  if (any(table(g) < 2L)) stop("Each group needs at least two sites.", call. = FALSE)
  if (!is.null(strata)) strata <- eo_validate_strata(strata, n, ids)
  positional <- is.null(ids)
  if (positional && inherits(permutations, "EO_permutation_plan")) {
    stop("An explicit permutation plan requires labelled distances.", call. = FALSE)
  }
  if (positional) {
    ids <- as.character(seq_len(n))
    attr(d, "Labels") <- ids
  }
  plan <- eo_disp_plan(permutations, ids, strata, seed)
  arg <- eo_perm_arg(plan, n, ids)
  engine_warnings <- character()
  fit <- withCallingHandlers(vegan::betadisper(d, g, type = type,
      bias.adjust = bias.adjust, sqrt.dist = sqrt.dist, add = add),
      warning = function(w) engine_warnings <<- c(engine_warnings, conditionMessage(w)))
  sites <- data.frame(site_id = ids, group = g, dispersion = as.numeric(fit$distances))
  if (any(!is.finite(sites$dispersion))) stop("Non-finite distances to group centres.", call. = FALSE)
  groups <- do.call(rbind, lapply(levels(g), function(l) {
    v <- sites$dispersion[g == l]
    data.frame(group = l, n = length(v), mean = mean(v), median = stats::median(v),
               sd = stats::sd(v), min = min(v), max = max(v))
  }))
  rownames(groups) <- NULL
  # Degenerate models have no meaningful residual variance or permutation F.
  residual_ss <- sum((sites$dispersion - stats::ave(sites$dispersion, g))^2)
  scale_ss <- sum(sites$dispersion^2)
  degenerate <- !is.finite(residual_ss) || residual_ss <= .Machine$double.eps * scale_ss
  permfit <- if (degenerate) NULL else vegan::permutest(fit, permutations = arg,
                                                        pairwise = FALSE, parallel = 1)
  null <- if (is.null(permfit)) numeric() else as.numeric(permfit$perm)
  stat <- if (is.null(permfit)) NA_real_ else unname(permfit$statistic[1L])
  valid <- is.finite(null)
  nvalid <- sum(valid)
  usable <- !is.null(permfit) && is.finite(stat) && length(null) == nrow(arg) && all(valid)
  p <- if (usable) as.numeric(permfit$tab[1L, "Pr(>F)"]) else NA_real_
  usable <- usable && is.finite(p) && p > 0 && p <= 1
  if (!usable) p <- NA_real_
  nperm <- if (usable) as.integer(nvalid) else NA_integer_
  tab <- data.frame(F = stat, p_value = p, mc_se = eo_perm_se(p, nperm, plan),
                    nperm = nperm, n_requested = plan$n_requested,
                    n_generated = nrow(arg), n_valid = nvalid,
                    n_failed = if (degenerate) NA_integer_ else nrow(arg) - nvalid,
                    mode = eo_perm_mode(plan, nperm))
  note <- eo_disp_text(p, alpha, lang)
  caution <- if (lang == "pt") c(
    "A permuta\u00e7\u00e3o de res\u00edduos exige permutabilidade adequada \u00e0 hip\u00f3tese de dispers\u00e3o.",
    "A enumera\u00e7\u00e3o completa elimina erro de amostragem Monte Carlo, n\u00e3o garante validade inferencial.",
    "Dist\u00e2ncias aos centros estimados podem ter vi\u00e9s em grupos pequenos ou desbalanceados.") else c(
    "Residual permutation requires exchangeability for the dispersion hypothesis.",
    "Complete enumeration removes Monte Carlo sampling error, not inferential assumptions.",
    "Distances to estimated centres may be biased in small or unbalanced groups.")
  if (any(fit$eig < 0)) caution <- c(caution, if (lang == "pt")
    "A geometria cont\u00e9m autovalores negativos; examine a influ\u00eancia dos componentes imagin\u00e1rios e das corre\u00e7\u00f5es de dist\u00e2ncia." else
    "The geometry contains negative eigenvalues; examine imaginary components and distance corrections.")
  if (length(engine_warnings)) caution <- c(caution, engine_warnings)
  out <- list(test = "permdisp", statistic = c(F = stat), p_value = p,
    mc_se = tab$mc_se, nperm = nperm, nperm_requested = plan$n_requested,
    permutation_mode = tab$mode, permutation_plan = plan, table = tab,
    perm = null, seed = seed, fit = fit, permutation_fit = permfit, call = call,
    sites = sites, groups = groups, distance = d, type = type,
    bias.adjust = bias.adjust, sqrt.dist = sqrt.dist, add = add,
    negative_eigenvalues = sum(fit$eig < 0), engine_warnings = engine_warnings,
    positional_ids = positional, degenerate = degenerate, alpha = alpha,
    lang = lang, interpretation = note, caution = caution)
  class(out) <- c("EO_permdisp", "EO_test")
  out
}

eo_disp_plan <- function(permutations, ids, strata, seed) {
  permutations <- eo_perm_input(permutations)
  if (inherits(permutations, "EO_permutation_plan")) {
    eo_perm_arg(permutations, length(ids), ids, strata)
    return(permutations)
  }
  design <- EO_design_audit(ids, design = if (is.null(strata)) "independent" else "blocked",
                           block = strata)
  EO_permutation_plan(design, permutations, control = permute::how(blocks = strata),
                      seed = seed, rationale = "User-specified row permutation restrictions; exchangeability not certified.")
}

eo_disp_text <- function(p, alpha, lang) {
  if (lang == "pt") {
    if (!is.finite(p)) return("Infer\u00eancia de dispers\u00e3o indispon\u00edvel; inspecione a geometria e as falhas.")
    if (p <= alpha) return("H\u00e1 evid\u00eancia de diferen\u00e7a na dispers\u00e3o entre pelo menos dois grupos, sob as hip\u00f3teses do teste.")
    return("N\u00e3o foi detectada diferen\u00e7a de dispers\u00e3o; isso n\u00e3o demonstra igualdade de dispers\u00f5es.")
  }
  if (!is.finite(p)) return("Dispersion inference unavailable; inspect geometry and failed draws.")
  if (p <= alpha) return("Evidence of different dispersion in at least two groups, conditional on test assumptions.")
  "No dispersion difference detected; this does not establish equal dispersion."
}

#' @rdname EO_permdisp
#' @export
EO_permanova_diagnostic <- function(x, grouping, distance = "bray",
                                    type = c("median", "centroid"), bias.adjust = FALSE,
                                    sqrt.dist = FALSE, add = FALSE, permutations = 999,
                                    seed = NULL, strata = NULL, lang = c("en", "pt"),
                                    alpha = 0.05) {
  disp <- EO_permdisp(x, grouping, distance, type, bias.adjust, sqrt.dist,
                      add, permutations, seed, strata, lang, alpha)
  out <- EO_test("permanova", x = disp$distance, grouping = disp$sites$group,
                 permutations = disp$permutation_plan, sqrt.dist = sqrt.dist,
                 add = disp$add, seed = seed)
  out$dispersion <- disp
  out$joint_table <- data.frame(test = c("PERMANOVA", "PERMDISP"),
    statistic = c(unname(out$statistic), unname(disp$statistic)),
    p_value = c(out$p_value, disp$p_value), mc_se = c(out$mc_se, disp$mc_se),
    nperm = c(out$nperm, disp$nperm), mode = c(out$permutation_mode, disp$permutation_mode))
  out$joint_table$R2 <- c(out$table["Model", "R2"], NA_real_)
  out$interpretation <- c(disp$interpretation, if (disp$lang == "pt") {
    c(if (!is.finite(out$p_value)) "Infer\u00eancia PERMANOVA indispon\u00edvel." else if (out$p_value <= alpha)
      "PERMANOVA detectou diferen\u00e7a multivariada sob as hip\u00f3teses do teste." else
      "PERMANOVA n\u00e3o detectou diferen\u00e7a multivariada; isso n\u00e3o demonstra igualdade.",
      "PERMANOVA pode refletir localiza\u00e7\u00e3o e dispers\u00e3o. PERMDISP n\u00e3o \u00e9 preteste nem prova de separa\u00e7\u00e3o de centroides.",
      "Os \u00edndices s\u00e3o compartilhados, mas as hip\u00f3teses e a permutabilidade s\u00e3o distintas; os valores-P n\u00e3o foram ajustados em conjunto.")
  } else {
    c(if (!is.finite(out$p_value)) "PERMANOVA inference unavailable." else if (out$p_value <= alpha)
      "PERMANOVA detected a multivariate difference under the test assumptions." else
      "PERMANOVA did not detect a multivariate difference; this does not prove equality.",
      "PERMANOVA may reflect location and dispersion. PERMDISP is neither a pretest nor proof of centroid separation.",
      "Shared indices do not establish exchangeability for both hypotheses; p-values are not jointly adjusted.")
  })
  out$caution <- disp$caution
  out$lang <- disp$lang
  class(out) <- c("EO_permanova_diagnostic", "EO_test")
  out
}

#' Tables of dispersion results
#' @param object EO_permdisp or EO_permanova_diagnostic object.
#' @param what Table to return.
#' @param ... Ignored.
#' @return Data frame.
#' @examples
#' data(dune, package = "vegan")
#' data(dune.env, package = "vegan")
#' z <- EO_permdisp(dune, dune.env$Management, permutations = 19, seed = 1)
#' EO_table(z, "groups")
#' @export
EO_table.EO_permdisp <- function(object, what = c("test", "groups", "sites"), ...) {
  switch(match.arg(what), test = object$table, groups = object$groups, sites = object$sites)
}

#' @rdname EO_table.EO_permdisp
#' @export
EO_table.EO_permanova_diagnostic <- function(object, what = c("joint", "test", "groups", "sites"), ...) {
  what <- match.arg(what)
  if (what == "joint") return(object$joint_table)
  EO_table(object$dispersion, what = what)
}

#' Plot observed multivariate dispersion
#' @param object EO_permdisp or EO_permanova_diagnostic object.
#' @param lang Language of labels and alternative text.
#' @return Editable ggplot object with observations, boxplots and alt text.
#' @examples
#' data(dune, package = "vegan")
#' data(dune.env, package = "vegan")
#' z <- EO_permdisp(dune, dune.env$Management, permutations = 19, seed = 1)
#' EO_plot_dispersion(z)
#' @export
EO_plot_dispersion <- function(object, lang = c("en", "pt")) {
  if (inherits(object, "EO_permanova_diagnostic")) object <- object$dispersion
  if (!inherits(object, "EO_permdisp")) stop("Supply an EO_permdisp object.", call. = FALSE)
  lang <- match.arg(lang)
  labs <- if (lang == "pt") c("Dispers\u00e3o multivariada", "Grupo", "Dist\u00e2ncia ao centro do grupo") else
    c("Multivariate dispersion", "Group", "Distance to group centre")
  summaries <- paste(sprintf(if (lang == "pt") "%s (n=%d, m\u00e9dia=%.4g)" else "%s (n=%d, mean=%.4g)", object$groups$group,
                             object$groups$n, object$groups$mean), collapse = "; ")
  alt <- paste(labs[1L], labs[3L], summaries, eo_disp_text(object$p_value, object$alpha, lang), sep = ". ")
  p <- ggplot2::ggplot(object$sites, ggplot2::aes(x = .data$group, y = .data$dispersion, colour = .data$group)) +
    ggplot2::geom_boxplot(outlier.shape = NA, width = 0.5) +
    ggplot2::geom_point(position = ggplot2::position_jitter(width = 0.12, height = 0, seed = 1), alpha = 0.8) +
    ggplot2::scale_colour_manual(values = eo_palette(nrow(object$groups))) +
    ggplot2::labs(title = labs[1L], x = labs[2L], y = labs[3L], alt = alt) +
    ggplot2::theme_bw() + ggplot2::theme(legend.position = "none")
  attr(p, "eo_alt_text") <- alt
  p
}
