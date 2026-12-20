## Explicit report additions from precomputed metric results. No model fitting.
eo_report_metric_notes <- function(x) {
  x <- as.character(x)
  x <- x[!is.na(x) & nzchar(x)]
  if (!length(x)) return("")
  paste0("<ul><li>",paste(eo_report_escape(x),collapse="</li><li>"),"</li></ul>")
}

eo_report_metric_inputs <- function(metric_sections, metric_bootstraps, metric_bootstrap_top_n) {
  if (!is.list(metric_sections) || is.data.frame(metric_sections) ||
      !is.list(metric_bootstraps) || is.data.frame(metric_bootstraps) ||
      inherits(metric_bootstraps,"EO_metric_bootstrap"))
    stop("metric_sections and metric_bootstraps must be lists.",call.=FALSE)
  permitted <- c("table","metric","style","top_n","ties","min_cos2","min_prevalence",
                 "min_r2","rarity","absolute","base_size")
  for (s in metric_sections) {
    if (!is.list(s) || is.data.frame(s) || is.null(names(s)) || anyNA(names(s)) ||
        anyDuplicated(names(s)) || !all(names(s) %in% permitted) ||
        !is.data.frame(s$table) || !is.character(s$metric) || length(s$metric)!=1L || is.na(s$metric))
      stop("Each metric_sections entry needs a table, a metric and named EO_metric_plot options.",call.=FALSE)
    if (!is.null(s$style) && (!is.character(s$style) || length(s$style)!=1L ||
        is.na(s$style) || !s$style %in% c("table","lollipop","bar","heatmap","cumulative","pareto","circle")))
      stop("Invalid metric report style.",call.=FALSE)
    if (identical(s$style,"table") && "base_size" %in% names(s))
      stop("base_size requires a figure style.",call.=FALSE)
  }
  if (any(!vapply(metric_bootstraps,inherits,logical(1L),"EO_metric_bootstrap")))
    stop("metric_bootstraps must contain EO_metric_bootstrap results.",call.=FALSE)
  if (!is.null(metric_bootstrap_top_n) && (!is.numeric(metric_bootstrap_top_n) ||
      length(metric_bootstrap_top_n)!=1L || !is.finite(metric_bootstrap_top_n) ||
      metric_bootstrap_top_n<1 || metric_bootstrap_top_n!=floor(metric_bootstrap_top_n)))
    stop("metric_bootstrap_top_n must be a positive integer or NULL.",call.=FALSE)
  invisible(TRUE)
}

eo_report_metric_title <- function(x,i,default) {
  n <- names(x)
  if (!is.null(n) && !is.na(n[i]) && nzchar(n[i])) n[i] else paste(default,i)
}

eo_report_metric_figure <- function(p, width,height,dpi,lang,note,label) {
  png <- tryCatch(eo_report_plot_png(p,width,height,dpi),error=function(e) list(error=conditionMessage(e)))
  if (!is.null(png$error)) {
    note(label,simpleError(png$error))
    return(if(lang=="pt") "<p>Figura indispon\u00edvel; consulte as falhas computacionais.</p>" else
      "<p>Figure unavailable; see computational failures.</p>")
  }
  alt <- if (is.null(png$alt)) "" else png$alt
  paste0('<figure><img src="',png$uri,'" alt="',eo_report_escape(alt),'" />',
         '<figcaption>',eo_report_escape(alt),'</figcaption></figure>')
}

# Only scalar provenance and explicit cautions are copied from attributes.
# Never serialize geometry, data matrices, draws or model objects into HTML.
eo_report_metric_provenance <- function(tab,lang,max_rows,digits) {
  meta <- attr(tab,"metric_metadata",exact=TRUE)
  method <- attr(tab,"method",exact=TRUE)
  fields <- c("method","basis","source","prevalence_source","min_prevalence","min_r2","selected_rank","full_rank","selected_residual_df","full_residual_df","marginal_source","marginal_adjust","seed","lang")
  rows <- list()
  if (is.character(method) && length(method)==1L) rows$method <- method
  if (is.list(meta)) for (k in fields) {
    v <- meta[[k]]
    if (is.atomic(v) && length(v)==1L) rows[[k]] <- as.character(v)
  }
  h <- if (length(rows)) eo_report_table_html(data.frame(field=names(rows),value=unlist(rows,use.names=FALSE)),
    caption=if(lang=="pt") "Metadados fornecidos" else "Supplied metadata",max_rows=max_rows,digits=digits,lang=lang) else ""
  paste0(h,eo_report_metric_notes(c(attr(tab,"caution",exact=TRUE),if(is.list(meta)) meta$cautions)))
}

eo_report_metric_section <- function(s,label,lang,max_rows,digits,width,height,dpi,note) {
  tr <- function(en,pt) if(lang=="pt") pt else en
  table <- s$table; metric <- s$metric
  args <- s; args$lang <- lang
  p <- NULL
  if (identical(s$style,"table")) {
    args$style <- NULL
    d <- do.call(EO_rank_table,args)
  } else {
    p <- do.call(EO_metric_plot,args)
    d <- attr(p,"eo_metric_data",exact=TRUE)
  }
  if (!is.data.frame(d)) stop("Metric display has no audit rows.",call.=FALSE)
  entry <- EO_metric_dictionary(lang)
  entry <- entry[entry$metric==metric,,drop=FALSE]
  ranking <- if(is.null(p)) attr(d,"ranking",exact=TRUE) else attr(p,"eo_metric_ranking",exact=TRUE)
  # Circle returns paired source rows; report actual plotted count, not pre-pair ranking count.
  count <- sprintf(tr("Displayed rows: %d of %d supplied. No renormalization.",
                      "Linhas exibidas: %d de %d fornecidas. Sem renormaliza\u00e7\u00e3o."),nrow(d),nrow(table))
  settings <- c(list(metric=metric,style=if(is.null(s$style)) "lollipop" else s$style),
                ranking[intersect(c("absolute","ties","top_n"),names(ranking))],ranking$filters)
  settings <- vapply(settings,function(v) if(is.null(v)) "NULL" else paste(as.character(v),collapse=", "),character(1L))
  h <- paste0("<h3>",eo_report_escape(label),"</h3><p>",eo_report_escape(count),"</p>",
    eo_report_table_html(entry,tr("Metric definition","Defini\u00e7\u00e3o da m\u00e9trica"),max_rows,digits,lang),
    eo_report_table_html(data.frame(setting=names(settings),value=unname(settings)),tr("Display settings","Configura\u00e7\u00e3o da exibi\u00e7\u00e3o"),max_rows,digits,lang),
    eo_report_metric_provenance(table,lang,max_rows,digits),
    eo_report_table_html(d,tr("Metric display rows","Linhas da exibi\u00e7\u00e3o da m\u00e9trica"),max_rows,digits,lang))
  if (!is.null(p)) h <- paste0(h,eo_report_metric_figure(p,width,height,dpi,lang,note,label))
  h
}

eo_report_metric_boot_section <- function(b,label,top_n,lang,max_rows,digits,width,height,dpi,note) {
  tr <- function(en,pt) if(lang=="pt") pt else en
  s <- b$summary; a <- b$audit
  required <- c("id","axis","axis_index","estimate","lower","upper","B_valid","B_attempted",
                "rank_valid","top_frequency","interval_available","rank_threshold_met")
  if (!is.data.frame(s) || !nrow(s) || !all(required %in% names(s)) || !is.data.frame(a) ||
      !all(c("draw","status","reason") %in% names(a)) || length(b$B)!=1L || !is.finite(b$B) || b$B<1 ||
      nrow(a)!=b$B || !identical(as.integer(a$draw),seq_len(b$B)) || anyNA(a$status) ||
      !all(a$status %in% c("complete","partial","failed")) ||
      !isTRUE(b$B.used==sum(a$status!="failed")) || !isTRUE(b$B.failed==sum(a$status=="failed")) ||
      any(!is.finite(s$B_attempted) | s$B_attempted!=b$B | !is.finite(s$B_valid) |
          !is.finite(s$rank_valid) | s$rank_valid<0 | s$B_valid<s$rank_valid | s$B_valid>b$B.used) ||
      anyNA(s$interval_available) || any(s$interval_available & (!is.finite(s$lower) | !is.finite(s$upper) | s$lower>s$upper)) ||
      any(!s$interval_available & (!is.na(s$lower) | !is.na(s$upper))))
    stop("Inconsistent stored metric bootstrap summary or audit.",call.=FALSE)
  # Validate denominators against stored draws, without resampling or replacing estimates.
  v <- b$draw_values; r <- b$top_inclusion
  key <- eo_metric_boot_keys(b$reference)
  same <- function(x,y) isTRUE(all.equal(x,y,check.attributes=FALSE,tolerance=1e-12))
  if (!is.matrix(v) || !is.matrix(r) || !identical(dim(v),c(as.integer(b$B),nrow(s))) ||
      !identical(dim(r),dim(v)) || !identical(colnames(v),key$key) || !identical(colnames(r),key$key) ||
      !same(key[,c("id","axis","axis_index")],s[,c("id","axis","axis_index")]) ||
      !same(b$reference[[b$metric]],s$estimate) || !same(colSums(is.finite(v)),s$B_valid) ||
      !same(colSums(is.finite(r)),s$rank_valid) || any(is.finite(r) & !r %in% c(0,1)) ||
      !same(ifelse(s$rank_valid>0,colSums(r,na.rm=TRUE)/s$rank_valid,NA_real_),s$top_frequency) ||
      !same(s$B_valid>=b$min_count & s$B_valid/b$B>=b$min_valid,s$interval_available) ||
      !same(s$rank_valid>=b$min_count & s$rank_valid/b$B>=b$min_valid,s$rank_threshold_met))
    stop("Stored bootstrap denominators or reference do not match the supplied draws.",call.=FALSE)
  info <- c(list(method=if(is.null(b$method)) "not recorded" else b$method),
    b[intersect(c("what","metric","scheme","B","B.used","B.failed","conf","top_n","absolute","min_valid","min_count","min_cor","gap","seed","lang"),names(b))],
    list(plot_top_n=top_n))
  info <- vapply(info,function(v) if(is.null(v)) "NULL" else paste(as.character(v),collapse=", "),character(1L))
  h <- paste0("<h3>",eo_report_escape(label),"</h3>",
    "<p>",tr("Stored conditional percentile intervals, not simultaneous or calibrated. Top N has a separate effective denominator. No draws are repeated by this report.",
      "Intervalos percentis condicionais armazenados, n\u00e3o simult\u00e2neos nem calibrados. Top N tem denominador efetivo separado. O relat\u00f3rio n\u00e3o repete sorteios."),"</p>",
    eo_report_table_html(data.frame(setting=names(info),value=unname(info)),tr("Bootstrap settings","Configura\u00e7\u00e3o do bootstrap"),max_rows,digits,lang),
    eo_report_metric_notes(b$cautions),
    eo_report_table_html(s,tr("Stored bootstrap summary","Resumo bootstrap armazenado"),max_rows,digits,lang),
    eo_report_table_html(a,tr("Draw audit","Auditoria dos sorteios"),max_rows,digits,lang))
  p <- tryCatch(EO_metric_bootstrap_plot(b,top_n=top_n,lang=lang),error=function(e)e)
  if(inherits(p,"error")) {note(label,p); return(h)}
  d <- attr(p,"eo_metric_data",exact=TRUE)
  # Internal plotting columns are not part of the stored metric summary.
  h <- paste0(h,eo_report_table_html(d[,names(s),drop=FALSE],tr("Bootstrap figure rows","Linhas da figura bootstrap"),max_rows,digits,lang),
    eo_report_metric_figure(p,width,height,dpi,lang,note,label))
  h
}
