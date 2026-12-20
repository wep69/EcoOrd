\name{EO_sensitivity_compare}
\alias{EO_sensitivity_compare}
\title{Compare explicitly fitted ordination configurations}
\usage{EO_sensitivity_compare(reference, alternatives, axes=1:2,
  allow_subset=FALSE, lang=c("en","pt"))}
\arguments{
\item{reference}{Fitted EcoOrd ordination used as reference.}
\item{alternatives}{Nonempty uniquely named list of independently fitted EcoOrd ordinations.}
\item{axes}{Common axis positions, two or more. NMDS must use the complete configuration.}
\item{allow_subset}{Permit alternatives with a strict subset of reference site IDs.}
\item{lang}{English or Brazilian Portuguese.}}
\description{Compares shapes of explicitly supplied ordinations with matching site identifiers.}
\details{Each configuration is centered on matched sites and normalized to unit Frobenius norm. Orthogonal rotation/reflection aligns the alternative to the reference. The sum of singular values of the cross-product is the symmetric Procrustes similarity. Squared aligned residuals sum to twice one minus this similarity, not the symmetric scaled Procrustes sum of squares. Uses the plotting site score basis (scaling 1 where supported, WA for constrained ordinations). Does not identify individual axes. Comparisons using different subsets need not be comparable. No model fitting, deletion, testing or automatic selection is performed.}
\value{An EO_sensitivity object with summary, matched residuals, aligned coordinates, omitted identifiers, provenance and cautions.}
\examples{
data(dune, package="vegan")
a <- EO_pcoa(dune, distance="bray", correction="lingoes")
b <- EO_pcoa(dune, distance="jaccard", correction="lingoes")
s <- EO_sensitivity_compare(a, list(Jaccard=b))
s$summary
}
