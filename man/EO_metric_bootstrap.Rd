\name{EO_metric_bootstrap}
\alias{EO_metric_bootstrap}
\title{Bootstrap uncertainty of species and environmental ordination metrics}
\usage{
EO_metric_bootstrap(object,
  what = c("contributions", "species_projection", "species_fit",
    "environment_associations"), metric, axes, design, B = 999,
  conf = 0.95, top_n = 5, absolute = FALSE, min_valid = 0.8,
  min_count = 20, min_cor = 0.7, gap = 0.05, seed = NULL,
  lang = c("en", "pt"))
}
\arguments{
\item{object}{Fitted CA, PCoA, NMDS, RDA, CCA or dbRDA object with original community and reproducible standard settings.}
\item{what}{Species intrinsic contributions, supplementary species axis associations, supplementary selected-basis fit, or environmental associations.}
\item{metric}{Metric identifier from the corresponding table; supported combinations are described below.}
\item{axes}{Unique positive integer positions of selected axes in the real basis.}
\item{design}{Explicit aligned result of \code{EO_design_audit}.}
\item{B}{Number of attempted draws.}
\item{conf}{Percentile interval coverage strictly between zero and one.}
\item{top_n}{Positive integer cutoff per axis or selected-fit table, including exact ties.}
\item{absolute}{Rank by magnitude while preserving signed estimates.}
\item{min_valid, min_count}{Minimum fraction of attempted draws and minimum count required to report intervals. Rank frequency has a separate threshold indicator.}
\item{min_cor}{Minimum absolute ordered-axis correspondence and Procrustes similarity, strictly between zero and one.}
\item{gap}{Minimum relative separation of adjacent eigenvalues, strictly between zero and one.}
\item{seed}{Optional RNG seed. Seeded calls restore the caller RNG state.}
\item{lang}{Language of cautions, English or Portuguese.}
}
\description{Refit the ordination on sampled independent units and calculate conditional bootstrap distributions of explicitly defined metrics.}
\value{List of class \code{EO_metric_bootstrap} containing summary estimates, percentile limits, per-cell counts, rank frequencies and separate rank counts, reference table, draw values, inclusion indicators, original indices, draw audit (including matched-row ranks and maximum principal angle), alignment, warnings, settings and cautions. \code{B.used} includes complete and partial draws.}
\details{For CA, RDA and CCA, contributions supports contribution_absolute, contribution_relative, cos2 and coordinate for species. For PCoA, NMDS and dbRDA, species_projection supports centered_centroid, centroid_directional_share, correlation and correlation_squared; species_fit supports r2_selected and adj_r2_selected. For linear RDA, CCA and dbRDA, environment_associations supports lc_correlation, wa_correlation, lc_cos2, relative_lc_squared, partial_lc_correlation, partial_wa_correlation and partial_lc_cos2. Only simple numeric/factor formulas and standard fit settings can be replayed. No permutation tests are refitted. Spatial or crossed dependence, site-specific intervals, CAP, DCA and nonlinear CCA are outside this contract.

Pairs bootstrap uses rows for independent units, independent rows within fixed blocks, or entire independent clusters for clustered/repeated sampling without additional blocks. It does not establish the validity of that sampling design. Spectral axes are matched by sign at fixed eigenvalue order; a Procrustes rotation is diagnostic only. Near ties, changes in order or weak correspondence are rejected. NMDS uses full orthogonal alignment without dilation and requires repeated best solutions. Directional shares and cos2 require unchanged full positive basis rank, which may substantially limit PCoA availability. No failed draw is replaced. Ranking uses finite reference candidates per axis; if any competitor is missing, the entire ranking for that axis is unavailable in that draw. Quantiles are conditional on valid draws, not simultaneous coverage or significance tests. Low counts and selection of successful draws may affect coverage; inspect all diagnostics.}
\examples{
data(dune, package="vegan")
f <- EO_ca(dune)
d <- EO_design_audit(rownames(dune))
b <- EO_metric_bootstrap(f, "contributions", "contribution_relative",
  axes=1, design=d, B=9, seed=1)
head(b$summary)
b$audit
}
