\name{EO_constrained_diagnostics}
\alias{EO_constrained_diagnostics}
\title{Additional diagnostics for constrained ordination}
\usage{EO_constrained_diagnostics(object, permutations = NULL, seed = NULL,
  adjust = c("holm", "BH", "BY", "none"))}
\arguments{
\item{object}{Fitted EO_rda, EO_dbrda or EO_cca object.}
\item{permutations}{Positive number or explicit EO_permutation_plan. NULL performs no new inference. Numeric input assumes unrestricted exchangeability.}
\item{seed}{Optional seed.}
\item{adjust}{Multiplicity method applied separately to sequential terms, marginal terms and axes.}
}
\description{Explicitly request additional tests using the native vegan engine and permutation-adjusted CCA R-squared. Original fit and test tables are retained.}
\details{Partial R-squared is expressed relative to total inertia by vegan. The ratio relative to the remaining inertia is reported separately. The effective count and Monte Carlo error of the adjusted CCA R-squared itself are not provided by the engine. New test families are separate; no automatic selection.}
\value{A copy of the fitted object with constrained_diagnostics, including tests, adjusted R-squared provenance, and descriptive diagnostics.}
\examples{
data(dune, package = "vegan")
data(dune.env, package = "vegan")
f <- EO_cca(dune, ~ Management + A1, dune.env, permutations = 19, seed = 1)
f <- EO_constrained_diagnostics(f, permutations = 19, seed = 1)
EO_interpret(f, lang = "pt")$ordination$inertia
}
