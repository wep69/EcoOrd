\name{EO_table.EO_permdisp}
\alias{EO_table.EO_permdisp}
\alias{EO_table.EO_permanova_diagnostic}
\title{Tables of dispersion results}
\usage{
\method{EO_table}{EO_permdisp}(object, what = c("test", "groups", "sites"), ...)
\method{EO_table}{EO_permanova_diagnostic}(object,
  what = c("joint", "test", "groups", "sites"), ...)
}
\arguments{
\item{object}{EO_permdisp or EO_permanova_diagnostic object.}
\item{what}{Table to return. In joint objects, test refers to dispersion.}
\item{...}{Ignored.}
}
\description{Extracts observed distances, group summaries or permutation results.}
\value{Data frame.}
\examples{
data(dune, package = "vegan")
data(dune.env, package = "vegan")
z <- EO_permdisp(dune, dune.env$Management, permutations = 19, seed = 1)
EO_table(z, "groups")
}
