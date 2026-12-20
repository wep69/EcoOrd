\name{EO_plot_mem}
\alias{EO_plot_mem}
\title{Map observed spatial eigenvector scores}
\usage{EO_plot_mem(object, selected, lang = c("en", "pt"))}
\arguments{
\item{object}{EO_dbmem object.}
\item{selected}{Character vector of MEM names.}
\item{lang}{Language of labels and alternative text.}
}
\description{Draws observed site scores using equal Cartesian axis scales and a common zero-centered diverging colour scale. No interpolation.}
\value{Editable ggplot object with alternative text.}
\examples{
\donttest{
if (requireNamespace("adespatial", quietly = TRUE)) {
  set.seed(42)
  xy <- cbind(x = runif(20), y = runif(20))
  rownames(xy) <- paste0("P", 1:20)
  m <- EO_dbmem(xy, units = "m")
  EO_plot_mem(m, colnames(m$basis)[1])
}
}
}
