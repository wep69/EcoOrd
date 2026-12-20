# Prospective calibration of ordered CA, CCA, RDA and Euclidean dbRDA spectra.
# Population reference is a finite distribution, not a fitted reference engine.
eo08b_support <- function() {
  g <- rep(1:3,each=2L); s <- rep(c(-1,1),3L)
  x <- matrix(.25,6L,4L) + outer(c(-.10,.10,0)[g],c(1,-1,0,0)) +
    outer(c(-.035,-.035,.07)[g],c(0,0,1,-1)) + outer(.025*s,c(1,1,-1,-1))
  list(x=x,g=g)
}

# For equal row totals, CA/CCA have uniform site weights. For RDA and
# dbRDA the transformed response is sqrt(profile). divisor is n for
# population enumeration, n-1 for sample variance of fitted responses.
eo08b_spectrum <- function(x,g,method,population=FALSE) {
  n <- nrow(x); x <- x/rowSums(x); g <- as.character(g)
  if(method %in% c('CA','CCA')) {
    mu <- colMeans(x); z <- sweep(sweep(x,2,mu,`-`),2,sqrt(mu),`/`)
    divisor <- n
  } else {
    z <- sqrt(x); z <- sweep(z,2,colMeans(z),`-`)
    divisor <- if(population) n else n-1L
  }
  if(method!='CA') {
    if(length(unique(g))!=3L) stop('A group is absent from the sample.')
    for(k in unique(g)) z[g==k,] <- matrix(colMeans(z[g==k,,drop=FALSE]),sum(g==k),ncol(z),byrow=TRUE)
  }
  unname(eigen(crossprod(z)/divisor,symmetric=TRUE,only.values=TRUE)$values[seq_len(if(method=='CA') 3L else 2L)])
}

eo08b_generate <- function(n_units,group_size) {
  stopifnot(n_units>=3L, group_size>=1L)
  n <- n_units*group_size; unit <- rep(seq_len(n_units),each=group_size)
  g <- sample.int(3L,n_units,replace=TRUE)[unit]
  j <- 2L*g-sample(c(0L,1L),n,replace=TRUE)
  sup <- eo08b_support(); x <- sup$x[j,,drop=FALSE]
  dimnames(x) <- list(paste0('S',seq_len(n)),paste0('Sp',1:4))
  data <- data.frame(group=factor(g,levels=1:3),row.names=rownames(x))
  truth <- setNames(lapply(c('CA','CCA','RDA','dbRDA'),function(m) eo08b_spectrum(sup$x,sup$g,m,TRUE)),c('CA','CCA','RDA','dbRDA'))
  list(x=x,data=data,unit=unit,truth=truth)
}

eo08b_one <- function(sim, method, B, level, seed, scheme, min_valid=.8) {
  x <- sim$x; n <- nrow(x); truth <- sim$truth[[method]]; k <- length(truth)
  methods <- c('percentile','basic','normal')
  result <- expand.grid(axis=seq_along(truth),interval=methods,stringsAsFactors=FALSE)
  result$truth <- truth[result$axis]
  result$estimate <- result$lower <- result$upper <- NA_real_
  result$n_used <- NA_integer_; result$B <- B; result$status <- 'failed'
  result$reference_check <- FALSE
  result$covered <- NA; result$reason <- ''; result$warnings <- ''
  result$refits_accepted <- NA_integer_; result$refits_partial <- NA_integer_; result$refit_reasons <- ''
  warns <- character()
  result <- tryCatch(withCallingHandlers({
    # Restricted permutations for clustered reference fits. These p-values
    # are incidental to wrapper execution, not outcomes of calibration.
    if(method!='CA' && any(table(sim$data$group)==0L)) stop('Missing environmental group.')
    clustered <- anyDuplicated(sim$unit)>0L
    actual_design <- if(clustered) EcoOrd::EO_design_audit(rownames(x),sim$unit,design='clustered') else
      EcoOrd::EO_design_audit(rownames(x),design='independent')
    perm <- if(method!='CA' && clustered) EcoOrd::EO_permutation_plan(actual_design,19L,
      control=permute::how(within=permute::Within(type='none'),plots=permute::Plots(strata=factor(sim$unit),type='free')),
      seed=seed,rationale='Independent exchangeable equal-size clusters; incidental reference fit only.') else 19L
    fit <- switch(method,CA=EcoOrd::EO_ca(x=x),
      CCA=EcoOrd::EO_cca(x=x,formula=~group,data=sim$data,permutations=perm,seed=seed),
      RDA=EcoOrd::EO_rda(x=x,formula=~group,data=sim$data,transform='hellinger',permutations=perm,seed=seed),
      dbRDA=EcoOrd::EO_dbrda(d=sqrt(x),formula=~group,data=sim$data,distance='euclidean',correction='none',permutations=perm,seed=seed))
    # Hellinger distances are < 4; vegan's unadjusted dbRDA uses SS.
    scale_factor <- if(method=='dbRDA') n-1L else 1
    if(method=='dbRDA' && !isTRUE(all.equal(fit$fit$adjust,1))) stop('Unexpected dbRDA distance normalization.')
    est <- if(method=='CA') fit$eigenvalues else fit$eigenvalues_constrained
    direct <- eo08b_spectrum(x,sim$data$group,method)
    if(length(est)<k || any(!is.finite(est[seq_len(k)])) || any(est[seq_len(k)]<=0)) stop('Missing positive reference eigenvalues.')
    est <- unname(est[seq_len(k)])/scale_factor
    if (!isTRUE(all.equal(est,direct,tolerance=1e-7))) stop('Independent sample spectrum identity failed.')
    result$reference_check <- TRUE
    result$estimate <- est[result$axis]
    design <- if(scheme=='cluster') EcoOrd::EO_design_audit(rownames(x),sim$unit,design='clustered') else
      EcoOrd::EO_design_audit(rownames(x),design='independent')
    bt <- EcoOrd::EO_bootstrap(fit,B=B,axes=seq_len(k),type='percentile',level=level,seed=seed,design=design)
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
    if(scheme=='cluster' && !all(vapply(bt$draw_indices,function(i) {
      counts <- tabulate(i,nbins=n)
      all(vapply(split(counts,sim$unit),function(z) length(unique(z))==1L,logical(1)))
    },logical(1)))) stop('Whole-cluster sampling identity failed.')
    draws <- matrix(NA_real_,B,k)
    draws[used,] <- bt$boot_eigenvalues[idx[used],,drop=FALSE]/scale_factor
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
  result$method <- method
  result$width <- result$upper-result$lower
  result
}

eo08b_run <- function(output, M=400L, B=499L, seed=20261216L, level=.95) {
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
  scenarios <- list(iid=list(n_units=48L,group_size=1L),clustered=list(n_units=12L,group_size=4L))
  methods <- c('CA','CCA','RDA','dbRDA')
  helper <- new.env(parent=baseenv())
  sys.source(system.file('validation','calibrate_pcoa_08A.R',package='EcoOrd',mustWork=TRUE),envir=helper)
  set.seed(seed)
  seeds <- matrix(sample.int(.Machine$integer.max,2L*length(scenarios)*M,useHash=TRUE),ncol=2L)
  rows <- list(); i <- 0L
  for(s in names(scenarios)) for(r in seq_len(M)) {
    i <- i+1L; set.seed(seeds[i,1L]); sim <- do.call(eo08b_generate,scenarios[[s]])
    schemes <- if(s=='clustered') c('cluster','row_iid_negative_control') else 'iid'
    for(method in methods) for(scheme in schemes) {
      d <- eo08b_one(sim,method,B,level,seeds[i,2L],scheme)
      d$scenario <- s; d$scheme <- scheme; d$outer <- r
      d$data_seed <- seeds[i,1L]; d$bootstrap_seed <- seeds[i,2L]
      rows[[length(rows)+1L]] <- d
      # Preserve completed attempts even if a later simulation is interrupted.
      f <- file.path(output,'attempts.csv'); first <- !file.exists(f)
      utils::write.table(d,f,sep=',',row.names=FALSE,col.names=first,append=!first,na='NA',qmethod='double')
    }
  }
  raw <- do.call(rbind,rows)
  tab <- do.call(rbind,lapply(methods,function(m) {
    d <- helper$eo08a_summary(raw[raw$method==m,],level); d$method <- m; d
  }))
  stopifnot(nrow(raw)==M*81L,nrow(tab)==81L,all(tab$attempts==M),
            all(tab$covered+tab$unresolved<=M))
  utils::write.csv(tab,file.path(output,'summary.csv'),row.names=FALSE)
  invisible(tab)
}

if(sys.nframe()==0L) {
  args <- commandArgs(trailingOnly=TRUE)
  if(length(args)<1L||length(args)>5L) stop('Usage: Rscript calibrate_constrained_08B.R OUTPUT [M] [B] [SEED] [LEVEL]')
  defaults <- c(400,499,20261216,.95)
  if(length(args)>1L) defaults[seq_len(length(args)-1L)] <- as.numeric(args[-1L])
  print(eo08b_run(args[1],defaults[1],defaults[2],defaults[3],defaults[4]))
}
