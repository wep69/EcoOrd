#' Stability of stored species and environmental metrics
#' @param object Result of EO_metric_bootstrap, including all attempted draws.
#' @param top_n Positive integer cutoff; exact ties are included.
#' @param type Interval method, using EO_bootstrap_interval.
#' @param family Pointwise or Bonferroni across all finite reference estimates.
#' @param zero_tol Nonnegative threshold in metric units for sign and vector norm.
#' @return List of metric intervals, entity rankings, axis concordance, signs,
#'   directions, raw derived draws, settings and cautions.
#' @details No refit. Ranks require every finite-reference competitor per axis.
#'   Rank quantiles and concordance quantiles describe conditional bootstrap
#'   distributions, not confidence intervals for population ranks. Spearman and
#'   Kendall correlations require two nonconstant rankings. Top N uses competition
#'   ranks; ties can increase membership beyond N. Sign probabilities use all
#'   finite aligned draws, including near-zero draws in a separate category.
#'   Angles compare signed metric profiles over all selected axes, not necessarily
#'   biplot arrows. No angles for a single axis, unsigned metrics or zero norms.
#'   No automatic BCa; limits are not clipped. Monte Carlo errors for frequencies
#'   condition on accepted draws. Nonfinite reference rows remain visible.
#' @examples
#' data(dune, package="vegan")
#' f <- EO_ca(dune)
#' b <- EO_metric_bootstrap(f,"contributions","cos2",1,
#'   EO_design_audit(rownames(dune)),B=9,min_count=2,seed=1)
#' EO_metric_stability(b)$ranking
#' @export
EO_metric_stability <- function(object, top_n=object$top_n,
    type=c("percentile","basic","normal"), family=c("pointwise","bonferroni"),
    zero_tol=0) {
  type <- match.arg(type); family <- match.arg(family)
  if (!inherits(object,"EO_metric_bootstrap")) stop("Supply an EO_metric_bootstrap result.",call.=FALSE)
  if (!is.numeric(top_n) || length(top_n)!=1L || !is.finite(top_n) || top_n<1 || top_n!=floor(top_n) ||
      !is.numeric(zero_tol) || length(zero_tol)!=1L || !is.finite(zero_tol) || zero_tol<0)
    stop("Invalid rank cutoff or zero tolerance.",call.=FALSE)
  key <- eo_metric_boot_keys(object$reference)
  est <- object$reference[[object$metric]]; v <- object$draw_values; B <- object$B
  if (!is.numeric(est) || !is.matrix(v) || !is.numeric(v) || nrow(v)!=B || ncol(v)!=length(est) ||
      !identical(colnames(v),key$key) || nrow(key)!=length(est) || !any(is.finite(est)))
    stop("Stored reference and attempted draws do not match.",call.=FALSE)
  eligible <- is.finite(est); v[!is.finite(v)] <- NA_real_; v[,!eligible] <- NA_real_
  met <- EO_bootstrap_interval(stats::setNames(est[eligible],key$key[eligible]),v[,eligible,drop=FALSE],
    type=type,level=object$conf,family=family,min_count=object$min_count,min_valid=object$min_valid)
  idx <- match(key$key,met$summary$statistic)
  marginal <- met$summary[idx,setdiff(names(met$summary),"statistic"),drop=FALSE]
  rownames(marginal) <- NULL
  intervals <- cbind(key,marginal)
  intervals$estimate <- est; intervals$B <- B
  intervals$n_used[!eligible] <- 0L; intervals$n_failed[!eligible] <- B
  intervals$valid_fraction[!eligible] <- 0; intervals$status[!eligible] <- "nonfinite_reference"
  rownames(intervals) <- NULL
  enough <- function(n) n>=object$min_count && n/B>=object$min_valid
  dist <- function(x) {
    x <- x[is.finite(x)]; n <- length(x)
    q <- if(enough(n)) stats::quantile(x,c((1-object$conf)/2,.5,(1+object$conf)/2),names=FALSE) else rep(NA_real_,3)
    c(n=n,fraction=n/B,lower=q[1],median=q[2],upper=q[3])
  }
  freq <- function(x) {
    x <- x[!is.na(x)]; n <- length(x); p <- if(n) mean(x) else NA_real_
    c(n=n,fraction=n/B,probability=p,mcse=if(n) sqrt(p*(1-p)/n) else NA_real_,threshold_met=as.numeric(enough(n)))
  }
  d_template <- c(n=0,fraction=0,lower=0,median=0,upper=0)
  f_template <- c(n=0,fraction=0,probability=0,mcse=0,threshold_met=0)
  s_template <- c(f_template,negative=0,near_zero=0,positive=0)
  rank_draw <- matrix(NA_real_,B,ncol(v),dimnames=dimnames(v)); ref_rank <- rep(NA_real_,length(est))
  groups <- unique(key$axis_index); corr <- vector("list",length(groups)); axis_rows <- vector("list",length(groups))
  rankval <- function(x) if(isTRUE(object$absolute)) abs(x) else x
  for(g in seq_along(groups)) {
    j <- which(key$axis_index==groups[g] & eligible); r <- rankval(est[j])
    ref_rank[j] <- rank(-r,ties.method="min")
    cc <- matrix(NA_real_,B,2L,dimnames=list(NULL,c("spearman","kendall")))
    if(length(j)) for(b in seq_len(B)) {
      z <- rankval(v[b,j]); if(!all(is.finite(z))) next
      rank_draw[b,j] <- rank(-z,ties.method="min")
      if(length(unique(r))>1L && length(unique(z))>1L) {
        cc[b,1] <- stats::cor(r,z,method="spearman")
        cc[b,2] <- stats::cor(r,z,method="kendall")
      }
    }
    corr[[g]] <- cc
    axis_rows[[g]] <- data.frame(axis_index=groups[g],n_competitors=length(j),
      method=colnames(cc),t(vapply(seq_len(ncol(cc)),function(k) dist(cc[,k]),d_template)),row.names=NULL)
  }
  names(corr) <- as.character(groups)
  ranking <- cbind(key,reference_rank=ref_rank,
    as.data.frame(t(vapply(seq_along(est),function(j) dist(rank_draw[,j]),d_template))))
  top <- as.data.frame(t(vapply(seq_along(est),function(j) freq(rank_draw[,j]<=top_n),f_template)))
  names(top) <- paste0("top_",names(top)); ranking <- cbind(ranking,top)
  signed <- object$metric %in% c("coordinate","centered_centroid","correlation","lc_correlation",
    "wa_correlation","partial_lc_correlation","partial_wa_correlation")
  signs <- directions <- angle_draws <- NULL
  if(signed) {
    signclass <- function(x) ifelse(x>zero_tol,1L,ifelse(x< -zero_tol,-1L,0L))
    s <- signclass(v); sr <- signclass(est); sr[!eligible] <- NA_integer_
    signs <- cbind(key,reference_sign=sr,as.data.frame(t(vapply(seq_along(est),function(j) {
      z <- s[,j]; f <- freq(z==sr[j]); if(is.na(sr[j])) f <- freq(rep(NA,B))
      c(f,negative=freq(z== -1L)[[3L]],near_zero=freq(z==0L)[[3L]],positive=freq(z==1L)[[3L]])
    },s_template))))
    if(length(object$axes)>=2L) {
      ids <- unique(key$id); angle_draws <- matrix(NA_real_,B,length(ids),dimnames=list(NULL,ids))
      unit <- function(x) {
        if(!all(is.finite(x))) return(NULL)
        m <- max(abs(x)); if(m==0) return(NULL)
        u <- x/m; d <- sqrt(sum(u^2)); if(m<=zero_tol/d) return(NULL)
        u/d
      }
      for(k in seq_along(ids)) {
        j <- which(key$id==ids[k]); if(!setequal(key$axis_index[j],object$axes)) next
        u <- unit(est[j]); if(is.null(u)) next
        for(b in seq_len(B)) {
          w <- unit(v[b,j]); if(!is.null(w)) angle_draws[b,k] <- 2*atan2(sqrt(sum((u-w)^2)),sqrt(sum((u+w)^2)))*180/pi
        }
      }
      directions <- data.frame(id=ids,t(vapply(seq_along(ids),function(k) dist(angle_draws[,k]),d_template)),row.names=NULL)
    }
  }
  list(intervals=intervals,quantile_mc=met$quantile_mc,ranking=ranking,
    concordance=do.call(rbind,axis_rows),signs=signs,directions=directions,
    rank_draws=rank_draw,concordance_draws=corr,angle_draws=angle_draws,
    settings=list(metric=object$metric,what=object$what,B=B,top_n=top_n,absolute=object$absolute,
      conf=object$conf,type=type,family=family,family_size=sum(eligible),zero_tol=zero_tol,
      min_count=object$min_count,min_valid=object$min_valid),
    cautions=c(object$cautions,met$cautions,"Ranks require complete finite-reference competitors; ties may exceed Top N.",
      "Rank, concordance and angle quantiles are descriptive conditional distributions, not confidence intervals.",
      "Sign agreement includes zero-to-zero; direction angles describe metric profiles, not necessarily biplot arrows."))
}
