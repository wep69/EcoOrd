# Three-table analysis. Never align data by position silently.
eo_rlq_data <- function(R, L, Q, presence_absence) {
  if (!requireNamespace("ade4", quietly = TRUE))
    stop("Install optional package 'ade4' to use three-table analysis.", call. = FALSE)
  if (!is.logical(presence_absence) || length(presence_absence) != 1L || is.na(presence_absence))
    stop("presence_absence must be TRUE or FALSE.", call. = FALSE)
  if (any(vapply(list(R, L, Q), function(z) is.data.frame(z) && .row_names_info(z, 1L) < 0L, logical(1))))
    stop("Use explicit site and species row identifiers, not automatic row names.", call. = FALSE)
  if (is.null(rownames(L)) || is.null(colnames(L)) || is.null(rownames(R)) || is.null(rownames(Q)) ||
      !identical(rownames(R), rownames(L)) || !identical(rownames(Q), colnames(L)))
    stop("R site IDs and Q species IDs must match L exactly, in order.", call. = FALSE)
  L <- eo_validate_community(L, "L"); eo_check_no_empty(L)
  if (!is.finite(sum(L))) stop("L total abundance is not finite.", call. = FALSE)
  check <- function(x, label) {
    if (!is.data.frame(x) && !is.matrix(x)) stop(label, " must be a data frame or matrix.", call. = FALSE)
    x <- as.data.frame(x, stringsAsFactors = FALSE)
    if (!ncol(x) || anyNA(names(x)) || any(!nzchar(names(x))) || anyDuplicated(names(x)))
      stop(label, " requires unique nonempty variable names.", call. = FALSE)
    for (j in seq_along(x)) {
      z <- x[[j]]
      if (is.factor(z) && !is.ordered(z)) {
        if (anyNA(z) || any(table(z) == 0L) || nlevels(z) < 2L)
          stop(label, " factor must have at least two observed levels and no missing or unused levels.", call. = FALSE)
      } else if (is.numeric(z) && !is.complex(z) && is.null(dim(z))) {
        if (any(!is.finite(z)) || length(unique(z)) < 2L)
          stop(label, " numeric variables must be finite and nonconstant.", call. = FALSE)
      } else stop(label, " accepts numeric variables and unordered factors only.", call. = FALSE)
    }
    x
  }
  if (presence_absence) L <- 1 * (L > 0)
  list(R = check(R, "R"), L = as.data.frame(L), Q = check(Q, "Q"), presence_absence = presence_absence)
}

#' Three-table RLQ ordination
#' @param R Environmental data, sites by variables.
#' @param L Community data, sites by species, nonnegative.
#' @param Q Trait data, species by variables.
#' @param axes Positive integer number of retained axes.
#' @param presence_absence Explicit conversion of L to presence and absence.
#' @param lang Interpretation language.
#' @return EO_rlq object with ade4 fit, axis and score tables, and interpretation.
#' @examples
#' \donttest{
#' if (requireNamespace("ade4", quietly = TRUE)) {
#'   set.seed(42)
#'   L <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
#'     dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
#'   R <- data.frame(pH = runif(12), moisture = runif(12), row.names = rownames(L))
#'   Q <- data.frame(height = runif(5), mass = runif(5), row.names = colnames(L))
#'   z <- EO_rlq(R, L, Q)
#'   EO_table(z)
#' }
#' }
#' @export
EO_rlq <- function(R, L, Q, axes = 2L, presence_absence = FALSE, lang = c("en", "pt")) {
  lang <- match.arg(lang); d <- eo_rlq_data(R, L, Q, presence_absence)
  axes <- eo_validate_permutations(axes)
  # The three preparatory analyses must retain at least the requested axes;
  # nf = 1L silently truncated the RLQ rank in recent ade4 versions.
  dl <- ade4::dudi.coa(d$L, scannf = FALSE, nf = axes)
  dr <- ade4::dudi.hillsmith(d$R, row.w = dl$lw, scannf = FALSE, nf = axes)
  dq <- ade4::dudi.hillsmith(d$Q, row.w = dl$cw, scannf = FALSE, nf = axes)
  fit <- ade4::rlq(dr, dl, dq, scannf = FALSE, nf = axes)
  eig <- fit$eig
  if (length(eig) < axes || fit$nf < axes || any(!is.finite(eig)) || sum(eig) <= 0)
    stop("Requested axes exceed usable RLQ rank or co-inertia is degenerate.", call. = FALSE)
  pct <- 100 * eig / sum(eig)
  at <- data.frame(axis = seq_along(eig), eigenvalue = eig, pct_coinertia = pct, cumulative_pct = cumsum(pct), retained = seq_along(eig) <= fit$nf)
  score <- function(z) data.frame(id = rownames(z), z, check.names = FALSE, row.names = NULL)
  interpretation <- if (lang == "pt") c(
    sprintf("O primeiro eixo representa %.2f%% da coin\u00e9rcia RLQ.", pct[1L]),
    "Os eixos descrevem a associa\u00e7\u00e3o ambiente e atributos mediada pela comunidade; n\u00e3o s\u00e3o porcentagens da abund\u00e2ncia explicada.",
    "Sinais arbitr\u00e1rios e escalas distintas entre pain\u00e9is. N\u00e3o inferir causalidade nem signific\u00e2ncia dos escores.",
    "A an\u00e1lise de Hill-Smith \u00e9 uma etapa interna ponderada; n\u00e3o \u00e9 uma nova API de ACP.") else c(
    sprintf("The first axis represents %.2f%% of RLQ co-inertia.", pct[1L]),
    "Axes describe community-mediated environment and trait association, not percentages of abundance explained.",
    "Signs are arbitrary and panels have distinct scales. Scores do not establish causality or significance.",
    "Hill-Smith is an internal weighted step, not a new PCA API.")
  structure(list(engine = fit, inputs = d, duality = list(R = dr, L = dl, Q = dq), axes = at,
    sites = score(fit$lR), species = score(fit$lQ), environment = score(fit$li), traits = score(fit$co),
    interpretation = interpretation, lang = lang, engine_version = as.character(utils::packageVersion("ade4")), call = match.call()), class = "EO_rlq")
}

# Extract engine results, refusing incomplete or non-finite null draws.
eo_fc_component <- function(z, B) {
  obs <- as.numeric(z$obs); p <- as.numeric(z$pvalue); nrep <- as.numeric(z$rep)
  if (length(nrep) == 1L) nrep <- rep(nrep, length(obs))
  sim <- as.matrix(z$sim)
  if (!length(obs) || length(p) != length(obs) || length(nrep) != length(obs) ||
      nrow(sim) != B || ncol(sim) != length(obs)) stop("Unexpected ade4 permutation output.", call. = FALSE)
  valid <- colSums(is.finite(sim))
  # Some engine versions use a negative sentinel for undefined statistics.
  valid <- pmin(valid, colSums(sim >= 0, na.rm = TRUE))
  expected <- (colSums(sweep(sim, 2L, obs, `>=`), na.rm = TRUE) + 1)/(B+1)
  ok <- is.finite(obs) & obs >= 0 & is.finite(p) & p >= 1/(B+1) - 1e-12 & p <= 1 & is.finite(nrep) & nrep == B & valid == B & abs(p - expected) < 1e-10
  ok[is.na(ok)] <- FALSE
  p[!ok] <- NA_real_
  list(obs = obs, p = p, B = pmin(nrep, valid), mcse = sqrt(B * p * (1-p))/(B+1), ok = ok)
}

# Plug-in SD of max of independent plus-one binomial estimators.
# Not a binomial SE for the combined p itself. Both components have B draws.
eo_fc_max_se <- function(p2, p4, B) {
  if (!is.finite(p2) || !is.finite(p4)) return(NA_real_)
  k <- 0:B
  cdf <- stats::pbinom(k, B, p2) * stats::pbinom(k, B, p4)
  prob <- pmax(0, diff(c(0, cdf)))
  prob <- prob / sum(prob)
  grid <- (k+1)/(B+1)
  sqrt(sum(prob * (grid - sum(prob * grid))^2))
}

eo_fc_table <- function(a, b, labels, B, adjust) {
  u <- eo_fc_component(a, B); v <- eo_fc_component(b, B)
  if (length(u$obs) != nrow(labels) || length(v$obs) != nrow(labels) ||
      !isTRUE(all.equal(u$obs, v$obs, tolerance = 1e-8))) stop("Incompatible model 2 and 4 results.", call. = FALSE)
  p <- pmax(u$p, v$p)
  cbind(labels, statistic = u$obs, p_model2 = u$p, p_model4 = v$p,
        B_model2 = u$B, B_model4 = v$B, mcse_model2 = u$mcse, mcse_model4 = v$mcse,
        p_value = p, mcse = vapply(seq_along(p), function(i) eo_fc_max_se(u$p[i], v$p[i], B), numeric(1)),
        p_adjusted = stats::p.adjust(p, method = adjust, n = length(p)), adjustment = adjust,
        status = ifelse(u$ok & v$ok, "ok", "invalid_draws_or_statistic"))
}

#' Fourth-corner tests with sequential model 6
#' @inheritParams EO_rlq
#' @param permutations Draws per component model (at most 99999).
#' @param exchangeable Explicit assertion that unrestricted site and species permutations are defensible.
#' @param rationale Nonempty scientific justification for exchangeability of both dimensions.
#' @param adjust Multiple-testing adjustment for all environment-trait pairs.
#' @param seed Random seed or NULL.
#' @return EO_fourthcorner object containing pairwise and global test tables, both engine fits and interpretation.
#' @examples
#' \donttest{
#' if (requireNamespace("ade4", quietly = TRUE)) {
#'   set.seed(42)
#'   L <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
#'     dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
#'   R <- data.frame(pH = runif(12), moisture = runif(12), row.names = rownames(L))
#'   Q <- data.frame(height = runif(5), mass = runif(5), row.names = colnames(L))
#'   z <- EO_fourthcorner(R, L, Q, permutations = 99, exchangeable = TRUE,
#'     rationale = "Simulated exchangeable sites and species", seed = 42)
#'   EO_table(z)
#' }
#' }
#' @export
EO_fourthcorner <- function(R, L, Q, permutations = 999L, exchangeable = FALSE,
                           rationale = NULL, adjust = c("holm", "BH", "BY", "none"),
                           seed = NULL, presence_absence = FALSE, lang = c("en", "pt")) {
  lang <- match.arg(lang); adjust <- match.arg(adjust)
  if (!identical(exchangeable, TRUE) || !is.character(rationale) || length(rationale) != 1L || is.na(rationale) || !nzchar(trimws(rationale)))
    stop("Unrestricted site and species exchangeability must be explicitly justified; dependent designs are not supported.", call. = FALSE)
  B <- eo_validate_permutations(permutations)
  if (B < 19L || B > 99999L) stop("Use 19 to 99999 draws per model.", call. = FALSE)
  d <- eo_rlq_data(R, L, Q, presence_absence)
  # Keep memory and the cost of plug-in MCSE bounded before allocating engine matrices.
  nr <- sum(vapply(d$R, function(z) if (is.factor(z)) nlevels(z) else 1L, integer(1)))
  nq <- sum(vapply(d$Q, function(z) if (is.factor(z)) nlevels(z) else 1L, integer(1)))
  if (as.double(B+1) * nr * nq > 5e6) stop("Permutation matrix budget exceeded; reduce the explicitly chosen analysis scope.", call. = FALSE)
  eo_set_seed(seed)
  run <- function(model) ade4::fourthcorner2(d$R, d$L, d$Q, modeltype = model, nrepet = B,
                         p.adjust.method.G = "none", output = "full")
  m2 <- run(2L); m4 <- run(4L)
  pairs <- expand.grid(environment = names(d$R), trait = names(d$Q), stringsAsFactors = FALSE)
  if (!identical(as.character(m2$varnames.R), names(d$R)) || !identical(as.character(m2$varnames.Q), names(d$Q)) ||
      !identical(m2$tabG$names, m4$tabG$names)) stop("Unexpected fourth-corner test ordering.", call. = FALSE)
  # fourthcorner2 uses r^2, correlation ratio, or chi-square divided by sum(L).
  pairs$statistic_type <- mapply(function(r,q) {
    a <- is.numeric(d$R[[r]]); b <- is.numeric(d$Q[[q]])
    if (a && b) "r_squared" else if (!a && !b) "chi_squared_over_total" else "correlation_ratio"
  }, pairs$environment, pairs$trait, USE.NAMES = FALSE)
  tests <- eo_fc_table(m2$tabG, m4$tabG, pairs, B, adjust)
  global <- eo_fc_table(m2$trRLQ, m4$trRLQ, data.frame(test = "total_RLQ_coinertia"), B, "none")
  text <- if (lang == "pt") c(
    "Modelo 6: maior valor-P dos modelos 2 (s\u00edtios) e 4 (esp\u00e9cies). Permutabilidade \u00e9 uma hip\u00f3tese declarada, n\u00e3o verificada pelo pacote.",
    paste("Ajuste", adjust, "para a fam\u00edlia completa de pares ambiente e atributo; teste global separado."),
    "Estat\u00edsticas n\u00e3o negativas medem associa\u00e7\u00e3o, n\u00e3o dire\u00e7\u00e3o nem causalidade. C\u00e9lulas de n\u00edveis de fatores n\u00e3o s\u00e3o testadas aqui.",
    "EP Monte Carlo aproximado por binomial plug-in para cada modelo e distribui\u00e7\u00e3o do m\u00e1ximo de dois estimadores independentes. N\u00e3o \u00e9 incerteza amostral; n\u00e3o se atribui EP binomial aos valores ajustados.") else c(
    "Model 6: maximum p-value from models 2 (sites) and 4 (species). Exchangeability is asserted, not certified.",
    paste("Adjustment", adjust, "across all environment-trait pairs; global test is separate."),
    "Nonnegative statistics measure association, not direction or causation. Factor-level cell tests are not included.",
    "Approximate plug-in binomial MC SE for components and the maximum of independent estimators. Not sampling uncertainty; adjusted p-values have no binomial SE.")
  structure(list(tests = tests, global = global, engine = list(model2 = m2, model4 = m4), inputs = d,
    modeltype = 6L, permutations = B, seed = seed, rationale = rationale, interpretation = text, lang = lang,
    engine_version = as.character(utils::packageVersion("ade4")), call = match.call()), class = "EO_fourthcorner")
}

#' @rdname EO_rlq
#' @param object Fitted object.
#' @param what Table name.
#' @param ... Ignored.
#' @export
EO_table.EO_rlq <- function(object, what = c("axes", "sites", "species", "environment", "traits"), ...) object[[match.arg(what)]]

#' @rdname EO_fourthcorner
#' @param object Fitted object.
#' @param what Table name.
#' @param ... Ignored.
#' @export
EO_table.EO_fourthcorner <- function(object, what = c("tests", "global"), ...) object[[match.arg(what)]]

#' RLQ score panels
#' @param object EO_rlq object.
#' @param what Score panel.
#' @param axes Two distinct retained axis indices.
#' @param lang Plot language.
#' @return Editable ggplot with alternative text.
#' @examples
#' \donttest{
#' if (requireNamespace("ade4", quietly = TRUE)) {
#'   set.seed(42)
#'   L <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
#'     dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
#'   R <- data.frame(pH = runif(12), moisture = runif(12), row.names = rownames(L))
#'   Q <- data.frame(height = runif(5), mass = runif(5), row.names = colnames(L))
#'   z <- EO_rlq(R, L, Q)
#'   EO_plot_rlq(z)
#' }
#' }
#' @export
EO_plot_rlq <- function(object, what = c("environment", "traits", "sites", "species"), axes = c(1L, 2L), lang = c("en", "pt")) {
  what <- match.arg(what); lang <- match.arg(lang)
  if (!inherits(object, "EO_rlq") || !is.numeric(axes) || length(axes) != 2L || any(!is.finite(axes)) || any(axes != floor(axes)) || anyDuplicated(axes) || any(axes < 1L | axes > object$engine$nf)) stop("Choose two distinct retained RLQ axes.", call. = FALSE)
  z <- object[[what]]; d <- data.frame(id = z$id, x = z[[axes[1]+1L]], y = z[[axes[2]+1L]])
  lab <- if (lang == "pt") c(environment="Ambiente", traits="Atributos", sites="S\u00edtios", species="Esp\u00e9cies") else c(environment="Environment", traits="Traits", sites="Sites", species="Species")
  title <- paste("RLQ", lab[[what]]); alt <- paste(title, sprintf("%d; axes %d, %d", nrow(d), axes[1], axes[2]))
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$x, y = .data$y, label = .data$id)) +
    ggplot2::geom_hline(yintercept = 0, colour = "grey75") + ggplot2::geom_vline(xintercept = 0, colour = "grey75") +
    ggplot2::geom_point(colour = "#0072B2") + ggplot2::geom_text(check_overlap = TRUE, vjust = -0.6, size = 3) +
    ggplot2::coord_equal() + ggplot2::theme_bw() + ggplot2::labs(title = title, x = paste("RLQ", axes[1]), y = paste("RLQ", axes[2]), alt = alt)
  attr(p, "eo_alt_text") <- alt; p
}

#' Fourth-corner association heatmap
#' @param object EO_fourthcorner object.
#' @param alpha Threshold for marking adjusted p-values.
#' @param lang Plot language.
#' @return Editable ggplot, faceted by statistic type to avoid mixing scales.
#' @examples
#' \donttest{
#' if (requireNamespace("ade4", quietly = TRUE)) {
#'   set.seed(42)
#'   L <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
#'     dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
#'   R <- data.frame(pH = runif(12), moisture = runif(12), row.names = rownames(L))
#'   Q <- data.frame(height = runif(5), mass = runif(5), row.names = colnames(L))
#'   z <- EO_fourthcorner(R, L, Q, permutations = 99, exchangeable = TRUE,
#'     rationale = "Simulated exchangeable sites and species", seed = 42)
#'   EO_plot_fourthcorner(z)
#' }
#' }
#' @export
EO_plot_fourthcorner <- function(object, alpha = 0.05, lang = c("en", "pt")) {
  lang <- match.arg(lang)
  if (!inherits(object, "EO_fourthcorner") || !is.numeric(alpha) || length(alpha) != 1L || !is.finite(alpha) || alpha <= 0 || alpha >= 1) stop("Supply a fourth-corner object and alpha in (0,1).", call. = FALSE)
  d <- object$tests
  d$mark <- ifelse(is.na(d$p_adjusted), "?", ifelse(d$p_adjusted <= alpha, "*", ""))
  d$strength <- ifelse(d$status == "ok", d$statistic, NA_real_)
  lab <- if (lang == "pt") c("Quarto canto", "Ambiente", "Atributo", "Estat\u00edstica", "* valor-P ajustado; ? indispon\u00edvel; sem dire\u00e7\u00e3o") else c("Fourth corner", "Environment", "Trait", "Statistic", "* adjusted p-value; ? unavailable; no direction")
  alt <- paste(lab[1], lab[5], sprintf("%d pairs, %d marked, alpha=%g", nrow(d), sum(d$mark == "*"), alpha))
  # A common scale for each statistic is not assumed. Use rank-free numeric labels and an adjusted-p colour scale.
  d$label <- paste0(formatC(d$strength, digits = 3, format = "fg"), d$mark)
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$environment, y = .data$trait, fill = .data$p_adjusted)) +
    ggplot2::geom_tile(colour = "white") + ggplot2::geom_text(ggplot2::aes(label = .data$label), size = 3) +
    ggplot2::facet_wrap(ggplot2::vars(.data$statistic_type)) + ggplot2::scale_fill_gradient(low = "#E69F00", high = "#F5F5F5", limits = c(0,1), na.value = "grey70") +
    ggplot2::labs(title = lab[1], subtitle = lab[5], x = lab[2], y = lab[3], fill = if (lang == "pt") "P ajustado" else "Adjusted p", alt = alt) + ggplot2::theme_bw()
  attr(p, "eo_alt_text") <- alt; p
}
