\name{EO_metric_stability}
\alias{EO_metric_stability}
\title{Stability of stored species and environmental metrics}
\usage{
EO_metric_stability(object, top_n = object$top_n,
  type = c("percentile", "basic", "normal"),
  family = c("pointwise", "bonferroni"), zero_tol = 0)
}
\arguments{
\item{object}{Result of EO_metric_bootstrap, including all attempted draws.}
\item{top_n}{Positive integer cutoff; exact ties are included.}
\item{type}{Interval method from EO_bootstrap_interval; normal is bias corrected.}
\item{family}{Pointwise or Bonferroni across all finite reference estimates.}
\item{zero_tol}{Nonnegative threshold in metric units for signs and vector norm.}
}
\description{Analyze stored aligned bootstrap draws without refitting.}
\details{Ranks require complete finite-reference competitors per axis. Rank quantiles, Spearman and Kendall concordance quantiles and angle quantiles describe conditional distributions, not confidence intervals for population ranks or tests. Top N uses competition ranks and includes exact ties. Frequencies are conditional on finite accepted draws and include Monte Carlo standard errors; the threshold flag indicates whether the stored validity controls are met. Sign agreement includes zero-to-zero, with negative, near-zero and positive frequencies separately. Angles compare signed metric profiles over all selected axes and are not necessarily biplot angles. No angles for single axes, unsigned metrics or zero norms. Nonfinite reference rows are retained; the interval family includes only finite reference estimates. No automatic BCa or clipping.}
\value{List containing intervals, quantile_mc, ranking, concordance, signs, directions (angles in degrees), rank_draws, concordance_draws, angle_draws, settings and cautions.}
\examples{
data(dune, package="vegan")
f <- EO_ca(dune)
b <- EO_metric_bootstrap(f,"contributions","cos2",1,
  EO_design_audit(rownames(dune)),B=9,min_count=2,seed=1)
EO_metric_stability(b)$ranking
}
