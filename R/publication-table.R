#' Prepare a scientific publication table
#'
#' Keep original values separate from editorial strings and column metadata.
#' @param object A data frame, fitted EcoOrd table-bearing object, EO_interpretation
#'   or EO_metric_bootstrap object. Matrix views require explicit data-frame conversion.
#' @param what Exact output name in EO_capabilities()$tables; NULL uses the EO_table default. For fitted objects,
#'   interpretation_metrics and interpretation_tests use stored interpretation.
#'   See EO_publication_catalog() for additional original and diagnostic test views.
#'   For EO_interpretation choose metrics or tests; for EO_metric_bootstrap
#'   choose summary or audit. NULL selects metrics or summary respectively.
#' @param table_args Named list of display arguments for EO_table. Only axes,
#'   entity, min_prevalence, min_r2 and x are permitted where applicable.
#' @param lang Language for generated labels and notes, en or pt.
#' @param decimal_mark NULL for language default, or dot or comma.
#' @param digits Number of decimal places (fixed) or significant digits
#'   (significant/scientific), from 1 to 15.
#' @param notation Fixed, significant or scientific notation. Nonzero numbers
#'   that would display as zero in fixed notation use scientific notation.
#' @param headers,units Optional named character overrides by original column key.
#' @param title Optional title, preserved literally; NULL uses a bilingual
#'   method/view title for fitted or stored results.
#' @param notes Additional literal editorial notes.
#' @return An EO_publication_table list with unchanged data, character display,
#'   column schema, notes, source and formatting settings. No model or test runs.
#' @details Numeric columns are never rescaled, including proportions and signed
#'   adjusted fractions. P-value field names do not certify adjustment provenance.
#'   Unknown headers and units are not inferred. Interval endpoints are not
#'   recomputed. NA, NaN and infinite values are distinct. Existing character
#'   data, identifiers, row names and source attributes are preserved. Exporters
#'   must escape literal text for their target format; this function does not
#'   create files or modify global options. Formatting is limited to simple
#'   atomic columns, factors, Date and POSIXct.
#' @examples
#' data(dune, package="vegan")
#' f <- EO_ca(dune)
#' t <- EO_publication_table(f, lang="pt", digits=3)
#' t$display
#' t$schema
#' EO_publication_table(data.frame(p_raw=c(.05, 1e-9),
#'   p_adjusted=c(.1, 2e-9), mc_se=c(.007, NA)), notation="fixed")$display
#' @export
EO_publication_table <- function(object, what=NULL, table_args=list(),
                                 lang=c("en","pt"), decimal_mark=NULL,
                                 digits=4L, notation=c("fixed","significant","scientific"),
                                 headers=NULL, units=NULL, title=NULL, notes=character()) {
  lang <- match.arg(lang); notation <- match.arg(notation)
  tr <- function(en,pt) if (lang=="pt") pt else en
  if (is.null(decimal_mark)) decimal_mark <- tr(".",",")
  if (!is.character(decimal_mark) || length(decimal_mark)!=1L || is.na(decimal_mark) ||
      !decimal_mark %in% c(".",",")) stop("decimal_mark must be dot or comma.",call.=FALSE)
  if (!is.numeric(digits) || length(digits)!=1L || !is.finite(digits) ||
      digits!=floor(digits) || digits<1 || digits>15) stop("digits must be an integer in 1:15.",call.=FALSE)
  if (!is.null(what) && (!is.character(what) || length(what)!=1L || is.na(what) || !nzchar(what)))
    stop("what must be one exact view name or NULL.",call.=FALSE)
  if (!is.list(table_args) || (length(table_args) && (is.null(names(table_args)) ||
      anyNA(names(table_args)) || anyDuplicated(names(table_args)) ||
      !all(names(table_args) %in% c("axes","entity","min_prevalence","min_r2","x")))))
    stop("table_args must be a named list of permitted display arguments; new tests are not allowed.",call.=FALSE)
  if (!is.null(title) && (!is.character(title) || length(title)!=1L || is.na(title)))
    stop("title must be a character scalar or NULL.",call.=FALSE)
  if (!is.character(notes) || anyNA(notes)) stop("notes must be character without missing entries.",call.=FALSE)
  z <- eo_pub_source(object,what,table_args,lang)
  tab <- z$data
  if (!is.data.frame(tab) || anyNA(names(tab)) || anyDuplicated(names(tab)) || any(!nzchar(names(tab))))
    stop("A data frame with unique nonempty column keys is required.",call.=FALSE)
  schema <- eo_pub_profile_schema(eo_pub_schema(names(tab),lang),z$source,lang)
  if (is.null(title) && !identical(z$source$view,"supplied_data_frame"))
    title <- eo_pub_title(z$source$class[1L],z$source$view,lang)
  z$notes <- c(z$notes,eo_pub_profile_notes(z$source$class[1L],z$source$view,lang))
  override <- function(v, label) {
    if (is.null(v)) return(v)
    if (!is.character(v) || anyNA(v) || is.null(names(v)) || anyNA(names(v)) ||
        anyDuplicated(names(v)) || !all(names(v) %in% names(tab)))
      stop(label," must be named character overrides for existing columns.",call.=FALSE)
    v
  }
  headers <- override(headers,"headers"); units <- override(units,"units")
  if (length(headers)) schema$header[match(names(headers),schema$key)] <- unname(headers)
  if (length(units)) schema$unit[match(names(units),schema$key)] <- unname(units)
  schema$unit_label <- eo_pub_unit_label(schema$unit,lang)
  schema$storage <- vapply(tab,function(v) paste(class(v),collapse="/"),character(1L))
  schema$missing <- vapply(tab,function(v) {
    if (!is.atomic(v) || !is.null(dim(v))) stop("List and matrix columns require explicit normalization.",call.=FALSE)
    as.double(sum(is.na(v)))
  },numeric(1L))
  display <- lapply(seq_along(tab),function(j) eo_pub_format(tab[[j]],schema$role[j],digits,notation,decimal_mark,lang))
  names(display) <- names(tab)
  display <- if (ncol(tab)) as.data.frame(display,stringsAsFactors=FALSE,optional=TRUE,
                           row.names=rownames(tab)) else data.frame(row.names=rownames(tab))
  names(display) <- names(tab)
  info <- c(tr("Display strings are rounded; source values, signs, scales and row order are unchanged.",
               "Os textos de exibi\u00e7\u00e3o s\u00e3o arredondados; valores de origem, sinais, escalas e ordem das linhas permanecem inalterados."),
            tr("NA = unavailable; NaN = undefined numerical result; Inf and -Inf = infinite values.",
               "NA = indispon\u00edvel; NaN = resultado num\u00e9rico indefinido; Inf e -Inf = valores infinitos."))
  if (any(schema$role %in% c("p_raw","p_adjustment_field","p_reported")))
    info <- c(info,tr("P-values are stored values; the adjustment field alone does not certify multiplicity correction. Check the method and family. Zero, if present in the input, is not evidence of an exact zero probability.",
                      "Os valores-P s\u00e3o os armazenados; o campo de ajuste isoladamente n\u00e3o certifica corre\u00e7\u00e3o por multiplicidade. Confira m\u00e9todo e fam\u00edlia. Zero, se presente na entrada, n\u00e3o comprova probabilidade exatamente nula."))
  if (any(schema$role=="mcse")) info <- c(info,tr("MCSE refers to its stored estimand, generally the raw p-value; verify count basis and resampling method. No MCSE is recalculated.",
                                                 "O EP Monte Carlo refere-se \u00e0 medida armazenada, geralmente o valor-P bruto; confira a base da contagem e o m\u00e9todo de reamostragem. Nenhum EP \u00e9 recalculado."))
  if (any(schema$role=="bound")) info <- c(info,tr("Interval endpoints are reproduced; level, method and effective draws depend on source metadata. No coverage claim is added.",
                                                  "Os limites dos intervalos s\u00e3o reproduzidos; n\u00edvel, m\u00e9todo e sorteios efetivos dependem dos metadados de origem. N\u00e3o se acrescenta alega\u00e7\u00e3o de cobertura."))
  if (any(schema$role=="unknown")) info <- c(info,tr("Unrecognized keys retain their original headers and unspecified units.",
                                                     "Campos n\u00e3o reconhecidos mant\u00eam seus cabe\u00e7alhos originais e unidades n\u00e3o especificadas."))
  structure(list(data=tab,display=display,schema=schema,title=title,
    notes=unique(c(info,z$notes,notes)),source=z$source,
    settings=list(lang=lang,decimal_mark=decimal_mark,digits=as.integer(digits),notation=notation)),
    class="EO_publication_table")
}

eo_pub_source <- function(object,what,args,lang) {
  source <- list(class=class(object),view=what,metadata=list())
  notes <- character()
  if (is.data.frame(object)) {
    if (!is.null(what) || length(args)) stop("Data frame inputs do not accept a view or table_args.",call.=FALSE)
    tab <- object; source$view <- "supplied_data_frame"
  } else if (inherits(object,"EO_interpretation") || (!is.null(what) && what %in% c("interpretation_metrics","interpretation_tests"))) {
    if (length(args)) stop("Interpretation views do not accept table_args.",call.=FALSE)
    z <- if (inherits(object,"EO_interpretation")) object else EO_interpret(object,lang=lang)
    view <- if (is.null(what)) "metrics" else sub("^interpretation_","",what)
    if (!view %in% c("metrics","tests")) stop("Choose metrics or tests.",call.=FALSE)
    tab <- z[[view]]; source$view <- paste0("interpretation_",view)
    source$metadata <- z[c("method","lang","alpha")]; notes <- z$cautions
  } else if (inherits(object,"EO_metric_bootstrap")) {
    if (length(args)) stop("Bootstrap views do not accept table_args.",call.=FALSE)
    view <- if (is.null(what)) "summary" else what
    if (!view %in% c("summary","audit")) stop("Choose summary or audit.",call.=FALSE)
    tab <- object[[view]]; source$view <- view
    source$metadata <- object[c("method","what","metric","conf","B","B.used","B.failed","scheme","top_n","absolute","min_valid","min_count","lang")]
    notes <- object$cautions
  } else if (!is.null(what) && what %in% eo_pub_stored_catalog()$view) {
    z <- eo_pub_stored(object,what,args)
    tab <- z$data; source$metadata <- z$metadata
  } else {
    registry <- utils::read.csv(system.file("validation","method-capabilities-02I.csv",
      package="EcoOrd",mustWork=TRUE),stringsAsFactors=FALSE)
    cls <- intersect(class(object),registry$class)
    if (!length(cls)) stop("No publication table contract for this class; supply a data frame or explicit interpretation.",call.=FALSE)
    views <- strsplit(registry$tables[match(cls[1L],registry$class)],",",fixed=TRUE)[[1L]]
    if (!is.null(what) && !what %in% views) stop("Choose an exact available view: ",paste(views,collapse=", "),call.=FALSE)
    allowed <- if (identical(what,"contributions")) c("axes","entity","min_prevalence") else
      if (!is.null(what) && what %in% c("species_projection","species_fit")) c("axes","min_prevalence","min_r2","x") else "axes"
    if (length(setdiff(names(args),allowed))) stop("table_args not supported for this view.",call.=FALSE)
    if (!is.null(what) && what %in% eo_metric_views()) args$lang <- lang
    # Historical defaults use eigenvalues even for these non-spectral outputs.
    legacy <- c("accuracy_by_m","fractions","steps","stress")
    selected <- if (is.null(what)) views[1L] else what
    dispatch <- if (is.null(what) || (cls[1L] %in% c("EO_cap","EO_varpart","EO_forward_sel","EO_nmds") && selected %in% legacy)) NULL else what
    tab <- do.call(EO_table,c(list(object=object),if (!is.null(dispatch)) list(what=dispatch),args))
    source$view <- selected
    source$metadata <- list(adjustment=object$adjust, language=object$lang,
      diagnostic_adjustment=object$constrained_diagnostics$adjust)
    if (identical(object$adjust,"none")) notes <- if (lang=="pt")
      "O ajuste de multiplicidade armazenado \u00e9 none (sem corre\u00e7\u00e3o)." else
      "The stored multiplicity adjustment is none (no correction)."
  }
  if (is.matrix(tab)) stop("Matrix view requires explicit data-frame conversion.",call.=FALSE)
  if (is.data.frame(tab)) {
    source$attributes <- attributes(tab)[setdiff(names(attributes(tab)),c("names","row.names","class"))]
    stored_note <- attr(tab,"note",exact=TRUE)
    if (is.character(stored_note)) notes <- c(notes,stored_note[!is.na(stored_note)])
  }
  list(data=tab,source=source,notes=if (is.null(notes)) character() else as.character(notes))
}

eo_pub_schema <- function(keys,lang) {
  # Exact field mapping. Do not guess units or p-value provenance from arbitrary names.
  schema <- data.frame(key=keys,header=keys,unit=rep("",length(keys)),role=rep("unknown",length(keys)),stringsAsFactors=FALSE)
  set <- function(k,en,pt,unit="",role="numeric") {
    i <- match(k,keys); ok <- !is.na(i)
    if (any(ok)) {
      schema$header[i[ok]] <<- rep_len(if(lang=="pt") pt else en,length(k))[ok]
      schema$unit[i[ok]] <<- rep_len(unit,length(k))[ok]
      schema$role[i[ok]] <<- role
    }
  }
  set(c("id","axis","species","variable","term","hypothesis","family","component","fraction","metric","label","unit","status","count_basis"),
      c("ID","Axis","Species","Variable","Term","Hypothesis","Family","Component","Fraction","Metric","Label","Unit","Status","Count basis"),
      c("ID","Eixo","Esp\u00e9cie","Vari\u00e1vel","Termo","Hip\u00f3tese","Fam\u00edlia","Componente","Fra\u00e7\u00e3o","M\u00e9trica","R\u00f3tulo","Unidade","Situa\u00e7\u00e3o","Base da contagem"),role="identifier")
  set(c("p_raw"),"Raw p","Valor-P bruto","proportion","p_raw")
  set(c("p_value","p","Pr(>F)","Pr(>Dev)","p_model2","p_model4"),
      c("Reported p","p","Pr(>F)","Pr(>Dev)","p model 2","p model 4"),
      c("Valor-P informado","p","Pr(>F)","Pr(>Dev)","p modelo 2","p modelo 4"),"proportion","p_reported")
  set(c("p_adjusted","p_adj"),c("p (adjustment field)","p (p_adj field)"),
      c("Valor-P (campo de ajuste)","Valor-P (campo p_adj)"),"proportion","p_adjustment_field")
  set(c("adjustment","adjust","mode","nperm_basis"),c("Adjustment","Adjustment method","Mode","Permutation count basis"),
      c("Ajuste","M\u00e9todo de ajuste","Modo","Base da contagem de permuta\u00e7\u00f5es"),role="identifier")
  set(c("mc_se","mcse","mcse_model2","mcse_model4"),c("MCSE (mc_se)","MCSE (mcse)","MCSE model 2","MCSE model 4"),
      c("EP Monte Carlo (mc_se)","EP Monte Carlo (mcse)","EP MC modelo 2","EP MC modelo 4"),"proportion","mcse")
  set(c("nperm","n_resamples","B_requested","B_completed","B_valid","B_attempted","rank_valid","axis_index","df","Df","nstarts","n_converged"),
      c("Permutations (stored)","Resamples (stored)","Requested draws","Completed draws","Valid draws","Attempted draws","Valid ranking draws","Axis index","df","Df","Starts","Converged starts"),
      c("Permuta\u00e7\u00f5es (armazenadas)","Reamostragens (armazenadas)","Sorteios solicitados","Sorteios conclu\u00eddos","Sorteios v\u00e1lidos","Tentativas","Sorteios v\u00e1lidos do ranking","\u00cdndice do eixo","GL","GL (Df)","Inicializa\u00e7\u00f5es","Inicializa\u00e7\u00f5es convergentes"),"count","count")
  set(c("r2","R2","r_squared","adj_r2","adjusted_r2","adj_r_squared","r2_adjusted"),
      c("R\u00b2","R\u00b2 (R2)","R\u00b2 (r_squared)","Adjusted R\u00b2 (adj_r2)","Adjusted R\u00b2","Adjusted R\u00b2 (adj_r_squared)","Adjusted R\u00b2 (r2_adjusted)"),
      c("R\u00b2","R\u00b2 (R2)","R\u00b2 (r_squared)","R\u00b2 ajustado (adj_r2)","R\u00b2 ajustado","R\u00b2 ajustado (adj_r_squared)","R\u00b2 ajustado (r2_adjusted)"),"proportion")
  set(c("estimate","lower","upper"),c("Estimate","Lower bound","Upper bound"),c("Estimativa","Limite inferior","Limite superior"),role="numeric")
  set(c("lower","upper"),c("Lower bound","Upper bound"),c("Limite inferior","Limite superior"),role="bound")
  set(c("eigenvalue","additive_eigenvalue","pct_inertia","cum_pct_inertia","broken_stick_pct","pct_total","pct_constrained","pct_coinertia","cumulative_pct"),
      c("Eigenvalue","Additive eigenvalue","Inertia (%)","Cumulative inertia (%)","Broken-stick (%)","Total share (%)","Constrained share (%)","Coinertia (%)","Cumulative (%)"),
      c("Autovalor","Autovalor aditivo","In\u00e9rcia (%)","In\u00e9rcia acumulada (%)","Broken-stick (%)","Parcela total (%)","Parcela restrita (%)","Coin\u00e9rcia (%)","Acumulado (%)"),
      c("","",rep("%",7)))
  dict <- EO_metric_dictionary(lang)
  i <- match(dict$metric,keys); ok <- !is.na(i)
  schema$header[i[ok]] <- dict$description[ok]; schema$unit[i[ok]] <- dict$unit[ok]; schema$role[i[ok]] <- "numeric"
  set(c("cos2","lc_cos2","partial_lc_cos2"),c("Cos\u00b2","LC cos\u00b2","Partial LC cos\u00b2"),c("Cos\u00b2","Cos\u00b2 LC","Cos\u00b2 LC parcial"),"proportion")
  set(c("r2_selected","r2_full","adj_r2_selected","adj_r2_full"),
      c("Selected R\u00b2","Full R\u00b2","Selected adjusted R\u00b2","Full adjusted R\u00b2"),
      c("R\u00b2 selecionado","R\u00b2 completo","R\u00b2 ajustado selecionado","R\u00b2 ajustado completo"),"proportion")
  set(c("top_frequency","valid_fraction","rank_fraction"),c("Top N frequency","Valid fraction","Ranking valid fraction"),
      c("Frequ\u00eancia Top N","Fra\u00e7\u00e3o v\u00e1lida","Fra\u00e7\u00e3o v\u00e1lida do ranking"),"proportion")
  schema
}

eo_pub_unit_label <- function(unit,lang) {
  if (lang=="en") return(unit)
  pt <- c(proportion="propor\u00e7\u00e3o",count="contagem",inertia="in\u00e9rcia",
    weighted_squared_coordinate="coordenada quadr\u00e1tica ponderada",coordinate="coordenada",
    weight="peso",correlation="correla\u00e7\u00e3o",abundance="abund\u00e2ncia",
    native_score="escore nativo",signed_share="parcela com sinal",ratio="raz\u00e3o")
  ix <- match(unit,names(pt)); ok <- !is.na(ix)
  unit[ok] <- unname(pt[ix[ok]]); unit
}

eo_pub_format <- function(x,role,digits,notation,decimal_mark,lang) {
  if (is.factor(x) || is.character(x) || inherits(x,c("Date","POSIXct"))) {
    out <- as.character(x); out[is.na(x)] <- "NA"; return(out)
  }
  if (is.logical(x)) return(ifelse(is.na(x),"NA",ifelse(x,if(lang=="pt") "Sim" else "Yes",if(lang=="pt") "N\u00e3o" else "No")))
  if (!is.numeric(x) || is.complex(x) || is.object(x)) stop("Unsupported column type; normalize explicitly.",call.=FALSE)
  out <- rep("NA",length(x)); out[is.nan(x)] <- "NaN"; out[is.infinite(x)&x>0] <- "Inf"; out[is.infinite(x)&x<0] <- "-Inf"
  ix <- which(is.finite(x))
  if (!length(ix)) return(out)
  v <- x[ix]
  fmt <- function(z,f,d) trimws(formatC(z,format=f,digits=d,decimal.mark=decimal_mark,big.mark=""))
  result <- if (notation=="scientific") fmt(v,"e",digits-1L) else if (notation=="significant") fmt(v,"g",digits) else fmt(v,"f",digits)
  if (notation=="fixed") {
    # Only the editorial string changes. Never render nonzero values as zero.
    zero <- v!=0 & grepl("^[+-]?0([.,]0+)?$",result)
    if (any(zero)) result[zero] <- fmt(v[zero],"e",digits-1L)
  }
  if (role=="count") {
    whole <- v==floor(v) & abs(v)<=2^53
    result[whole] <- fmt(v[whole],"f",0L)
  }
  out[ix] <- result
  out
}
