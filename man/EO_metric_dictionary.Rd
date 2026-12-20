\name{EO_metric_dictionary}
\alias{EO_metric_dictionary}
\title{Dictionary of ordination ranking metrics}
\usage{EO_metric_dictionary(lang = c("en", "pt"))}
\arguments{\item{lang}{Language of descriptions, en or pt.}}
\description{Explain the units and meaning of supported ranking metrics.}
\value{Data frame of metric names, units, additive scope and meaning.}
\details{Additive scope describes summation across entities within an axis, not causal effects. Proportions retain their original denominators.}
\examples{
EO_metric_dictionary(lang = "pt")
}
