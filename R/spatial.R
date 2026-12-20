#' Distance-based Moran eigenvector maps
#' @param coordinates Numeric matrix or data frame with two Cartesian coordinates per site and explicit row names.
#' @param units Nonempty label for Cartesian distance units, such as m or km. Geographic degrees are not accepted.
#' @param threshold Optional truncation distance; NULL uses the minimum spanning tree threshold.
#' @param autocor Eigenfunctions to retain, following adespatial terminology.
#' @param lang Language of interpretation.
#' @return EO_dbmem object with basis, spectrum, spatial weights, settings and interpretation.
#' @examples
#' \donttest{
#' if (requireNamespace("adespatial", quietly = TRUE)) {
#'   set.seed(42)
#'   xy <- cbind(x = runif(20), y = runif(20))
#'   rownames(xy) <- paste0("P", 1:20)
#'   m <- EO_dbmem(xy, units = "m")
#'   EO_table(m)
#' }
#' }
#' @export
EO_dbmem <- function(coordinates, units, threshold = NULL,
                     autocor = c("positive", "negative", "non-null", "all"),
                     lang = c("en", "pt")) {
  autocor <- match.arg(autocor); lang <- match.arg(lang)
  if (is.data.frame(coordinates)) coordinates <- as.matrix(coordinates)
  if (!is.matrix(coordinates) || !is.numeric(coordinates) || ncol(coordinates) != 2L ||
      nrow(coordinates) < 4L || any(!is.finite(coordinates)) || is.null(rownames(coordinates)))
    stop("coordinates must be a finite numeric n x 2 matrix with explicit site row names (n >= 4).", call. = FALSE)
  ids <- rownames(coordinates); eo_validate_ids(ids, "coordinate site IDs")
  if (!is.character(units) || length(units) != 1L || is.na(units) || !nzchar(trimws(units)) ||
      grepl("degree|grau|degrees|longitude|latitude|\u00b0", units, ignore.case = TRUE))
    stop("Declare Cartesian distance units; project longitude/latitude before dbMEM.", call. = FALSE)
  if (anyDuplicated(as.data.frame(coordinates))) stop("Duplicate coordinates: one distinct location per site is required.", call. = FALSE)
  if (!is.null(threshold) && (!is.numeric(threshold) || length(threshold) != 1L || !is.finite(threshold) || threshold <= 0))
    stop("threshold must be a positive finite distance.", call. = FALSE)
  if (!requireNamespace("adespatial", quietly = TRUE))
    stop("EO_dbmem requires the optional package 'adespatial'. Install it explicitly.", call. = FALSE)
  d <- stats::dist(coordinates)
  if (any(!is.finite(d)) || any(d <= 0)) stop("Invalid Euclidean distances.", call. = FALSE)
  minimum <- adespatial::give.thresh(d)
  if (length(minimum) != 1L || !is.finite(minimum) || minimum <= 0) stop("Invalid minimum spanning tree threshold.", call. = FALSE)
  used <- if (is.null(threshold)) minimum else threshold
  if (used < minimum) stop("threshold is below the minimum spanning tree threshold; disconnected networks are not supported.", call. = FALSE)
  engine <- adespatial::dbmem(coordinates, thresh = used, MEM.autocor = autocor, store.listw = TRUE, silent = TRUE)
  basis <- as.matrix(engine); eig <- as.numeric(attr(engine, "values")); lw <- attr(engine, "listw")
  if (!ncol(basis) || nrow(basis) != length(ids) || length(eig) != ncol(basis) ||
      any(!is.finite(basis)) || any(!is.finite(eig)) || is.null(lw))
    stop("No usable spatial eigenfunctions or unexpected adespatial output.", call. = FALSE)
  if (!is.null(rownames(basis)) && !identical(rownames(basis), ids)) {
    # Some orthobasis implementations generate sequential row names. Only
    # accept that documented positional output from the same engine call.
    if (!identical(rownames(basis), as.character(seq_along(ids))))
      stop("Unexpected site ordering in dbMEM output.", call. = FALSE)
  }
  rownames(basis) <- ids; colnames(basis) <- paste0("MEM", seq_len(ncol(basis)))
  region <- attr(lw$neighbours, "region.id")
  if (!is.null(region) && !identical(as.character(region), ids) &&
      !identical(as.character(region), as.character(seq_along(ids))))
    stop("Unexpected spatial weight site ordering.", call. = FALSE)
  if (length(lw$neighbours) != length(ids) || length(lw$weights) != length(ids) ||
      any(lengths(lw$neighbours) == 0L) || any(lengths(lw$neighbours) != lengths(lw$weights)) ||
      any(unlist(lw$neighbours) < 1L | unlist(lw$neighbours) > length(ids)) ||
      any(!is.finite(unlist(lw$weights))) || sum(unlist(lw$weights)) <= 0)
    stop("Invalid or isolated spatial weight structure.", call. = FALSE)
  moran <- eo_spatial_moran(basis, lw)
  tol <- sqrt(.Machine$double.eps) * max(1, max(abs(eig)))
  spectrum <- data.frame(mem = colnames(basis), eigenvalue = eig, moran_I = unname(moran),
                         autocorrelation = ifelse(moran > 1e-8, "positive", ifelse(moran < -1e-8, "negative", "near_zero")),
                         near_tie = vapply(seq_along(eig), function(i) any(abs(eig[i] - eig[-i]) <= tol), logical(1)))
  text <- if (lang == "pt") c(
    sprintf("%d autovetores espaciais; limiar %.6g %s.", ncol(basis), used, units),
    "O I de Moran \u00e9 descritivo e depende da matriz de pesos; n\u00e3o \u00e9 um teste de signific\u00e2ncia.",
    "Sinais s\u00e3o arbitr\u00e1rios; autovalores repetidos podem rotacionar a base. Nenhum autovetor foi selecionado para um modelo.") else c(
    sprintf("%d spatial eigenfunctions; threshold %.6g %s.", ncol(basis), used, units),
    "Moran's I is descriptive and depends on the weight matrix; it is not a significance test.",
    "Signs are arbitrary; tied eigenvalues may rotate the basis. No predictor has been selected for a model.")
  structure(list(engine = engine, basis = basis, spectrum = spectrum, weights = lw,
                 coordinates = coordinates, site_id = ids, units = units, threshold = used,
                 minimum_threshold = minimum, autocor = autocor, interpretation = text, lang = lang,
                 engine_version = as.character(utils::packageVersion("adespatial")),
                 call = match.call()), class = "EO_dbmem")
}

# Moran I on fixed weights, without a reference distribution or p-value.
eo_spatial_moran <- function(x, lw) {
  x <- as.matrix(x); n <- nrow(x); sw <- sum(unlist(lw$weights))
  vapply(seq_len(ncol(x)), function(j) {
    z <- x[, j] - mean(x[, j]); den <- sum(z^2)
    if (!is.finite(den) || den <= 0) return(NA_real_)
    lag <- vapply(seq_len(n), function(i) sum(lw$weights[[i]] * z[lw$neighbours[[i]]]), numeric(1))
    n / sw * sum(z * lag) / den
  }, numeric(1))
}

eo_spatial_response <- function(x, mem, transform) {
  if (!inherits(mem, "EO_dbmem")) stop("Supply an EO_dbmem object.", call. = FALSE)
  if (is.null(rownames(x)) || !identical(rownames(x), mem$site_id))
    stop("Community row names must match spatial site IDs in the same order.", call. = FALSE)
  x <- eo_validate_community(x); eo_check_no_empty(x)
  y <- switch(transform, hellinger = vegan::decostand(x, "hellinger"), log1p = log1p(x), none = x)
  if (any(!is.finite(y)) || sum(scale(y, center = TRUE, scale = FALSE)^2) <= 0)
    stop("Transformed response has no usable variation.", call. = FALSE)
  y
}

#' Descriptive screening of spatial eigenfunctions
#' @param x Nonnegative community matrix with site row names matching mem.
#' @param mem EO_dbmem object.
#' @param transform Explicit response transformation.
#' @return Data frame of marginal R-squared and adjusted R-squared, in decreasing marginal R-squared order. No automatic selection or p-values.
#' @examples
#' \donttest{
#' if (requireNamespace("adespatial", quietly = TRUE)) {
#'   set.seed(42)
#'   xy <- cbind(x = runif(20), y = runif(20))
#'   rownames(xy) <- paste0("P", 1:20)
#'   m <- EO_dbmem(xy, units = "m")
#'   x <- matrix(stats::rpois(80, 7) + 1L, 20, 4,
#'     dimnames = list(rownames(xy), paste0("sp", 1:4)))
#'   EO_spatial_screen(x, m)
#' }
#' }
#' @export
EO_spatial_screen <- function(x, mem, transform = c("none", "hellinger", "log1p")) {
  transform <- match.arg(transform); y <- eo_spatial_response(x, mem, transform)
  tab <- mem$spectrum
  r <- vapply(seq_len(ncol(mem$basis)), function(j) {
    a <- vegan::RsquareAdj(vegan::rda(y, mem$basis[, j, drop = FALSE]))
    c(a$r.squared, a$adj.r.squared)
  }, numeric(2))
  tab$r_squared <- r[1L, ]; tab$adj_r_squared <- r[2L, ]; tab$transform <- transform
  tab <- tab[order(tab$r_squared, decreasing = TRUE), , drop = FALSE]
  rownames(tab) <- NULL
  attr(tab, "caution") <- "Exploratory response-dependent ranking; not forward selection, not a significance test. Do not use naive confirmatory p-values after screening."
  tab
}

#' Environmental and spatial variation partitioning
#' @param x Nonnegative community matrix with explicit site row names.
#' @param environment Numeric environmental matrix or data frame with matching site row names. Encode factors explicitly before use.
#' @param mem EO_dbmem object.
#' @param selected Explicit character vector of MEM column names.
#' @param transform Explicit response transformation.
#' @param lang Interpretation language.
#' @return EO_spatial_rda object with vegan models, adjusted fractions, descriptive Moran diagnostics and interpretation. No permutation inference.
#' @examples
#' \donttest{
#' if (requireNamespace("adespatial", quietly = TRUE)) {
#'   set.seed(42)
#'   xy <- cbind(x = runif(20), y = runif(20))
#'   rownames(xy) <- paste0("P", 1:20)
#'   m <- EO_dbmem(xy, units = "m")
#'   x <- matrix(stats::rpois(80, 7) + 1L, 20, 4,
#'     dimnames = list(rownames(xy), paste0("sp", 1:4)))
#'   e <- data.frame(pH = runif(20), row.names = rownames(x))
#'   z <- EO_spatial_rda(x, e, m, selected = colnames(m$basis)[1])
#'   EO_table(z)
#' }
#' }
#' @export
EO_spatial_rda <- function(x, environment, mem, selected,
                           transform = c("none", "hellinger", "log1p"), lang = c("en", "pt")) {
  transform <- match.arg(transform); lang <- match.arg(lang)
  y <- eo_spatial_response(x, mem, transform)
  if (!is.character(selected) || !length(selected) || anyNA(selected) || anyDuplicated(selected) ||
      !all(selected %in% colnames(mem$basis))) stop("Select existing MEM names explicitly, without duplicates.", call. = FALSE)
  if (is.data.frame(environment)) environment <- as.matrix(environment)
  if (!is.matrix(environment) || !is.numeric(environment) || !ncol(environment) ||
      !identical(rownames(environment), mem$site_id) || any(!is.finite(environment)))
    stop("environment must be a finite numeric matrix with matching spatial site IDs in order.", call. = FALSE)
  if (is.null(colnames(environment))) colnames(environment) <- paste0("Env", seq_len(ncol(environment)))
  eo_validate_ids(colnames(environment), "environmental variable names")
  s <- mem$basis[, selected, drop = FALSE]; e <- environment
  joint <- cbind(e, s); n <- nrow(y)
  if (ncol(joint) >= n - 1L) stop("Too many predictors; positive residual degrees of freedom are required.", call. = FALSE)
  centered <- scale(joint, center = TRUE, scale = FALSE)
  norms <- sqrt(colSums(centered^2))
  if (any(!is.finite(norms)) || any(norms <= 0) || qr(sweep(centered, 2L, norms, "/"))$rank != ncol(joint))
    stop("Environmental and selected MEM predictors must have full joint column rank.", call. = FALSE)
  models <- list(environment = vegan::rda(y, e), space = vegan::rda(y, s),
                 joint = vegan::rda(y, joint), pure_environment = vegan::rda(y, e, s),
                 pure_space = vegan::rda(y, s, e))
  vp <- vegan::varpart(y, e, s)
  f <- vp$part$indfract
  adj <- grep("^Adj[.]R[.]square(d)?$", names(f), value = TRUE)
  if (length(adj) != 1L || nrow(f) != 4L ||
      !identical(substr(rownames(f), 1L, 3L), c("[a]", "[b]", "[c]", "[d]")) || any(!is.finite(f[[adj]])))
    stop("Unexpected vegan variation partition output.", call. = FALSE)
  fractions <- data.frame(fraction = c("pure_environment", "pure_space", "shared", "residual"),
                          engine_label = rownames(f), adj_r_squared = f[[adj]],
                          testable_in_principle = c(TRUE, TRUE, FALSE, FALSE))
  if (abs(sum(fractions$adj_r_squared) - 1) > 1e-7) stop("Variation fractions do not sum to one.", call. = FALSE)
  diag <- data.frame(species = colnames(y), observed_I = eo_spatial_moran(y, mem$weights),
                     environment_residual_I = eo_spatial_moran(stats::residuals(models$environment), mem$weights),
                     joint_residual_I = eo_spatial_moran(stats::residuals(models$joint), mem$weights))
  r2 <- vapply(models[1:3], function(m) vegan::RsquareAdj(m)$adj.r.squared, numeric(1))
  combined <- data.frame(model = names(r2), adj_r_squared = unname(r2))
  text <- if (lang == "pt") c(
    sprintf("Fra\u00e7\u00f5es ajustadas: ambiente puro %.4f; espa\u00e7o puro %.4f; compartilhada %.4f; residual %.4f.", fractions$adj_r_squared[1], fractions$adj_r_squared[2], fractions$adj_r_squared[3], fractions$adj_r_squared[4]),
    "Fra\u00e7\u00f5es negativas s\u00e3o mantidas; a fra\u00e7\u00e3o compartilhada n\u00e3o \u00e9 uma causa identificada. A sele\u00e7\u00e3o dos MEM foi declarada pelo usu\u00e1rio.",
    "I de Moran dos res\u00edduos \u00e9 descritivo; a redu\u00e7\u00e3o de autocorrela\u00e7\u00e3o n\u00e3o certifica independ\u00eancia. Nenhum teste de permuta\u00e7\u00e3o foi realizado.") else c(
    sprintf("Adjusted fractions: pure environment %.4f; pure space %.4f; shared %.4f; residual %.4f.", fractions$adj_r_squared[1], fractions$adj_r_squared[2], fractions$adj_r_squared[3], fractions$adj_r_squared[4]),
    "Negative fractions are retained; the shared fraction is not an identified cause. MEM selection was explicitly supplied by the user.",
    "Residual Moran's I is descriptive; reduced autocorrelation does not certify independence. No permutation test was performed.")
  structure(list(models = models, engine = vp, fractions = fractions, combined = combined,
                 moran = diag, selected = selected, mem = mem, environment = e,
                 transform = transform, residual_df = n - 1L - ncol(joint),
                 interpretation = text, lang = lang, inference = "not_requested_or_implemented", call = match.call()), class = "EO_spatial_rda")
}

#' @rdname EO_dbmem
#' @param object Fitted object.
#' @param what Table to return.
#' @param ... Ignored.
#' @export
EO_table.EO_dbmem <- function(object, what = c("spectrum", "basis"), ...) object[[match.arg(what)]]

#' @rdname EO_spatial_rda
#' @param object Fitted object.
#' @param what Table to return.
#' @param ... Ignored.
#' @export
EO_table.EO_spatial_rda <- function(object, what = c("fractions", "combined", "moran"), ...) object[[match.arg(what)]]

#' Map observed dbMEM eigenvector scores
#' @param object EO_dbmem object.
#' @param selected Character vector of one or more MEM names.
#' @param lang Label and alternative text language.
#' @return Editable ggplot object with observed sites and a shared diverging scale.
#' @examples
#' \donttest{
#' if (requireNamespace("adespatial", quietly = TRUE)) {
#'   set.seed(42)
#'   xy <- cbind(x = runif(20), y = runif(20))
#'   rownames(xy) <- paste0("P", 1:20)
#'   m <- EO_dbmem(xy, units = "m")
#'   EO_plot_mem(m, colnames(m$basis)[1])
#' }
#' }
#' @export
EO_plot_mem <- function(object, selected, lang = c("en", "pt")) {
  lang <- match.arg(lang)
  if (!inherits(object, "EO_dbmem") || !is.character(selected) || !length(selected) || anyNA(selected) ||
      anyDuplicated(selected) || !all(selected %in% colnames(object$basis))) stop("Supply valid MEM names from an EO_dbmem object.", call. = FALSE)
  n <- length(object$site_id)
  d <- data.frame(x = rep(object$coordinates[, 1L], length(selected)), y = rep(object$coordinates[, 2L], length(selected)),
                  site = rep(object$site_id, length(selected)), mem = factor(rep(selected, each = n), levels = selected),
                  score = as.vector(object$basis[, selected, drop = FALSE]))
  lim <- max(abs(d$score)); lab <- if (lang == "pt") c("Autovetores espaciais nos s\u00edtios", "Escore MEM", "Sem interpola\u00e7\u00e3o; sinal arbitr\u00e1rio") else c("Spatial eigenfunctions at observed sites", "MEM score", "No interpolation; arbitrary sign")
  alt <- paste(lab[1], lab[3], paste(selected, collapse = ", "), sprintf(if (lang == "pt") "%d s\u00edtios; amplitude %.3g a %.3g" else "%d sites; range %.3g to %.3g", n, min(d$score), max(d$score)))
  p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$x, y = .data$y, colour = .data$score)) +
    ggplot2::geom_point(size = 3) + ggplot2::facet_wrap(~mem) + ggplot2::coord_equal() +
    ggplot2::scale_colour_gradient2(low = "#0072B2", mid = "#F2F2F2", high = "#D55E00", midpoint = 0, limits = c(-lim, lim)) +
    ggplot2::labs(title = lab[1], subtitle = lab[3], x = paste0("X (", object$units, ")"), y = paste0("Y (", object$units, ")"), colour = lab[2], alt = alt) + ggplot2::theme_bw()
  attr(p, "eo_alt_text") <- alt
  p
}
