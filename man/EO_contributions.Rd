\name{EO_contributions}
\alias{EO_contributions}
\title{Contributions and representation in ordination space}
\usage{
EO_contributions(object, entity = c("sites", "species"),
  axes = NULL, lang = c("en", "pt"))
}
\arguments{
\item{object}{Fitted EcoOrd CA, DCA, PCoA, RDA, CCA, nonlinear CCA or dbRDA object.}
\item{entity}{Sites or species. Species are not intrinsic to PCoA or dbRDA.}
\item{axes}{Unique positive integer positions in the available real basis, or NULL for all.}
\item{lang}{Language of explanatory metadata, en or pt.}
}
\value{Long data frame with weighted squares, absolute inertia contribution,
relative contribution, cos2, mass, coordinate, axis inertia and basis labels.
Undefined quantities are NA. Metadata include method and cautions.}
\description{Compute explicitly defined contributions and quality of representation.}
\details{CA uses chi-square masses and principal coordinates. Constrained analyses
use LC site scores and species scores in the positive constrained subspace.
Nonlinear CCA uses LC and species principal coordinates from the fitted SVD. PCoA uses unit weights on positive principal coordinates. DCA uses centered
scores and original abundance masses for descriptive summaries only. DCA
absolute inertia is NA. Cos2 uses all available real axes regardless of axes
requested. This is not necessarily quality relative to the original response.
Tied axes can rotate. Legacy fields and tables are unchanged.}
\examples{
data(dune, package = "vegan")
f <- EO_ca(dune)
head(EO_contributions(f, "species", axes = 1:2))
}
