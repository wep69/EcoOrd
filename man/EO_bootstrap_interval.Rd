\name{EO_bootstrap_interval}
\alias{EO_bootstrap_interval}
\title{Calibration diagnostics for stored bootstrap statistics}
\usage{
EO_bootstrap_interval(estimate, draws,
  type = c("percentile", "basic", "normal", "bca"), level = 0.95,
  family = c("pointwise", "bonferroni"), jackknife = NULL,
  unit_ids = NULL, scheme = NULL, min_count = 20L,
  min_valid = 0.8, mc_level = 0.95)
}
\arguments{
\item{estimate}{Finite original estimates.}
\item{draws}{Numeric matrix with one row per attempted draw and one column per statistic, or vector for one statistic. Preserve failed draws as NA.}
\item{type}{Percentile, basic, bias-corrected normal or BCa.}
\item{level}{Nominal confidence level.}
\item{family}{Pointwise or Bonferroni over the declared vector.}
\item{jackknife}{Numeric matrix of compatible deletion estimates, or vector for one statistic.}
\item{unit_ids}{Unique identifiers of all declared deletion units in row order.}
\item{scheme}{For BCa, iid or whole_cluster.}
\item{min_count}{Minimum finite draws per statistic.}
\item{min_valid}{Minimum finite fraction of attempts.}
\item{mc_level}{Confidence level for binomial rank bounds.}
}
\description{Compute intervals and Monte Carlo diagnostics without refitting or replacing failed draws.}
\details{Quantiles use type 7. Normal intervals include bootstrap bias correction, unlike the historical normal option of EO_bootstrap. BCa requires complete compatible delete-one-unit estimates and at least 99 finite draws. Independent units must be declared by the caller. No automatic jackknife for stratified or dependent data. Quantile bounds concern simulation precision conditional on acceptance and, for BCa, fixed adjusted probabilities. Infinite bounds indicate unresolved tails. Bonferroni targets joint coverage only when marginal coverage is adequate. No clipping, fallback interval or automatic method selection.}
\value{List with summary, quantile_mc, settings and cautions.}
\examples{
EO_bootstrap_interval(2, c(1, 2, 3, 4), type="basic", min_count=2)
}
