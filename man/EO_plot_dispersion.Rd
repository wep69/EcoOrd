\name{EO_plot_dispersion}
\alias{EO_plot_dispersion}
\title{Plot observed multivariate dispersion}
\usage{EO_plot_dispersion(object, lang = c("en", "pt"))}
\arguments{
\item{object}{EO_permdisp or EO_permanova_diagnostic object.}
\item{lang}{Language of labels and alternative text.}
}
\description{Shows observed distances to group centres alongside descriptive boxplots. Uses the package palette and reproducible jitter. The distances are not independent estimates of centres.}
\value{Editable ggplot object with alternative text.}
\examples{
data(dune, package = "vegan")
data(dune.env, package = "vegan")
z <- EO_permdisp(dune, dune.env$Management, permutations = 19, seed = 1)
EO_plot_dispersion(z)
}
