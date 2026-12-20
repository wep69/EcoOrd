\name{EO_axis_alignment}
\alias{EO_axis_alignment}
\title{Diagnose axis correspondence and subspace stability}
\usage{
EO_axis_alignment(reference, replicate, ref_rows = NULL,
  axes = seq_len(ncol(reference)), reference_eigenvalues = NULL,
  replicate_eigenvalues = NULL, min_cor = 0.7, gap = 0.05, tol = 1e-8)
}
\arguments{
\item{reference,replicate}{Finite numeric score matrices in comparable units.}
\item{ref_rows}{Reference row indices in replicate order, possibly repeated. If NULL, row counts and row names must agree.}
\item{axes}{Distinct reference column positions.}
\item{reference_eigenvalues,replicate_eigenvalues}{Optional complete ordered spectra corresponding to score columns, positive axes first. Supply both or neither.}
\item{min_cor}{Minimum absolute correlation for a candidate match.}
\item{gap}{Minimum relative adjacent spectral separation.}
\item{tol}{Relative rank tolerance and correlation tie tolerance.}
}
\value{List with pre-rotation correspondence, geometry (ranks, principal angles in degrees, projection distance, symmetric similarity and rotation when identified), ordered scores, selected and available axes, column counts and thresholds.}
\description{Separates descriptive configuration stability from individual ordered spectral score correspondence.}
\details{The match requires mutually unique absolute correlation maxima across supplied columns. It is not an assignment optimization. Swaps are reported but never used to reorder eigenvalues. Ordered scores are sign-corrected and translated to the matched reference centroid without dilation. They are unavailable for weak or ambiguous matches, missing spectra, near ties, swaps or deficient selected rank. The spectrum boundary beyond selected axes is checked if supplied. Principal angles use centered score columns on matched sampled rows. Repeated rows receive repeated weight. Angles alone do not reveal missing dimensions; inspect ranks and projection distance. No statistical test or guarantee of population eigenspace identifiability is provided.}
\examples{
X <- cbind(c(-1, -1, 1, 1), c(-1, 1, -1, 1))
Y <- X[, 2:1]
a <- EO_axis_alignment(X, Y, reference_eigenvalues = c(3, 1),
  replicate_eigenvalues = c(3, 1))
a$correspondence
a$geometry$angles_deg
}
