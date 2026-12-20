\name{EO_spatial_rda}
\alias{EO_spatial_rda}
\alias{EO_table.EO_spatial_rda}
\title{Environmental and spatial variation partitioning}
\usage{
EO_spatial_rda(x, environment, mem, selected,
  transform = c("none", "hellinger", "log1p"), lang = c("en", "pt"))
\method{EO_table}{EO_spatial_rda}(object,
  what = c("fractions", "combined", "moran"), ...)
}
\arguments{
\item{x}{Nonnegative community matrix with explicit site row names.}
\item{environment}{Numeric environmental matrix or data frame with matching row names. Encode factors explicitly.}
\item{mem}{EO_dbmem object.}
\item{selected}{Explicit character vector of existing MEM names.}
\item{transform}{Explicit response transformation.}
\item{lang}{Interpretation language.}
\item{object}{EO_spatial_rda object.}
\item{what}{Fractions, combined models or descriptive Moran diagnostics.}
\item{...}{Ignored.}
}
\description{Fits environmental, spatial, joint and partial RDA using vegan and partitions adjusted variation.}
\details{Requires full joint column rank and positive residual degrees of freedom. Negative fractions are preserved. Pure fractions may be testable under a suitable design, but this function performs no permutation inference. Shared and residual fractions have no ordinary isolated permutation test. Residual Moran I is descriptive, not proof of independence. No causality, spatial prediction or bootstrap is implied.}
\value{EO_spatial_rda object containing fitted models, partition engine, fractions, combined models, Moran diagnostics, selected MEM, residual degrees of freedom and interpretation.}
\references{Peres-Neto PR, Legendre P, Dray S, Borcard D (2006). Ecology 87:2614-2625.}
\examples{
\donttest{
if (requireNamespace("adespatial", quietly = TRUE)) {
  set.seed(42)
  xy <- cbind(x = runif(20), y = runif(20))
  rownames(xy) <- paste0("P", 1:20)
  m <- EO_dbmem(xy, units = "m")
  x <- matrix(stats::rpois(80, 7) + 1L, 20, 4,
    dimnames = list(rownames(xy), paste0("sp", 1:4)))
  e <- data.frame(pH = runif(20), row.names = rownames(x))
  z <- EO_spatial_rda(x, e, m, selected = colnames(m$basis)[1])
  EO_table(z)
}
}
}
