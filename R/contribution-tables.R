#' Dictionary of ordination ranking metrics
#'
#' @param lang Language of descriptions, en or pt.
#' @return Data frame of metric names, units, additive scope and meaning.
#' @details Additive scope describes summation across entities within an axis;
#'   it does not imply causal effects. All proportions retain their original
#'   denominators. Signed correlations and scores may be ranked by magnitude.
#' @examples
#' EO_metric_dictionary(lang = "pt")
#' @export
EO_metric_dictionary <- function(lang = c("en", "pt")) {
  lang <- match.arg(lang)
  metric <- c("contribution_absolute", "contribution_relative", "weighted_square",
    "cos2", "coordinate", "mass", "weighted_centroid", "centered_centroid",
    "centroid_directional_share", "correlation", "correlation_squared", "prevalence",
    "total", "r2_selected", "r2_full", "adj_r2_selected", "adj_r2_full",
    "lc_correlation", "wa_correlation", "lc_cos2", "relative_lc_squared",
    "partial_lc_correlation", "partial_wa_correlation", "partial_lc_cos2",
    "score", "share_total", "share_constrained", "sumsq", "vif")
  unit <- c("inertia", "proportion", "weighted_squared_coordinate", "proportion",
    "coordinate", "weight", "coordinate", "coordinate", "proportion", "correlation",
    "proportion", "proportion", "abundance", rep("proportion", 4),
    "correlation", "correlation", "proportion", "proportion", "correlation",
    "correlation", "proportion", "native_score", "signed_share", "signed_share", "inertia", "ratio")
  additive <- ifelse(metric %in% c("contribution_absolute", "contribution_relative", "weighted_square",
                                 "relative_lc_squared"), "within_axis", "none")
  en <- c("Inertia attributed to an entity", "Share of axis weighted squares", "Weighted squared coordinate",
    "Squared coordinate over full available entity basis", "Principal or descriptive coordinate", "Entity weight",
    "Unexpanded supplementary centroid", "Centroid relative to score origin", "Directional share within species",
    "Pearson association", "Squared Pearson association", "Fraction of occupied sites", "Total supplied abundance",
    "In-sample fit on selected axes", "In-sample fit on full basis", "Adjusted selected fit", "Adjusted full fit",
    "Weighted LC structure correlation", "Weighted WA association", "Squared LC correlation",
    "Relative squared LC correlation across design columns", "LC correlation after conditions", "WA correlation after conditions",
    "Squared partial LC correlation", "Engine-native score, scaling zero", "Term share of total inertia",
    "Term share of constrained inertia", "Term inertia or sum of squares", "Variance inflation factor")
  pt <- c("In\u00e9rcia atribu\u00edda \u00e0 entidade", "Parcela dos quadrados ponderados do eixo", "Coordenada quadr\u00e1tica ponderada",
    "Quadrado da coordenada relativo \u00e0 base dispon\u00edvel da entidade", "Coordenada principal ou descritiva", "Peso da entidade",
    "Centroide suplementar n\u00e3o expandido", "Centroide relativo \u00e0 origem dos escores", "Parcela direcional dentro da esp\u00e9cie",
    "Associa\u00e7\u00e3o de Pearson", "Associa\u00e7\u00e3o quadr\u00e1tica de Pearson", "Fra\u00e7\u00e3o de s\u00edtios ocupados", "Abund\u00e2ncia total fornecida",
    "Ajuste na amostra nos eixos selecionados", "Ajuste na amostra na base completa", "Ajuste selecionado corrigido", "Ajuste completo corrigido",
    "Correla\u00e7\u00e3o de estrutura LC ponderada", "Associa\u00e7\u00e3o WA ponderada", "Correla\u00e7\u00e3o LC quadr\u00e1tica",
    "Correla\u00e7\u00e3o LC quadr\u00e1tica relativa entre colunas do modelo", "Correla\u00e7\u00e3o LC ap\u00f3s condi\u00e7\u00f5es", "Correla\u00e7\u00e3o WA ap\u00f3s condi\u00e7\u00f5es",
    "Correla\u00e7\u00e3o LC parcial quadr\u00e1tica", "Escore nativo do motor, escala zero", "Parcela da in\u00e9rcia total por termo",
    "Parcela da in\u00e9rcia restrita por termo", "In\u00e9rcia ou soma de quadrados por termo", "Fator de infla\u00e7\u00e3o da vari\u00e2ncia")
  data.frame(metric=metric, unit=unit, additive_scope=additive,
             description=if (lang == "pt") pt else en, stringsAsFactors=FALSE)
}

#' Rank and filter ordination metrics without renormalization
#'
#' @param table Data frame from EO_table or the contribution interfaces.
#' @param metric Numeric metric named in EO_metric_dictionary.
#' @param top_n NULL or a positive integer per axis (or for the entire table without axes).
#' @param ties Include all exact ties at the cutoff, or first by stable entity ID.
#' @param min_cos2 Minimum intrinsic cos2 or environmental lc_cos2, if present.
#' @param min_prevalence Minimum prevalence, if present.
#' @param min_r2 Minimum selected-basis species R-squared, if present.
#' @param rarity Keep all, only rare, or only nonrare species using the stored flag.
#' @param absolute Rank by absolute magnitude rather than signed value.
#' @param lang Language of ranking metadata, en or pt.
#' @return Ranked subset with original metrics, rank_input, rank_eligible,
#'   rank_value and cumulative_input. Attributes record ranking and source metadata.
#' @details Nonfinite metrics and undefined active filters are excluded from the
#'   display. Ranks are competition ranks for ties='include' and ordinal ranks for
#'   ties='first'. Cumulative values are computed before filters and top_n, only
#'   for additive nonnegative metrics within axes. Exact ties share the end-of-tie
#'   cumulative value under ties='include'. No denominators, model or inference
#'   are changed. Input tables already subsetted cannot recover omitted entities.
#' @examples
#' data(dune, package="vegan")
#' f <- EO_ca(dune)
#' EO_rank_table(EO_table(f, "contributions", entity="species"),
#'               "contribution_relative", top_n=3)
#' @export
EO_rank_table <- function(table, metric, top_n=NULL, ties=c("include", "first"),
                          min_cos2=NULL, min_prevalence=NULL, min_r2=NULL,
                          rarity=c("all", "rare", "nonrare"), absolute=FALSE,
                          lang=c("en", "pt")) {
  ties <- match.arg(ties); rarity <- match.arg(rarity); lang <- match.arg(lang)
  dictionary <- EO_metric_dictionary(lang)
  if (!is.data.frame(table) || anyDuplicated(names(table)) ||
      !is.character(metric) || length(metric)!=1L || is.na(metric) ||
      !metric %in% dictionary$metric || !metric %in% names(table) || !is.numeric(table[[metric]]))
    stop("A numeric dictionary metric present in the table is required.", call.=FALSE)
  if (!is.null(top_n) && (!is.numeric(top_n) || length(top_n)!=1L || !is.finite(top_n) ||
      top_n<1 || top_n!=floor(top_n))) stop("top_n must be a positive integer or NULL.", call.=FALSE)
  if (!is.logical(absolute) || length(absolute)!=1L || is.na(absolute)) stop("absolute must be TRUE or FALSE.", call.=FALSE)
  reserved <- c("rank_value", "rank_input", "rank_eligible", "cumulative_input")
  if (any(reserved %in% names(table))) stop("Use an unranked input table.", call.=FALSE)
  id_col <- intersect(c("id", "variable", "label", "hypothesis", "term", "species"), names(table))[1L]
  if (is.na(id_col)) stop("Table requires an explicit entity identifier.", call.=FALSE)
  ids <- as.character(table[[id_col]])
  axis_col <- intersect(c("axis_index", "axis"), names(table))[1L]
  groups <- if (is.na(axis_col)) rep("all", nrow(table)) else as.character(table[[axis_col]])
  if (anyNA(ids) || any(!nzchar(ids)) || anyNA(groups) || any(!nzchar(groups)) ||
      anyDuplicated(data.frame(groups=groups, ids=ids))) stop("Entity identities must be unique within each axis.", call.=FALSE)
  eligible <- rep(TRUE, nrow(table))
  filter_min <- function(threshold, columns) {
    if (is.null(threshold)) return(rep(TRUE, nrow(table)))
    if (!is.numeric(threshold) || length(threshold)!=1L || !is.finite(threshold) || threshold<0 || threshold>1)
      stop("Filter thresholds must be in [0,1].", call.=FALSE)
    col <- intersect(columns, names(table))[1L]
    if (is.na(col) || !is.numeric(table[[col]])) stop("Requested filter is unavailable for this table.", call.=FALSE)
    is.finite(table[[col]]) & table[[col]]>=threshold
  }
  eligible <- eligible & filter_min(min_cos2,c("cos2","lc_cos2")) &
    filter_min(min_prevalence,"prevalence") & filter_min(min_r2,"r2_selected")
  if (rarity != "all") {
    if (!is.logical(table$rare)) stop("Rarity flag is unavailable for this table.", call.=FALSE)
    eligible <- eligible & !is.na(table$rare) & (table$rare == (rarity=="rare"))
  }
  values <- table[[metric]]
  score <- if (absolute) abs(values) else values
  rank_fun <- function(v) if (ties=="include") rank(-v,ties.method="min") else seq_along(v)
  table$rank_value <- score
  table$rank_input <- table$rank_eligible <- table$cumulative_input <- rep(NA_real_, nrow(table))
  additive <- !is.na(axis_col) && !absolute && dictionary$additive_scope[match(metric,dictionary$metric)]=="within_axis"
  kept <- integer()
  for (g in unique(groups)) {
    i <- which(groups==g & is.finite(score))
    if (!length(i)) next
    i <- i[order(-score[i], enc2utf8(ids[i]), method="radix")]
    table$rank_input[i] <- rank_fun(score[i])
    if (additive && all(values[i]>=0)) {
      cumulative <- cumsum(values[i])
      if (ties=="include") cumulative <- cumulative[rep(cumsum(rle(score[i])$lengths), rle(score[i])$lengths)]
      table$cumulative_input[i] <- cumulative
    }
    j <- i[eligible[i]]
    table$rank_eligible[j] <- rank_fun(score[j])
    if (!is.null(top_n)) j <- j[table$rank_eligible[j]<=top_n]
    kept <- c(kept,j)
  }
  out <- table[kept,,drop=FALSE]; rownames(out) <- NULL
  for (a in c("method", "caution", "metric_metadata")) attr(out,a) <- attr(table,a,exact=TRUE)
  attr(out,"ranking") <- list(metric=metric, absolute=absolute, ties=ties, top_n=top_n,
    filters=list(min_cos2=min_cos2,min_prevalence=min_prevalence,min_r2=min_r2,rarity=rarity),
    n_input=nrow(table), n_undefined=sum(!is.finite(score)), n_eligible=sum(eligible & is.finite(score)),
    n_returned=nrow(out), lang=lang, note=if(lang=="pt")
      "Rankings por eixo; acumulado anterior aos filtros, sem renormaliza\u00e7\u00e3o. A tabela de entrada pode estar incompleta." else
      "Within-axis ranks; cumulative before filters, no renormalization. Input may be incomplete.")
  out
}

# Explicit new EO_table views. Keep historical what choices and defaults intact.
eo_metric_views <- function() c("contributions", "species_projection", "species_fit",
  "environment_associations", "environment_coefficients", "environment_biplot",
  "environment_centroids", "environment_sequential", "environment_marginal")

eo_metric_view <- function(object, what, axes, ...) {
  if (what=="contributions") return(eo_intrinsic_table(object, axes=axes, ...))
  if (what %in% c("species_projection","species_fit")) {
    z <- EO_species_projection(object, axes=axes, ...)
    tab <- if (what=="species_fit") z$species else {
      ix <- match(z$axis$id,z$species$id)
      cbind(z$axis, z$species[ix,setdiff(names(z$species),"id"),drop=FALSE])
    }
    rownames(tab) <- NULL
    attr(tab,"metric_metadata") <- z[setdiff(names(z),c("axis","species","site_scores"))]
    return(tab)
  }
  z <- EO_environment_importance(object, axes=axes, ...)
  key <- sub("^environment_", "", what)
  tab <- z[[key]]
  if (is.null(tab)) tab <- data.frame()
  attr(tab,"metric_metadata") <- z[setdiff(names(z),c("associations","coefficients","biplot","centroids","sequential","marginal","vif"))]
  tab
}

# Species prevalence is descriptive on the original community scale; it is
# not a weight in the contribution calculation. Historical objects may lack x.
eo_intrinsic_table <- function(object, axes=NULL, entity=c("sites","species"),
                               lang=c("en","pt"), min_prevalence=.05) {
  entity <- match.arg(entity); lang <- match.arg(lang)
  if (!is.numeric(min_prevalence) || length(min_prevalence)!=1L ||
      !is.finite(min_prevalence) || min_prevalence<0 || min_prevalence>1)
    stop("min_prevalence must be in [0,1].",call.=FALSE)
  tab <- EO_contributions(object,entity=entity,axes=axes,lang=lang)
  if (entity=="species") {
    x <- object$x
    tab$prevalence <- rep(NA_real_,nrow(tab))
    tab$total <- rep(NA_real_,nrow(tab))
    available <- !is.null(x) && (is.matrix(x) || is.data.frame(x))
    if (available) {
      x <- as.matrix(x)
      available <- is.numeric(x) && nrow(x)>0 && all(is.finite(x)) && all(x>=0) &&
        !is.null(colnames(x)) && !anyNA(colnames(x)) && !anyDuplicated(colnames(x)) &&
        all(tab$id %in% colnames(x))
    }
    if (available) {
      ix <- match(tab$id,colnames(x))
      tab$prevalence <- unname(colMeans(x>0)[ix])
      tab$total <- unname(colSums(x)[ix])
    }
    tab$rare <- tab$prevalence<min_prevalence
    attr(tab,"metric_metadata") <- list(prevalence_source=if(available) "stored_original" else "unavailable",
                                         min_prevalence=min_prevalence,lang=lang)
  }
  tab
}
