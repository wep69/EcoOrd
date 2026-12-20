\name{EO_metric_bootstrap_plot}
\alias{EO_metric_bootstrap_plot}
\title{Plot bootstrap estimates and percentile intervals}
\usage{
EO_metric_bootstrap_plot(object, top_n = NULL, lang = c("en", "pt"))
}
\arguments{
\item{object}{Result of \code{EO_metric_bootstrap}.}
\item{top_n}{Optional positive cutoff using the stored signed or magnitude ranking rule within each axis, including ties.}
\item{lang}{English or Portuguese labels.}
}
\description{Draw reference estimates and available conditional percentile intervals, displaying valid and attempted draw counts. Missing intervals are not drawn as zero-width confidence intervals.}
\value{A ggplot containing the displayed summary in attribute \code{eo_metric_data} and alternative text in \code{eo_alt_text}.}
\examples{
data(dune, package="vegan")
f <- EO_ca(dune)
b <- EO_metric_bootstrap(f, "contributions", "cos2", 1,
  EO_design_audit(rownames(dune)), B=9, seed=1)
EO_metric_bootstrap_plot(b, top_n=5)
}
