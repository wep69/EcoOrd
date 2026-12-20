# Pilot model-based workflows. No classical inertia or axis retention claims.
eo_model_integer <- function(x, name, min = 1L, max = .Machine$integer.max) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) ||
      x != floor(x) || x < min || x > max)
    stop(name, " must be an integer in the admissible range.", call. = FALSE)
  as.integer(x)
}

eo_model_inputs <- function(x, environment, family, independent, rationale) {
  x <- eo_validate_community(x)
  if (any(x != floor(x))) stop("Use raw integer counts or binary observations, not transformed abundances.", call. = FALSE)
  if (family == "binomial" && any(x > 1)) stop("Binomial pilot requires 0/1 observations.", call. = FALSE)
  if (any(apply(x, 2L, function(z) length(unique(z)) < 2L)))
    stop("Constant species are not supported; review explicitly without silent filtering.", call. = FALSE)
  if (!isTRUE(independent) || !is.character(rationale) || length(rationale) != 1L ||
      is.na(rationale) || !nzchar(trimws(rationale)))
    stop("Declare independent sites and provide a scientific rationale. Dependent designs are not supported in this pilot.", call. = FALSE)
  if (is.null(environment)) environment <- data.frame(row.names = rownames(x))
  if (!is.data.frame(environment) || !identical(rownames(environment), rownames(x)))
    stop("Environment rows must match community site IDs in the same order.", call. = FALSE)
  environment <- eo_validate_env(environment, nrow(x), "environment", rownames(x))
  if (ncol(environment)) {
    if (any(names(environment) != make.names(names(environment))) || 
        any(names(environment) %in% c(".", ".eo_response")) ||
        !all(vapply(environment, function(z) is.factor(z) || (is.numeric(z) && is.null(dim(z))), logical(1))))
      stop("Use syntactic predictor names and numeric columns or factors.", call. = FALSE)
    if (any(vapply(environment, function(z) length(unique(z)) < 2L ||
        (is.factor(z) && any(table(z) == 0L)), logical(1))))
      stop("Constant predictors and unused factor levels must be reviewed explicitly.", call. = FALSE)
  }
  rhs <- if (ncol(environment)) stats::reformulate(names(environment)) else stats::as.formula("~1")
  mm <- stats::model.matrix(rhs, environment)
  if (qr(mm)$rank != ncol(mm) || nrow(mm) <= ncol(mm) + 1L)
    stop("Predictor design is rank deficient or has insufficient residual degrees of freedom.", call. = FALSE)
  list(x = x, environment = environment, rhs = rhs, rank = ncol(mm))
}

# Capture, retain and re-emit engine warnings. They are not silently discarded.
eo_model_capture <- function(expr) {
  w <- character()
  value <- withCallingHandlers(expr, warning = function(cnd) {
    w <<- c(w, conditionMessage(cnd))
  })
  list(value = value, warnings = unique(w))
}

eo_model_matrix <- function(z, rows, cols, name, finite = TRUE) {
  z <- as.matrix(z)
  if (!is.numeric(z) || !identical(dim(z), c(length(rows), length(cols))) ||
      (finite && any(!is.finite(z)))) stop("Unexpected ", name, " matrix from engine.", call. = FALSE)
  rn <- rownames(z)
  # Sequential default row labels carry no identifier information.
  default_rn <- !is.null(rn) && identical(rn, as.character(seq_len(nrow(z))))
  if ((!is.null(rn) && !default_rn && !identical(rn, rows)) ||
      (!is.null(colnames(z)) && !identical(colnames(z), cols)))
    stop("Unexpected identifiers in engine ", name, " matrix.", call. = FALSE)
  dimnames(z) <- list(rows, cols)
  z
}

eo_model_residual_table <- function(r, predictor, scale) {
  data.frame(site = rep(rownames(r), times = ncol(r)),
    species = rep(colnames(r), each = nrow(r)), residual = as.vector(r),
    fitted = as.vector(predictor), fitted_scale = scale, stringsAsFactors = FALSE)
}

eo_model_observed <- function(x) {
  data.frame(species = colnames(x), mean = colMeans(x), variance = apply(x, 2L, stats::var),
    prevalence = colMeans(x > 0), variance_to_mean = apply(x, 2L, stats::var) / colMeans(x),
    stringsAsFactors = FALSE)
}

#' Pilot model-based community analysis
#' @param x Raw integer abundance matrix or binary presence-absence matrix.
#' @param environment Numeric and factor predictors, row names matching x. All columns enter additively with an intercept. NULL is allowed for GLLVM only.
#' @param family Response family. Binomial is restricted to Bernoulli data.
#' @param independent Explicit declaration of independent sites.
#' @param rationale Scientific rationale for independence and sampling.
#' @param seed Optional integer seed; required for reproducible fitting and randomized residuals.
#' @param lang Interpretation language.
#' @param k Number of unconstrained latent dimensions, fixed by the user.
#' @param n_init Number of initial fits in gllvm.
#' @param method Variational or Laplace approximation.
#' @param B Number of PIT-trap bootstrap draws; zero gives descriptive fit only.
#' @param adjust Multiplicity adjustment for the family of species-level global tests.
#' @return An EO_gllvm or EO_mvabund object with native engine, diagnostics, tables, and interpretation.
#' @details This pilot does not support offsets, unequal sampling effort, random effects, dependent designs or automatic model selection. All-zero sites are retained. Constant species are refused. GLLVM latent dimensions are not classical inertia axes. mvabund compares an intercept-only model against all supplied additive predictors jointly, not each predictor separately. Monte Carlo errors are approximate and reported only for valid raw p-values and complete engine-reported draws. No exact-permutation claim is made.
#' @examples
#' \donttest{
#' if (requireNamespace("gllvm", quietly = TRUE)) {
#'   set.seed(42)
#'   x <- matrix(stats::rpois(120, 4), 30, 4,
#'     dimnames = list(paste0("P", 1:30), paste0("sp", 1:4)))
#'   e <- data.frame(tr = factor(rep(c("A", "B"), each = 15)), row.names = rownames(x))
#'   z <- try(EO_gllvm(x, family = "poisson", k = 2, independent = TRUE,
#'     rationale = "Simulated independent sites", seed = 42), silent = TRUE)
#'   if (inherits(z, "EO_gllvm")) EO_table(z, "diagnostics")
#' }
#' if (requireNamespace("mvabund", quietly = TRUE)) {
#'   set.seed(42)
#'   x <- matrix(stats::rpois(120, 4), 30, 4,
#'     dimnames = list(paste0("P", 1:30), paste0("sp", 1:4)))
#'   e <- data.frame(tr = factor(rep(c("A", "B"), each = 15)), row.names = rownames(x))
#'   z <- EO_mvabund(x, e, family = "poisson", independent = TRUE,
#'     rationale = "Simulated independent sites", seed = 42)
#'   EO_table(z, "coefficients")
#' }
#' }
#' @export
EO_gllvm <- function(x, environment = NULL, family = c("negative.binomial", "poisson", "binomial"),
                     k = 2L, n_init = 3L, method = c("VA", "LA"), independent = FALSE,
                     rationale = NULL, seed = NULL, lang = c("en", "pt")) {
  family <- match.arg(family); method <- match.arg(method); lang <- match.arg(lang)
  d <- eo_model_inputs(x, environment, family, independent, rationale)
  k <- eo_model_integer(k, "k", 1L, min(ncol(d$x)-1L, nrow(d$x)-d$rank-1L))
  n_init <- eo_model_integer(n_init, "n_init", 1L, 100L)
  if (!requireNamespace("gllvm", quietly = TRUE)) stop("Install optional package 'gllvm'.", call. = FALSE)
  if (!is.null(seed)) seed <- eo_model_integer(seed, "seed", 0L)
  eo_set_seed(seed)
  engine_seed <- if (is.null(seed)) NULL else sample.int(.Machine$integer.max, n_init)
  a <- eo_model_capture(if (ncol(d$environment))
    gllvm::gllvm(y = d$x, X = d$environment, formula = d$rhs, family = family,
      num.lv = k, method = method, row.eff = FALSE, sd.errors = FALSE, control.start = list(n.init = n_init, jitter.var = 0.1), seed = engine_seed)
    else gllvm::gllvm(y = d$x, family = family, num.lv = k, method = method,
      row.eff = FALSE, sd.errors = FALSE, control.start = list(n.init = n_init, jitter.var = 0.1), seed = engine_seed))
  fit <- a$value
  if (is.null(fit) || is.null(fit$params$theta) || is.null(fit$num.lv))
    stop("gllvm returned an incomplete fit; review the engine warnings (possible non-convergence).", call. = FALSE)
  engine_scores <- gllvm::getLV(fit, type = "residual")
  if (is.null(engine_scores))
    stop("gllvm returned no latent scores (non-convergent fit); review the engine warnings.", call. = FALSE)
  scores <- as.matrix(engine_scores)
  # gllvm's getLoadings() scales the LV columns by sigma.lv via diag(); with a
  # single latent variable diag(scalar) is a 0x0 matrix and the accessor fails.
  loads <- as.matrix(fit$params$theta)
  if (is.numeric(fit$num.lv) && length(fit$num.lv) == 1L && fit$num.lv > 0L &&
      ncol(loads) >= fit$num.lv) {
    lv <- (ncol(loads) - fit$num.lv + 1L):ncol(loads)
    loads[, lv] <- sweep(loads[, lv, drop = FALSE], 2L,
                         utils::tail(fit$params$sigma.lv, fit$num.lv), `*`)
  }
  engine_loads <- tryCatch(as.matrix(gllvm::getLoadings(fit)), error = function(e) NULL)
  if (!is.null(engine_loads) &&
      !isTRUE(all.equal(engine_loads, loads, check.attributes = FALSE)))
    stop("Engine loadings differ from the theta/sigma.lv scaling.", call. = FALSE)
  if (!identical(dim(scores), c(nrow(d$x), k)) || !identical(dim(loads), c(ncol(d$x), k)) ||
      any(!is.finite(scores)) || any(!is.finite(loads))) stop("Unexpected or nonfinite latent output.", call. = FALSE)
  if ((!is.null(rownames(scores)) && !identical(rownames(scores), rownames(d$x))) ||
      (!is.null(rownames(loads)) && !identical(rownames(loads), colnames(d$x))))
    stop("Latent output identifiers differ from input.", call. = FALSE)
  dimnames(scores) <- list(rownames(d$x), paste0("LV", seq_len(k)))
  dimnames(loads) <- list(colnames(d$x), colnames(scores))
  grad <- tryCatch(fit$TMBfn$gr(), error = function(e) NA_real_)
  max_grad <- if (length(grad) && all(is.finite(grad))) max(abs(grad)) else NA_real_
  loglik <- if (length(fit$logL) == 1L) as.numeric(fit$logL) else NA_real_
  converged <- isTRUE(fit$convergence)
  diagnostic <- data.frame(engine_converged = converged, max_abs_gradient = max_grad,
    log_likelihood = loglik, n_init = n_init, hessian_checked = FALSE,
    warnings = length(a$warnings), stringsAsFactors = FALSE)
  rr <- eo_model_capture(stats::residuals(fit))
  r <- eo_model_matrix(rr$value$residuals, rownames(d$x), colnames(d$x), "residuals", FALSE)
  lp <- eo_model_matrix(rr$value$linpred, rownames(d$x), colnames(d$x), "linear predictor", FALSE)
  diagnostic$nonfinite_residuals <- sum(!is.finite(r))
  diagnostic$nonfinite_linear_predictors <- sum(!is.finite(lp))
  diagnostic$warnings <- length(unique(c(a$warnings, rr$warnings)))
  note <- if (lang == "pt") paste("Escores latentes condicionais aos preditores; n\u00e3o s\u00e3o eixos de in\u00e9rcia.",
    "Converg\u00eancia relativa, gradiente e res\u00edduos exigem revis\u00e3o; Hessiana n\u00e3o verificada.",
    "Associa\u00e7\u00e3o residual n\u00e3o demonstra intera\u00e7\u00e3o causal entre esp\u00e9cies.") else paste("Latent scores conditional on predictors are not inertia axes.",
    "Review relative convergence, gradient and residuals; Hessian not checked.", "Residual association does not establish causal species interactions.")
  structure(list(engine = fit, engine_version = as.character(utils::packageVersion("gllvm")),
    family = family, k = k, method_requested = method, method = fit$method, site_scores = scores, species_scores = loads,
    diagnostics = diagnostic, residuals = eo_model_residual_table(r, lp, "link"),
    observed = eo_model_observed(d$x), warnings = unique(c(a$warnings, rr$warnings)),
    seed = seed, engine_seed = engine_seed, rationale = rationale, interpretation = note, lang = lang,
    x = d$x, environment = d$environment), class = "EO_gllvm")
}

#' @rdname EO_gllvm
#' @export
EO_mvabund <- function(x, environment, family = c("negative.binomial", "poisson", "binomial"),
                       B = 0L, adjust = c("holm", "BH", "BY", "none"), independent = FALSE,
                       rationale = NULL, seed = NULL, lang = c("en", "pt")) {
  family <- match.arg(family); adjust <- match.arg(adjust); lang <- match.arg(lang)
  d <- eo_model_inputs(x, environment, family, independent, rationale)
  if (!ncol(d$environment)) stop("At least one predictor is required.", call. = FALSE)
  B <- eo_model_integer(B, "B", 0L)
  if (B > 0L && B < 19L) stop("Use B = 0 or at least 19 draws.", call. = FALSE)
  if (as.double(B) * (ncol(d$x) + 1) > 1e7) stop("Requested null statistics exceed pilot memory limit.", call. = FALSE)
  if (!requireNamespace("mvabund", quietly = TRUE)) stop("Install optional package 'mvabund'.", call. = FALSE)
  if (!is.null(seed)) seed <- eo_model_integer(seed, "seed", 0L)
  eo_set_seed(seed)
  .eo_response <- mvabund::mvabund(d$x)
  full_formula <- stats::reformulate(names(d$environment), response = ".eo_response", env = base::environment())
  null_formula <- .eo_response ~ 1
  a <- eo_model_capture(mvabund::manyglm(full_formula, data = d$environment, family = family,
    cor.type = "I", show.warning = TRUE, na.action = "na.fail"))
  fit <- a$value
  cf <- as.matrix(stats::coef(fit))
  if (!is.numeric(cf) || ncol(cf) != ncol(d$x) || any(!is.finite(cf)) ||
      !identical(colnames(cf), colnames(d$x))) stop("Unexpected or nonfinite coefficients.", call. = FALSE)
  rr <- eo_model_capture(stats::residuals(fit))
  r <- eo_model_matrix(rr$value, rownames(d$x), colnames(d$x), "residuals", FALSE)
  mu <- eo_model_matrix(stats::fitted(fit), rownames(d$x), colnames(d$x), "fitted means", FALSE)
  tests <- data.frame(); species <- data.frame(); inference <- NULL; null <- NULL
  warns <- unique(c(a$warnings, rr$warnings)); done <- NA_integer_; complete <- FALSE
  if (B > 0L) {
    z <- eo_model_capture(mvabund::manyglm(null_formula, data = d$environment, family = family,
      cor.type = "I", show.warning = TRUE, na.action = "na.fail"))
    null <- z$value
    t <- eo_model_capture(stats::anova(null, fit, resamp = "pit.trap", test = "LR",
      p.uni = "unadjusted", nBoot = B, cor.type = "I", keep.boot = TRUE,
      show.warning = TRUE, show.time = "none", rep.seed = FALSE))
    inference <- t$value
    warns <- unique(c(warns, z$warnings, t$warnings))
    if (length(inference$n.bootsdone) == 1L && is.finite(inference$n.bootsdone)) done <- as.integer(inference$n.bootsdone)
    tab <- as.matrix(inference$table); pu <- as.matrix(inference$uni.p); su <- as.matrix(inference$uni.test)
    if (nrow(tab) != 2L || !all(c("Dev", "Pr(>Dev)") %in% colnames(tab)) ||
        !identical(dim(pu), c(2L, ncol(d$x))) || !identical(dim(su), dim(pu)) ||
        !identical(colnames(pu), colnames(d$x)) || !identical(colnames(su), colnames(d$x)))
      stop("Unexpected nested test output; review engine version.", call. = FALSE)
    p <- c(tab[2L, "Pr(>Dev)"], pu[2L, ])
    bs <- inference$bootStat
    complete <- isTRUE(done == B) && is.matrix(bs) && nrow(bs) == B &&
      ncol(bs) == ncol(d$x) + 1L && all(is.finite(bs)) && all(is.finite(p) & p > 0 & p <= 1) &&
      !length(warns) && all(is.finite(r)) && all(is.finite(mu)) && all(is.finite(stats::coef(null)))
    # Never promote incomplete engine output to an auditable p-value.
    reported <- if (complete) p else rep(NA_real_, length(p))
    se <- if (complete) eo_mc_se(reported, B) else rep(NA_real_, length(p))
    tests <- data.frame(hypothesis = "all predictors vs intercept", statistic = tab[2L, "Dev"],
      p_value = reported[1L], mc_se = se[1L], B_requested = B, B_completed = done)
    species <- data.frame(species = colnames(d$x), statistic = as.numeric(su[2L, ]),
      p_value = reported[-1L], p_adjusted = stats::p.adjust(reported[-1L], method = adjust),
      mc_se = se[-1L], B_requested = B, B_completed = done, stringsAsFactors = FALSE)
    if (!complete) warning("Resampling or diagnostic evidence incomplete; auditable p-values withheld. Inspect native output.", call. = FALSE)
  }
  co <- data.frame(term = rep(rownames(cf), ncol(cf)), species = rep(colnames(cf), each = nrow(cf)),
    estimate = as.vector(cf), stringsAsFactors = FALSE)
  note <- if (lang == "pt") paste("GLMs por esp\u00e9cie; teste global conjunto por PIT-trap, n\u00e3o permuta\u00e7\u00e3o simples.",
    "Ajuste de multiplicidade entre esp\u00e9cies para a hip\u00f3tese global; EP aproximado apenas para p bruto.",
    "Revisar res\u00edduos, dispers\u00e3o e separa\u00e7\u00e3o. Converg\u00eancia por esp\u00e9cie n\u00e3o certificada.") else paste("Species GLMs; global joint PIT-trap test, not simple permutation.",
    "Multiplicity across species for the global hypothesis; approximate MCSE for raw p only.",
    "Review residuals, dispersion and separation. Species-wise convergence not certified.")
  structure(list(engine = fit, null = null, inference = inference,
    engine_version = as.character(utils::packageVersion("mvabund")), family = family,
    coefficients = co, diagnostics = data.frame(B_requested = B, B_completed = done,
      resampling_complete = complete, warnings = length(warns), convergence_certified = FALSE,
      nonfinite_residuals = sum(!is.finite(r)), nonfinite_fitted = sum(!is.finite(mu))),
    tests = tests, species = species, observed = eo_model_observed(d$x),
    residuals = eo_model_residual_table(r, mu, "response"), warnings = warns,
    adjust = adjust, seed = seed, rationale = rationale, interpretation = note,
    lang = lang, x = d$x, environment = d$environment), class = "EO_mvabund")
}

#' @rdname EO_gllvm
#' @param object Fitted object.
#' @param what Table name.
#' @param ... Ignored.
#' @export
EO_table.EO_gllvm <- function(object, what = c("diagnostics", "sites", "species", "residuals", "observed"), ...) {
  switch(match.arg(what), diagnostics = object$diagnostics,
    sites = data.frame(site = rownames(object$site_scores), object$site_scores, row.names = NULL),
    species = data.frame(species = rownames(object$species_scores), object$species_scores, row.names = NULL),
    residuals = object$residuals, observed = object$observed)
}

#' @rdname EO_gllvm
#' @export
EO_table.EO_mvabund <- function(object, what = c("diagnostics", "tests", "species", "coefficients", "residuals", "observed"), ...) {
  object[[match.arg(what)]]
}

#' Model-based diagnostic and latent score graphics
#' @param object EO_gllvm or EO_mvabund fit.
#' @param type Site scores, species loadings, residuals versus fitted, or Q-Q.
#' @param axes Two distinct latent axes for score graphics.
#' @param lang Plot language.
#' @return Editable ggplot with alternative text.
#' @examples
#' \donttest{
#' if (requireNamespace("mvabund", quietly = TRUE)) {
#'   set.seed(42)
#'   x <- matrix(stats::rpois(120, 4), 30, 4,
#'     dimnames = list(paste0("P", 1:30), paste0("sp", 1:4)))
#'   e <- data.frame(tr = factor(rep(c("A", "B"), each = 15)), row.names = rownames(x))
#'   z <- EO_mvabund(x, e, family = "poisson", independent = TRUE,
#'     rationale = "Simulated independent sites", seed = 42)
#'   EO_plot_model(z, "qq")
#' }
#' }
#' @export
EO_plot_model <- function(object, type = c("residuals", "qq", "sites", "species"), axes = 1:2,
                          lang = c("en", "pt")) {
  type <- match.arg(type); lang <- match.arg(lang); pt <- lang == "pt"
  if (!inherits(object, c("EO_gllvm", "EO_mvabund"))) stop("Supply a model-based EcoOrd object.", call. = FALSE)
  if (type %in% c("sites", "species")) {
    if (!inherits(object, "EO_gllvm") || !is.numeric(axes) || length(axes) != 2L ||
        anyNA(axes) || anyDuplicated(axes) || any(!axes %in% seq_len(object$k))) stop("Choose two fitted latent axes.", call. = FALSE)
    if (!isTRUE(object$diagnostics$engine_converged)) stop("Engine did not report convergence; inspect diagnostics first.", call. = FALSE)
    m <- if (type == "sites") object$site_scores else object$species_scores
    d <- data.frame(a = m[,axes[1L]], b = m[,axes[2L]], id = rownames(m))
    p <- ggplot2::ggplot(d, ggplot2::aes(.data$a, .data$b)) + ggplot2::geom_point(colour = "#0072B2") +
      ggplot2::coord_equal() + ggplot2::labs(x = paste0("LV", axes[1L]), y = paste0("LV", axes[2L]))
    if (type == "species") p <- p + ggplot2::geom_text(ggplot2::aes(label = .data$id), check_overlap = TRUE, vjust = -0.5)
    title <- if (pt) "Escores latentes" else "Latent scores"
  } else {
    d <- object$residuals
    d <- d[is.finite(d$residual) & is.finite(d$fitted), , drop = FALSE]
    if (!nrow(d)) stop("No finite residuals available.", call. = FALSE)
    if (type == "qq") p <- ggplot2::ggplot(d, ggplot2::aes(sample = .data$residual)) +
      ggplot2::stat_qq(colour = "#0072B2") + ggplot2::stat_qq_line(colour = "#D55E00") +
      ggplot2::labs(x = if (pt) "Quantis te\u00f3ricos" else "Theoretical quantiles", y = if (pt) "Res\u00edduos" else "Residuals")
    else p <- ggplot2::ggplot(d, ggplot2::aes(.data$fitted, .data$residual)) +
      ggplot2::geom_hline(yintercept = 0, colour = "#D55E00") + ggplot2::geom_point(alpha = .5, colour = "#0072B2") +
      ggplot2::labs(x = paste(if (pt) "Ajustado" else "Fitted", unique(d$fitted_scale)), y = if (pt) "Res\u00edduos" else "Residuals")
    p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$species))
    title <- if (pt) "Res\u00edduos quant\u00edlicos aleatorizados" else "Randomized quantile residuals"
  }
  alt <- paste(title, type, if (pt) "Pontos exibidos" else "Displayed points", nrow(d))
  p <- p + ggplot2::theme_bw() + ggplot2::labs(title = title, alt = alt)
  attr(p, "eo_alt_text") <- alt; p
}

#' Descriptive agreement with a classical configuration
#' @param object EO_gllvm fit with convergence reported by the engine.
#' @param scores Numeric classical site score matrix, exactly matching site order.
#' @return Data frame with symmetric Procrustes correlation; no significance test.
#' @examples
#' \donttest{
#' if (requireNamespace("gllvm", quietly = TRUE)) {
#'   set.seed(42)
#'   x <- matrix(stats::rpois(120, 4), 30, 4,
#'     dimnames = list(paste0("P", 1:30), paste0("sp", 1:4)))
#'   e <- data.frame(tr = factor(rep(c("A", "B"), each = 15)), row.names = rownames(x))
#'   z <- try(EO_gllvm(x, family = "poisson", k = 2, independent = TRUE,
#'     rationale = "Simulated independent sites", seed = 42), silent = TRUE)
#'   if (inherits(z, "EO_gllvm") && isTRUE(z$diagnostics$engine_converged)) {
#'     f <- EO_pcoa(x, distance = "euclidean")
#'     EO_compare_model_ordination(z, f$site_scores[, 1:2, drop = FALSE])
#'   }
#' }
#' }
#' @export
EO_compare_model_ordination <- function(object, scores) {
  if (!inherits(object, "EO_gllvm") || !isTRUE(object$diagnostics$engine_converged)) stop("Supply an EO_gllvm fit with reported convergence.", call. = FALSE)
  if (!is.matrix(scores) || !is.numeric(scores) || any(!is.finite(scores)) ||
      !identical(dim(scores), dim(object$site_scores)) || !identical(rownames(scores), rownames(object$site_scores)))
    stop("Match all site IDs, their order and the number of latent axes explicitly.", call. = FALSE)
  data.frame(k = object$k, procrustes_correlation = eo_procrustes_cor(object$site_scores, scores),
    interpretation = "Descriptive agreement only; methods have distinct objectives.")
}
