# Prospective calibration of ordered population covariance eigenvalues.
# Standalone local validation, not an exported API or a release gate by itself.
eo08a_generate <- function(n_units, group_size, lambda, rho, sigma=.55) {
  stopifnot(length(lambda)==3L, all(is.finite(lambda)), all(lambda>0),
            n_units>=3L, group_size>=1L, rho>=0, rho<1, sigma>0)
  n <- n_units*group_size
  unit <- rep(seq_len(n_units), each=group_size)
  u <- matrix(stats::rnorm(n_units*3L),n_units,3L)
  e <- matrix(stats::rnorm(n*3L),n,3L)
  z <- sqrt(rho)*u[unit,,drop=FALSE]+sqrt(1-rho)*e
  x <- sweep(exp(sigma*z-sigma^2/2),2,sqrt(lambda/expm1(sigma^2)),`*`)
  dimnames(x) <- list(paste0('S',seq_len(n)),paste0('V',1:3))
  list(x=x,unit=unit,truth=sort(lambda,decreasing=TRUE))
}

eo08a_one <- function(sim, B, level, seed, scheme, min_valid=.8) {
  x <- sim$x; n <- nrow(x); truth <- sim$truth
  methods <- c('percentile','basic','normal')
  result <- expand.grid(axis=seq_along(truth),interval=methods,stringsAsFactors=FALSE)
  result$truth <- truth[result$axis]
  result$estimate <- result$lower <- result$upper <- NA_real_
  result$n_used <- NA_integer_; result$B <- B; result$status <- 'failed'
  result$covered <- NA; result$reason <- ''; result$warnings <- ''
  result$refits_accepted <- NA_integer_; result$refits_partial <- NA_integer_; result$refit_reasons <- ''
  warns <- character()
  result <- tryCatch(withCallingHandlers({
    fit <- EcoOrd::EO_pcoa(d=x,distance='euclidean',correction='none')
    est <- fit$eigenvalues[1:3]/(n-1)
    # Independent identity: Euclidean PCoA Gram eigenvalues / (n-1)
    # equal covariance eigenvalues. Do not silently calibrate a different target.
    direct <- eigen(stats::cov(x),symmetric=TRUE,only.values=TRUE)$values
    if (!isTRUE(all.equal(unname(est),unname(direct),tolerance=1e-7)))
      stop('Euclidean PCoA covariance identity failed.')
    result$estimate <- est[result$axis]
    design <- if(scheme=='cluster') EcoOrd::EO_design_audit(rownames(x),sim$unit,design='clustered') else
      EcoOrd::EO_design_audit(rownames(x),design='independent')
    bt <- EcoOrd::EO_bootstrap(fit,B=B,axes=1:3,type='percentile',level=level,seed=seed,design=design)
    result$refits_accepted <- bt$B.used
    result$refits_partial <- sum(bt$audit$status=='partial')
    counts <- table(bt$audit$reason[bt$audit$status=='failed'])
    result$refit_reasons <- paste(paste(names(counts),as.integer(counts),sep=': '),collapse=' | ')
    warns <- c(warns,unlist(bt$draw_warnings,use.names=FALSE))
    # Retain the attempted denominator, including partial and failed refits.
    idx <- bt$audit$successful_replica
    used <- which(!is.na(idx))
    if(nrow(bt$audit)!=B || !identical(sort(as.integer(idx[used])),seq_len(bt$B.used)))
      stop('Bootstrap attempt mapping invalid.')
    if(any(lengths(bt$draw_indices)!=n)) stop('Unexpected variable sample size.')
    draws <- matrix(NA_real_,B,3L)
    draws[used,] <- bt$boot_eigenvalues[idx[used],,drop=FALSE]/(n-1)
    for(m in methods) {
      tab <- EcoOrd::EO_bootstrap_interval(est,draws,type=m,level=level,
        min_count=20L,min_valid=min_valid)$summary
      j <- which(result$interval==m)
      result[j,c('lower','upper','n_used','status')] <- tab[,c('lower','upper','n_used','status')]
      ok <- j[tab$status=='ok']
      result$covered[ok] <- result$lower[ok]<=result$truth[ok] & result$truth[ok]<=result$upper[ok]
      result$reason[j] <- ifelse(tab$status=='ok','',tab$status)
    }
    result
  }, warning=function(w) {
    warns <<- c(warns,conditionMessage(w)); invokeRestart('muffleWarning')
  }), error=function(e) {
    # Failed outer attempt remains in the output for every interval and axis.
    result$status <- 'failed'; result$reason <- conditionMessage(e)
    result$lower <- result$upper <- NA_real_; result$covered <- NA
    result$n_used <- if(inherits(e,"EO_bootstrap_failure")) 0L else NA_integer_
    if(inherits(e,'EO_bootstrap_failure')) {
      result$refits_accepted <- 0L; result$refits_partial <- 0L
      counts <- table(e$audit$reason)
      result$refit_reasons <- paste(paste(names(counts),as.integer(counts),sep=': '),collapse=' | ')
      warns <<- c(warns,unlist(e$warnings,use.names=FALSE))
    }
    result
  })
  result$warnings <- paste(unique(warns),collapse=' | ')
  result$width <- result$upper-result$lower
  result
}

eo08a_summary <- function(raw, level=.95) {
  groups <- split(raw,interaction(raw$scenario,raw$scheme,raw$axis,raw$interval,drop=TRUE))
  do.call(rbind,lapply(groups,function(d) {
    n <- nrow(d); v <- sum(!is.na(d$covered)); k <- sum(d$covered %in% TRUE)
    p <- if(v) k/v else NA_real_
    ci <- if(v) stats::binom.test(k,v,conf.level=.95)$conf.int else c(NA_real_,NA_real_)
    data.frame(scenario=d$scenario[1],scheme=d$scheme[1],axis=d$axis[1],interval=d$interval[1],
      target=d$truth[1],nominal=level,attempts=n,evaluable=v,covered=k,unresolved=n-v,
      coverage_conditional=p,coverage_mcse=if(v) sqrt(p*(1-p)/v) else NA_real_,
      coverage_mc_lower=ci[1],coverage_mc_upper=ci[2],
      coverage_attempt_lower=k/n,coverage_attempt_upper=(k+n-v)/n,
      mean_width=if(v) mean(d$width[!is.na(d$covered)]) else NA_real_,
      mean_inner_valid=if(any(!is.na(d$n_used))) mean(d$n_used/d$B,na.rm=TRUE) else NA_real_,
      inner_validity_known=sum(!is.na(d$n_used)),stringsAsFactors=FALSE)
  }))
}

eo08a_run <- function(output, M=400L, B=499L, seed=20261215L, level=.95) {
  if(!is.numeric(M)||length(M)!=1L||!is.finite(M)||M<1||M!=floor(M)||
     !is.numeric(B)||length(B)!=1L||!is.finite(B)||B<20||B!=floor(B)||
     !is.numeric(seed)||length(seed)!=1L||!is.finite(seed)||seed!=floor(seed)||seed<1||seed>.Machine$integer.max||
     !is.numeric(level)||length(level)!=1L||!is.finite(level)||level<=0||level>=1)
    stop('Invalid simulation controls.')
  if(file.exists(output)||dir.exists(output)) stop('Output must be a new directory.')
  if(!dir.create(output,recursive=TRUE)) stop('Cannot create output directory.')
  on.exit(writeLines(capture.output(sessionInfo()),file.path(output,'session-info.txt')),add=TRUE)
  writeLines(c(paste('EcoOrd',utils::packageVersion('EcoOrd')),paste('M',M),paste('B',B),paste('seed',seed),paste('level',level),
    'Outer simulations independent; paired scenarios share datasets within replicate.',
    'Descriptive coverage; no automatic scientific acceptance.'),file.path(output,'settings.txt'))
  scenarios <- list(iid_separated=list(n_units=48L,group_size=1L,lambda=c(4,2,1),rho=0),
    iid_tied=list(n_units=48L,group_size=1L,lambda=c(4,4,1),rho=0),
    clustered_separated=list(n_units=12L,group_size=4L,lambda=c(4,2,1),rho=.65))
  set.seed(seed)
  seeds <- matrix(sample.int(.Machine$integer.max,2L*length(scenarios)*M,useHash=TRUE),ncol=2L)
  rows <- list(); i <- 0L
  for(s in names(scenarios)) for(r in seq_len(M)) {
    i <- i+1L; set.seed(seeds[i,1L]); sim <- do.call(eo08a_generate,scenarios[[s]])
    schemes <- if(s=='clustered_separated') c('cluster','row_iid_negative_control') else 'iid'
    for(scheme in schemes) {
      d <- eo08a_one(sim,B,level,seeds[i,2L],scheme)
      d$scenario <- s; d$scheme <- scheme; d$outer <- r
      d$data_seed <- seeds[i,1L]; d$bootstrap_seed <- seeds[i,2L]
      rows[[length(rows)+1L]] <- d
      # Preserve completed attempts even if a later simulation is interrupted.
      f <- file.path(output,'attempts.csv'); first <- !file.exists(f)
      utils::write.table(d,f,sep=',',row.names=FALSE,col.names=first,append=!first,na='NA',qmethod='double')
    }
  }
  raw <- do.call(rbind,rows); tab <- eo08a_summary(raw,level)
  stopifnot(nrow(raw)==M*4L*9L,nrow(tab)==36L,all(tab$attempts==M),
            all(tab$covered+tab$unresolved<=M))
  utils::write.csv(tab,file.path(output,'summary.csv'),row.names=FALSE)
  invisible(tab)
}

if(sys.nframe()==0L) {
  args <- commandArgs(trailingOnly=TRUE)
  if(length(args)<1L||length(args)>5L) stop('Usage: Rscript calibrate_pcoa_08A.R OUTPUT [M] [B] [SEED] [LEVEL]')
  defaults <- c(400,499,20261215,.95)
  if(length(args)>1L) defaults[seq_len(length(args)-1L)] <- as.numeric(args[-1L])
  print(eo08a_run(args[1],defaults[1],defaults[2],defaults[3],defaults[4]))
}
