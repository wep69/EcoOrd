\name{EO_publication_catalog}
\alias{EO_publication_catalog}
\title{Catalog of scientific publication table views}
\usage{EO_publication_catalog(lang = c("en", "pt"))}
\arguments{\item{lang}{Language of titles and notes, en or pt.}}
\value{Data frame of class, view, route, title and availability requirement.}
\description{Inspect implemented table routes without fitting models or loading optional engines.}
\details{Catalog entries describe possible routes rather than availability in a specific object. Matrix views require explicit data-frame conversion. Original tests and additional diagnostics are separate.}
\examples{
catalog <- EO_publication_catalog("pt")
subset(catalog, class == "EO_cca")
}
