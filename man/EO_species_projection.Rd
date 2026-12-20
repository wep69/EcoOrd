\name{EO_species_projection}
\alias{EO_species_projection}
\title{Supplementary species associations in an ordination}
\usage{
EO_species_projection(object, x = NULL, axes = NULL,
  min_prevalence = 0.05, min_r2 = 0, lang = c("en", "pt"))
}
\arguments{
\item{object}{Fitted EcoOrd PCoA, NMDS, dbRDA or CAP object.}
\item{x}{Optional finite nonnegative site by species matrix with explicit unique identities. NULL uses stored original community if available.}
\item{axes}{Unique integer positions in the available real score basis; NULL uses all axes.}
\item{min_prevalence}{Prevalence threshold for a descriptive rarity flag, between zero and one.}
\item{min_r2}{Selected-basis R-squared threshold for a descriptive low-fit flag, between zero and one.}
\item{lang}{Language of cautions, en or pt.}
}
\description{Compute supplementary weighted centroids, Pearson correlations and descriptive species-level fits without refitting the ordination.}
\value{List with axis and species tables, site scores, basis, provenance, rank diagnostics and cautions.}
\details{Centroids are unexpanded weighted averages from vegan. Species identities and site sets are checked; named rows are reordered to the score order and this is recorded. dbRDA uses positive constrained LC principal coordinates. PCoA and NMDS use stored coordinates; group CAP uses stored discriminant coordinates. Directional centroid shares are computed about the site centroid on the full available score basis; they are not intrinsic inertia contributions or fit measures. R-squared comes from descriptive OLS with an intercept, separately for selected and full bases. A saturated basis has no adjusted R-squared. Constant species have undefined correlations and fits. No species are removed. Neither the fit nor correlations are independent validation or tests. Stored raw abundances may differ from those used in transformed distances.}
\examples{
data(dune, package = "vegan")
f <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
p <- EO_species_projection(f, axes = 1:2)
head(p$species)
}
