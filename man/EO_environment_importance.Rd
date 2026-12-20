\name{EO_environment_importance}
\alias{EO_environment_importance}
\title{Environmental geometry and term effects in constrained ordination}
\usage{
EO_environment_importance(object, axes = NULL, permutations = NULL,
  seed = NULL, adjust = c("holm", "BH", "BY", "none"),
  lang = c("en", "pt"))
}
\arguments{
\item{object}{Fitted EO_rda, EO_dbrda or EO_cca object.}
\item{axes}{Unique positions in the positive constrained basis; NULL uses all.}
\item{permutations}{NULL reuses stored tests; a positive count or EO_permutation_plan explicitly requests a marginal test.}
\item{seed}{Optional seed for a new test.}
\item{adjust}{Multiplicity adjustment for a newly requested marginal test family.}
\item{lang}{Language of cautions, en or pt.}
}
\description{Separate environmental score geometry from sequential and conditional term effects without refitting the ordination.}
\value{List of associations, native coefficients, biplot and centroid scores, sequential and marginal term effects, VIF, geometry, permutation provenance and cautions.}
\details{Correlations use reconstructed model columns, including factor contrasts, and row masses for CCA. LC correlations are structure coefficients and WA correlations are interset associations on these columns. Squared LC correlations are angular cos2 values, not additive contributions to response inertia. Relative squared correlations are normalized across design columns per axis, not independent effects. Partial models additionally report correlations after removing conditions by weighted QR projection. Native scores use scaling zero and preserve engine labels; coefficients may include conditions. Sequential tests depend on order. Marginal tests condition on other terms and are not predictive permutation importance. Shares use total and constrained inertia; signed inertia in dbRDA is not ordinary variance. No additional test is performed unless requested. A stored plan requires an explicit plan for additional tests. Engine-omitted or undefined quantities are not inferred.}
\examples{
data(dune, package = "vegan")
data(dune.env, package = "vegan")
f <- EO_rda(dune, ~ A1 + Management, dune.env, permutations = 19, seed = 1)
EO_environment_importance(f, axes = 1)$associations
}
