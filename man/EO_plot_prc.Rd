\name{EO_plot_prc}
\alias{EO_plot_prc}
\title{Plot principal response curves or species weights}
\usage{EO_plot_prc(object, what = c("curves", "species"), top_n = 15L, lang = c("en", "pt"))}
\arguments{
\item{object}{EO_prc object.}
\item{what}{Curves or species weights.}
\item{top_n}{Positive maximum number of species displayed, ranked by absolute weight.}
\item{lang}{Label and alternative-text language.}
}
\description{Displays contrasts on a categorical time axis or signed species weights. No uncertainty intervals are implied.}
\value{Editable ggplot object with alternative text.}
\examples{
set.seed(42)
u <- rep(1:6, each = 3)
tt <- rep(1:3, 6)
g <- rep(rep(c("Control", "Treatment"), each = 3), each = 3)
x <- matrix(stats::rpois(90, 10) + 1L, 18, 5)
rownames(x) <- paste0("P", 1:18)
colnames(x) <- paste0("sp", 1:5)
z <- EO_prc(x, g, tt, u, reference = "Control")
EO_plot_prc(z)
}
