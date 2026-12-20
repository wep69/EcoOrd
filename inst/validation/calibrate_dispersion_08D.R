# Prospective Euclidean dispersion calibration; no production API changes.
eo08d_generate <- function(allocation, shift, ratio) {
  sizes <- switch(allocation, balanced=c(18L,18L), small_high=c(24L,12L), large_high=c(12L,24L), stop('Unknown allocation'))
  stopifnot(shift %in% c(0,1), ratio %in% c(1,2))
  g <- factor(rep(c('A','B'),sizes)); n <- length(g)
  z <- matrix(stats::rnorm(n*3L),n,3L)
  z[g=='B',] <- ratio*z[g=='B',,drop=FALSE]
  z[g=='B',1] <- z[g=='B',1]+shift
  rownames(z) <- paste0('S',seq_len(n)); names(g) <- rownames(z)
  list(z=z,g=g,d=stats::dist(z),allocation=allocation,shift=shift,ratio=ratio)
}

eo08d_F <- function(z,g) {
  z <- as.matrix(z); centered <- sweep(z,2,colMeans(z),'-')
  idx <- split(seq_len(nrow(z)),g)
  ssb <- sum(vapply(idx,function(i) length(i)*sum(colMeans(centered[i,,drop=FALSE])^2),numeric(1)))
  ssw <- sum(vapply(idx,function(i) sum(sweep(z[i,,drop=FALSE],2,colMeans(z[i,,drop=FALSE]),'-')^2),numeric(1)))
  (ssb/(length(idx)-1L))/(ssw/(nrow(z)-length(idx)))
}

eo08d_centroid <- function(z,g,bias) {
  v <- numeric(nrow(z))
  for(i in split(seq_len(nrow(z)),g)) {
    v[i] <- sqrt(rowSums(sweep(z[i,,drop=FALSE],2,colMeans(z[i,,drop=FALSE]),'-')^2))
    if(bias) v[i] <- v[i]*sqrt(length(i)/(length(i)-1))
  }
  v
}

eo08d_reference <- function(z,g,indices,distances=NULL) {
  if(is.null(distances)) {
    obs <- eo08d_F(z,g); null <- apply(indices,1,function(i) eo08d_F(z[i,,drop=FALSE],g))
  } else {
    obs <- eo08d_F(distances,g)
    residual <- distances-stats::ave(distances,g)
    null <- apply(indices,1,function(i) eo08d_F(residual[i],g))
  }
  stopifnot(is.finite(obs),all(is.finite(null)))
  list(F=obs,null=null,p=(1+sum(null>=obs-sqrt(.Machine$double.eps)))/(1+length(null)))
}

eo08d_one <- function(s,p,type,bias,alpha,plan_error='') {
  d <- data.frame(type=type,bias_adjust=bias,permanova_F=NA_real_,permanova_p=NA_real_,permdisp_F=NA_real_,permdisp_p=NA_real_,
    ref_location_F=NA_real_,ref_location_p=NA_real_,ref_dispersion_F=NA_real_,ref_dispersion_p=NA_real_,
    centroid_distance_error=NA_real_,null_max_error=NA_real_,mean_A=NA_real_,mean_B=NA_real_,
    n_generated=NA_integer_,n_location=NA_integer_,n_dispersion=NA_integer_,location_ok=FALSE,dispersion_ok=FALSE,
    location_reject=NA,dispersion_reject=NA,reason='',warnings='',stringsAsFactors=FALSE)
  if(is.null(p)) {d$reason <- plan_error; return(d)}
  d$n_generated <- p$n_generated; warns <- character()
  out <- tryCatch(withCallingHandlers({
    fit <- EcoOrd::EO_permanova_diagnostic(s$d,s$g,type=type,bias.adjust=bias,permutations=p)
    disp <- fit$dispersion
    d$permanova_F <- as.numeric(fit$statistic); d$permanova_p <- fit$p_value
    d$permdisp_F <- as.numeric(disp$statistic); d$permdisp_p <- disp$p_value
    d$n_location <- fit$nperm; d$n_dispersion <- disp$nperm
    stopifnot(identical(as.character(disp$sites$site_id),rownames(s$z)))
    v <- disp$sites$dispersion; stopifnot(length(v)==nrow(s$z),all(is.finite(v)),all(v>=0))
    d$mean_A <- mean(v[s$g=='A']); d$mean_B <- mean(v[s$g=='B'])
    loc <- eo08d_reference(s$z,s$g,p$indices)
    ref <- eo08d_reference(s$z,s$g,p$indices,v)
    d$ref_location_F <- loc$F; d$ref_location_p <- loc$p
    d$ref_dispersion_F <- ref$F; d$ref_dispersion_p <- ref$p
    if(type=='centroid') d$centroid_distance_error <- max(abs(v-eo08d_centroid(s$z,s$g,bias)))
    if(length(disp$perm)==length(ref$null)&&all(is.finite(disp$perm))) d$null_max_error <- max(abs(disp$perm-ref$null))
    eq <- function(x,y) isTRUE(all.equal(as.numeric(x),as.numeric(y),tolerance=1e-7))
    valid_count <- function(x) length(x)==1L && !is.na(x) && x==p$n_generated
    # Keep unverified counts unresolved rather than treating them as non-rejections.
    d$location_ok <- eq(d$permanova_F,loc$F)&&eq(d$permanova_p,loc$p)&&valid_count(d$n_location)
    d$dispersion_ok <- eq(d$permdisp_F,ref$F)&&eq(d$permdisp_p,ref$p)&&valid_count(d$n_dispersion)&&
      eq(disp$perm,ref$null)&&(type!='centroid'||isTRUE(d$centroid_distance_error<1e-7))
    if(d$location_ok) d$location_reject <- d$permanova_p<=alpha
    if(d$dispersion_ok) d$dispersion_reject <- d$permdisp_p<=alpha
    if(!d$location_ok||!d$dispersion_ok) d$reason <- 'Reference or count mismatch (inspect endpoint fields).'
    d
  },warning=function(w) {warns <<- c(warns,conditionMessage(w)); invokeRestart('muffleWarning')}),
  error=function(e) {d$reason <- conditionMessage(e); d})
  out$warnings <- paste(unique(warns),collapse=' | '); out
}

eo08d_summary <- function(raw,alpha) {
  keys <- c('allocation','shift','ratio','type','bias_adjust')
  groups <- split(seq_len(nrow(raw)),do.call(interaction,c(raw[keys],list(drop=TRUE))))
  endpoint <- function(a,field,target) {
    v <- a[[field]]; M <- length(v); n <- sum(!is.na(v)); r <- sum(v,na.rm=TRUE)
    rate <- if(n) r/n else NA_real_; ci <- if(n) stats::binom.test(r,n)$conf.int else c(NA_real_,NA_real_)
    cbind(a[1,keys],data.frame(endpoint=field,target=target,alpha=alpha,attempts=M,valid=n,unresolved=M-n,rejections=r,
      conditional_rate=rate,mcse=if(n) sqrt(rate*(1-rate)/n) else NA_real_,ci_lower=ci[1],ci_upper=ci[2],
      all_attempt_lower=r/M,all_attempt_upper=(r+M-n)/M))
  }
  marg <- do.call(rbind,lapply(groups,function(i) {
    a <- raw[i,]; sh <- a$shift[1]; ra <- a$ratio[1]
    rbind(endpoint(a,'location_reject',if(ra!=1) 'heterogeneous_dispersion_rejection' else if(sh==0) 'type_I' else 'power'),
          endpoint(a,'dispersion_reject',if(ra==1) 'type_I' else 'power'))
  }))
  joint <- do.call(rbind,lapply(groups,function(i) {
    a <- raw[i,]; v <- a$location_reject; w <- a$dispersion_reject; ok <- !is.na(v)&!is.na(w)
    n <- sum(ok); M <- nrow(a)
    cbind(a[1,keys],data.frame(attempts=M,complete=n,unresolved=M-n,neither=sum(!v[ok]&!w[ok]),
      permanova_only=sum(v[ok]&!w[ok]),permdisp_only=sum(!v[ok]&w[ok]),both=sum(v[ok]&w[ok])))
  }))
  list(marginal=marg,joint=joint)
}

eo08d_run <- function(output,M=400L,B=499L,seed=20261217L,alpha=.05) {
  stopifnot(length(M)==1L,is.finite(M),M==floor(M),M>=1,M<=100000,
    length(B)==1L,is.finite(B),B==floor(B),B>=19,B<=100000,
    length(seed)==1L,is.finite(seed),seed==floor(seed),seed>=1,seed<=.Machine$integer.max,
    length(alpha)==1L,is.finite(alpha),alpha>0,alpha<1,1/(B+1)<=alpha)
  if(file.exists(output)) stop('Output must be a new path.')
  dir.create(output,recursive=TRUE); if(!dir.exists(output)) stop('Cannot create output.')
  set.seed(seed); seeds <- matrix(sample.int(.Machine$integer.max,24L*M,replace=TRUE),ncol=2)
  versions <- vapply(c('EcoOrd','vegan','permute'),function(pkg) as.character(utils::packageVersion(pkg)),character(1))
  writeLines(c(capture.output(sessionInfo()),paste(names(versions),versions),paste('M',M,'B',B,'seed',seed,'alpha',alpha)),file.path(output,'session.txt'))
  rows <- vector('list',48L*M); j <- 0L; k <- 0L
  for(allocation in c('balanced','small_high','large_high')) for(shift in c(0,1)) for(ratio in c(1,2)) for(r in seq_len(M)) {
    j <- j+1L; set.seed(seeds[j,1]); s <- eo08d_generate(allocation,shift,ratio); err <- ''
    p <- tryCatch(EcoOrd::EO_permutation_plan(EcoOrd::EO_design_audit(rownames(s$z)),B,seed=seeds[j,2]),error=function(e) {err <<- conditionMessage(e); NULL})
    for(type in c('centroid','median')) for(bias in c(FALSE,TRUE)) {
      d <- eo08d_one(s,p,type,bias,alpha,err)
      d$allocation <- allocation; d$shift <- shift; d$ratio <- ratio; d$outer <- r; d$data_seed <- seeds[j,1]; d$plan_seed <- seeds[j,2]; d$B_requested <- B
      k <- k+1L; rows[[k]] <- d
      f <- file.path(output,'attempts.csv'); first <- !file.exists(f)
      utils::write.table(d,f,sep=',',row.names=FALSE,col.names=first,append=!first,na='NA',qmethod='double')
    }
  }
  tab <- eo08d_summary(do.call(rbind,rows),alpha)
  stopifnot(k==48L*M,nrow(tab$marginal)==96L,nrow(tab$joint)==48L,all(tab$marginal$attempts==M),all(tab$joint$complete+tab$joint$unresolved==M),
    all(rowSums(tab$joint[c('neither','permanova_only','permdisp_only','both')])==tab$joint$complete))
  utils::write.csv(tab$marginal,file.path(output,'marginal.csv'),row.names=FALSE)
  utils::write.csv(tab$joint,file.path(output,'joint.csv'),row.names=FALSE); invisible(tab)
}

if(sys.nframe()==0L) {
  args <- commandArgs(trailingOnly=TRUE)
  if(length(args)<1L||length(args)>5L) stop('Usage: Rscript calibrate_dispersion_08D.R OUTPUT [M] [B] [SEED] [ALPHA]')
  defaults <- c(400,499,20261217,.05)
  if(length(args)>1L) defaults[seq_len(length(args)-1L)] <- as.numeric(args[-1L])
  print(eo08d_run(args[1],defaults[1],defaults[2],defaults[3],defaults[4]))
}
