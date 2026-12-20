#' Calibration diagnostics for stored bootstrap statistics
#'
#' @param estimate Numeric vector of original estimates.
#' @param draws Numeric matrix of attempted draws by statistic, or vector for one statistic. Keep failed draws as NA.
#' @param type Interval method: percentile, basic, normal (bias corrected), or bca.
#' @param level Nominal confidence level.
#' @param family Pointwise or Bonferroni across the entire declared vector.
#' @param jackknife Optional numeric matrix of deletion estimates, in the same column order as draws.
#' @param unit_ids Unique identifiers for all declared independent deletion units, in jackknife row order.
#' @param scheme For BCa, explicitly declare iid or whole_cluster independent sampling units.
#' @param min_count Minimum number of finite draws per statistic.
#' @param min_valid Minimum finite fraction of attempted draws.
#' @param mc_level Confidence level for binomial rank bounds on fixed-probability quantiles.
#' @return List with interval summary, quantile Monte Carlo diagnostics, settings and cautions.
#' @details No refitting, replacement of failed draws, clipping or automatic method selection.
#' Normal intervals use bootstrap bias correction. Quantiles use R type 7.
#' BCa requires complete compatible delete-one-unit estimates, supplied by the caller;
#' the declaration does not validate the sampling design. No BCa for stratified,
#' dependent or weighted deletion units. Quantile rank bounds assume independent
#' simulation draws conditional on acceptance; infinite endpoints indicate unresolved tails.
#' BCa rank bounds condition on the estimated adjusted probabilities and do not
#' include uncertainty of bias correction. Bonferroni targets simultaneous coverage
#' only if the marginal intervals are calibrated. No automatic site-score BCa.
#' @examples
#' EO_bootstrap_interval(2, c(1, 2, 3, 4), type="basic", min_count=2)
#' @export
EO_bootstrap_interval <- function(estimate, draws,
    type=c("percentile","basic","normal","bca"), level=.95,
    family=c("pointwise","bonferroni"), jackknife=NULL, unit_ids=NULL,
    scheme=NULL, min_count=20L, min_valid=.8, mc_level=.95) {
  type <- match.arg(type); family <- match.arg(family)
  prob <- function(x) is.numeric(x) && length(x)==1L && is.finite(x) && x>0 && x<1
  if (!prob(level) || !prob(mc_level) || !is.numeric(min_valid) || length(min_valid)!=1L ||
      !is.finite(min_valid) || min_valid<=0 || min_valid>1 || !is.numeric(min_count) ||
      length(min_count)!=1L || !is.finite(min_count) || min_count<2 || min_count!=floor(min_count))
    stop("Invalid interval controls.",call.=FALSE)
  if (!is.numeric(estimate) || !length(estimate) || !is.null(dim(estimate)) || any(!is.finite(estimate)))
    stop("Supply finite original estimates.",call.=FALSE)
  mat <- function(x) if (is.null(dim(x))) matrix(x,ncol=1L) else x
  draws <- mat(draws); m <- length(estimate)
  if (!is.matrix(draws) || !is.numeric(draws) || ncol(draws)!=m || !nrow(draws))
    stop("Draws must have one column per estimate and one row per attempt.",call.=FALSE)
  ids <- names(estimate)
  if (is.null(ids)) ids <- colnames(draws)
  if (is.null(ids)) ids <- paste0("statistic_",seq_len(m))
  if (anyNA(ids) || any(!nzchar(ids)) || anyDuplicated(ids) ||
      (!is.null(colnames(draws)) && !identical(ids,colnames(draws)))) stop("Statistic names must match in order.",call.=FALSE)
  if (type=="bca") {
    if (is.null(jackknife) || !is.character(unit_ids) || anyNA(unit_ids) || any(!nzchar(unit_ids)) ||
        anyDuplicated(unit_ids) || length(unit_ids)<3L || length(scheme)!=1L ||
        !scheme %in% c("iid","whole_cluster")) stop("BCa requires declared independent deletion units and a compatible complete jackknife.",call.=FALSE)
    jackknife <- mat(jackknife)
    if (!is.matrix(jackknife) || !is.numeric(jackknife) || nrow(jackknife)!=length(unit_ids) || ncol(jackknife)!=m ||
        (!is.null(rownames(jackknife)) && !identical(rownames(jackknife),unit_ids)) ||
        (!is.null(colnames(jackknife)) && !identical(colnames(jackknife),ids))) stop("Jackknife dimensions or identifiers do not match.",call.=FALSE)
  }
  alpha <- (1-level)/(if (family=="bonferroni") m else 1)
  p <- c(alpha/2,1-alpha/2)
  if (any(p<=0 | p>=1)) stop("Requested tail probabilities exceed numerical precision.",call.=FALSE)
  B <- nrow(draws); qs <- vector("list",m)
  rows <- lapply(seq_len(m),function(j) {
    x <- sort(draws[is.finite(draws[,j]),j]); n <- length(x); th <- estimate[j]
    bias <- if(n) mean(x)-th else NA_real_; se <- if(n>=2L) stats::sd(x) else NA_real_
    skew <- if(n>=3L && is.finite(se) && se>0) mean(((x-mean(x))/se)^3) else NA_real_
    r <- data.frame(statistic=ids[j],estimate=unname(th),B=B,n_used=n,n_failed=B-n,
      valid_fraction=n/B,bias=unname(bias),boot_se=se,bias_mcse=se/sqrt(max(n,1)),skewness=skew,
      lower=NA_real_,upper=NA_real_,p_lower=NA_real_,p_upper=NA_real_,z0=NA_real_,acceleration=NA_real_,
      status="insufficient_draws",stringsAsFactors=FALSE)
    if(n<min_count || n/B<min_valid || !is.finite(bias) || !is.finite(se)) return(r)
    pp <- p
    if(type=="bca") {
      jk <- jackknife[,j]
      if(n<99L || any(!is.finite(jk))) {r$status <- "incomplete_jackknife_or_few_draws"; return(r)}
      u <- mean(jk)-jk; scale <- max(abs(u)); less <- mean(x<th)
      if(!is.finite(scale) || scale==0 || less<=0 || less>=1) {r$status <- "degenerate_bca"; return(r)}
      u <- u/scale; a <- sum(u^3)/(6*sum(u^2)^1.5); z0 <- stats::qnorm(less)
      z <- z0+stats::qnorm(p); den <- 1-a*z
      r$z0 <- z0; r$acceleration <- a
      if(any(!is.finite(den) | den<=0)) {r$status <- "bca_pole"; return(r)}
      pp <- stats::pnorm(z0+z/den)
      if(any(!is.finite(pp) | pp<=0 | pp>=1) || pp[1]>=pp[2]) {r$status <- "unresolved_bca_tails"; return(r)}
    }
    if(type=="normal") {
      ci <- th-bias+stats::qnorm(p)*se
    } else {
      q <- stats::quantile(x,pp,names=FALSE,type=7)
      ci <- if(type=="basic") 2*th-rev(q) else q
      qs[[j]] <<- do.call(rbind,lapply(seq_along(pp),function(k) {
        t <- pp[k]; tail <- (1-mc_level)/2
        lo <- stats::qbinom(tail,n,t); hi <- stats::qbinom(1-tail,n,t)+1
        data.frame(statistic=ids[j],quantile=k,probability=t,estimate=q[k],
          probability_mcse=sqrt(t*(1-t)/n),expected_tail_count=n*min(t,1-t),
          rank_lower=lo,rank_upper=hi,mc_lower=if(lo<1) -Inf else x[lo],
          mc_upper=if(hi>n) Inf else x[hi],bounded=lo>=1 && hi<=n)
      }))
      r$p_lower <- pp[1]; r$p_upper <- pp[2]
    }
    if(any(!is.finite(ci))) {r$status <- "nonfinite_interval"; return(r)}
    r$lower <- ci[1]; r$upper <- ci[2]; r$status <- "ok"
    r
  })
  list(summary=do.call(rbind,rows),quantile_mc=do.call(rbind,qs),
    settings=list(type=type,level=level,family=family,marginal_level=1-alpha,mc_level=mc_level,scheme=scheme,unit_ids=unit_ids),
    cautions=c("Conditional on finite accepted draws; design and coverage not certified.",
      "Quantile bounds describe Monte Carlo uncertainty, not sampling confidence limits; basic interval reverses quantile endpoints.",
      "BCa bounds hold adjusted probabilities fixed; jackknife compatibility is declared, not inferred.",
      "Bonferroni requires calibrated marginal intervals; no coverage guarantee under selection or failed refits."))
}
