\name{EO_plot_palette}
\alias{EO_plot_palette}
\title{Accessible colour and symbol palette}
\usage{EO_plot_palette(n, kind = c("qualitative", "sequential", "diverging"))}
\arguments{
\item{n}{Number of colours (integer from 0 to 10000).}
\item{kind}{Qualitative groups, sequential magnitudes, or diverging signed values.}
}
\value{List of colours, shapes for qualitative groups, kind and logical fallback indicator.}
\description{Okabe-Ito colours for up to eight groups, or continuous colour ramps.}
\details{Additional hues and recycled shapes are not guaranteed distinguishable. Use facets or direct labels. Continuous ramps are not intended for group identities.}
\examples{
EO_plot_palette(4)
EO_plot_palette(9, "diverging")
}
