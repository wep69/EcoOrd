\name{EO_plot_math}
\alias{EO_plot_math}
\title{Plotmath labels for stored statistical results}
\usage{EO_plot_math(statistic = c("r2", "r2_adjusted", "p", "p_adjusted",
  "stress", "mcse"), value, decimal_mark = c(".", ","), digits = 4)}
\arguments{
\item{statistic}{Statistic to label; raw and adjusted p-values are distinct.}
\item{value}{Single finite numeric value or NA_real_.}
\item{decimal_mark}{Decimal point or comma.}
\item{digits}{Significant digits for display.}
}
\value{An expression usable in ggplot2 labels.}
\description{Constructs a plotmath expression for a supplied result without calculating statistics.}
\details{The number is a quoted literal within plotmath. A decimal comma is rendered as text and is not parsed as an argument separator. Small positive p-values retain scientific notation.}
\examples{
EO_plot_math("r2", .824, ",")
EO_plot_math("p_adjusted", .0012)
ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
  ggplot2::geom_point() + ggplot2::labs(subtitle=EO_plot_math("r2", .75))
}
