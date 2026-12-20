\name{EO_plot_number}
\alias{EO_plot_number}
\title{Format numeric plot labels without changing values}
\usage{EO_plot_number(x, decimal_mark = c(".", ","), digits = 6, percent = FALSE)}
\arguments{
\item{x}{Numeric vector.}
\item{decimal_mark}{Decimal point or comma.}
\item{digits}{Significant digits (1 to 15).}
\item{percent}{Interpret input as proportions and display percentages.}
}
\value{Character vector; nonfinite entries are NA_character_.}
\description{Formats display labels only, without changing numeric values or global options.}
\examples{
EO_plot_number(c(.1234,.005), ",", percent=TRUE)
EO_plot_number(c(-.5,1e-8), ".")
}
