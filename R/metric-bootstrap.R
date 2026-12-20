#' Bootstrap uncertainty of species and environmental ordination metrics
#'
#' @param object Fitted CA, PCoA, NMDS, RDA, CCA or dbRDA with stored community.
#' @param what Metric table family: contributions (species), species_projection,
#'   species_fit or environment_associations.
#' @param metric Numeric metric supported by the selected family.
#' @param axes Unique positive axis positions, fixed across draws.
#' @param design Explicit EO_design_audit result in the original site order.
#' @param B Number of attempted bootstrap draws.
#' @param conf Percentile interval coverage.
#' @param top_n Rank cutoff within each axis, including exact ties.
#' @param absolute Rank by magnitude, preserving signed estimates.
#' @param min_valid Minimum fraction of attempted draws required for intervals.
#' @param min_count Minimum valid draws required for intervals.
#' @param min_cor Minimum absolute axis correspondence or NMDS similarity.
#' @param gap Minimum relative separation of adjacent positive eigenvalues.
#' @param seed Optional random seed. Seeded calls restore the caller RNG state.
#' @param lang Language of cautions, en or pt.
#' @return List of summaries, draw matrix, original row indices, alignment
#'   diagnostics, warnings, design and settings; class EO_metric_bootstrap.
#' @details Whole rows, paired response and predictors, are sampled for declared
#'   independent units, within fixed blocks for independent rows, or by whole
#'   independent clusters for clustered/repeated data without additional blocks.
#'   Spatial and crossed dependence require a different design-specific method.
#'   Spectral axes retain their eigenvalue order and are sign matched, never
#'   rotated into other eigenaxes. Ambiguous/near-tied axes invalidate the draw.
#'   NMDS uses full-dimensional orthogonal Procrustes without dilation, conditional
#'   on the reference orientation. Failed draws are not replaced. Percentile
#'   intervals and Top N frequency are conditional on valid draws; not simultaneous
#'   intervals or hypothesis tests. Site-level intervals, CAP, nonlinear CCA and
#'   DCA are not supported by this interface. No permutation tests are refitted.
#' @examples
#' data(dune, package="vegan")
#' f <- EO_ca(dune)
#' d <- EO_design_audit(rownames(dune))
#' b <- EO_metric_bootstrap(f, "contributions", "contribution_relative",
#'                          axes=1, design=d, B=9, seed=1)
#' head(b$summary)
#' @export
EO_metric_bootstrap <- function(object, what=c("contributions", "species_projection",
                                "species_fit", "environment_associations"),
                                metric, axes, design, B=999, conf=.95, top_n=5,
                                absolute=FALSE, min_valid=.8, min_count=20,
                                min_cor=.7, gap=.05, seed=NULL, lang=c("en","pt")) {
  what <- match.arg(what); lang <- match.arg(lang)
  tr <- function(en,pt) if(lang=="pt") pt else en
  integer_arg <- function(v, low) is.numeric(v) && length(v)==1L && is.finite(v) && v>=low && v==floor(v) && v<=.Machine$integer.max
  fraction <- function(v) is.numeric(v) && length(v)==1L && is.finite(v) && v>0 && v<1
  if (!integer_arg(B,1) || !integer_arg(top_n,1) || !integer_arg(min_count,2) ||
      !fraction(conf) || !fraction(min_valid) || !fraction(min_cor) || !fraction(gap) ||
      !is.logical(absolute) || length(absolute)!=1L || is.na(absolute)) stop("Invalid bootstrap controls.",call.=FALSE)
  cls <- class(object)[1L]
  allowed <- list(contributions=c("EO_ca","EO_rda","EO_cca"),
    species_projection=c("EO_pcoa","EO_nmds","EO_dbrda"),
    species_fit=c("EO_pcoa","EO_nmds","EO_dbrda"),
    environment_associations=c("EO_rda","EO_cca","EO_dbrda"))
  metrics <- list(contributions=c("contribution_absolute","contribution_relative","cos2","coordinate"),
    species_projection=c("centered_centroid","centroid_directional_share","correlation","correlation_squared"),
    species_fit=c("r2_selected","adj_r2_selected"),
    environment_associations=c("lc_correlation","wa_correlation","lc_cos2","relative_lc_squared",
      "partial_lc_correlation","partial_wa_correlation","partial_lc_cos2"))
  if (!cls %in% allowed[[what]] || !is.character(metric) || length(metric)!=1L || is.na(metric) || !metric %in% metrics[[what]])
    stop("Unsupported method/table/metric combination.",call.=FALSE)
  if (is.null(object$x)) stop("Stored original community required.",call.=FALSE)
  x <- eo_validate_community(object$x)
  ids <- rownames(x); n <- nrow(x)
  scheme <- eo_metric_boot_design(design,ids)
  eo_metric_boot_contract(object,cls)
  ref <- eo_metric_boot_basis(object,cls)
  if (!identical(rownames(ref$z),ids)) stop("Reference scores do not match community order.",call.=FALSE)
  if (!is.numeric(axes) || !length(axes) || any(!is.finite(axes)) || any(axes!=floor(axes) | axes<1 | axes>ncol(ref$z)) || anyDuplicated(axes))
    stop("Invalid axis positions.",call.=FALSE)
  axes <- as.integer(axes)
  if (cls!="EO_nmds" && any(eo_metric_boot_gap(ref$eig,axes)<gap))
    stop("Reference has nearly tied selected eigenaxes; axis-specific intervals are not identifiable.",call.=FALSE)
  table <- eo_metric_boot_table(object,what,axes,lang)
  key <- eo_metric_boot_keys(table)
  if (!any(is.finite(table[[metric]]))) stop("No finite reference estimates for this metric.",call.=FALSE)
  val <- matrix(NA_real_,B,nrow(table),dimnames=list(NULL,key$key)); included <- val
  draws <- align <- warnings <- vector("list",B)
  audit <- data.frame(draw=seq_len(B),status=rep("failed",B),reason=rep("",B),n_rows=NA_integer_,
                      rank=NA_integer_,procrustes_similarity=NA_real_,
                      max_angle_deg=NA_real_,matched_rank_reference=NA_integer_,
                      matched_rank_replicate=NA_integer_,stringsAsFactors=FALSE)
  if (!is.null(seed)) {
    restore_rng <- eo_boot_rng_restore()
    on.exit(restore_rng(), add = TRUE)
    eo_set_seed(seed)
  }
  # Generate all draws before fitting, so failed fits or random NMDS starts
  # cannot change the subsequent sampling indices.
  for (b in seq_len(B)) draws[[b]] <- eo_metric_boot_draw(scheme,n)
  for (b in seq_len(B)) {
    i <- draws[[b]]; audit$n_rows[b] <- length(i); warn <- character()
    ans <- tryCatch(withCallingHandlers({
      f <- eo_metric_boot_refit(object,cls,i)
      basis <- eo_metric_boot_basis(f,cls)
      audit$rank[b] <- ncol(basis$z)
      if (!identical(rownames(basis$z),rownames(f$x))) stop("Refit score order changed.")
      aa <- if (cls=="EO_nmds") seq_len(ncol(ref$z)) else axes
      xx <- scale(ref$z[i,aa,drop=FALSE],scale=FALSE)
      yy <- scale(basis$z[,aa[aa<=ncol(basis$z)],drop=FALSE],scale=FALSE)
      g <- eo_axis_geometry(xx,yy)
      audit$max_angle_deg[b] <- g$max_angle_deg
      audit$matched_rank_reference[b] <- g$rank_reference
      audit$matched_rank_replicate[b] <- g$rank_replicate
      a <- eo_metric_boot_align(ref,basis,i,axes,min_cor,gap,cls=="EO_nmds")
      align[[b]] <- a; audit$procrustes_similarity[b] <- a$similarity
      if (!a$ok) stop(a$reason)
      if (metric %in% c("cos2","centroid_directional_share") && ncol(basis$z)!=ncol(ref$z))
        stop("Full denominator basis rank changed.")
      if (cls=="EO_nmds") f$site_scores <- a$rotated
      t <- eo_metric_boot_table(f,what,axes,lang)
      k <- eo_metric_boot_keys(t)
      if (!setequal(key$key,k$key)) stop("Entity/axis or contrast identity changed.")
      v <- t[[metric]][match(key$key,k$key)]
      if (cls!="EO_nmds" && metric %in% c("coordinate","centered_centroid","correlation",
          "lc_correlation","wa_correlation","partial_lc_correlation","partial_wa_correlation"))
        v <- v*a$sign[match(key$axis_index,axes)]
      v[!is.finite(v) | !is.finite(table[[metric]])] <- NA_real_
      if (!any(is.finite(v))) stop("No valid metric estimates.")
      v
    },warning=function(w) {warn <<- c(warn,conditionMessage(w)); invokeRestart("muffleWarning")}),
    error=function(e) e)
    warnings[[b]] <- warn
    if (inherits(ans,"error")) {audit$reason[b] <- conditionMessage(ans); next}
    val[b,] <- ans
    audit$status[b] <- if (all(is.finite(ans[is.finite(table[[metric]])]))) "complete" else "partial"
    for (g in unique(key$axis_index)) {
      j <- which(key$axis_index==g & is.finite(table[[metric]]))
      # A missing competitor invalidates the rank, not just that species.
      if (length(j) && all(is.finite(ans[j]))) {
        v <- if (absolute) abs(ans[j]) else ans[j]
        included[b,j] <- as.numeric(rank(-v,ties.method="min")<=top_n)
      }
    }
  }
  summary <- eo_metric_boot_summary(table[[metric]],key,val,included,conf,min_valid,min_count)
  caution <- c(tr("Percentile intervals and Top N frequencies are conditional on valid draws; failed draws are not replaced. No simultaneous coverage or significance test.",
                  "Intervalos percentis e frequ\u00eancias Top N s\u00e3o condicionados aos sorteios v\u00e1lidos; falhas n\u00e3o s\u00e3o substitu\u00eddas. Sem cobertura simult\u00e2nea ou teste de signific\u00e2ncia."),
    tr("The design is a user declaration, not proof of independent sampling units. Pairs bootstrap is not a randomization test or a fixed-design residual bootstrap.",
       "O delineamento \u00e9 declarado pelo usu\u00e1rio, n\u00e3o comprova unidades independentes. Bootstrap de pares n\u00e3o \u00e9 teste de randomiza\u00e7\u00e3o nem bootstrap residual de delineamento fixo."),
    tr("Spectral axes are matched by sign at fixed rank; near ties or ambiguous correspondence are rejected. NMDS uses full orthogonal Procrustes without dilation; orientation is reference-dependent.",
       "Eixos espectrais s\u00e3o alinhados por sinal em posto fixo; quase empates ou correspond\u00eancias amb\u00edguas s\u00e3o rejeitados. NMDS usa Procrustes ortogonal completo sem dilata\u00e7\u00e3o; orienta\u00e7\u00e3o depende da refer\u00eancia."),
    tr("Rare species, lost factor levels, changed basis rank and failed fits may limit conditional coverage. Inspect the draw audit and effective counts.",
       "Esp\u00e9cies raras, perda de n\u00edveis, altera\u00e7\u00e3o do posto da base e falhas podem limitar a cobertura condicional. Examine a auditoria e as contagens efetivas."))
  if (B<200L) caution <- c(caution,tr("Few bootstrap draws for tail quantiles; increase B for final intervals.","Poucos sorteios para quantis de cauda; aumente B para intervalos finais."))
  if (scheme$n_units<10L) caution <- c(caution,tr("Few independent sampling units; interval calibration may be poor.","Poucas unidades amostrais independentes; a calibra\u00e7\u00e3o dos intervalos pode ser inadequada."))
  structure(list(summary=summary,reference=table,draw_values=val,top_inclusion=included,
    indices=draws,audit=audit,alignment=align,warnings=warnings,design=design,scheme=scheme$type,
    B=B,B.used=sum(audit$status!="failed"),B.failed=sum(audit$status=="failed"),
    method=cls,what=what,metric=metric,axes=axes,conf=conf,top_n=top_n,absolute=absolute,
    min_valid=min_valid,min_count=min_count,min_cor=min_cor,gap=gap,seed=seed,lang=lang,
    cautions=caution,call=match.call()),class="EO_metric_bootstrap")
}

# A declared sampling contract, not a permutation plan. Repeated rows are
# never resampled independently within their own experimental unit.
eo_metric_boot_design <- function(design,ids) {
  if (!is.list(design)) stop("Supply an explicit EO_design_audit declaration.",call.=FALSE)
  d <- design$identity
  if (!is.data.frame(d) || !identical(as.character(d$site_id),ids) ||
      length(d$unit_id)!=length(ids) || anyNA(d$unit_id) || any(!nzchar(d$unit_id)) ||
      length(d$block)!=length(ids) || length(design$design)!=1L || is.na(design$design) || !is.null(design$coordinates))
    stop("An aligned nonspatial EO_design_audit declaration is required.",call.=FALSE)
  unit <- as.character(d$unit_id); block <- as.character(d$block)
  if (identical(design$design,"independent") && !anyDuplicated(unit) && all(is.na(block)) && is.null(design$time))
    return(list(type="iid",n_units=length(ids)))
  if (identical(design$design,"blocked") && !anyDuplicated(unit) && !anyNA(block) && is.null(design$time)) {
    groups <- split(seq_along(ids),block)
    if (any(lengths(groups)<2L)) stop("Each fixed block needs at least two sampling units.",call.=FALSE)
    return(list(type="within_fixed_block",groups=groups,n_units=length(ids)))
  }
  if (design$design %in% c("clustered","repeated") && all(is.na(block))) {
    groups <- split(seq_along(ids),unit)
    if (length(groups)<3L) stop("At least three independent clusters are required.",call.=FALSE)
    return(list(type="whole_cluster",groups=groups,n_units=length(groups)))
  }
  stop("Unsupported or inconsistent design; use a design-specific bootstrap.",call.=FALSE)
}
eo_metric_boot_draw <- function(s,n) {
  if (s$type=="iid") return(sample.int(n,n,replace=TRUE))
  if (s$type=="within_fixed_block") return(unlist(lapply(s$groups,function(j) j[sample.int(length(j),length(j),replace=TRUE)]),use.names=FALSE))
  unlist(s$groups[sample.int(length(s$groups),length(s$groups),replace=TRUE)],use.names=FALSE)
}

# Restrict replay to settings that can be reproduced from the stored object.
# No evaluation of the original call or unknown dots in a bootstrap draw.
eo_metric_boot_contract <- function(object,cls) {
  permitted <- switch(cls,EO_ca="x",EO_pcoa=c("d","distance","correction"),
    EO_nmds=c("d","k","nstarts","seed","distance"),
    EO_rda=c("x","formula","data","transform","permutations","seed"),
    EO_cca=c("x","formula","data","permutations","seed"),
    EO_dbrda=c("d","formula","data","distance","correction","permutations","seed"))
  if (is.null(object$call) || any(!names(as.list(object$call)[-1L]) %in% permitted))
    stop("Unsupported custom fit settings; refit with standard arguments.",call.=FALSE)
  if (cls=="EO_nmds" && (!isTRUE(object$stress_screen_comparable) || !isTRUE(object$converged)))
    stop("NMDS requires a comparable, repeated best reference solution.",call.=FALSE)
  if (cls %in% c("EO_pcoa","EO_nmds","EO_dbrda")) {
    method <- if (cls=="EO_dbrda") object$distance else object$distance_method
    if (is.null(method)) stop("Stored community distance method required.",call.=FALSE)
  }
  if (cls %in% c("EO_rda","EO_cca","EO_dbrda")) {
    # Limit formulas to numeric/factor columns, additive or interaction
    # terms and simple Condition(column). Data-dependent basis functions,
    # offsets and external variables are not silently reconstructed.
    terms <- eo_rhs_terms(object$formula)
    simple <- function(t) all(strsplit(t,":",fixed=TRUE)[[1L]] %in% names(object$data))
    ok <- vapply(terms,function(t) if (startsWith(t,"Condition(") && endsWith(t,")"))
      substring(t,11L,nchar(t)-1L) %in% names(object$data) else simple(t),logical(1))
    if (!length(terms) || !all(ok) || is.null(object$fit) ||
        !identical(rownames(object$data),rownames(object$x))) stop("Unsupported formula or unaligned stored predictors.",call.=FALSE)
    vars <- all.vars(object$formula)
    if (any(!vapply(object$data[vars],function(v) is.numeric(v) || is.factor(v),logical(1))))
      stop("Predictors must be numeric or explicitly coded factors.",call.=FALSE)
  }
  invisible(TRUE)
}

eo_metric_boot_refit <- function(object,cls,i) {
  x <- object$x[i,,drop=FALSE]; rownames(x) <- paste0("Draw",seq_len(nrow(x)))
  if (cls=="EO_ca") return(EO_ca(x))
  if (cls=="EO_pcoa") return(EO_pcoa(x,correction=object$correction,distance=object$distance_method))
  if (cls=="EO_nmds") {
    f <- vegan::metaMDS(x,k=object$k,distance=object$distance_method,trymax=object$nstarts,
                        autotransform=FALSE,trace=0)
    if (!isTRUE(f$converged>0) || !is.finite(f$stress)) stop("NMDS best solution was not repeated.")
    object$x <- x; object$site_scores <- f$points; return(object)
  }
  d <- object$data[i,,drop=FALSE]; rownames(d) <- rownames(x)
  vars <- all.vars(object$formula)
  for (nm in vars) if (is.factor(d[[nm]]) && any(table(d[[nm]])==0)) stop("Factor level absent in draw.")
  eo_check_no_empty(x)
  y <- if (cls=="EO_rda") switch(object$transform,hellinger=vegan::decostand(x,"hellinger"),
                                  chord=vegan::decostand(x,"normalize"),none=x) else if (cls=="EO_cca") x else
    vegan::vegdist(x,method=object$distance)
  fml <- eo_build_formula(eo_rhs_terms(object$formula),response=".EO_Y")
  environment(fml) <- environment(); .EO_Y <- y
  fit <- switch(cls,EO_rda=vegan::rda(fml,data=d),EO_cca=vegan::cca(fml,data=d),
    EO_dbrda=vegan::dbrda(fml,data=d,add=switch(object$correction,none=FALSE,lingoes="lingoes",cailliez="cailliez"),sqrt.dist=isTRUE(object$sqrt_distance)))
  if (!identical(fit$CCA$qrank,object$fit$CCA$qrank) || !identical(fit$pCCA$rank,object$fit$pCCA$rank))
    stop("Constraint or conditioning rank changed.")
  eo_metric_boot_check_design_matrix(object$fit,fit,i)
  object$x <- x; object$data <- d; object$fit <- fit
  object$eigenvalues_constrained <- fit$CCA$eig; object$eigenvalues_unconstrained <- fit$CA$eig
  object$row_weights <- fit$rowsum; object$col_weights <- fit$colsum
  object$terms_table <- object$constrained_diagnostics <- NULL
  object$adj_r_squared <- NA_real_
  object
}

# Compare recovered columns modulo centering. Contrast options or aliased
# columns must not silently change the estimand between fits.
eo_metric_boot_check_design_matrix <- function(ref,fit,i) {
  matrices <- function(f) {
    m <- stats::model.matrix(f)
    if (is.matrix(m)) list(Constraints=m) else m
  }
  a <- matrices(ref); b <- matrices(fit)
  if (!identical(names(a),names(b))) stop("Design matrix components changed.")
  center <- function(z) sweep(z,2,colMeans(z),`-`)
  for (nm in names(a)) {
    A <- as.matrix(a[[nm]])[i,,drop=FALSE]; B <- as.matrix(b[[nm]])
    if (!identical(dim(A),dim(B)) || !identical(colnames(A),colnames(B)) ||
        any(!is.finite(A)) || any(!is.finite(B)) ||
        max(abs(center(A)-center(B)))>1e-7*max(1,abs(center(A)),abs(center(B))))
      stop("Reconstructed design columns or contrast coding changed.")
  }
  invisible(TRUE)
}

eo_metric_boot_basis <- function(object,cls) {
  if (cls=="EO_nmds") {
    z <- as.matrix(object$site_scores); eig <- NULL
  } else {
    t <- EO_contributions(object,"sites")
    ids <- t$id[t$axis_index==1L]; labs <- unique(t$axis)
    z <- matrix(t$coordinate,nrow=length(ids),dimnames=list(ids,labs))
    eig <- t$axis_inertia[match(labs,t$axis)]
  }
  if (!is.numeric(z) || !ncol(z) || any(!is.finite(z)) || is.null(rownames(z))) stop("Invalid alignment basis.")
  list(z=z,eig=eig)
}

eo_metric_boot_gap <- function(eig,axes) vapply(axes,function(k) {
  j <- intersect(c(k-1L,k+1L),seq_along(eig))
  if (!length(j)) Inf else min(abs(eig[k]-eig[j])/pmax(abs(eig[k]),abs(eig[j])))
},numeric(1))

eo_metric_boot_align <- function(ref,rep,i,axes,min_cor,gap,nmds=FALSE) {
  fail <- function(reason,similarity=NA_real_) list(ok=FALSE,reason=reason,similarity=similarity)
  if (max(axes)>ncol(rep$z)) return(fail("Selected axis missing."))
  center <- function(z) sweep(z,2,colMeans(z),`-`)
  x <- center(ref$z[i,,drop=FALSE]); y <- center(rep$z)
  if (nmds && ncol(x)!=ncol(y)) return(fail("NMDS dimension changed."))
  a <- if(nmds) seq_len(ncol(x)) else axes
  X <- x[,a,drop=FALSE]; Y <- y[,a,drop=FALSE]
  if (qr(X)$rank<length(a) || qr(Y)$rank<length(a)) return(fail("Matched rows do not span selected axes."))
  s <- svd(crossprod(Y,X)); R <- s$u %*% t(s$v)
  sim <- min(1,sum(s$d)/sqrt(sum(X^2)*sum(Y^2)))
  if (!is.finite(sim) || sim<min_cor) return(fail("Low Procrustes similarity.",sim))
  if (nmds) {
    if (sum(s$d > max(s$d)*1e-8) < length(a)) return(fail("NMDS rotation not uniquely identified.",sim))
    z <- Y %*% R
    dimnames(z) <- list(rownames(rep$z),colnames(ref$z))
    return(list(ok=TRUE,similarity=sim,rotation=R,rotated=z,sign=rep.int(1,length(axes))))
  }
  if (any(eo_metric_boot_gap(rep$eig,axes)<gap)) return(fail("Nearly tied replicate eigenaxes.",sim))
  cor <- suppressWarnings(stats::cor(x,y)); score <- abs(cor)
  score[!is.finite(score)] <- -Inf
  diag_cor <- cor[cbind(axes,axes)]
  for (k in axes) {
    # Reject axis swaps/ambiguity, instead of changing ordered eigenvalues.
    if (!is.finite(cor[k,k]) || abs(cor[k,k])<min_cor ||
        any(score[k,-k,drop=TRUE]>=score[k,k]-1e-8) || any(score[-k,k,drop=TRUE]>=score[k,k]-1e-8))
      return(fail("Ambiguous or weak ordered eigenaxis correspondence.",sim))
  }
  list(ok=TRUE,similarity=sim,sign=sign(diag_cor),axis_cor=diag_cor,rotation_diagnostic=R)
}

eo_metric_boot_table <- function(object,what,axes,lang) {
  switch(what,contributions=EO_contributions(object,"species",axes,lang),
    species_projection=EO_species_projection(object,axes=axes,lang=lang)$axis,
    species_fit=EO_species_projection(object,axes=axes,lang=lang)$species,
    environment_associations=EO_environment_importance(object,axes=axes,lang=lang)$associations)
}
eo_metric_boot_keys <- function(t) {
  id <- if ("id" %in% names(t)) as.character(t$id) else as.character(t$variable)
  axis <- if ("axis" %in% names(t)) as.character(t$axis) else rep("all",nrow(t))
  index <- if ("axis_index" %in% names(t)) t$axis_index else rep(0L,nrow(t))
  key <- paste0(nchar(id),":",id,":",index)
  if (length(id)!=nrow(t) || anyNA(id) || anyDuplicated(key)) stop("Invalid metric identities.")
  data.frame(id=id,axis=axis,axis_index=index,key=key,stringsAsFactors=FALSE)
}
eo_metric_boot_summary <- function(estimate,key,val,included,conf,min_valid,min_count) {
  B <- nrow(val); count <- colSums(is.finite(val)); rank_n <- colSums(is.finite(included))
  eligible <- count>=min_count & count/B>=min_valid
  prob <- c((1-conf)/2,(1+conf)/2)
  ci <- vapply(seq_along(estimate),function(j) if(eligible[j])
    stats::quantile(val[,j],prob,na.rm=TRUE,names=FALSE,type=7) else c(NA_real_,NA_real_),numeric(2))
  freq <- ifelse(rank_n>0,colSums(included,na.rm=TRUE)/rank_n,NA_real_)
  data.frame(key[,c("id","axis","axis_index")],estimate=estimate,lower=ci[1,],upper=ci[2,],
    B_valid=count,B_attempted=B,valid_fraction=count/B,interval_available=eligible,
    top_frequency=freq,rank_valid=rank_n,rank_fraction=rank_n/B,
    rank_threshold_met=rank_n>=min_count & rank_n/B>=min_valid,stringsAsFactors=FALSE)
}

#' Plot bootstrap estimates and percentile intervals
#' @param object EO_metric_bootstrap result.
#' @param top_n Optional positive cutoff per axis using the stored signed or magnitude ranking rule.
#' @param lang Language of labels, en or pt.
#' @return ggplot with original reference estimates and available intervals.
#' @examples
#' data(dune, package="vegan")
#' f <- EO_ca(dune)
#' b <- EO_metric_bootstrap(f,"contributions","cos2",1,
#'   EO_design_audit(rownames(dune)), B=9, seed=1)
#' EO_metric_bootstrap_plot(b,top_n=5)
#' @export
EO_metric_bootstrap_plot <- function(object,top_n=NULL,lang=c("en","pt")) {
  lang <- match.arg(lang); tr <- function(en,pt) if(lang=="pt") pt else en
  if (!inherits(object,"EO_metric_bootstrap")) stop("EO_metric_bootstrap result required.",call.=FALSE)
  d <- object$summary; d <- d[is.finite(d$estimate),,drop=FALSE]
  score <- if (isTRUE(object$absolute)) abs(d$estimate) else d$estimate
  if (!is.null(top_n)) {
    if (!is.numeric(top_n) || length(top_n)!=1L || !is.finite(top_n) || top_n<1 || top_n!=floor(top_n)) stop("Invalid top_n.")
    keep <- unlist(lapply(split(seq_len(nrow(d)),d$axis_index),function(i) i[rank(-score[i],ties.method="min")<=top_n]),use.names=FALSE)
    d <- d[keep,,drop=FALSE]; score <- score[keep]
  }
  if (!nrow(d)) stop("No finite reference values.")
  d$label <- paste0(d$id," (",d$B_valid,"/",d$B_attempted,")")
  d$panel <- d$axis
  d$display <- factor(paste0(d$axis_index,":",d$id),levels=unique(paste0(d$axis_index,":",d$id))[order(score)])
  labels <- stats::setNames(d$label,as.character(d$display))
  p <- ggplot2::ggplot(d,ggplot2::aes(x=.data$display,y=.data$estimate))+
    ggplot2::geom_errorbar(data=d[d$interval_available,,drop=FALSE],ggplot2::aes(ymin=.data$lower,ymax=.data$upper),width=.18,colour="#0072B2")+
    ggplot2::geom_point(colour="#0072B2",size=2)+ggplot2::coord_flip()+
    ggplot2::facet_wrap(~panel,scales="free_x")+ggplot2::scale_x_discrete(labels=labels)+
    ggplot2::labs(x=tr("Entity (valid / attempted)","Entidade (v\u00e1lidos / tentativas)"),y=object$metric,
      title=tr("Bootstrap estimates and percentile intervals","Estimativas e intervalos percentis bootstrap"),
      caption=tr("Missing interval means insufficient valid draws. Intervals are conditional, not simultaneous.","Intervalo ausente indica sorteios v\u00e1lidos insuficientes. Intervalos condicionais, n\u00e3o simult\u00e2neos."))+
    EO_plot_theme()+ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(tr(".",",")))
  attr(p,"eo_metric_data") <- d
  attr(p,"eo_alt_text") <- tr("Reference points and available bootstrap percentile intervals by entity and axis. Labels show valid and attempted draws.","Pontos de refer\u00eancia e intervalos percentis bootstrap dispon\u00edveis por entidade e eixo. R\u00f3tulos mostram sorteios v\u00e1lidos e tentativas.")
  p
}
