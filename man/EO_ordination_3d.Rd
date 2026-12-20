\name{EO_ordination_3d}
\alias{EO_ordination_3d}
\title{Auditable three-dimensional ordination and orthogonal projections}
\usage{EO_ordination_3d(object, axes=1:3,
  output=c("projections","interactive"),camera=c("orthographic","perspective"),
  require_justification=TRUE,site_scores=c("auto","lc","wa"),scaling=NULL,
  species=c("auto","none","native","supplementary"),x=NULL,
  environment=c("auto","none","native"),arrow_multiplier=1,group=NULL,
  centroid=FALSE,region=c("none","hull","dispersion","confidence"),level=.95,design=NULL,
  labels=c("none","sites","species","both"),label_metric=c("distance","contribution_relative","cos2"),
  max_labels=10,lang=c("en","pt"),decimal_mark=NULL,hover_metrics=FALSE)}
\arguments{
\item{object}{Fitted CA, DCA, PCoA, NMDS, RDA, dbRDA, CCA, nonlinear CCA or CAP.}
\item{axes}{Three distinct positive axis positions in increasing order.}
\item{output}{Static orthogonal projections or interactive Plotly widget.}
\item{camera}{Orthographic (default) or perspective camera for the widget.}
\item{require_justification}{Require the exploratory dimensionality criterion; FALSE warns and records override.}
\item{site_scores}{Auto, LC or WA for constrained methods; auto for other methods.}
\item{scaling}{Native scaling 1 or 2 for CA and constrained methods; NULL chooses defaults.}
\item{species}{Auto, none, native or supplementary species coordinates.}
\item{x}{Optional community matrix with exact site identity for supplementary coordinates.}
\item{environment}{Auto, none or native signed environmental scores.}
\item{arrow_multiplier}{Positive common display multiplier for environmental vectors.}
\item{group}{Optional groups in site order.}
\item{centroid}{Draw unweighted group centroids.}
\item{region}{None, projected hull (static only), dispersion or conditional confidence ellipsoid.}
\item{level}{Region level in (0,1).}
\item{design}{Matching independent-unit audit required for confidence regions.}
\item{labels}{None, sites, species or both.}
\item{label_metric}{Distance, intrinsic contribution relative or cos2; intrinsic metrics require a supported entity and basis.}
\item{max_labels}{Maximum number of site/species labels, not points.}
\item{lang}{English or Brazilian Portuguese.}
\item{decimal_mark}{Decimal point or comma; defaults to language.}
\item{hover_metrics}{Compute available intrinsic contributions and cos2 for the selected axes, for audit and optional widget hover. Never assign intrinsic metrics to supplementary species or WA sites.}
}
\description{Creates auditable three-dimensional interactive views and static orthogonal projections without refitting.}
\details{No refit or new test. Only positive constrained axes are eligible; CAP and NMDS do not have inertia percentages. The static view uses three orthogonal projections, with a common scale and no simulated depth. Confidence is conditional on a fixed map and assumes independent multivariate normal observations. The wireframe draws principal great circles; planar ellipses project the same 3D region. Projected hulls are not 3D hulls. Nonlinear unsigned magnitudes are never arrows.}
\value{A ggplot or plotly object with numerical audit attributes.}
\examples{
data(dune, package="vegan")
f <- EO_pcoa(dune, distance="bray", correction="lingoes")
p <- suppressWarnings(EO_ordination_3d(f, require_justification=FALSE))
attr(p,"eo_3d_data")$justification
}
