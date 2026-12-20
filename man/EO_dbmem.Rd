\name{EO_dbmem}
\alias{EO_dbmem}
\alias{EO_table.EO_dbmem}
\title{Distance-based Moran eigenvector maps}
\usage{
EO_dbmem(coordinates, units, threshold = NULL,
  autocor = c("positive", "negative", "non-null", "all"),
  lang = c("en", "pt"))
\method{EO_table}{EO_dbmem}(object, what = c("spectrum", "basis"), ...)
}
\arguments{
\item{coordinates}{Finite numeric matrix or data frame with two Cartesian coordinates per site and explicit row names. At least four distinct sites.}
\item{units}{Cartesian distance units. Project longitude and latitude before calling this function; the unit label is not a CRS validator.}
\item{threshold}{Optional positive truncation distance at least the longest edge of the minimum spanning tree. NULL uses that edge.}
\item{autocor}{Eigenfunction family as in adespatial::dbmem.}
\item{lang}{Interpretation language.}
\item{object}{EO_dbmem object.}
\item{what}{Spectrum or basis table.}
\item{...}{Ignored.}
}
\description{Delegates construction of spatial eigenfunctions and weights to adespatial.}
\details{Moran's I is calculated descriptively using the stored weights. No permutation tests or variable selection are made. Eigenvector signs are arbitrary and tied eigenvalues can rotate within their subspace. The method uses a dense distance matrix internally.}
\value{EO_dbmem object containing engine, basis, spectrum, weights, coordinates, threshold, units and interpretation. The table method returns the requested component.}
\references{Dray S, Legendre P, Peres-Neto PR (2006). Ecological Modelling 196:483-493. \doi{10.1016/j.ecolmodel.2006.02.015}.}
\examples{
\donttest{
if (requireNamespace("adespatial", quietly = TRUE)) {
  set.seed(42)
  xy <- cbind(x = runif(20), y = runif(20))
  rownames(xy) <- paste0("P", 1:20)
  m <- EO_dbmem(xy, units = "m")
  EO_table(m)
}
}
}
