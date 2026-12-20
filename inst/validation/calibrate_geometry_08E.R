# Prospective geometry sensitivity study. No production API changes.
eo08e_gram <- function(d) {
  d <- as.matrix(d); n <- nrow(d); J <- diag(n)-matrix(1/n,n,n)
  G <- -J %*% (d^2) %*% J/2; (G+t(G))/2
}
eo08e_geometry <- function(d, mode) {
  stopifnot(mode %in% c('raw','sqrt','lingoes','cailliez'))
  D <- as.matrix(d); n <- nrow(D); G0 <- eo08e_gram(D)
  ev <- eigen(G0,symmetric=TRUE,only.values=TRUE)$values
  tol <- 1e-10*max(abs(ev),.Machine$double.eps); a <- 0
  if(mode=='sqrt') D <- sqrt(D)
  if(mode=='lingoes' && min(ev)< -tol) {
    a <- -min(ev); D <- sqrt(D^2+2*a); diag(D) <- 0
  }
  if(mode=='cailliez' && min(ev)< -tol) {
    # Orthonormal basis of 1-perp; solve quadratic eigenvalue problem
    # B(c)=B(0)-c Q'DQ+c^2 I/2 via a companion matrix.
    Q <- qr.Q(qr(stats::contr.helmert(n))); k <- n-1L
    B <- crossprod(Q,G0%*%Q); A <- -crossprod(Q,D%*%Q)
    roots <- eigen(rbind(cbind(matrix(0,k,k),diag(k)),cbind(-2*B,-2*A)),only.values=TRUE)$values
    real <- Re(roots)[abs(Im(roots))<=1e-7*pmax(1,abs(Re(roots)))]; stopifnot(length(real)>0)
    a <- max(0,real); D <- D+a; diag(D) <- 0
  }
  G <- eo08e_gram(D); e <- eigen(G,symmetric=TRUE); tol <- 1e-8*max(abs(e$values),.Machine$double.eps)
  pos <- e$values>tol; neg <- e$values< -tol
  if(mode %in% c('lingoes','cailliez')) stopifnot(!any(neg))
  V <- sweep(e$vectors[,pos,drop=FALSE],2,sqrt(e$values[pos]),'*')
  list(D=D,G=G,constant=a,positive_gram=tcrossprod(V),negative=sum(neg),
       negative_fraction=sum(abs(e$values[neg]))/sum(abs(e$values)),
       raw_negative=sum(ev< -1e-8*max(abs(ev))),values=e$values,
       distortion=sqrt(sum((D-as.matrix(d))^2)/sum(as.matrix(d)^2)))
}
eo08e_generate <- function(shift,allocation) {
  sizes <- switch(allocation,balanced=c(12L,12L),imbalanced=c(16L,8L),stop('Unknown allocation'))
  g <- factor(rep(c('A','B'),sizes)); n <- length(g)
  p <- c(.35,.25,.15,.10,.08,.05,.02); q <- if(shift) rev(p) else p
  z <- t(vapply(seq_len(n),function(i) as.numeric(stats::rmultinom(1,sample(8:30,1),if(g[i]=='A') p else q)),numeric(7)))
  rownames(z) <- paste0('S',seq_len(n)); names(g) <- rownames(z)
  list(z=z,g=g)
}
eo08e_distance <- function(z,method) {
  if(method=='jaccard') z <- 1*(z>0)
  n <- nrow(z); D <- matrix(0,n,n,dimnames=list(rownames(z),rownames(z)))
  for(i in seq_len(n-1L)) for(j in (i+1L):n) {
    D[i,j] <- D[j,i] <- if(method=='bray') sum(abs(z[i,]-z[j,]))/sum(z[i,]+z[j,]) else sum(abs(z[i,]-z[j,]))/sum(pmax(z[i,],z[j,]))
  }
  stats::as.dist(D)
}
eo08e_F <- function(G,g) {
  n <- nrow(G); H <- stats::model.matrix(~g); Q <- qr.Q(qr(H)); k <- ncol(Q)-1L
  between <- sum(Q*(G%*%Q)); total <- sum(diag(G)); within <- total-between
  if(within<=0 || total<=0) return(c(F=NA_real_,R2=NA_real_))
  c(F=(between/k)/(within/(n-k-1L)),R2=between/total)
}
eo08e_centroid <- function(G,g) {
  H <- stats::model.matrix(~g); Q <- qr.Q(qr(H)); M <- diag(nrow(G))-tcrossprod(Q)
  signed <- diag(M%*%G%*%M); list(distance=sqrt(pmax(0,signed)),clipped=sum(signed< -1e-10),signed=signed)
}
eo08e_reference <- function(G,g,indices,dispersion=FALSE) {
  if(dispersion) {
    v <- eo08e_centroid(G,g)$distance; res <- v-stats::ave(v,g)
    obs <- eo08e_F(tcrossprod(v-mean(v)),g)['F']; null <- apply(indices,1,function(i) eo08e_F(tcrossprod(res[i]-mean(res)),g)['F'])
  } else {
    obs <- eo08e_F(G,g)['F']; null <- apply(indices,1,function(i) eo08e_F(G[i,i,drop=FALSE],g)['F'])
  }
  p <- if(is.finite(obs)&&all(is.finite(null))) (1+sum(null>=obs-sqrt(.Machine$double.eps)))/(1+length(null)) else NA_real_
  list(F=unname(obs),p=p,null=as.numeric(null))
}
eo08e_one <- function(d,g,plan,mode,alpha) {
  out <- data.frame(mode=mode,reference_ok=FALSE,constant=NA_real_,raw_negative=NA_integer_,negative=NA_integer_,negative_fraction=NA_real_,distortion=NA_real_,clipped=NA_integer_,pcoa_ok=FALSE,gram_error=NA_real_,constant_error=NA_real_,permanova_ok=FALSE,permdisp_ok=FALSE,dbrda_ok=FALSE,permanova_p=NA_real_,permdisp_p=NA_real_,dbrda_p=NA_real_,permanova_reject=NA,permdisp_reject=NA,dbrda_reject=NA,centroid_error=NA_real_,reason='',warnings='',stringsAsFactors=FALSE)
  errors <- warns <- character()
  attempt <- function(label,expr) tryCatch(withCallingHandlers(expr,warning=function(w){warns <<- c(warns,paste(label,conditionMessage(w))); invokeRestart('muffleWarning')}),error=function(e){errors <<- c(errors,paste(label,conditionMessage(e))); NULL})
  eq <- function(x,y) length(x)==length(y)&&all(is.finite(x))&&all(is.finite(y))&&isTRUE(all.equal(as.numeric(x),as.numeric(y),tolerance=1e-7))
  ref <- attempt('reference',eo08e_geometry(d,mode))
  if(is.null(ref)) {out$reason <- paste(errors,collapse=' | '); return(out)}
  out$reference_ok <- TRUE; out$constant <- ref$constant; out$raw_negative <- ref$raw_negative; out$negative <- ref$negative; out$negative_fraction <- ref$negative_fraction; out$distortion <- ref$distortion
  cent <- eo08e_centroid(ref$G,g); out$clipped <- cent$clipped
  correction <- if(mode %in% c('lingoes','cailliez')) mode else 'none'; sq <- mode=='sqrt'; add <- if(correction=='none') FALSE else correction
  pc <- attempt('PCoA',EcoOrd::EO_pcoa(if(sq) sqrt(d) else d,correction=correction))
  if(!is.null(pc)) {
    out$gram_error <- max(abs(tcrossprod(pc$site_scores)-ref$positive_gram))
    out$constant_error <- if(correction=='none') 0 else abs(pc$correction_constant-ref$constant)
    out$pcoa_ok <- identical(rownames(pc$site_scores),attr(d,'Labels')) && isTRUE(out$gram_error<=1e-6*max(1,abs(ref$G))) && isTRUE(out$constant_error<=1e-6*max(1,ref$constant))
  }
  if(!is.null(plan)) {
    loc <- eo08e_reference(ref$G,g,plan$indices); disp <- eo08e_reference(ref$G,g,plan$indices,TRUE)
    pm <- attempt('PERMANOVA',EcoOrd::EO_test('permanova',x=d,grouping=g,permutations=plan,sqrt.dist=sq,add=add))
    pd <- attempt('PERMDISP',EcoOrd::EO_permdisp(d,g,type='centroid',bias.adjust=FALSE,sqrt.dist=sq,add=add,permutations=plan))
    db <- attempt('dbRDA',EcoOrd::EO_dbrda(d,~g,data=data.frame(g=g,row.names=attr(d,'Labels')),correction=correction,permutations=plan,sqrt.dist=sq))
    if(!is.null(pm)) {
      out$permanova_p <- pm$p_value; out$permanova_ok <- eq(pm$statistic,loc$F)&&eq(pm$p_value,loc$p)&&eq(pm$nperm,plan$n_generated)
    }
    if(!is.null(pd)) {
      out$permdisp_p <- pd$p_value; out$centroid_error <- max(abs(pd$sites$dispersion-cent$distance))
      out$permdisp_ok <- identical(as.character(pd$sites$site_id),attr(d,'Labels'))&&isTRUE(out$centroid_error<1e-6)&&eq(pd$statistic,disp$F)&&eq(pd$p_value,disp$p)&&eq(pd$perm,disp$null)&&eq(pd$nperm,plan$n_generated)
    }
    if(!is.null(db)) {
      gt <- db$global_test; out$dbrda_p <- gt$p_value
      out$dbrda_ok <- eq(gt$F,loc$F)&&eq(gt$p_value,loc$p)&&eq(gt$nperm,plan$n_generated)&&eq(db$constrained_inertia/db$total_inertia,eo08e_F(ref$G,g)['R2'])
    }
    for(k in c('permanova','permdisp','dbrda')) if(isTRUE(out[[paste0(k,'_ok')]])) out[[paste0(k,'_reject')]] <- out[[paste0(k,'_p')]]<=alpha
  } else errors <- c(errors,'Permutation plan unavailable')
  for(k in c('pcoa','permanova','permdisp','dbrda')) if(!isTRUE(out[[paste0(k,'_ok')]])) errors <- c(errors,paste(k,'unverified'))
  out$reason <- paste(unique(errors),collapse=' | '); out$warnings <- paste(unique(warns),collapse=' | '); out
}
eo08e_summary <- function(raw,alpha) {
  keys <- c('allocation','shift','distance','mode'); groups <- split(seq_len(nrow(raw)),do.call(interaction,c(raw[keys],list(drop=TRUE))))
  do.call(rbind,lapply(groups,function(i) {
    a <- raw[i,]; M <- nrow(a)
    do.call(rbind,lapply(c('permanova','permdisp','dbrda'),function(k) {
      v <- a[[paste0(k,'_reject')]]; n <- sum(!is.na(v)); r <- sum(v,na.rm=TRUE); rate <- if(n) r/n else NA_real_; ci <- if(n) stats::binom.test(r,n)$conf.int else c(NA_real_,NA_real_)
      cbind(a[1,keys],data.frame(endpoint=k,target=if(a$shift[1]==0) 'null_rejection' else 'alternative_rejection',alpha=alpha,attempts=M,valid=n,unresolved=M-n,rejections=r,rate=rate,mcse=if(n) sqrt(rate*(1-rate)/n) else NA_real_,ci_lower=ci[1],ci_upper=ci[2],all_attempt_lower=r/M,all_attempt_upper=(r+M-n)/M,pcoa_verified=sum(a$pcoa_ok),reference_verified=sum(a$reference_ok)))
    }))
  }))
}
eo08e_run <- function(output,M=200L,B=199L,seed=20261218L,alpha=.05) {
  stopifnot(M>=1,M<=10000,M==floor(M),B>=19,B<=100000,B==floor(B),seed>=1,seed<=.Machine$integer.max,seed==floor(seed),alpha>0,alpha<1,1/(B+1)<=alpha)
  if(file.exists(output)) stop('Output must be a new path.')
  dir.create(output,recursive=TRUE); stopifnot(dir.exists(output)); set.seed(seed)
  seeds <- matrix(sample.int(.Machine$integer.max,8L*M,replace=TRUE),ncol=2)
  writeLines(c(capture.output(sessionInfo()),vapply(c('EcoOrd','ape','vegan','permute'),function(p) paste(p,utils::packageVersion(p)),character(1)),paste('M',M,'B',B,'seed',seed,'alpha',alpha)),file.path(output,'session.txt'))
  rows <- vector('list',32L*M); j <- k <- 0L
  for(allocation in c('balanced','imbalanced')) for(shift in c(0,1)) for(r in seq_len(M)) {
    j <- j+1L; set.seed(seeds[j,1]); s <- eo08e_generate(shift,allocation)
    err <- ''; p <- tryCatch(EcoOrd::EO_permutation_plan(EcoOrd::EO_design_audit(rownames(s$z)),B,seed=seeds[j,2]),error=function(e){err <<- conditionMessage(e); NULL})
    for(method in c('bray','jaccard')) for(mode in c('raw','sqrt','lingoes','cailliez')) {
      a <- eo08e_one(eo08e_distance(s$z,method),s$g,p,mode,alpha)
      if(nchar(err)) a$reason <- paste(a$reason,err)
      a$allocation <- allocation; a$shift <- shift; a$distance <- method; a$outer <- r; a$data_seed <- seeds[j,1]; a$plan_seed <- seeds[j,2]; a$B_requested <- B
      k <- k+1L; rows[[k]] <- a; f <- file.path(output,'attempts.csv'); first <- !file.exists(f)
      utils::write.table(a,f,sep=',',row.names=FALSE,col.names=first,append=!first,na='NA',qmethod='double')
    }
  }
  tab <- eo08e_summary(do.call(rbind,rows),alpha); stopifnot(k==32L*M,nrow(tab)==96L,all(tab$attempts==M))
  utils::write.csv(tab,file.path(output,'summary.csv'),row.names=FALSE); invisible(tab)
}
if(sys.nframe()==0L) {
  args <- commandArgs(trailingOnly=TRUE); if(length(args)<1L||length(args)>5L) stop('Usage: Rscript calibrate_geometry_08E.R OUTPUT [M] [B] [SEED] [ALPHA]')
  defaults <- c(200,199,20261218,.05); if(length(args)>1L) defaults[seq_len(length(args)-1L)] <- as.numeric(args[-1L])
  print(eo08e_run(args[1],defaults[1],defaults[2],defaults[3],defaults[4]))
}
