\name{EO_plot_fourthcorner}
\alias{EO_plot_fourthcorner}
\title{Fourth-corner association heatmap}
\usage{EO_plot_fourthcorner(object, alpha = 0.05, lang = c("en", "pt"))}
\arguments{
\item{object}{EO_fourthcorner object.}
\item{alpha}{Threshold for marking adjusted p-values.}
\item{lang}{Label language.}
}
\description{Displays adjusted p-values by colour and observed association statistics by text, with panels by statistic type.}
\value{Editable ggplot with alternative text.}
\examples{
\donttest{
if (requireNamespace("ade4", quietly = TRUE)) {
  set.seed(42)
  L <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
    dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
  R <- data.frame(pH = runif(12), moisture = runif(12), row.names = rownames(L))
  Q <- data.frame(height = runif(5), mass = runif(5), row.names = colnames(L))
  z <- EO_fourthcorner(R, L, Q, permutations = 99, exchangeable = TRUE,
    rationale = "Simulated exchangeable sites and species", seed = 42)
  EO_plot_fourthcorner(z)
}
}
}
