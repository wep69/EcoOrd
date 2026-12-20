\name{EO_plot_species_association}
\alias{EO_plot_species_association}
\title{Species association and contribution graphics}
\usage{
EO_plot_species_association(object, type = c("lollipop", "bar", "heatmap"),
  top_n = 15L, lang = c("en", "pt"))
}
\arguments{
\item{object}{EO_indicator or EO_simper object.}
\item{type}{Lollipop, bar or heatmap.}
\item{top_n}{Maximum species ranked by their largest finite displayed metric across patterns or pairs.}
\item{lang}{Plot language.}
}
\description{Visualize IndVal or relative SIMPER contribution using an editable ggplot with alternative text. Ranking for display does not change the multiplicity family.}
\value{A ggplot object.}
\examples{
set.seed(42)
x <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
  dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
g <- factor(rep(c("A", "B"), each = 6))
z <- EO_simper(x, g)
EO_plot_species_association(z)
}
