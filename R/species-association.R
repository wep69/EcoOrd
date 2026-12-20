# Shared contracts for indicator and SIMPER workflows.
eo_species_inputs <- function(x, grouping, permutations, seed, exchangeable, rationale) {
  labelled <- !is.null(rownames(x))
  x <- eo_validate_community(x)
  eo_check_no_empty(x)
  if (any(!is.finite(rowSums(x))) || any(!is.finite(colSums(x))) ||
      !is.finite(sum(x)) || max(rowSums(x)) > .Machine$double.xmax / 2) {
    stop("Abundance totals overflow; choose a documented common rescaling.", call. = FALSE)
  }
  g <- eo_validate_site_factor(grouping, nrow(x), rownames(x), "grouping", 2L)
  if (any(table(g) < 2L)) stop("Each group needs at least two sites.", call. = FALSE)
  if (identical(permutations, 0) || identical(permutations, 0L)) {
    return(list(x = x, group = g, plan = NULL, rationale = NULL))
  }
  if (!isTRUE(exchangeable) || !is.character(rationale) || length(rationale) != 1L ||
      is.na(rationale) || !nzchar(trimws(rationale))) {
    stop("Inference requires exchangeable = TRUE and a hypothesis-specific rationale.", call. = FALSE)
  }
  if (inherits(permutations, "EO_permutation_plan") && !labelled) {
    stop("An explicit permutation plan requires original site identifiers.", call. = FALSE)
  }
  plan <- eo_disp_plan(permutations, rownames(x), NULL, seed)
  arg <- eo_perm_arg(plan, nrow(x), rownames(x))
  if (any(apply(arg, 1L, function(i) all(i == seq_len(nrow(x)))))) {
    stop("The permutation plan includes the observed ordering.", call. = FALSE)
  }
  if (all(apply(arg, 1L, function(i) all(g[i] == g)))) {
    stop("No generated permutation changes group membership.", call. = FALSE)
  }
  list(x = x, group = g, plan = plan, rationale = rationale)
}

# Multiplicity across the complete declared family, including unavailable tests.
# These MC errors are plug-in approximations for RAW p, not adjusted p.
eo_species_inference <- function(p, plan, adjust, count_verified = TRUE) {
  p[!is.finite(p) | p <= 0 | p > 1] <- NA_real_
  if (is.null(plan) || !isTRUE(count_verified)) p[] <- NA_real_
  B <- if (is.null(plan)) NA_integer_ else plan$n_generated
  if (!is.null(plan) && any(!is.na(p))) {
    off_grid <- !is.na(p) & abs(p * (B + 1) - round(p * (B + 1))) > 1e-6
    p[off_grid] <- NA_real_
  }
  valid <- !is.na(p)
  data.frame(p_value = p, p_adjusted = stats::p.adjust(p, method = adjust, n = length(p)),
    mc_se = eo_perm_se(p, B, plan), nperm = ifelse(valid, B, NA_integer_),
    n_requested = if (is.null(plan)) 0L else plan$n_requested,
    n_generated = if (is.null(plan)) 0L else B,
    mode = ifelse(valid, eo_perm_mode(plan, B), "unavailable"),
    status = ifelse(valid, "ok", if (is.null(plan)) "descriptive" else "unavailable"))
}

#' Indicator species and SIMPER
#'
#' These separate workflows delegate statistics to indicspecies and vegan.
#' @param x Nonnegative site by species matrix with no empty margins.
#' @param grouping Group labels in site order, at least two sites per group.
#' @param func IndVal.g (group-equalized) or IndVal (site-weighted).
#' @param max_order Maximum number of groups per candidate combination, strictly
#' less than the number of groups. Default single groups.
#' @param permutations Positive count or EO_permutation_plan. SIMPER also accepts 0 for description only.
#' @param exchangeable Explicit affirmation that the chosen label permutations are justified.
#' @param rationale Nonempty scientific justification for inferential runs.
#' @param adjust Multiplicity adjustment, across all species or all species by pair tests.
#' @param seed Optional permutation seed.
#' @param lang Interpretation language.
#' @return An EO_indicator or EO_simper object with engine output, tables,
#'   permutation plan and cautions. MC error for raw p-values is approximate;
#'   adjusted p-values do not have an individual binomial MC standard error.
#' @references De Caceres and Legendre (2009), Ecology, \doi{10.1890/08-1823.1};
#' De Caceres et al. (2010), Oikos, \doi{10.1111/j.1600-0706.2010.18334.x};
#' Warton et al. (2012), Methods in Ecology and Evolution, \doi{10.1111/j.2041-210X.2011.00127.x}.
#' @examples
#' \donttest{
#' if (requireNamespace("indicspecies", quietly = TRUE)) {
#'   set.seed(42)
#'   x <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
#'     dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
#'   g <- factor(rep(c("A", "B"), each = 6))
#'   z <- EO_indicator(x, g, permutations = 99, exchangeable = TRUE,
#'     rationale = "Simulated randomized plots", seed = 42)
#'   EO_table(z)
#' }
#' set.seed(42)
#' x <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
#'   dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
#' g <- factor(rep(c("A", "B"), each = 6))
#' EO_table(EO_simper(x, g))
#' }
#' @export
EO_indicator <- function(x, grouping, func = c("IndVal.g", "IndVal"),
                         max_order = 1L, permutations = 999, exchangeable = FALSE,
                         rationale = NULL, adjust = c("holm", "BH", "BY", "none"),
                         seed = NULL, lang = c("en", "pt")) {
  if (!requireNamespace("indicspecies", quietly = TRUE)) {
    stop("EO_indicator requires optional package 'indicspecies'; install it first.", call. = FALSE)
  }
  func <- match.arg(func); adjust <- match.arg(adjust); lang <- match.arg(lang)
  inp <- eo_species_inputs(x, grouping, permutations, seed, exchangeable, rationale)
  if (is.null(inp$plan)) stop("Indicator inference requires positive permutations.", call. = FALSE)
  g <- inp$group; x <- inp$x; k <- nlevels(g)
  if (!is.numeric(max_order) || length(max_order) != 1L || !is.finite(max_order) ||
      max_order != floor(max_order) || max_order < 1L || max_order >= k) {
    stop("max_order must be an integer from 1 to number of groups minus 1.", call. = FALSE)
  }
  # Engine uses sorted labels, so use stable, unambiguous codes.
  codes <- sprintf("G%08d", as.integer(g))
  combinations <- sum(choose(k, seq_len(max_order)))
  if (!is.finite(combinations) || combinations * max(nrow(x), ncol(x)) > 1e7) {
    stop("Candidate combination matrix too large; reduce max_order explicitly.", call. = FALSE)
  }
  fit <- indicspecies::multipatt(x, codes, func = func, min.order = 1L,
    max.order = as.integer(max_order), control = NULL, permutations = inp$plan$indices)
  s <- fit$sign
  if (!identical(rownames(s), colnames(x)) || nrow(fit$A) != ncol(x) ||
      !identical(dim(fit$A), dim(fit$B)) || !identical(dim(fit$A), dim(fit$str)) ||
      nrow(fit$comb) != nrow(x) || ncol(fit$comb) != ncol(fit$A) ||
      !is.numeric(s$index) || anyNA(s$index) || any(s$index < 1L | s$index > ncol(fit$A))) {
    stop("Unexpected indicspecies result structure; inspect engine version.", call. = FALSE)
  }
  pattern <- vapply(seq_len(ncol(fit$comb)), function(j) {
    paste(levels(g)[seq_len(k) %in% unique(as.integer(g)[fit$comb[, j] == 1])], collapse = " + ")
  }, character(1))
  idx <- cbind(seq_len(nrow(s)), s$index)
  A <- as.numeric(fit$A[idx]); B <- as.numeric(fit$B[idx]); root <- as.numeric(s$stat)
  if (any(!is.finite(c(A, B, root))) || any(abs(root^2 - A * B) > 1e-7)) {
    stop("IndVal component identity failed; inspect engine output.", call. = FALSE)
  }
  tab <- data.frame(species = rownames(s), pattern_id = s$index,
    pattern = pattern[s$index], specificity = A, fidelity = B,
    indval = A * B, sqrt_indval = root, prevalence = colMeans(x > 0),
    stringsAsFactors = FALSE, row.names = NULL)
  tab <- cbind(tab, eo_species_inference(as.numeric(s$p.value), inp$plan, adjust))
  all_patterns <- data.frame(species = rep(colnames(x), times = length(pattern)),
    pattern_id = rep(seq_along(pattern), each = ncol(x)),
    pattern = rep(pattern, each = ncol(x)), specificity = as.vector(fit$A),
    fidelity = as.vector(fit$B), indval = as.vector(fit$str)^2)
  note <- if (lang == "pt") c(
    "IndVal combina especificidade A e fidelidade B; o motor retorna a raiz quadrada de A vezes B.",
    "O teste reavalia a melhor combina\u00e7\u00e3o de grupos em cada permuta\u00e7\u00e3o. N\u00e3o testa cada combina\u00e7\u00e3o separadamente.",
    "Associa\u00e7\u00e3o indicadora n\u00e3o demonstra causalidade nem validade em novos s\u00edtios.") else c(
    "IndVal combines specificity A and fidelity B; the engine returns the square root of A times B.",
    "The best group combination is searched again in each permutation, not tested separately for every combination.",
    "Indicator association does not establish causality or validity at new sites.")
  structure(list(table = tab, patterns = all_patterns, engine = fit, group = g,
    permutation_plan = inp$plan, rationale = inp$rationale, adjust = adjust,
    family_size = nrow(tab), func = func, max_order = max_order, lang = lang,
    interpretation = note, engine_version = as.character(utils::packageVersion("indicspecies")),
    mc_note = "Raw p plug-in approximation conditional on engine using every supplied draw; exact enumeration has no Monte Carlo sampling error."), class = "EO_indicator")
}

#' @rdname EO_indicator
#' @export
EO_simper <- function(x, grouping, permutations = 0L, exchangeable = FALSE,
                      rationale = NULL, adjust = c("holm", "BH", "BY", "none"),
                      seed = NULL, lang = c("en", "pt")) {
  adjust <- match.arg(adjust); lang <- match.arg(lang)
  inp <- eo_species_inputs(x, grouping, permutations, seed, exchangeable, rationale)
  x <- inp$x; g <- inp$group
  # Use encoded levels to avoid ambiguous pair names when group labels contain underscores.
  codes <- sprintf("G%08d", as.integer(g)); lev <- levels(g)
  if (choose(nrow(x), 2) * ncol(x) > 1e7) {
    stop("SIMPER pair by species matrix too large for this workflow.", call. = FALSE)
  }
  arg <- if (is.null(inp$plan)) 0L else inp$plan$indices
  # vegan::simper() accepts 'parallel' but does not use it and warns; omit it.
  fit <- vegan::simper(x, codes, permutations = arg)
  pairs <- utils::combn(seq_along(lev), 2L)
  keys <- apply(pairs, 2L, function(j) paste(sprintf("G%08d", j), collapse = "_"))
  # vegan may order pair labels by data appearance rather than by level order.
  canon <- vapply(names(fit), function(nm) {
    parts <- sort(as.integer(sub("^G", "", strsplit(nm, "_", fixed = TRUE)[[1L]])))
    paste(sprintf("G%08d", parts), collapse = "_")
  }, character(1))
  idx <- match(keys, canon)
  if (anyNA(idx) || anyDuplicated(canon)) stop("Unexpected SIMPER pair labels.", call. = FALSE)
  tabs <- lapply(seq_along(keys), function(i) {
    z <- fit[[idx[i]]]; sp <- z$species; n <- length(sp)
    if (!identical(as.character(sp), colnames(x)) || length(z$average) != n ||
        length(z$sd) != n || length(z$ava) != n || length(z$avb) != n ||
        any(!is.finite(z$average)) || any(z$average < 0) ||
        length(z$overall) != 1L || !is.finite(z$overall) ||
        abs(sum(z$average) - z$overall) > 1e-8) stop("Invalid SIMPER contribution output.", call. = FALSE)
    a <- as.numeric(z$average); sd <- as.numeric(z$sd); o <- order(a, decreasing = TRUE)
    rel <- if (z$overall > 0) 100 * a / z$overall else rep(NA_real_, n)
    cum <- rep(NA_real_, n); cum[o] <- cumsum(rel[o])
    p <- if (length(z$p) == n && z$overall > 0) as.numeric(z$p) else rep(NA_real_, n)
    # No test for a degenerate zero-contribution pair or nonfinite ratio.
    eligible <- is.finite(z$ratio) & z$overall > 0
    data.frame(species = sp, pair_id = i, group_a = lev[pairs[1L,i]],
      group_b = lev[pairs[2L,i]], pair = paste(lev[pairs[,i]], collapse = " / "),
      average = a, sd = sd, ratio = ifelse(is.finite(z$ratio), z$ratio, NA_real_),
      mean_a = as.numeric(z$ava), mean_b = as.numeric(z$avb),
      overall = z$overall, percent = rel, cumulative_percent = cum,
      rank = match(seq_len(n), o), engine_p = p, eligible = eligible, stringsAsFactors = FALSE)
  })
  tab <- do.call(rbind, tabs); rownames(tab) <- NULL
  count_ok <- !is.null(inp$plan) && isTRUE(attr(fit, "permutations") == inp$plan$n_generated)
  tab <- cbind(tab, eo_species_inference(ifelse(tab$eligible, tab$engine_p, NA_real_), inp$plan, adjust, count_ok))
  tab <- tab[order(tab$pair_id, tab$rank), , drop = FALSE]; rownames(tab) <- NULL
  summary <- unique(tab[, c("pair_id", "group_a", "group_b", "pair", "overall")])
  note <- if (lang == "pt") c(
    "SIMPER decomp\u00f5e a dissimilaridade m\u00e9dia de Bray-Curtis entre grupos; as contribui\u00e7\u00f5es s\u00e3o n\u00e3o negativas.",
    "Abund\u00e2ncia e variabilidade elevadas podem produzir contribui\u00e7\u00f5es elevadas, mesmo sem efeito de tratamento.",
    "Os testes opcionais avaliam contribui\u00e7\u00e3o sob permuta\u00e7\u00e3o de r\u00f3tulos, n\u00e3o diferen\u00e7as de m\u00e9dia por esp\u00e9cie.") else c(
    "SIMPER decomposes mean between-group Bray-Curtis dissimilarity into nonnegative contributions.",
    "High abundance and variability can generate high contributions even without treatment effects.",
    "Optional tests assess contribution under label permutation, not species-wise mean differences.")
  structure(list(table = tab, pairs = summary, engine = fit, group = g,
    permutation_plan = inp$plan, rationale = inp$rationale, adjust = adjust,
    family_size = nrow(tab), lang = lang, interpretation = note,
    engine_version = as.character(utils::packageVersion("vegan")),
    mc_note = "Raw p plug-in approximation; count checked against engine attribute, no per-draw null matrix returned."), class = "EO_simper")
}

#' @rdname EO_indicator
#' @param object Fitted object.
#' @param what Requested table.
#' @param ... Ignored.
#' @export
EO_table.EO_indicator <- function(object, what = c("species", "patterns"), ...) {
  switch(match.arg(what), species = object$table, patterns = object$patterns)
}

#' @rdname EO_indicator
#' @export
EO_table.EO_simper <- function(object, what = c("species", "pairs"), ...) {
  switch(match.arg(what), species = object$table, pairs = object$pairs)
}

#' Species association and contribution graphics
#' @param object EO_indicator or EO_simper object.
#' @param type Lollipop, bar or heatmap.
#' @param top_n Maximum species selected by largest displayed metric across patterns or pairs.
#' @param lang Plot language.
#' @return Editable ggplot with alternative text.
#' @examples
#' set.seed(42)
#' x <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
#'   dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
#' g <- factor(rep(c("A", "B"), each = 6))
#' z <- EO_simper(x, g)
#' EO_plot_species_association(z)
#' @export
EO_plot_species_association <- function(object, type = c("lollipop", "bar", "heatmap"),
                                        top_n = 15L, lang = c("en", "pt")) {
  type <- match.arg(type); lang <- match.arg(lang)
  if (!is.numeric(top_n) || length(top_n) != 1L || !is.finite(top_n) ||
      top_n < 1L || top_n != floor(top_n)) stop("top_n must be a positive integer.", call. = FALSE)
  if (inherits(object, "EO_indicator")) {
    z <- if (type == "heatmap") object$patterns else object$table
    d <- data.frame(species = z$species, panel = paste(z$pattern_id, z$pattern), value = z$indval)
    metric <- "IndVal (A \u00d7 B)"
  } else if (inherits(object, "EO_simper")) {
    z <- object$table
    d <- data.frame(species = z$species, panel = paste(z$pair_id, z$pair), value = z$percent)
    metric <- if (lang == "pt") "Contribui\u00e7\u00e3o relativa (%)" else "Relative contribution (%)"
  } else stop("Supply EO_indicator or EO_simper object.", call. = FALSE)
  d <- d[is.finite(d$value), , drop = FALSE]
  if (!nrow(d)) stop("No finite metric available to plot.", call. = FALSE)
  score <- sort(tapply(d$value, d$species, max), decreasing = TRUE)
  keep <- names(utils::head(score, top_n))
  d <- d[d$species %in% keep, , drop = FALSE]
  d$species <- factor(d$species, levels = rev(keep))
  title <- if (lang == "pt") "Associa\u00e7\u00e3o e contribui\u00e7\u00e3o de esp\u00e9cies" else "Species association and contribution"
  alt <- paste(title, metric, if (lang == "pt") "Esp\u00e9cies exibidas" else "Species displayed", length(keep))
  if (type == "heatmap") {
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$panel, y = .data$species, fill = .data$value)) +
      ggplot2::geom_tile(colour = "white") + ggplot2::scale_fill_gradient(low = "#F5F5F5", high = "#0072B2") +
      ggplot2::labs(x = NULL, y = NULL, fill = metric) +
      ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
  } else {
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$value, y = .data$species))
    if (type == "bar") p <- p + ggplot2::geom_col(fill = "#0072B2") else
      p <- p + ggplot2::geom_segment(ggplot2::aes(x = 0, xend = .data$value, yend = .data$species), colour = "#0072B2") +
      ggplot2::geom_point(colour = "#D55E00")
    p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$panel)) + ggplot2::labs(x = metric, y = NULL)
  }
  p <- p + ggplot2::theme_bw() + ggplot2::labs(title = title, alt = alt)
  if (type == "heatmap") p <- p + ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
  attr(p, "eo_alt_text") <- alt; p
}
