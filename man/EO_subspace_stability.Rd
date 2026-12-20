\name{EO_subspace_stability}
\alias{EO_subspace_stability}
\alias{EO_sensitivity_batch}
\alias{EO_third_axis_stability}
\alias{EO_stability_plot}
\title{Joint ordination stability and sensitivity}
\usage{
EO_subspace_stability(object, min_similarity = 0.9, max_angle = 20,
  min_count = 99L, min_valid = 0.8, level = 0.95)
EO_sensitivity_batch(objects, axes = 1:2, lang = c("en", "pt"))
EO_third_axis_stability(reference, object, min_support = 0.8,
  min_similarity = 0.9, max_angle = 20, min_count = 99L,
  min_valid = 0.8)
EO_stability_plot(object, lang = c("en", "pt"),
  decimal_mark = c(".", ","))
}
\arguments{
\item{object}{A non-null EO_bootstrap result with the 07B audit, or a stored stability result for plotting.}
\item{min_similarity}{Minimum symmetric Procrustes similarity, in [0,1].}
\item{max_angle}{Maximum principal angle, in degrees, in [0,90].}
\item{min_count}{Minimum evaluable count for the relevant summary.}
\item{min_valid}{Minimum fraction of all attempted draws evaluable.}
\item{level}{Central descriptive quantile probability.}
\item{objects}{Uniquely named list of at least two already fitted ordinations.}
\item{axes}{Common axis positions, two or more.}
\item{lang}{English or Brazilian Portuguese.}
\item{reference}{Original fit with matching stored reference score and, when applicable, eigenvalue estimates.}
\item{min_support}{Minimum fraction of all attempts supporting the joint screen, in (0,1].}
\item{decimal_mark}{Decimal point or comma for plot labels.}
}
\description{Reuse existing bootstrap geometry and compare explicitly fitted sensitivity scenarios without refitting or resampling.}
\details{Quantiles describe valid full-rank matched-row geometries, not confidence intervals. The conditional frequency uses evaluable draws; attempted support divides known passes by all attempts. Known rank loss fails the joint screen. Failed and nonconverged attempts remain unknown. The third-axis screen combines the existing method-specific 3D criterion with joint geometry and, for PCoA, CA, RDA and CCA, the stored ordered-axis eligibility of axis three. NMDS requires a complete three-dimensional fit; other nonspectral methods are assessed only as configurations. No threshold is a formal population test. The all-pairs comparison requires identical site sets and complete NMDS configurations; failed pairs are recorded. No automatic selection or refitting. Verify provenance, experimental units and fit settings. Plots display maximum angle and symmetric Procrustes similarity, with unavailable comparisons omitted and denominators stated.}
\value{Structured lists of summaries, frequencies, attempted draws, pair details or third-dimension decision; EO_stability_plot returns a static ggplot.}
\examples{
\dontrun{
data(dune, package="vegan")
a <- EO_pcoa(dune, distance="bray", correction="lingoes")
b <- EO_pcoa(dune, distance="jaccard", correction="lingoes")
s <- EO_sensitivity_batch(list(Bray=a, Jaccard=b))
s$summary
EO_stability_plot(s)
}
}
