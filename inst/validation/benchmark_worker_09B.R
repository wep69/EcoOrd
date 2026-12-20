# One fresh R process per benchmark attempt. No dependencies beyond EcoOrd.
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==7L)
method <- args[1]; n <- as.integer(args[2]); p <- as.integer(args[3])
work <- as.integer(args[4]); seed <- as.integer(args[5]); output <- args[6]
version <- args[7]
stopifnot(n>=12L,p>=4L,work>=0L,seed>0L, !file.exists(output))
suppressPackageStartupMessages(library(EcoOrd))
stopifnot(as.character(utils::packageVersion('EcoOrd'))==version)
options(mc.cores=1L)
set.seed(seed)
# Positive counts, no empty rows or columns; paired inputs across methods.
g <- factor(rep(c('A','B'),length.out=n))
z <- rnorm(n); q <- rnorm(n)
mu <- exp(1 + outer(z, seq(-.4,.4,length.out=p)) +
          outer(as.numeric(g)-1,seq(.3,-.3,length.out=p)))
x <- matrix(stats::rpois(n*p,lambda=as.vector(mu))+1L,n,p)
rownames(x) <- paste0('S',seq_len(n)); colnames(x) <- paste0('T',seq_len(p))
dat <- data.frame(z=z,q=q,g=g,row.names=rownames(x)); names(g) <- rownames(x)
# A bootstrap benchmark excludes initial fit and design construction.
if(method=='bootstrap') {
  base <- EO_pcoa(x,distance='euclidean')
  design <- EO_design_audit(rownames(x),design='independent')
}
# Reset R heap maxima after setup. Max-used MB columns are rounded by R;
# retain Ncells/Vcells counts as well. Not process RSS or native allocation peaks.
pre <- gc(reset=TRUE,full=TRUE)
warn <- character(); err <- ''; fit <- NULL
set.seed(seed+1L)
t0 <- proc.time()
fit <- tryCatch(withCallingHandlers(switch(method,
  distance=vegan::vegdist(x,method='bray'),
  pcoa=EO_pcoa(x,distance='bray',correction='lingoes'),
  ca=EO_ca(x),
  rda=EO_rda(x,~z+q,dat,permutations=work,seed=seed+1L),
  cca=EO_cca(x,~z+q,dat,permutations=work,seed=seed+1L),
  dbrda=EO_dbrda(x,~z+q,dat,distance='bray',correction='lingoes',permutations=work,seed=seed+1L),
  nmds=EO_nmds(x,distance='bray',k=2,nstarts=work,seed=seed+1L,try=min(2L,work),parallel=1),
  permanova=EO_test('permanova',x=x,grouping=g,permutations=work,seed=seed+1L),
  permdisp=EO_permdisp(x,g,type='centroid',add='lingoes',permutations=work,seed=seed+1L),
  bootstrap=EO_bootstrap(base,B=work,axes=1:2,design=design,seed=seed+1L),
  stop('Unknown method')),warning=function(w){warn <<- c(warn,conditionMessage(w)); invokeRestart('muffleWarning')}),
  error=function(e){err <<- conditionMessage(e); NULL})
dt <- proc.time()-t0
post <- gc(full=TRUE)
# Diagnostic only; never interpret speed as scientific success.
cls <- switch(method,distance='dist',permanova='EO_test',permdisp='EO_permdisp',paste0('EO_',method))
quality <- NA_real_; accepted <- NA_integer_; convergence <- NA
valid <- FALSE
if(!is.null(fit)) {
  valid <- inherits(fit,cls)
  if(method=='distance') valid <- valid && length(fit)==n*(n-1)/2 && all(is.finite(fit))
  if(method %in% c('pcoa','ca','rda','cca','dbrda','nmds')) {
    scores <- if(method=='ca') fit$site_scores1 else fit$site_scores
    valid <- valid && is.matrix(scores) && nrow(scores)==n && ncol(scores)>=2 && all(is.finite(scores))
  }
  if(method=='nmds') {
    quality <- fit$stress; convergence <- fit$converged
    valid <- valid && length(quality)==1L && is.finite(quality)
  }
  if(method %in% c('permanova','permdisp')) {
    quality <- fit$p_value; accepted <- fit$nperm
    valid <- valid && length(quality)==1L && is.finite(quality) && quality>0 && quality<=1 &&
      length(accepted)==1L && is.finite(accepted) && accepted>0
  }
  if(method=='bootstrap') {
    accepted <- fit$B.used
    valid <- valid && length(accepted)==1L && is.finite(accepted) && accepted>0 &&
      fit$B==work && fit$B.used+fit$B.failed==work && nrow(fit$audit)==work
  }
  if(method %in% c('rda','cca','dbrda')) {
    quality <- fit$r_squared
    valid <- valid && length(quality)==1L && is.finite(quality)
  }
}
result <- data.frame(method=method,n=n,p=p,work=work,seed=seed,
  status=if(!is.null(fit)&&isTRUE(valid)) 'ok' else 'failed',
  elapsed=unname(dt['elapsed']),cpu=unname(dt['user.self']+dt['sys.self']),
  ncell_base=pre[1,1],vcell_base=pre[2,1],ncell_max=post[1,5],vcell_max=post[2,5],
  heap_max_mib_sum=post[1,6]+post[2,6],
  object_bytes=if(is.null(fit)) NA_real_ else as.numeric(utils::object.size(fit)),
  quality=quality,accepted=accepted,converged=convergence,
  warning_count=length(warn),warnings=paste(warn,collapse=' | '),
  error=if(!is.null(fit)&&!isTRUE(valid)) 'Output diagnostic failed' else err,
  version=as.character(utils::packageVersion('EcoOrd')),stringsAsFactors=FALSE)
utils::write.csv(result,output,row.names=FALSE,na='',fileEncoding='UTF-8')
cat('R session and loaded libraries\n'); print(sessionInfo()); print(.libPaths())
cat('Thread settings\n'); print(Sys.getenv(c('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS','MKL_NUM_THREADS','VECLIB_MAXIMUM_THREADS','BLIS_NUM_THREADS')))
