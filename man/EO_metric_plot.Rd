\name{EO_metric_plot}
\alias{EO_metric_plot}
\title{Plot declared ordination metrics}
\usage{
EO_metric_plot(table, metric,
  style = c("lollipop", "bar", "heatmap", "cumulative", "pareto", "circle"),
  top_n = NULL, ties = c("include", "first"), min_cos2 = NULL,
  min_prevalence = NULL, min_r2 = NULL,
  rarity = c("all", "rare", "nonrare"), absolute = FALSE,
  lang = c("en", "pt"), base_size = 11)
}
\arguments{
\item{table}{Unranked data frame from an explicit EO_table metric view.}
\item{metric}{Numeric metric from EO_metric_dictionary.}
\item{style}{Lollipop, bar, heatmap, cumulative, Pareto or LC correlation circle.}
\item{top_n, ties, min_cos2, min_prevalence, min_r2, rarity, absolute}{Display ranking arguments passed to EO_rank_table. Circle disallows these filters; cumulative and Pareto allow only top_n and ties, with signed ranking on nonnegative shares.}
\item{lang}{Language of titles, captions and alternative text.}
\item{base_size}{Base theme font size in points.}
}
\description{Produce publication graphics from explicitly declared metrics, preserving values, signs, units and denominators.}
\value{A ggplot with displayed source rows in attribute \code{eo_metric_data}, ranking metadata in \code{eo_metric_ranking}, and alternative text in \code{eo_alt_text}. Circle pairs are also available in \code{eo_circle_data}.}
\details{Values are never renormalized or replaced by ranks. Pareto requires finite nonnegative input shares summing to one per axis. Bars and cumulative points use the same proportion scale; exact ties can share the end-of-tie cumulative value. A circle requires two paired LC correlation columns and verified weighted orthogonality from \code{EO_table(object, "environment_associations")}. It plots design columns, including contrasts, not native biplot scores or independent effects. Undefined pairs are omitted. Cumulative plots use finite nonnegative additive metrics within axes and preserve input totals, even if the input is incomplete. Heatmap blanks denote undisplayed cells, not zero values. No inference, fitting or transformation of original data is performed. Percentage labels do not alter numeric values. Export using \code{EO_save_plot}. Dense labels may need a larger figure or fewer displayed entities.}
\examples{
data(dune, package="vegan")
f <- EO_ca(dune)
d <- EO_table(f, "contributions", entity="species", axes=1:2)
EO_metric_plot(d, "contribution_relative", top_n=5, lang="pt")
EO_metric_plot(d, "cos2", style="heatmap", top_n=5)
}
