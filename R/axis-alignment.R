#' Diagnose axis correspondence and subspace stability
#'
#' The rows are matched explicitly, with repeated reference indices allowed.
#' Geometry is descriptive in the sampled row space, not a population test.
#' Individual spectral correspondence is assessed before any rotation, with
#' mutual unique maxima of absolute correlations and a relative eigenvalue gap.
#' @param reference,replicate Finite numeric score matrices in comparable units.
#' @param ref_rows Reference row indices in replicate order. NULL requires equal
#'   row counts and, if either matrix has row names, identical row names.
#' @param axes Distinct positive column positions in the reference.
#' @param reference_eigenvalues,replicate_eigenvalues Optional full ordered
#'   spectra corresponding to the score columns (positive axes first).
#' @param min_cor Minimum absolute correlation for a unique match.
#' @param gap Minimum relative separation from adjacent eigenvalues.
#' @param tol Relative numerical rank tolerance and correlation tie tolerance.
#' @return List with pre-rotation correspondence, ranks, principal angles in
#'   degrees, orthogonal rotation (when identified), symmetric Procrustes
#'   similarity and translation-only sign-corrected ordered scores. No tests.
#' @export
EO_axis_alignment <- function(reference, replicate, ref_rows = NULL,
                              axes = seq_len(ncol(reference)),
                              reference_eigenvalues = NULL,
                              replicate_eigenvalues = NULL,
                              min_cor = 0.7, gap = 0.05, tol = 1e-8) {
  x <- as.matrix(reference); y <- as.matrix(replicate)
  if (!is.numeric(x) || !is.numeric(y) || !ncol(x) || !ncol(y) ||
      any(!is.finite(x)) || any(!is.finite(y))) stop("Finite numeric score matrices required.", call.=FALSE)
  scalar <- function(z, lo, hi) is.numeric(z) && length(z)==1L && is.finite(z) && z>=lo && z<=hi
  if (!scalar(min_cor,0,1) || !scalar(gap,0,1) || !scalar(tol,.Machine$double.eps,0.01))
    stop("Invalid alignment thresholds.",call.=FALSE)
  if (is.null(ref_rows)) {
    if (nrow(x)!=nrow(y) || !identical(rownames(x),rownames(y)))
      stop("Provide explicit matched reference row indices.",call.=FALSE)
    ref_rows <- seq_len(nrow(x))
  }
  if (!is.numeric(ref_rows) || length(ref_rows)!=nrow(y) || length(ref_rows)<2L ||
      any(!is.finite(ref_rows)) || any(ref_rows!=floor(ref_rows) | ref_rows<1 | ref_rows>nrow(x)))
    stop("Invalid matched reference rows.",call.=FALSE)
  if (!is.numeric(axes) || !length(axes) || any(!is.finite(axes)) ||
      any(axes!=floor(axes) | axes<1 | axes>ncol(x)) || anyDuplicated(axes))
    stop("Invalid axes.",call.=FALSE)
  axes <- as.integer(axes)
  spectral <- !is.null(reference_eigenvalues) && !is.null(replicate_eigenvalues)
  if (xor(is.null(reference_eigenvalues),is.null(replicate_eigenvalues)))
    stop("Supply both spectra or neither.",call.=FALSE)
  if (spectral && (!is.numeric(reference_eigenvalues) || !is.numeric(replicate_eigenvalues) ||
      any(!is.finite(reference_eigenvalues)) || any(!is.finite(replicate_eigenvalues))))
    stop("Finite numeric spectra required.",call.=FALSE)
  x <- x[ref_rows,,drop=FALSE]
  center <- function(z) sweep(z,2L,colMeans(z),"-")
  X <- center(x); Y <- center(y)
  cors <- suppressWarnings(stats::cor(X,Y)); scores <- abs(cors); scores[!is.finite(scores)] <- -Inf
  ordered <- matrix(NA_real_, nrow(y),length(axes),dimnames=list(rownames(y),paste0("Axis",axes)))
  match_table <- do.call(rbind,lapply(seq_along(axes),function(j) {
    k <- axes[j]; v <- scores[k,]; best <- if (all(!is.finite(v))) NA_integer_ else which.max(v)
    unique_match <- !is.na(best) && v[best]>=min_cor && v[best]>tol && sum(v>=v[best]-tol)==1L &&
      sum(scores[,best]>=v[best]-tol)==1L
    rg <- if (spectral) eo_axis_gap(reference_eigenvalues,k) else NA_real_
    yg <- if (spectral && !is.na(best)) eo_axis_gap(replicate_eigenvalues,best) else NA_real_
    eligible <- spectral && unique_match && best==k && !is.na(rg) && !is.na(yg) && rg>=gap && yg>=gap && rg>tol && yg>tol
    r <- if (is.na(best)) NA_real_ else cors[k,best]
    if (eligible) ordered[,j] <<- Y[,k]*sign(r)+mean(x[,k])
    data.frame(axis=k, matched_axis=best, raw_cor=r, unique_match=unique_match,
      swapped=unique_match && best!=k, sign=if (unique_match) sign(r) else NA_real_,
      reference_gap=rg, replicate_gap=yg, ordered_eligible=eligible)
  }))
  ok_axes <- axes[axes<=ncol(y)]
  geom <- eo_axis_geometry(X[,axes,drop=FALSE],Y[,ok_axes,drop=FALSE],tol)
  if (!geom$full_selected_rank) {
    match_table$ordered_eligible[] <- FALSE
    ordered[,] <- NA_real_
  }
  list(correspondence=match_table, geometry=geom, ordered_scores=ordered,
    selected_axes=axes, available_axes=ok_axes, reference_columns=ncol(x),
    replicate_columns=ncol(y), spectral=spectral,
    thresholds=list(min_cor=min_cor,gap=gap,tol=tol))
}

# Relative separation uses the original spectrum indices, including the
# boundary of a selected block. Nonpositive or absent eigenvalues are unknown.
eo_axis_gap <- function(eig,k) {
  if (k>length(eig) || !is.finite(eig[k]) || eig[k]<=0) return(NA_real_)
  j <- intersect(c(k-1L,k+1L),seq_along(eig))
  if (!length(j)) return(Inf)
  min(abs(eig[k]-eig[j])/pmax(abs(eig[k]),abs(eig[j])))
}

# Input already centered. SVD bases permit comparison even with unequal rank.
# Missing dimensions are not represented by zero principal angles.
eo_axis_geometry <- function(X,Y,tol=1e-8) {
  basis <- function(z) {
    if (!ncol(z)) return(list(Q=matrix(numeric(0),nrow(z),0L),rank=0L))
    s <- svd(z,nu=min(dim(z)),nv=0L)
    k <- sum(s$d>max(s$d)*tol)
    list(Q=s$u[,seq_len(k),drop=FALSE],rank=k)
  }
  a <- basis(X); b <- basis(Y)
  angles <- if (min(a$rank,b$rank)>0L) {
    cs <- svd(crossprod(a$Q,b$Q),nu=0L,nv=0L)$d
    acos(pmin(1,pmax(0,cs)))*180/pi
  } else numeric(0)
  sim <- NA_real_; rotation <- NULL
  cross_rank <- NA_integer_
  if (ncol(X)==ncol(Y) && ncol(X)>0L && a$rank==ncol(X) && b$rank==ncol(Y)) {
    s <- svd(crossprod(Y,X))
    cross_rank <- sum(s$d>max(s$d)*tol)
    sim <- min(1,sum(s$d)/sqrt(sum(X^2)*sum(Y^2)))
    if (cross_rank==ncol(X)) rotation <- s$u %*% t(s$v)
  }
  list(rank_reference=a$rank,rank_replicate=b$rank,rank_changed=a$rank!=b$rank,
       full_selected_rank=a$rank==ncol(X) && b$rank==ncol(X) && ncol(Y)==ncol(X),
       cross_rank=cross_rank,angles_deg=angles,
       max_angle_deg=if(length(angles)) max(angles) else NA_real_,
       projection_distance=sqrt(max(0,a$rank+b$rank-2*sum(cos(angles*pi/180)^2))),
       similarity=sim,rotation=rotation)
}
