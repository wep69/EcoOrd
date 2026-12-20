\name{EO_capabilities}
\alias{EO_capabilities}
\title{Method capabilities and installed engine versions}
\usage{EO_capabilities()}
\description{Inspect implemented table-bearing workflows without fitting a model or loading optional engines. The matrix describes code paths, not validated scientific performance. Installed versions do not guarantee API compatibility.}
\value{Data frame of classes, engines, roles, table outputs, figure functions, inference, bootstrap and report support, limitations and installed versions. Report support is primary, auxiliary (test argument), or no. Bootstrap support is conditional on method and context. \code{scientific_report} describes the interpretation-only supplementary route, distinct from native report support. Table names describe outputs; legacy defaults for CAP, NMDS, varpart and forward selection differ from their output names. The complementary_views column lists the new complementary graphics. The diagnostic_views column lists direct diagnostic views. The metric capability columns describe explicit metric views, basis, graphics, conditional bootstrap and report inclusion of supplied results. The figure_report column records the explicitly supplied static figure route for classes with a declared graphical interface. The publication_report field indicates the explicitly supplied prepared table route. Non-table utilities are not included.}
\examples{
caps <- EO_capabilities()
caps[caps$class == "EO_prc", ]
caps[caps$bootstrap == "yes", c("class", "scope")]
}
