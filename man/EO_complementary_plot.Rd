\name{EO_complementary_plot}
\alias{EO_complementary_plot}
\title{Auditable graphics for complementary ecological methods}
\usage{EO_complementary_plot(object, view=NULL, axes=1:2,
  selected=NULL, top_n=15L, alpha=0.05, lang=c("en","pt"),
  decimal_mark=NULL, preset=c("publication","minimal","presentation"))}
\arguments{
\item{object}{A fitted complementary EcoOrd object.}
\item{view}{Display name. NULL uses the method-specific default. See details.}
\item{axes}{Two distinct axes for RLQ or latent score panels.}
\item{selected}{Explicit MEM names for a spatial map.}
\item{top_n}{Positive integer limiting species in association displays and PRC weights.}
\item{alpha}{Threshold for marking stored fourth-corner p-values and a reference line in species-level tests.}
\item{lang}{English or Brazilian Portuguese.}
\item{decimal_mark}{Point or comma; defaults to language.}
\item{preset}{Publication, minimal or presentation theme.}
}
\description{Creates auditable graphics from stored results without fitting or testing.}
\details{Views by class (first is default): PRC: curves, species, inertia, axes;
PERMDISP and joint diagnostic: dispersion; dbMEM: spectrum, moran, map;
spatial RDA: fractions, moran, combined; RLQ: axes, environment, traits, sites, species;
fourth corner: heatmap; IndVal: components, lollipop, bar, heatmap;
SIMPER: cumulative, lollipop, bar, heatmap; GLLVM: residuals, qq, sites, species, observed;
mvabund: residuals, qq, observed, coefficients, species_p; variation partitioning: fractions.
Negative fractions and signed estimates are retained. Missing numeric values remain missing.
The audit stores original source and pre-statistic plot data, not jittered coordinates,
Q-Q quantiles or rendered boxplot summaries. The map source is the explicit MEM coordinate table.
Association, dispersion and residual graphics are descriptive. Numeric labels are formatted,
not rounded in the underlying data. When adjustment is none the p-value label identifies unadjusted values. No new test or resampling is performed.}
\value{An editable ggplot with an \code{eo_complementary_data} audit attribute and alternative text.}
\examples{
data(dune, package="vegan")
data(dune.env, package="vegan")
z <- EO_permdisp(dune, dune.env$Management, permutations=19, seed=1)
EO_complementary_plot(z, lang="pt")
}
