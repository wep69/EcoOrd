# Joint geometry from pre-rotation diagnostics; no new sampling.
EO_subspace_stability <- function(object, min_similarity=.9, max_angle=20,
    min_count=99L, min_valid=.8, level=.95) {
  scalar <- function(x,lo,hi) is.numeric(x)&&length(x)==1L&&is.finite(x)&&x>=lo&&x<=hi
  if (!inherits(object,"EO_bootstrap") || identical(object$context,"null"))
    stop("Supply a non-null EO_bootstrap result.",call.=FALSE)
  B <- object$B
  if (!scalar(B,1,Inf)||B!=floor(B)||!scalar(min_similarity,0,1)||!scalar(max_angle,0,90)||
      !scalar(min_count,1,Inf)||min_count!=floor(min_count)||!scalar(min_valid,0,1)||
      !scalar(level,0,1)||level==0||level==1) stop("Invalid stability controls.",call.=FALSE)
  a <- object$audit; g <- object$subspace_diagnostics; cs <- object$ci_scores
  needed <- c("draw","full_selected_rank","rank_reference","rank_replicate","max_angle_deg","projection_distance","similarity")
  if (!is.data.frame(a)||!all(c("draw","status","converged","successful_replica") %in% names(a))||
      !identical(as.numeric(a$draw),as.numeric(seq_len(B)))||!is.data.frame(g)||
      !all(needed %in% names(g))||anyNA(g$draw)||anyDuplicated(g$draw)||!all(g$draw %in% a$draw)||
      !is.data.frame(cs)||!"axis" %in% names(cs)) stop("Missing or inconsistent 07B draw audit.",call.=FALSE)
  axes <- unique(cs$axis); if (!length(axes)||anyNA(axes)) stop("Missing selected axes.",call.=FALSE)
  d <- a[,c("draw","status","converged","successful_replica"),drop=FALSE]
  i <- match(d$draw,g$draw)
  for (k in setdiff(needed,"draw")) d[[k]] <- g[[k]][i]
  # Partial ordered-axis masking does not invalidate pre-rotation geometry.
  accepted <- !is.na(d$successful_replica) & d$status %in% c("valid","partial") &
    (is.na(d$converged)|d$converged)
  rank_ok <- accepted & !is.na(d$full_selected_rank)
  full <- rank_ok & d$full_selected_rank %in% TRUE
  valid <- full & is.finite(d$similarity)&is.finite(d$max_angle_deg)&is.finite(d$projection_distance)
  d$accepted <- accepted; d$geometry_valid <- valid
  d$joint_pass <- rep(NA,B)
  # Known rank loss is a failure, not a missing angle and not a zero angle.
  d$joint_pass[rank_ok & !full] <- FALSE
  d$joint_pass[valid] <- d$similarity[valid]>=min_similarity & d$max_angle_deg[valid]<=max_angle
  enough <- function(n) n>=min_count && n/B>=min_valid
  summary <- do.call(rbind,lapply(c("similarity","max_angle_deg","projection_distance"),function(k) {
    v <- d[[k]][valid]; n <- length(v)
    q <- if(enough(n)) stats::quantile(v,c((1-level)/2,.5,(1+level)/2),names=FALSE) else rep(NA_real_,3)
    data.frame(metric=k,B_attempted=B,n_valid=n,valid_fraction=n/B,lower=q[1],median=q[2],upper=q[3],threshold_met=enough(n))
  }))
  freq <- function(x,k) {
    n <- sum(!is.na(x)); yes <- sum(x %in% TRUE); p <- if(n) yes/n else NA_real_
    data.frame(metric=k,B_attempted=B,n_evaluable=n,n_pass=yes,n_unknown=B-n,
      conditional_frequency=p,attempted_support=yes/B,mcse=if(n) sqrt(p*(1-p)/n) else NA_real_,threshold_met=enough(n))
  }
  r <- rep(NA,B); r[rank_ok] <- full[rank_ok]
  frequencies <- rbind(freq(r,"full_rank"),freq(d$joint_pass,"joint_geometry"))
  structure(list(summary=summary,frequencies=frequencies,draws=d,axes=axes,
    settings=list(min_similarity=min_similarity,max_angle=max_angle,min_count=min_count,min_valid=min_valid,level=level),
    cautions=c("Quantiles describe accepted full-rank matched-row geometry, not population confidence intervals.",
      "Conditional frequency uses evaluable attempts; attempted support counts unknown attempts as not supporting the criterion, not as observed failures.",
      "Partial aligned scores may retain valid pre-rotation geometry. Nonconverged and failed refits are excluded. Thresholds are descriptive.")),class="EO_subspace_stability")
}

# All-pairs sensitivity across explicitly fitted configurations, not refits.
EO_sensitivity_batch <- function(objects, axes=1:2, lang=c("en","pt")) {
  lang <- match.arg(lang)
  if (!is.list(objects)||length(objects)<2L||is.null(names(objects))||anyNA(names(objects))||
      any(!nzchar(names(objects)))||anyDuplicated(names(objects))) stop("Supply at least two uniquely named fitted objects.",call.=FALSE)
  if (!is.numeric(axes)||length(axes)<2L||any(!is.finite(axes))||any(axes<1|axes!=floor(axes))||anyDuplicated(axes))
    stop("Invalid common axes.",call.=FALSE)
  pairs <- utils::combn(seq_along(objects),2L); out <- vector("list",ncol(pairs))
  details <- vector("list",ncol(pairs)); nm <- names(objects)
  for (i in seq_len(ncol(pairs))) {
    j <- pairs[,i]; x <- objects[[j[1]]]; y <- objects[[j[2]]]
    row <- data.frame(reference=nm[j[1]],alternative=nm[j[2]],reference_method=class(x)[1],alternative_method=class(y)[1],
      n_matched=NA_integer_,similarity=NA_real_,max_angle_deg=NA_real_,projection_distance=NA_real_,status="failed",reason="",stringsAsFactors=FALSE)
    z <- tryCatch({
      s <- EO_sensitivity_compare(x,stats::setNames(list(y),nm[j[2]]),axes=axes,allow_subset=FALSE,lang=lang)
      # Use the standardized matched coordinates, before any scaling differences
      # matter; orthogonal alignment preserves column spaces and singular values.
      m <- s$aligned[[1]]
      g <- eo_axis_geometry(m$reference,m$alternative)
      if(!g$full_selected_rank) stop("Numerically rank-deficient configuration.")
      list(sensitivity=s,geometry=g)
    },error=function(e)e)
    if(inherits(z,"error")) row$reason <- conditionMessage(z) else {
      row$n_matched <- z$sensitivity$summary$n_matched
      row$similarity <- z$geometry$similarity; row$max_angle_deg <- z$geometry$max_angle_deg
      row$projection_distance <- z$geometry$projection_distance; row$status <- "ok"
      details[[i]] <- z
    }
    out[[i]] <- row
  }
  names(details) <- paste0("pair",seq_along(details))
  tab <- do.call(rbind,out); tab$pair <- names(details)
  meta <- function(o,k) {
    v <- o[[k]]
    if(k=="distance_method" && is.null(v)) {
      v <- if(is.character(o$distance)) o$distance else attr(o$distance,"method")
    }
    if(is.character(v)&&length(v)==1L) v else NA_character_
  }
  for(k in c("distance_method","transform","correction_applied")) {
    vals <- vapply(objects,meta,character(1),k=k)
    tab[[paste0("reference_",k)]] <- unname(vals[tab$reference])
    tab[[paste0("alternative_",k)]] <- unname(vals[tab$alternative])
  }
  structure(list(summary=tab,details=details,axes=axes,lang=lang,
    cautions=c("Only identical site sets and common axis positions are compared. NMDS requires its complete configuration.",
      "Methods, distances and transformations are supplied as fitted objects. Inspect pair provenance; no refit, test or automatic method selection.")),class="EO_sensitivity_batch")
}

# Separate geometric stability, spectral identification, and existing 3D screen.
EO_third_axis_stability <- function(reference, object, min_support=.8,
    min_similarity=.9, max_angle=20, min_count=99L, min_valid=.8) {
  if(!is.numeric(min_support)||length(min_support)!=1L||!is.finite(min_support)||min_support<=0||min_support>1)
    stop("min_support must be in (0,1].",call.=FALSE)
  s <- EO_subspace_stability(object,min_similarity,max_angle,min_count,min_valid)
  if(!identical(as.integer(s$axes),1:3)) stop("Bootstrap axes must be 1:3 in order.",call.=FALSE)
  if(!identical(object$method,paste0("bootstrap (",object$context,") of ",class(reference)[1])))
    stop("Reference method differs from bootstrap.",call.=FALSE)
  x <- eo_boot_ref_scores(reference)
  if(inherits(reference,"EO_nmds") && ncol(x)!=3L) stop("NMDS requires the complete three-dimensional fit.",call.=FALSE)
  if(ncol(x)<3L) stop("Reference has fewer than three stored axes.",call.=FALSE)
  ids <- rownames(x); if(is.null(ids)) ids <- paste0("Site",seq_len(nrow(x)))
  cs <- object$ci_scores
  j <- match(cs$site,ids)
  if(nrow(cs)!=3L*nrow(x)||anyNA(j)||anyDuplicated(cs[,c("site","axis")])||
      !isTRUE(all.equal(as.numeric(cs$estimate),as.numeric(x[cbind(j,cs$axis)]),tolerance=1e-8)))
    stop("Reference scores do not match stored bootstrap estimates.",call.=FALSE)
  spectral <- inherits(reference,c("EO_pcoa","EO_ca","EO_rda","EO_cca"))
  # Match stored eigenvalue reference where spectral identification is available.
  if(spectral) {
    ev <- eo_boot_ref_eigenvalues(reference); ce <- object$ci_eigenvalues
    if(length(ev)<3L||any(!is.finite(ev))||any(ev[1:3]<=0)||!identical(as.integer(ce$axis),1:3)||
       !isTRUE(all.equal(as.numeric(ce$estimate),ev[1:3],tolerance=1e-8)))
      stop("Reference eigenvalues do not match stored bootstrap estimates.",call.=FALSE)
  }
  criterion <- tryCatch(eo_justify_3d(reference,1:3),error=function(e)list(justified=FALSE,criterion=conditionMessage(e)))
  B <- nrow(s$draws); joint <- s$draws$joint_pass; identified <- rep(NA,B)
  if(spectral) {
    a <- object$axis_correspondence
    if(!is.data.frame(a)||!all(c("draw","axis","ordered_eligible") %in% names(a))) stop("Missing axis audit.",call.=FALSE)
    a <- a[a$axis==3L,,drop=FALSE]
    if(anyNA(a$draw)||anyDuplicated(a$draw)||!all(a$draw %in% seq_len(B))) stop("Invalid third-axis audit.",call.=FALSE)
    identified <- a$ordered_eligible[match(seq_len(B),a$draw)]
    identified[!s$draws$accepted] <- NA
  }
  supported <- joint
  if(spectral) supported <- joint & identified
  n <- sum(!is.na(supported)); pass <- sum(supported %in% TRUE)
  enough <- n>=min_count&&n/B>=min_valid
  geometry_supported <- s$frequencies$attempted_support[s$frequencies$metric=="joint_geometry"]>=min_support &&
    s$frequencies$threshold_met[s$frequencies$metric=="joint_geometry"]
  decision <- data.frame(method=class(reference)[1],method_screen=isTRUE(criterion$justified),
    spectral_axis_applicable=spectral,geometry_supported=geometry_supported,B_attempted=B,n_evaluable=n,n_pass=pass,
    n_axis_identified=sum(identified %in% TRUE),n_axis_evaluable=sum(!is.na(identified)),
    conditional_frequency=if(n) pass/n else NA_real_,attempted_support=pass/B,
    threshold_met=enough,min_support=min_support,
    supported_3d=isTRUE(criterion$justified)&&enough&&pass/B>=min_support)
  structure(list(decision=decision,criterion=criterion,geometry=s,
    draws=data.frame(draw=seq_len(B),geometry_pass=joint,axis3_identified=identified,joint_support=supported),
    cautions=c("3D support is a descriptive screen, not a population test or proof that dimension three is necessary.",
      "Non-spectral methods are assessed only as configurations, never as identified individual axes.",
      "Matching stored scores and eigenvalues is not a proof of identical source data or fit settings. Check provenance and resampling design.")),class="EO_third_axis_stability")
}

EO_stability_plot <- function(object, lang=c("en","pt"), decimal_mark=c(".",",")) {
  lang <- match.arg(lang); decimal_mark <- match.arg(decimal_mark)
  tr <- function(en,pt) if(lang=="pt") pt else en
  if(inherits(object,"EO_third_axis_stability")) object <- object$geometry
  if(inherits(object,"EO_subspace_stability")) {
    d <- object$draws; d$similarity[!d$geometry_valid] <- NA_real_; d$max_angle_deg[!d$geometry_valid] <- NA_real_
    cap <- paste(tr("Valid full-rank attempts:","Tentativas v\u00e1lidas de posto completo:"),sum(d$geometry_valid),"/",nrow(d),tr("; descriptive thresholds.","; limiares descritivos."))
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$max_angle_deg,.data$similarity))+
      ggplot2::geom_point(colour="#0072B2",alpha=.65,na.rm=TRUE)+
      ggplot2::geom_vline(xintercept=object$settings$max_angle,linetype=2)+
      ggplot2::geom_hline(yintercept=object$settings$min_similarity,linetype=2)
  } else if(inherits(object,"EO_sensitivity_batch")) {
    d <- object$summary
    cap <- paste(tr("Successful comparisons:","Compara\u00e7\u00f5es bem-sucedidas:"),sum(d$status=="ok"),"/",nrow(d),tr("; identical site sets required.","; mesmos s\u00edtios exigidos."))
    p <- ggplot2::ggplot(d,ggplot2::aes(.data$max_angle_deg,.data$similarity))+
      ggplot2::geom_point(colour="#0072B2",na.rm=TRUE)+ggplot2::geom_text(ggplot2::aes(label=.data$pair),vjust=-.5,check_overlap=TRUE,na.rm=TRUE)
  } else stop("Unsupported stability result.",call.=FALSE)
  p <- p+EO_plot_theme()+ggplot2::labs(x=tr("Maximum principal angle (degrees)","\u00c2ngulo principal m\u00e1ximo (graus)"),
      y=tr("Symmetric Procrustes similarity","Similaridade Procrustes sim\u00e9trica"),caption=cap,alt=cap)+
      ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark),limits=c(0,90))+
      ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark),limits=c(0,1))
  attr(p,"eo_alt_text") <- cap; attr(p,"eo_diagnostic_data") <- list(plot_data=d,caption=cap)
  p
}

eo_report_stability_html <- function(z,label,lang,max_rows,digits,width,height,dpi) {
  tr <- function(en,pt) if(lang=="pt") pt else en
  tab <- function(x,cap) eo_report_table_html(x,cap,max_rows,digits,lang)
  h <- paste0("<h3>",eo_report_escape(label),"</h3><p>",eo_report_escape(paste(z$cautions,collapse=" ")),"</p>")
  if(inherits(z,"EO_third_axis_stability")) {
    h <- paste0(h,tab(z$decision,tr("Third dimension screen","Crit\u00e9rio para terceira dimens\u00e3o")),
      "<p>",eo_report_escape(z$criterion$criterion),"</p>")
    z <- z$geometry
  }
  if(inherits(z,"EO_subspace_stability")) {
    h <- paste0(h,tab(as.data.frame(z$settings),tr("Thresholds","Limiares")),
      tab(z$summary,tr("Conditional geometry","Geometria condicional")),tab(z$frequencies,tr("Support and denominators","Suporte e denominadores")))
  } else h <- paste0(h,tab(z$summary,tr("Pair comparisons","Compara\u00e7\u00f5es entre pares")))
  fig <- tryCatch(eo_report_plot_png(EO_stability_plot(z,lang,if(lang=="pt") "," else "."),width,height,dpi),error=function(e)list(error=conditionMessage(e)))
  if(!is.null(fig$error)) return(paste0(h,"<p>",eo_report_escape(fig$error),"</p>"))
  paste0(h,'<img src="',fig$uri,'" alt="',eo_report_escape(fig$alt),'"/>')
}
