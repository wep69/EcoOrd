\name{EO_fourthcorner}
\alias{EO_fourthcorner}
\alias{EO_table.EO_fourthcorner}
\title{Fourth-corner association tests with model 6}
\usage{
EO_fourthcorner(R, L, Q, permutations = 999L, exchangeable = FALSE,
  rationale = NULL, adjust = c("holm", "BH", "BY", "none"),
  seed = NULL, presence_absence = FALSE, lang = c("en", "pt"))
\method{EO_table}{EO_fourthcorner}(object, what = c("tests", "global"), ...)
}
\arguments{
\item{R,L,Q}{Three matched data tables as in \code{EO_rlq}.}
\item{permutations}{Number of Monte Carlo draws per component, 19 to 99999, subject to matrix budget.}
\item{exchangeable}{TRUE explicitly asserts unrestricted site and species exchangeability.}
\item{rationale}{Scientific justification of both exchangeability assumptions.}
\item{adjust}{Multiplicity adjustment for the complete family of variable pairs.}
\item{seed}{Random seed or NULL.}
\item{presence_absence}{Explicit presence-absence transformation of L.}
\item{lang}{Interpretation language.}
\item{object}{EO_fourthcorner object.}
\item{what}{Pairwise or global table.}
\item{...}{Ignored.}
}
\description{Calls ade4::fourthcorner2 for models 2 and 4, and combines the component p-values by their maximum (model 6).}
\details{Only unrestricted permutations are supported. Do not use for spatial, repeated, blocked or phylogenetically dependent units without a justified exchangeability model. Both components retain full null draws; invalid draws suppress the affected component and combined inference. Statistics are squared correlation, correlation ratio or chi-square divided by total L, with a separate global co-inertia test. They are not signed effects. MCSE is a plug-in binomial approximation for component p-values and the distribution of their maximum; it is not an SE of multiplicity-adjusted p-values. Holm is the default; BH requires suitable dependence assumptions, BY is more conservative. Factor-level cell tests are not included.}
\value{EO_fourthcorner object containing raw engine fits, component and combined p-values, effective draw counts, approximate MCSE, adjusted p-values and interpretation.}
\references{ter Braak CJF, Cormont A, Dray S (2012). Ecology 93:1525-1526. \doi{10.1890/12-0126.1}. Dray et al. (2014). \doi{10.1890/13-0196.1}.}
\examples{
\donttest{
if (requireNamespace("ade4", quietly = TRUE)) {
  set.seed(42)
  L <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
    dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
  R <- data.frame(pH = runif(12), moisture = runif(12), row.names = rownames(L))
  Q <- data.frame(height = runif(5), mass = runif(5), row.names = colnames(L))
  z <- EO_fourthcorner(R, L, Q, permutations = 99, exchangeable = TRUE,
    rationale = "Simulated exchangeable sites and species", seed = 42)
  EO_table(z)
}
}
}
