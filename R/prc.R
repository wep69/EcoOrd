#' Principal response curves for complete repeated profiles
#'
#' Wraps vegan::prc for complete repeated profiles with a fixed treatment
#' per experimental unit. No automatic transformation or permutation test.
#' @param x Nonnegative community matrix, observations by species.
#' @param treatment Treatment per observation.
#' @param time Sampling time per observation. Numeric times are sorted;
#'   factors retain their levels; character times require time_levels.
#' @param unit_id Independent experimental unit per observation.
#' @param reference Explicit reference treatment label.
#' @param block Optional randomization block per observation, constant per unit.
#' @param time_levels Optional explicit chronological order of observed times.
#' @param transform One of none, log1p or hellinger; applied only on request.
#' @param permutations NULL for descriptive analysis or an EO_permutation_plan
#'   preserving complete profiles, time positions and declared blocks.
#' @param axis Positive constrained axis for curves and species weights.
#' @param lang Interpretation language.
#' @return EO_prc object with engine, curves, species weights, inertia, tests,
#'   settings and interpretation. Tests are global and first-axis, regardless
#'   of the plotted axis.
#' @references Van den Brink PJ and ter Braak CJF (1999). Environmental
#'   Toxicology and Chemistry 18:138-148. \doi{10.1002/etc.5620180207}
#' @export
EO_prc <- function(x, treatment, time, unit_id, reference, block = NULL,
                   time_levels = NULL, transform = c("none", "log1p", "hellinger"),
                   permutations = NULL, axis = 1L, lang = c("en", "pt")) {
  cl <- match.call()
  transform <- match.arg(transform)
  lang <- match.arg(lang)
  x <- eo_validate_community(x)
  n <- nrow(x); ids <- rownames(x)
  tr <- eo_validate_site_factor(treatment, n, ids, "treatment", 2L)
  u <- eo_validate_site_factor(unit_id, n, ids, "unit_id", 2L)
  tt <- eo_validate_site_factor(time, n, ids, "time", 2L)
  if (is.null(time_levels)) {
    if (is.numeric(time)) time_levels <- sort(unique(time))
    else if (is.factor(time)) time_levels <- levels(droplevels(time))
    else stop("Character time requires explicit chronological time_levels.", call. = FALSE)
  }
  time_levels <- as.character(time_levels)
  if (anyNA(time_levels) || anyDuplicated(time_levels) || !setequal(time_levels, levels(tt)))
    stop("time_levels must contain each observed time exactly once.", call. = FALSE)
  tt <- factor(as.character(time), levels = time_levels, ordered = FALSE)
  if (!is.character(reference) || length(reference) != 1L || is.na(reference) || !reference %in% levels(tr))
    stop("reference must be an observed treatment label.", call. = FALSE)
  tr <- stats::relevel(factor(as.character(tr), levels = levels(tr)), ref = reference)
  b <- if (is.null(block)) factor(rep("all", n)) else eo_validate_site_factor(block, n, ids, "block")
  if (any(table(u, tt) != 1L)) stop("PRC requires complete profiles with one observation per unit and time.", call. = FALSE)
  if (any(vapply(split(tr, u), function(z) length(unique(z)) != 1L, logical(1))) ||
      any(vapply(split(b, u), function(z) length(unique(z)) != 1L, logical(1))))
    stop("Treatment and block must be constant within each unit.", call. = FALSE)
  first <- !duplicated(u)
  unit_counts <- table(tr[first])
  if (any(unit_counts < 2L)) stop("At least two independent units per treatment are required.", call. = FALSE)
  audit <- EO_design_audit(ids, as.character(u), design = "repeated",
                          block = if (is.null(block)) NULL else as.character(b), time = tt)
  if (!is.null(permutations)) eo_prc_check_plan(permutations, ids, u, tt, b, tr)
  if (transform == "hellinger" && any(rowSums(x) == 0))
    stop("Hellinger transformation requires nonempty observations.", call. = FALSE)
  y <- switch(transform, none = x, log1p = log1p(x), hellinger = vegan::decostand(x, "hellinger"))
  if (any(!is.finite(y))) stop("Transformation returned nonfinite values.", call. = FALSE)
  fit <- vegan::prc(y, tr, tt)
  eig <- as.numeric(vegan::eigenvals(fit, model = "constrained"))
  if (!length(eig) || any(!is.finite(eig)) || sum(eig) <= 0)
    stop("PRC has no positive constrained inertia.", call. = FALSE)
  if (!is.numeric(axis) || length(axis) != 1L || !is.finite(axis) || axis != floor(axis) || axis < 1 || axis > length(eig))
    stop("axis must identify an available constrained axis.", call. = FALSE)
  axis <- as.integer(axis)
  sm <- summary(fit, axis = axis, scaling = "sites")
  co <- stats::coef(sm)
  # Explicit interface contract with summary.prc: nonreference treatment rows,
  # chronological time columns. Never guess orientation or silently reorder.
  if (!is.matrix(co) || !identical(rownames(co), levels(tr)[-1L]) ||
      !identical(colnames(co), levels(tt)) || any(!is.finite(co)))
    stop("Unexpected vegan PRC coefficient structure.", call. = FALSE)
  weights <- as.numeric(sm$sp)
  if (length(weights) != ncol(y) || any(!is.finite(weights)) || sum(weights^2) <= 0)
    stop("Unexpected vegan PRC species scores.", call. = FALSE)
  co <- rbind(rep(0, ncol(co)), co); rownames(co)[1L] <- reference
  curves <- data.frame(treatment = factor(rep(levels(tr), each = nlevels(tt)), levels = levels(tr)),
                       time = factor(rep(levels(tt), times = nlevels(tr)), levels = levels(tt)),
                       coefficient = as.vector(t(co)), axis = axis)
  species <- data.frame(species = colnames(y), weight = weights,
                        squared_weight_pct = 100 * weights^2 / sum(weights^2), axis = axis)
  total <- fit$tot.chi
  inertia <- data.frame(component = c("time_conditioned", "treatment_and_interaction", "residual"),
                        inertia = c(fit$pCCA$tot.chi, fit$CCA$tot.chi,
                                    if (is.null(fit$CA)) 0 else fit$CA$tot.chi))
  inertia$pct_total <- 100 * inertia$inertia / total
  axes <- data.frame(axis = seq_along(eig), eigenvalue = eig,
                     pct_constrained = 100 * eig / sum(eig), pct_total = 100 * eig / total)
  tests <- data.frame(test = c("global", "first_axis"), F = NA_real_, p_value = NA_real_,
                      mc_se = NA_real_, nperm = NA_integer_, mode = "not_requested")
  tests$n_requested <- if (is.null(permutations)) NA_integer_ else permutations$n_requested
  tests$n_generated <- if (is.null(permutations)) NA_integer_ else permutations$n_generated
  engine_tests <- NULL
  test_errors <- character()
  if (!is.null(permutations)) {
    arg <- eo_perm_arg(permutations, n, ids)
    engine_tests <- list(global = tryCatch(stats::anova(fit, permutations = arg, model = "reduced", parallel = 1), error = identity),
                         first_axis = tryCatch(stats::anova(fit, permutations = arg, model = "reduced", first = TRUE, parallel = 1), error = identity))
    for (j in seq_along(engine_tests)) {
      a <- engine_tests[[j]]
      if (inherits(a, "error")) {
        test_errors <- c(test_errors, paste(tests$test[j], conditionMessage(a)))
        tests$mode[j] <- "unverified"
        next
      }
      null <- attr(a, "F.perm", exact = TRUE)
      if (is.null(null)) null <- attr(a, "f_perm", exact = TRUE)
      count <- eo_anova_nperm(a, permutations)
      f <- if ("F" %in% names(a)) as.numeric(a[1L, "F"]) else NA_real_
      p <- if ("Pr(>F)" %in% names(a)) as.numeric(a[1L, "Pr(>F)"]) else NA_real_
      valid <- length(null) > 0L && all(is.finite(null)) && !is.na(count) &&
        length(f) == 1L && is.finite(f) && length(p) == 1L && is.finite(p) && p > 0 && p <= 1
      tests$F[j] <- if (length(f) == 1L) f else NA_real_
      tests$mode[j] <- if (valid) eo_perm_mode(permutations, count) else "unverified"
      if (valid) {
        tests$p_value[j] <- p; tests$nperm[j] <- count
        tests$mc_se[j] <- eo_perm_se(p, count, permutations)
      }
    }
  }
  interpretation <- eo_prc_text(reference, transform, axis, axes, tests, lang)
  structure(list(call = cl, engine = fit, curves = curves, species = species,
                 inertia = inertia, axes = axes, tests = tests, engine_tests = engine_tests,
                 test_errors = test_errors, design = audit, unit_counts = unit_counts, permutation_plan = permutations,
                 reference = reference, transform = transform, axis = axis, scaling = "sites",
                 interpretation = interpretation, lang = lang), class = "EO_prc")
}

# Require whole profiles, matched time positions and blocks. This checks index
# geometry, not randomization or reduced-model residual exchangeability.
eo_prc_check_plan <- function(plan, ids, u, tt, b, tr) {
  if (!inherits(plan, "EO_permutation_plan")) stop("PRC inference requires an explicit whole-profile permutation plan.", call. = FALSE)
  if (is.null(plan$rationale) || length(plan$rationale) != 1L || is.na(plan$rationale) || !nzchar(trimws(plan$rationale)))
    stop("PRC permutation plan requires a scientific rationale.", call. = FALSE)
  if (!identical(as.character(plan$design$identity$unit_id), as.character(u)))
    stop("Permutation plan experimental units must match PRC units.", call. = FALSE)
  if (anyNA(plan$design$identity$block)) {
    if (nlevels(b) > 1L) stop("Permutation plan must declare PRC blocks.", call. = FALSE)
  } else if (!identical(as.character(plan$design$identity$block), as.character(b)))
    stop("Permutation plan blocks must match PRC blocks.", call. = FALSE)
  if (!identical(as.character(plan$design$time), as.character(tt)))
    stop("Permutation plan times must match PRC times.", call. = FALSE)
  arg <- eo_perm_arg(plan, length(ids), ids)
  if (nrow(arg) != plan$n_generated || any(apply(arg, 1L, function(i) all(i == seq_along(ids)))))
    stop("Inconsistent permutation count or observed ordering included.", call. = FALSE)
  groups <- split(seq_along(u), u)
  ok <- apply(arg, 1L, function(i) all(tt[i] == tt) && all(b[i] == b) &&
    all(vapply(groups, function(j) length(unique(u[i[j]])) == 1L, logical(1))))
  if (!all(ok)) stop("Permutations must preserve whole profiles, time positions and blocks.", call. = FALSE)
  if (!any(apply(arg, 1L, function(i) any(tr[i] != tr))))
    stop("Permutation plan never changes treatment allocation.", call. = FALSE)
  invisible(TRUE)
}

eo_prc_text <- function(reference, transform, axis, axes, tests, lang) {
  pct <- axes$pct_constrained[axis]
  base <- if (lang == "pt") c(
    sprintf("O eixo PRC %d representa %.3g%% da in\u00e9rcia restrita, na escala %s, em rela\u00e7\u00e3o a %s.", axis, pct, transform, reference),
    "Pesos de mesmo sinal acompanham a curva; pesos de sinal oposto indicam resposta inversa no eixo. O sinal conjunto \u00e9 arbitr\u00e1rio.",
    "Pesos pr\u00f3ximos de zero n\u00e3o demonstram aus\u00eancia de resposta. Pesos quadr\u00e1ticos relativos n\u00e3o s\u00e3o cos\u00b2 nem testes por esp\u00e9cie.",
    "O teste global inclui tratamento e intera\u00e7\u00e3o com tempo; o teste do primeiro eixo n\u00e3o \u00e9 um teste isolado da intera\u00e7\u00e3o.",
    "Blocos restringem permuta\u00e7\u00f5es, mas n\u00e3o s\u00e3o covari\u00e1veis do ajuste. A validade do teste depende da casualiza\u00e7\u00e3o e da permutabilidade dos res\u00edduos.",
    "Sem ajuste de multiplicidade entre hip\u00f3teses. N\u00e3o h\u00e1 infer\u00eancia espec\u00edfica para o eixo visualizado quando diferente do primeiro.") else c(
    sprintf("PRC axis %d represents %.3g%% of constrained inertia, on the %s scale, relative to %s.", axis, pct, transform, reference),
    "Species weights with the same sign follow the curve; opposite signs indicate opposite responses on that axis. Joint sign is arbitrary.",
    "Near-zero weights do not prove absence of response. Relative squared weights are neither cos-squared nor species tests.",
    "The global test includes treatment and its interaction with time; the first-axis test is not an isolated interaction test.",
    "Blocks restrict permutations but are not model covariates. Valid inference depends on randomization and residual exchangeability.",
    "No multiplicity adjustment across hypotheses. No axis-specific inference for displayed axes other than the first.")
  for (j in seq_len(nrow(tests))) {
    p <- tests$p_value[j]
    base <- c(base, if (is.finite(p)) sprintf("%s: p=%.4g; MC SE=%.4g; B=%d.", tests$test[j], p, tests$mc_se[j], tests$nperm[j]) else
      paste(tests$test[j], if (lang == "pt") "sem infer\u00eancia verific\u00e1vel." else "no verified inference."))
  }
  base
}

#' Tables of principal response curves
#' @param object EO_prc object.
#' @param what Table to return.
#' @param ... Ignored.
#' @return Data frame.
#' @examples
#' set.seed(42)
#' u <- rep(1:6, each = 3)
#' tt <- rep(1:3, 6)
#' g <- rep(rep(c("Control", "Treatment"), each = 3), each = 3)
#' x <- matrix(stats::rpois(90, 10) + 1L, 18, 5)
#' rownames(x) <- paste0("P", 1:18)
#' colnames(x) <- paste0("sp", 1:5)
#' z <- EO_prc(x, g, tt, u, reference = "Control")
#' EO_table(z, "curves")
#' @export
EO_table.EO_prc <- function(object, what = c("axes", "curves", "species", "inertia", "tests"), ...) {
  object[[match.arg(what)]]
}

#' Plot principal response curves or species weights
#' @param object EO_prc object.
#' @param what Curve or species-weight display.
#' @param top_n Positive maximum number of species displayed.
#' @param lang Label and alternative-text language.
#' @return Editable ggplot object with alternative text.
#' @examples
#' set.seed(42)
#' u <- rep(1:6, each = 3)
#' tt <- rep(1:3, 6)
#' g <- rep(rep(c("Control", "Treatment"), each = 3), each = 3)
#' x <- matrix(stats::rpois(90, 10) + 1L, 18, 5)
#' rownames(x) <- paste0("P", 1:18)
#' colnames(x) <- paste0("sp", 1:5)
#' z <- EO_prc(x, g, tt, u, reference = "Control")
#' EO_plot_prc(z)
#' @export
EO_plot_prc <- function(object, what = c("curves", "species"), top_n = 15L, lang = c("en", "pt")) {
  if (!inherits(object, "EO_prc")) stop("Supply an EO_prc object.", call. = FALSE)
  what <- match.arg(what); lang <- match.arg(lang)
  if (!is.numeric(top_n) || length(top_n) != 1L || !is.finite(top_n) || top_n < 1 || top_n != floor(top_n))
    stop("top_n must be a positive integer.", call. = FALSE)
  if (what == "curves") {
    d <- object$curves
    labels <- if (lang == "pt") c("Curvas de resposta principais", "Tempo (categorias)", "Coeficiente PRC", "Tratamento") else
      c("Principal response curves", "Time (categories)", "PRC coefficient", "Treatment")
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$time, y = .data$coefficient, group = .data$treatment, colour = .data$treatment)) +
      ggplot2::geom_hline(yintercept = 0, linetype = 2, colour = "grey50") + ggplot2::geom_line() + ggplot2::geom_point() +
      ggplot2::scale_colour_manual(values = eo_palette(nlevels(d$treatment)))
    alt <- paste(labels[1L], eo_prc_text(object$reference, object$transform, object$axis, object$axes, object$tests, lang)[1L], paste(sprintf("%s/%s=%.3g", d$treatment, d$time, d$coefficient), collapse = "; "))
  } else {
    d <- object$species[utils::head(order(abs(object$species$weight), decreasing = TRUE), top_n), , drop = FALSE]
    d$species <- factor(d$species, levels = rev(d$species))
    labels <- if (lang == "pt") c("Pesos das esp\u00e9cies", "Esp\u00e9cie", "Peso PRC", "") else c("Species weights", "Species", "PRC weight", "")
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$species, y = .data$weight)) +
      ggplot2::geom_col(fill = "#0072B2") + ggplot2::geom_hline(yintercept = 0) + ggplot2::coord_flip()
    alt <- paste(labels[1L], paste(sprintf("%s=%.3g", d$species, d$weight), collapse = "; "))
  }
  lab <- list(title = labels[1L], subtitle = paste("PRC", object$axis),
    x = labels[2L], y = labels[3L], alt = alt)
  # An empty colour label makes ggplot2 emit an "unknown labels" message.
  if (nzchar(labels[4L])) lab$colour <- labels[4L]
  p <- p + do.call(ggplot2::labs, lab) + ggplot2::theme_bw()
  attr(p, "eo_alt_text") <- alt
  p
}
