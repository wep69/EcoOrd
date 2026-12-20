\name{EO_ordination_2d}
\alias{EO_ordination_2d}
\title{Auditable two-dimensional unconstrained ordination}
\usage{EO_ordination_2d(object, axes = c(1, 2), group = NULL,
  species = c("none", "native", "supplementary"), scaling = 1,
  centroid = FALSE, region = c("none", "hull", "dispersion", "confidence"),
  level = .95, design = NULL, trajectory = NULL, time = NULL,
  labels = c("none", "sites", "species", "both"),
  label_metric = c("distance", "contribution_relative", "cos2"),
  max_labels = 10, min_sep = .07, lang = c("en", "pt"), decimal_mark = NULL)}
\arguments{
\item{object}{Fitted CA, DCA, PCoA or NMDS object.}
\item{axes}{Two distinct positive integer positions.}
\item{group}{Optional groups in score order; named vectors must match exactly.}
\item{species}{None, native stored scores or unexpanded supplementary centroids for PCoA/NMDS.}
\item{scaling}{CA scaling 1 or 2; ignored for other methods.}
\item{centroid}{Draw unweighted group means.}
\item{region}{None, observed convex hull, dispersion or conditional confidence ellipse.}
\item{level}{Nominal ellipse probability.}
\item{design}{Matching independent-unit EO_design_audit result required for confidence regions.}
\item{trajectory}{Optional trajectory ID per observation.}
\item{time}{Numeric, Date or POSIXct time per observation; unique within trajectory.}
\item{labels}{Select labels for sites, species, both or neither.}
\item{label_metric}{Distance from plotted origin, summed relative contributions or summed cos2. Intrinsic metrics require a supported basis.}
\item{max_labels}{Maximum number of candidate labels across entities.}
\item{min_sep}{Minimum separation in units of the maximum coordinate range.}
\item{lang}{English or Brazilian Portuguese.}
\item{decimal_mark}{Decimal separator; default follows language.}
}
\value{A ggplot with an \code{eo_2d_data} attribute containing site and species coordinates, group centroids, regions, trajectories, candidate labels and audit. The text layer may suppress overlapping candidates at rendering.}
\description{Creates a two-dimensional plot using fitted coordinates without refitting or rescaling the axes.}
\details{Centroids are unweighted even for CA. The fitted normal dispersion ellipse is a descriptive contour, not a confidence region or empirical coverage guarantee. The conditional Hotelling mean region assumes independent bivariate normal coordinates in a fixed map and does not account for estimation of the axes. It is not an unconditional confidence region for the ordination. Non-independent designs are rejected for this option. Neither overlap nor separation tests groups. Degenerate groups are recorded in the audit, not replaced by artificial ellipses. Native and supplementary species scores are not interchangeable. Labels never filter points.}
\examples{
data(dune, package="vegan")
data(dune.env, package="vegan")
f <- EO_pcoa(dune, distance="bray", correction="lingoes")
p <- EO_ordination_2d(f, group=dune.env$Management,
                      species="supplementary", region="hull", lang="pt")
attr(p,"eo_2d_data")$audit
}
