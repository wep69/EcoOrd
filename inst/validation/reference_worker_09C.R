# Prospective reference checks. Run only against an installed candidate.
args <- commandArgs(TRUE)
stopifnot(length(args)==2L, !dir.exists(args[1]))
out <- args[1]; expected_version <- args[2]
dir.create(out, recursive=TRUE)
suppressPackageStartupMessages(library(EcoOrd))
stopifnot(as.character(utils::packageVersion('EcoOrd'))==expected_version)
options(mc.cores=1L, digits=17)
# Record the actually resolved dependency paths and versions, not merely requests.
desc <- utils::packageDescription('EcoOrd')
entries <- trimws(unlist(strsplit(paste(desc$Depends, desc$Imports, desc$Suggests, sep=','),',')))
packages <- unique(c('EcoOrd', sub('[[:space:](].*$','',entries)))
versions <- lapply(packages, function(p) {
  present <- p=='R' || length(find.package(p,quiet=TRUE))>0L
  data.frame(package=p,version=if(!present) '' else if(p=='R') as.character(getRversion()) else as.character(utils::packageVersion(p)),
    path=if(!present) '' else if(p=='R') R.home() else find.package(p),stringsAsFactors=FALSE)
})
write.csv(do.call(rbind,versions),file.path(out,'versions.csv'),row.names=FALSE,fileEncoding='UTF-8')
writeLines(capture.output({print(sessionInfo()); print(.libPaths()); print(Sys.info()); print(extSoftVersion())}),file.path(out,'session.txt'))
rows <- list(); logs <- list(); case <- ''; method <- ''
add <- function(endpoint, value, reference) {
  stopifnot(length(value)==1L,length(reference)==1L)
  rows[[length(rows)+1L]] <<- data.frame(case=case,method=method,endpoint=endpoint,
    value=as.numeric(value),reference=as.numeric(reference))
}
# Comparison insensitive to axis signs; full spectrum rank/values checked.
spectrum <- function(a,b,prefix) {
  a <- sort(as.numeric(a),decreasing=TRUE); b <- sort(as.numeric(b),decreasing=TRUE)
  add(paste0(prefix,'_rank'),length(a),length(b))
  add(paste0(prefix,'_first'),a[1L],b[1L])
  add(paste0(prefix,'_sum'),sum(a),sum(b))
  add(paste0(prefix,'_max_error'),if(length(a)==length(b)) max(abs(a-b),0) else NA_real_,0)
}
execute <- function(name, f) {
  method <<- name; warnings <- character(); error <- ''
  tryCatch(withCallingHandlers(f(), warning=function(w){warnings <<- c(warnings,conditionMessage(w)); invokeRestart('muffleWarning')}),
    error=function(e) {error <<- conditionMessage(e)})
  logs[[length(logs)+1L]] <<- data.frame(case=case,method=name,status=if(nzchar(error)) 'error' else 'completed',
    warnings=paste(warnings,collapse=' | '),error=error)
}
positive <- function(v) v[v>sqrt(.Machine$double.eps)]
gram <- function(d) {n <- attr(d,'Size'); J <- diag(n)-1/n; -J %*% as.matrix(d)^2 %*% J/2}
for(j in 1:2) {
  case <- c('positive','sparse')[j]; n <- 12L; p <- 5L
  i <- seq_len(n); k <- seq_len(p)
  x <- outer(i,k,function(i,k) (i*i+3*i*k+7*k*k+j*i+2*j*k)%%17+1)
  if(j==2L) x[outer(i,k,function(i,k) (i+2*k)%%4==0)] <- 0
  rownames(x) <- paste0('S',i); colnames(x) <- paste0('T',k)
  g <- factor(rep(c('A','B'),6)); names(g) <- rownames(x)
  block <- factor(rep(1:6,each=2)); z <- ((i*7)%%13)/13
  dat <- data.frame(g=g,z=z,block=block,row.names=rownames(x))
  write.csv(data.frame(site=rownames(x),x,g,block,z),file.path(out,paste0(case,'-fixture.csv')),row.names=FALSE,fileEncoding='UTF-8')
  # Exhaustive paired swaps, independent construction to verify the engine plan.
  expected <- t(vapply(1:63,function(mask) {v <- seq_len(n); for(b in 1:6) if(bitwAnd(mask,bitwShiftL(1L,b-1L))!=0L) v[c(2*b-1L,2*b)] <- v[c(2*b,2*b-1L)]; v},integer(n)))
  key <- function(m) sort(apply(m,1,paste,collapse=','))
  plan <- EO_permutation_plan(EO_design_audit(rownames(x),design='blocked',block=block),
    permutations=63,control=permute::how(blocks=block),seed=1927,rationale='Exhaustive paired swaps for a numerical comparison fixture.')
  stopifnot(plan$mode=='exact',identical(key(plan$indices),key(expected)))
  # Canonicalize the matrix for downstream tests and cross-environment comparability.
  # Reordering an exhaustive set does not change its membership or counts.
  plan$indices <- plan$indices[order(apply(plan$indices,1,paste,collapse=','),method='radix'),,drop=FALSE]
  # Matrix subsetting drops attributes; restore the audited control so vegan
  # reference calls (anova.cca/adonis2/permutest) do not fail in howHead().
  attr(plan$indices,'control') <- plan$control
  P <- plan$indices
  write.csv(P,file.path(out,paste0(case,'-permutations.csv')),row.names=FALSE,fileEncoding='UTF-8')
  d <- vegan::vegdist(x,'bray'); eu <- stats::dist(x)
  h <- sqrt(x/rowSums(x))
  for(correction in c('none','lingoes','cailliez')) local({
    corr <- correction
    execute(paste0('pcoa_',corr),function(){
      dd <- if(corr=='none') eu else d
      fit <- EO_pcoa(dd,correction=corr)
      ac <- if(corr=='none') 0 else if(corr=='lingoes') -min(eigen(gram(dd),symmetric=TRUE,only.values=TRUE)$values) else stats::cmdscale(dd,k=2,add=TRUE,eig=TRUE)$ac
      target <- dd
      if(corr=='lingoes') target[] <- sqrt(as.numeric(dd)^2+2*ac)
      if(corr=='cailliez') target[] <- as.numeric(dd)+ac
      eig <- positive(eigen(gram(target),symmetric=TRUE,only.values=TRUE)$values)
      spectrum(positive(fit$eigenvalues),eig,'positive')
      add('reconstruction_max_error',max(abs(as.numeric(stats::dist(fit$site_scores))-as.numeric(target))),0)
      if(corr!='none') add('correction_constant',fit$correction_constant,ac)
    })
  })
  execute('ca',function(){
    fit <- EO_ca(x); prob <- x/sum(x); rr <- rowSums(prob); cc <- colSums(prob)
    sv <- svd((prob-outer(rr,cc))/sqrt(outer(rr,cc)),nu=0,nv=0)$d^2
    spectrum(positive(fit$eigenvalues),positive(sv),'positive')
    add('total_inertia',fit$total_inertia,sum(sv))
    ref <- vegan::cca(x)
    add('vegan_max_error',max(abs(as.numeric(fit$eigenvalues)-as.numeric(ref$CA$eig))),0)
  })
  for(m in c('rda','cca','dbrda')) local({
    mm <- m
    execute(mm,function(){
      if(mm=='rda') {
        fit <- EO_rda(x,~g+z,dat,permutations=plan,seed=1927)
        ref <- vegan::rda(h~g+z,data=dat)
        hc <- scale(h,center=TRUE,scale=FALSE)
        pred <- qr.fitted(qr(model.matrix(~g+z,dat)),hc)
        add('independent_constrained_inertia',fit$constrained_inertia,sum(pred^2)/(n-1))
        add('independent_total_inertia',fit$total_inertia,sum(hc^2)/(n-1))
      } else if(mm=='cca') {
        fit <- EO_cca(x,~g+z,dat,permutations=plan,seed=1927)
        ref <- vegan::cca(x~g+z,data=dat)
      } else {
        fit <- EO_dbrda(d,~g+z,dat,correction='lingoes',permutations=plan,seed=1927)
        ref <- vegan::dbrda(d~g+z,data=dat,add='lingoes')
      }
      a <- stats::anova(ref,permutations=P,parallel=1)
      spectrum(fit$eigenvalues_constrained,ref$CCA$eig,'constrained')
      spectrum(fit$eigenvalues_unconstrained,ref$CA$eig,'residual')
      add('total_inertia',fit$total_inertia,ref$tot.chi)
      add('r_squared',fit$r_squared,ref$CCA$tot.chi/ref$tot.chi)
      add('global_F',fit$global_test$F,a[1,'F'])
      add('global_p',fit$global_test$p_value,a[1,'Pr(>F)'])
      add('nperm',fit$global_test$nperm,nrow(P))
    })
  })
  execute('permanova',function(){
    fit <- EO_test('permanova',x=d,grouping=g,permutations=plan,add='lingoes')
    a <- vegan::adonis2(d~g,data=dat,permutations=P,add='lingoes',by=NULL,parallel=1)
    add('statistic',fit$statistic,a[1,'F']); add('p_value',fit$p_value,a[1,'Pr(>F)']); add('nperm',fit$nperm,nrow(P))
    add('r_squared',fit$table[1,'R2'],a[1,'R2'])
  })
  execute('anosim',function(){
    fit <- EO_test('anosim',x=d,grouping=g,permutations=plan)
    a <- vegan::anosim(d,g,permutations=P)
    add('statistic',fit$statistic,a$statistic); add('p_value',fit$p_value,a$signif); add('nperm',fit$nperm,nrow(P))
  })
  execute('permdisp',function(){
    fit <- EO_permdisp(eu,g,type='centroid',permutations=plan)
    ref <- vegan::betadisper(eu,g,type='centroid')
    a <- vegan::permutest(ref,permutations=P,parallel=1)
    add('statistic',fit$statistic,a$tab[1,'F']); add('p_value',fit$p_value,a$tab[1,'Pr(>F)']); add('nperm',fit$nperm,nrow(P))
    manual <- sqrt(rowSums((x-apply(x,2,function(v) ave(v,g)))^2))
    add('centroid_max_error',max(abs(fit$sites$dispersion-manual)),0)
    add('mean_dispersion',mean(fit$sites$dispersion),mean(ref$distances))
  })
  execute('mantel',function(){
    fit <- EO_test('mantel',x=d,y=eu,permutations=plan)
    a <- vegan::mantel(d,eu,permutations=P,parallel=1)
    add('statistic',fit$statistic,a$statistic); add('p_value',fit$p_value,a$signif); add('nperm',fit$nperm,nrow(P))
  })
}
write.csv(do.call(rbind,rows),file.path(out,'endpoints.csv'),row.names=FALSE,na='',fileEncoding='UTF-8')
write.csv(do.call(rbind,logs),file.path(out,'cases.csv'),row.names=FALSE,fileEncoding='UTF-8')
