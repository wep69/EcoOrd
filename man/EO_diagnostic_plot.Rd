\name{EO_diagnostic_plot}
\alias{EO_diagnostic_plot}
\title{Auditable diagnostic and sensitivity plots}
\usage{EO_diagnostic_plot(object, view=c("scree","spectrum","shepard",
  "shepard_residuals","stress","vif","similarity","residuals","alignment",
  "omission","stability","rank_frequency"), max_axes=10L, scenario=NULL,
  vif_reference=10, lang=c("en","pt"), decimal_mark=NULL,
  preset=c("publication","minimal","presentation"))}
\arguments{
\item{object}{Fitted EcoOrd object, EO_sensitivity or EO_metric_bootstrap result.}
\item{view}{Diagnostic view, see details.}
\item{max_axes}{Maximum axes displayed in the scree plot. Does not truncate the signed spectrum or change denominators.}
\item{scenario}{Name of a two-dimensional scenario for alignment display.}
\item{vif_reference}{Positive descriptive reference threshold.}
\item{lang}{English or Brazilian Portuguese.}
\item{decimal_mark}{Point or comma; defaults to language.}
\item{preset}{Graphic theme.}}
\description{Plots existing diagnostics without fitting or resampling.}
\details{Views by class: CA, DCA, PCoA, RDA, dbRDA, CCA: scree; PCoA and dbRDA: spectrum; NMDS: shepard, shepard_residuals, stress; RDA, dbRDA, CCA: vif; EO_sensitivity: similarity, residuals, alignment, omission; EO_metric_bootstrap: stability, rank_frequency. Broken-stick and Kaiser-Guttman references appear only when admissible. Stress-screen ranges are descriptive, not confidence intervals. Pair residuals are not site influence statistics. Infinite VIF values are listed in the caption and audit, not capped. Omission uses explicitly supplied single-site deletion scenarios. Rank frequencies below the stored validity threshold are withheld, but retained in the source audit.}
\value{An editable ggplot with alternative text and an eo_diagnostic_data audit attribute.}
\examples{
data(dune, package="vegan")
fit <- EO_pcoa(dune, distance="bray", correction="lingoes")
EO_diagnostic_plot(fit,"scree",lang="pt")
}
