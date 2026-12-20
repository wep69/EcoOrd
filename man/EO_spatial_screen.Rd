\name{EO_spatial_screen}
\alias{EO_spatial_screen}
\title{Descriptive screening of spatial eigenfunctions}
\usage{EO_spatial_screen(x, mem, transform = c("none", "hellinger", "log1p"))}
\arguments{
\item{x}{Nonnegative community matrix with explicit site row names matching mem.}
\item{mem}{EO_dbmem object.}
\item{transform}{Explicit response transformation.}
}
\description{Ranks candidate spatial predictors by marginal R-squared from vegan RDA models.}
\details{Exploratory ranking only. This does not implement double-stopping forward selection, does not select a subset automatically and does not provide p-values. Response-dependent screening invalidates naive confirmatory inference on the selected model.}
\value{Data frame containing eigenvalues, Moran I, marginal and adjusted R-squared, and transformation.}
\examples{
\donttest{
if (requireNamespace("adespatial", quietly = TRUE)) {
  set.seed(42)
  xy <- cbind(x = runif(20), y = runif(20))
  rownames(xy) <- paste0("P", 1:20)
  m <- EO_dbmem(xy, units = "m")
  x <- matrix(stats::rpois(80, 7) + 1L, 20, 4,
    dimnames = list(rownames(xy), paste0("sp", 1:4)))
  EO_spatial_screen(x, m)
}
}
}
