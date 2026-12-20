\name{EO_plot_rlq}
\alias{EO_plot_rlq}
\title{RLQ score panels}
\usage{EO_plot_rlq(object, what = c("environment", "traits", "sites", "species"),
  axes = c(1L, 2L), lang = c("en", "pt"))}
\arguments{
\item{object}{EO_rlq object.}
\item{what}{Score panel.}
\item{axes}{Two distinct retained axis indices.}
\item{lang}{Label language.}
}
\description{Plots separate score panels without conflating their scales.}
\value{Editable ggplot with alternative text.}
\examples{
\donttest{
if (requireNamespace("ade4", quietly = TRUE)) {
  set.seed(42)
  L <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
    dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
  R <- data.frame(pH = runif(12), moisture = runif(12), row.names = rownames(L))
  Q <- data.frame(height = runif(5), mass = runif(5), row.names = colnames(L))
  z <- EO_rlq(R, L, Q)
  EO_plot_rlq(z)
}
}
}
