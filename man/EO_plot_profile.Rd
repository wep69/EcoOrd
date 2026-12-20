\name{EO_plot_profile}
\alias{EO_plot_profile}
\title{Publication export dimensions and raster resolution}
\usage{EO_plot_profile(preset = c("single", "double", "presentation"),
  dpi = 600, units = c("in", "mm"))}
\arguments{
\item{preset}{Single column, double column or presentation.}
\item{dpi}{Positive raster resolution in dots per inch.}
\item{units}{Inches or millimetres.}
}
\value{Named list of width, height, units and dpi for EO_save_plot.}
\description{Provides dimensions for consistent export; vector elements in PDF and SVG have no raster dpi. Journal requirements take precedence.}
\examples{
EO_plot_profile("single", units="mm")
EO_plot_profile("double", dpi=300)
}
