\name{EO_plot_theme}
\alias{EO_plot_theme}
\title{Publication theme for EcoOrd graphics}
\usage{EO_plot_theme(preset = c("publication", "minimal", "presentation"),
  base_size = NULL, base_family = "", legend_position = "right")}
\arguments{
\item{preset}{Publication, minimal or presentation layout.}
\item{base_size}{Positive base text size in points; defaults to 11, 11 or 16.}
\item{base_family}{Font family available on the local device; empty uses its default.}
\item{legend_position}{Legend location.}
}
\value{A ggplot2 theme.}
\description{A central publication theme that does not change global settings or plot data.}
\examples{
EO_plot_theme()
ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
  ggplot2::geom_point() + EO_plot_theme("presentation")
}
