\name{EO_plot_model}
\alias{EO_plot_model}
\title{Model-based diagnostic and latent score graphics}
\usage{EO_plot_model(object, type = c("residuals", "qq", "sites", "species"),
  axes = 1:2, lang = c("en", "pt"))}
\arguments{
\item{object}{EO_gllvm or EO_mvabund object.}
\item{type}{Residuals versus fitted, Q-Q, site scores or species loadings. The last two require GLLVM.}
\item{axes}{Two distinct fitted latent dimensions.}
\item{lang}{Plot language.}
}
\description{Editable diagnostic or score graphics with alternative text. Only finite residual pairs are plotted. Score graphics require a positive engine convergence flag.}
\value{A ggplot object.}
\examples{
\donttest{
if (requireNamespace("mvabund", quietly = TRUE)) {
  set.seed(42)
  x <- matrix(stats::rpois(120, 4), 30, 4,
    dimnames = list(paste0("P", 1:30), paste0("sp", 1:4)))
  e <- data.frame(tr = factor(rep(c("A", "B"), each = 15)), row.names = rownames(x))
  z <- EO_mvabund(x, e, family = "poisson", independent = TRUE,
    rationale = "Simulated independent sites", seed = 42)
  EO_plot_model(z, "qq")
}
}
}
