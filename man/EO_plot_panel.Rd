\name{EO_plot_panel}
\alias{EO_plot_panel}
\title{Compose a publication panel from existing static figures}
\usage{
EO_plot_panel(plots, ncol = 2L, tags = TRUE, lang = c("en", "pt"))
}
\arguments{
\item{plots}{Nonempty list of static ggplot objects in display order.}
\item{ncol}{Number of columns, a positive integer.}
\item{tags}{Logical, or unique character tags, one per figure.}
\item{lang}{Language of generated alternative text.}
}
\value{An \code{EO_plot_panel} object retaining the original plots and a layout table.}
\description{Compose static figures without changing their underlying data or scales.}
\details{No fit, test, scale change or legend merging is performed. Tags are placed outside the figures. The target device renders the layout via \code{print()} or \code{EO_save_plot()}. Each figure retains its own aspect ratio, legend, labels and language. Choose dimensions large enough for the panels. Plotly widgets must be exported separately.}
\examples{
p <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point()
panel <- EO_plot_panel(list(Scatter = p, Detail = p), ncol = 2)
panel$layout
EO_plot_alt_text(panel)
}
