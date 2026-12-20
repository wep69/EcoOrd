# Prospective randomization-test calibration; no production API changes.
eo08c_generate <- function(scenario, effect) {
  stopifnot(scenario %in% c('independent','blocked','clustered'),
            length(effect)==1L, is.finite(effect), effect>=0, effect<=.05)
  n <- 36L; unit <- seq_len(n); block <- rep(1L,n)
  if(scenario=='blocked') {
    n <- 32L; unit <- seq_len(n); block <- rep(1:8,each=4L)
    g <- unlist(lapply(1:8,function(i) sample(rep(c(-1,1),each=2L))))
  } else if(scenario=='clustered') {
    unit <- rep(1:12,each=3L); g <- sample(rep(c(-1,1),each=6L))[unit]
  } else g <- sample(rep(c(-1,1),each=18L))
  # Bounded, continuous profile noise; constant totals and strictly positive cells.
  noise <- matrix(stats::runif(n*3L,-.03,.03),n,3L)
  if(scenario=='blocked') noise <- noise + matrix(stats::runif(8L*3L,-.06,.06),8,3)[block,]
  if(scenario=='clustered') noise <- noise + matrix(stats::runif(12L*3L,-.06,.06),12,3)[unit,]
  basis <- rbind(c(1,-1,0,0),c(0,0,1,-1),c(1,1,-1,-1))
  x <- .25 + noise %*% basis + outer(effect*g,basis[1,])
  stopifnot(all(x>0),all(abs(rowSums(x)-1)<1e-12))
  dimnames(x) <- list(paste0('S',seq_len(n)),paste0('Sp',1:4))
  list(x=x,data=data.frame(group=factor(g),row.names=rownames(x)),unit=unit,block=block,scenario=scenario)
}

eo08c_plan <- function(s, B, seed, scheme) {
  ids <- rownames(s$x)
  if(scheme=='blocked') {
    a <- EcoOrd::EO_design_audit(ids,design='blocked',block=s$block)
    ctrl <- permute::how(blocks=factor(s$block))
    p <- EcoOrd::EO_permutation_plan(a,B,control=ctrl,seed=seed,rationale='Balanced treatment randomization within blocks.')
  } else if(scheme=='cluster') {
    a <- EcoOrd::EO_design_audit(ids,s$unit,design='clustered')
    ctrl <- permute::how(within=permute::Within(type='none'),plots=permute::Plots(strata=factor(s$unit),type='free'))
    p <- EcoOrd::EO_permutation_plan(a,B,control=ctrl,seed=seed,rationale='Randomized treatment across independent equal-size clusters.')
  } else {
    stopifnot(scheme %in% c('iid','row_negative_control'))
    if(scheme=='iid') stopifnot(s$scenario=='independent')
    if(scheme=='row_negative_control') stopifnot(s$scenario!='independent')
    # Deliberately ignore dependence in this negative control only.
    p <- EcoOrd::EO_permutation_plan(EcoOrd::EO_design_audit(ids),B,seed=seed)
  }
  if(scheme=='blocked') stopifnot(all(apply(p$indices,1,function(i) all(s$block[i]==s$block))))
  if(scheme=='cluster') stopifnot(all(apply(p$indices,1,function(i) {
    # Whole units with the within-unit observation order intact.
    all(vapply(split(i,s$unit),function(j) length(unique(s$unit[j]))==1L && identical(as.integer(j),which(s$unit==s$unit[j[1L]])),logical(1)))
  })))
  stopifnot(all(apply(p$indices,1,function(i) !all(i==seq_along(ids)))))
  p
}

eo08c_stat <- function(z,g) {
  z <- sweep(z,2,colMeans(z),'-'); total <- sum(z^2)
  groups <- split(seq_len(nrow(z)),g)
  between <- sum(vapply(groups,function(i) length(i)*sum(colMeans(z[i,,drop=FALSE])^2),numeric(1)))
  (between/(length(groups)-1L))/((total-between)/(nrow(z)-length(groups)))
}

eo08c_reference <- function(s,p,method) {
  x <- s$x; g <- s$data$group; z <- sqrt(x)
  if(method=='CCA') z <- sweep(x,2,sqrt(colMeans(x)),'/')
  if(method=='ANOSIM') {
    n <- nrow(z); lower <- lower.tri(matrix(0,n,n)); ranks <- rank(as.vector(stats::dist(z)))
    # dist vectors use the lower triangle in column-major order.
    stat <- function(i) {
      # ANOSIM permutes the labels with the supplied index directly.
      h <- g[i]; between <- outer(as.integer(h),as.integer(h),'!=')[lower]
      (mean(ranks[between])-mean(ranks[!between]))/(n*(n-1)/4)
    }
  } else stat <- function(i) eo08c_stat(z[i,,drop=FALSE],g)
  observed <- stat(seq_len(nrow(x))); null <- apply(p$indices,1,stat)
  stopifnot(is.finite(observed),all(is.finite(null)))
  # vegan uses a small floating tolerance when comparing permutation statistics.
  pv <- (1+sum(null >= observed-sqrt(.Machine$double.eps)))/(1+length(null))
  c(statistic=observed,p_value=pv)
}

eo08c_one <- function(s,p,method,seed,alpha,plan_error='') {
  d <- data.frame(method=method,statistic=NA_real_,p_value=NA_real_,reference_stat=NA_real_,reference_p=NA_real_,
    reference_ok=FALSE,rejected=NA,n_generated=NA_integer_,n_unique=NA_integer_,n_reported=NA_integer_,mode=NA_character_,
    mc_se=NA_real_,status='failed',reason='',warnings='',stringsAsFactors=FALSE)
  warns <- character()
  if(is.null(p)) {d$reason <- plan_error; return(d)}
  d$n_generated <- p$n_generated; d$n_unique <- p$n_unique; d$mode <- p$mode
  out <- tryCatch(withCallingHandlers({
    ref <- eo08c_reference(s,p,method); d$reference_stat <- ref[['statistic']]; d$reference_p <- ref[['p_value']]
    x <- s$x; env <- s$data; z <- sqrt(x); dis <- stats::dist(z)
    fit <- switch(method,
      PERMANOVA=EcoOrd::EO_test(test='permanova',x=dis,grouping=env$group,permutations=p,seed=seed),
      ANOSIM=EcoOrd::EO_test(test='anosim',x=dis,grouping=env$group,permutations=p,seed=seed),
      RDA=EcoOrd::EO_rda(x=x,formula=~group,data=env,transform='hellinger',permutations=p,seed=seed),
      CCA=EcoOrd::EO_cca(x=x,formula=~group,data=env,permutations=p,seed=seed),
      dbRDA=EcoOrd::EO_dbrda(d=dis,formula=~group,data=env,distance='euclidean',correction='none',permutations=p,seed=seed),
      stop('Unknown method.'))
    tab <- if(method %in% c('PERMANOVA','ANOSIM')) fit else fit$global_test
    stopifnot(length(tab$p_value)==1L,length(tab$nperm)==1L,length(tab$mc_se)==1L)
    d$statistic <- as.numeric(if(method %in% c('PERMANOVA','ANOSIM')) tab$statistic else tab$F)
    d$p_value <- tab$p_value; d$n_reported <- tab$nperm; d$mc_se <- tab$mc_se
    stopifnot(length(d$statistic)==1L,is.finite(d$p_value),d$p_value>=0,d$p_value<=1,is.finite(d$statistic))
    d$reference_ok <- isTRUE(all.equal(d$statistic,d$reference_stat,tolerance=1e-7)) && abs(d$p_value-d$reference_p)<1e-10
    if(!d$reference_ok) stop('Independent statistic or permutation p-value mismatch.')
    if(!is.na(d$n_reported) && d$n_reported!=p$n_generated) stop('Reported permutation count mismatch.')
    d$rejected <- d$p_value<=alpha; d$status <- 'ok'; d
  },warning=function(w) {warns <<- c(warns,conditionMessage(w)); invokeRestart('muffleWarning')}),
  error=function(e) {d$reason <- conditionMessage(e); d})
  out$warnings <- paste(unique(warns),collapse=' | '); out
}

eo08c_summary <- function(raw,alpha) {
  keys <- c('scenario','scheme','effect','method')
  groups <- split(seq_len(nrow(raw)),do.call(interaction,c(raw[keys],list(drop=TRUE))))
  do.call(rbind,lapply(groups,function(i) {
    a <- raw[i,]; M <- nrow(a); valid <- sum(a$status=='ok'); rejected <- sum(a$rejected,na.rm=TRUE)
    rate <- if(valid) rejected/valid else NA_real_
    ci <- if(valid) stats::binom.test(rejected,valid)$conf.int else c(NA_real_,NA_real_)
    cbind(a[1,keys],data.frame(target=if(a$effect[1]==0) 'type_I' else 'power',alpha=alpha,
      attempts=M,valid=valid,unresolved=M-valid,rejections=rejected,rate_conditional=rate,
      mcse=if(valid) sqrt(rate*(1-rate)/valid) else NA_real_,ci_lower=ci[1],ci_upper=ci[2],
      all_attempt_lower=rejected/M,all_attempt_upper=(rejected+M-valid)/M,
      reference_mismatches=sum(a$reason=='Independent statistic or permutation p-value mismatch.'),
      unverified_counts=sum(is.na(a$n_reported)),warnings=sum(nzchar(a$warnings))))
  }))
}

eo08c_run <- function(output,M=400L,B=499L,seed=20261216L,alpha=.05) {
  stopifnot(length(M)==1L,is.finite(M),M==floor(M),M>=1,M<=100000,
    length(B)==1L,is.finite(B),B==floor(B),B>=19,B<=100000,
    length(seed)==1L,is.finite(seed),seed==floor(seed),seed>=1,seed<=.Machine$integer.max,
    length(alpha)==1L,is.finite(alpha),alpha>0,alpha<1,1/(B+1)<=alpha)
  if(file.exists(output)) stop('Output must be a new path.')
  dir.create(output,recursive=TRUE); if(!dir.exists(output)) stop('Cannot create output.')
  set.seed(seed); scenarios <- c('independent','blocked','clustered'); effects <- c(0,.025,.05)
  methods <- c('PERMANOVA','ANOSIM','RDA','CCA','dbRDA')
  # Preallocate seeds before wrappers reset RNG. Shared plans and data within each cell.
  seeds <- matrix(sample.int(.Machine$integer.max, length(scenarios)*length(effects)*M*3L,replace=TRUE),ncol=3)
  versions <- vapply(c('EcoOrd','vegan','permute'),function(pkg) as.character(utils::packageVersion(pkg)),character(1))
  writeLines(c(capture.output(sessionInfo()),paste(names(versions),versions),paste('M',M,'B',B,'seed',seed,'alpha',alpha)),file.path(output,'session.txt'))
  rows <- vector('list',75L*M); k <- 0L; j <- 0L
  for(scenario in scenarios) for(effect in effects) for(r in seq_len(M)) {
    j <- j+1L; set.seed(seeds[j,1]); s <- eo08c_generate(scenario,effect)
    schemes <- switch(scenario,independent='iid',blocked=c('blocked','row_negative_control'),clustered=c('cluster','row_negative_control'))
    for(scheme in schemes) {
      ps <- seeds[j,if(scheme=='row_negative_control') 3L else 2L]; err <- ''
      p <- tryCatch(eo08c_plan(s,B,ps,scheme),error=function(e) {err <<- conditionMessage(e); NULL})
      for(method in methods) {
        d <- eo08c_one(s,p,method,ps,alpha,err); d$scenario <- scenario; d$scheme <- scheme; d$effect <- effect
        d$outer <- r; d$data_seed <- seeds[j,1]; d$plan_seed <- ps; d$B_requested <- B
        k <- k+1L; rows[[k]] <- d
        f <- file.path(output,'attempts.csv'); first <- !file.exists(f)
        utils::write.table(d,f,sep=',',row.names=FALSE,col.names=first,append=!first,na='NA',qmethod='double')
      }
    }
  }
  raw <- do.call(rbind,rows); tab <- eo08c_summary(raw,alpha)
  stopifnot(nrow(raw)==75L*M,nrow(tab)==75L,all(tab$attempts==M),all(tab$rejections<=tab$valid))
  utils::write.csv(tab,file.path(output,'summary.csv'),row.names=FALSE); invisible(tab)
}

if(sys.nframe()==0L) {
  args <- commandArgs(trailingOnly=TRUE)
  if(length(args)<1L||length(args)>5L) stop('Usage: Rscript calibrate_permutation_08C.R OUTPUT [M] [B] [SEED] [ALPHA]')
  defaults <- c(400,499,20261216,.05)
  if(length(args)>1L) defaults[seq_len(length(args)-1L)] <- as.numeric(args[-1L])
  print(eo08c_run(args[1],defaults[1],defaults[2],defaults[3],defaults[4]))
}
