\name{EO_constrained_2d}
\alias{EO_constrained_2d}
\title{Auditable constrained ordination biplots and triplots}
\usage{EO_constrained_2d(object, axes=1:2,
  site_scores=c("auto","lc","wa","both","canonical"), scaling=NULL,
  species=c("auto","none","native","supplementary"), x=NULL,
  environment=c("auto","none","native"), arrow_multiplier=1,
  env_top_n=NULL, env_metric=c("length","lc_cos2","relative_lc_squared"),
  group=NULL, labels=c("species","none","sites","both"),
  label_metric=c("distance","contribution_relative","cos2"), max_labels=10,
  annotation=TRUE, lang=c("en","pt"), decimal_mark=NULL)}
\arguments{
\item{object}{Fitted RDA, dbRDA, CCA, nonlinear CCA or Anderson-Willis CAP.}
\item{axes}{Two distinct positions in the positive constrained basis, or CAP canonical basis.}
\item{site_scores}{Auto (LC, or canonical for CAP), LC, WA, both, or canonical (CAP only).}
\item{scaling}{Native scaling 1 or 2; NULL selects 2 for constrained methods. CAP requires NULL.}
\item{species}{Auto (native when available), none, native or supplementary (dbRDA/CAP only).}
\item{x}{Optional named nonnegative community matrix for supplementary species.}
\item{environment}{Auto, none or native. CAP has no native environmental scores.}
\item{arrow_multiplier}{Single positive display multiplier, applied only to signed environmental arrows.}
\item{env_top_n}{Optional number of arrows retained; NULL retains every finite arrow.}
\item{env_metric}{Arrow length, summed LC cos2, or summed relative LC squared association (linear methods only for LC metrics).}
\item{group}{Optional groups in exact site order.}
\item{labels}{None, sites, species or both; environmental labels are separate.}
\item{label_metric}{Distance to origin, summed intrinsic contribution or summed intrinsic cos2.}
\item{max_labels}{Maximum number of candidate site/species labels.}
\item{annotation}{Display stored global inference and descriptive fit in plotmath.}
\item{lang}{English or Brazilian Portuguese.}
\item{decimal_mark}{Decimal point or comma; defaults to language.}
}
\description{Creates a two-dimensional view of fitted constrained or discriminant coordinates without refitting.}
\details{Only real positive constrained axes are used. LC and WA are distinguished;
paired segments are descriptive. Native scores are extracted with the same
scaling. Supplementary centroids are weighted averages in the displayed
single site basis and are not intrinsic species scores. No automatic arrow
enlargement; the common multiplier is recorded. Nonlinear strategy 2
magnitudes have no sign and are retained in the audit but never drawn as
arrows. CAP uses discriminant coordinates, not inertia. No new tests or
fits are executed. Labels are descriptive selections, not inference.}
\value{A ggplot with an eo_constrained_2d_data audit attribute.}
\examples{
data(dune, package="vegan")
data(dune.env, package="vegan")
f <- EO_cca(dune, ~ Management + A1, dune.env, permutations=19, seed=1)
p <- EO_constrained_2d(f, site_scores="both", lang="pt")
attr(p,"eo_constrained_2d_data")$inference
}
