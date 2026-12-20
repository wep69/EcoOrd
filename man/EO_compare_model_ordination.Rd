\name{EO_compare_model_ordination}
\alias{EO_compare_model_ordination}
\title{Descriptive agreement with a classical configuration}
\usage{EO_compare_model_ordination(object, scores)}
\arguments{
\item{object}{EO_gllvm fit with engine-reported convergence.}
\item{scores}{Numeric classical score matrix with matching site IDs, order and dimensions.}
}
\description{Symmetric Procrustes correlation as descriptive agreement. No significance or automatic choice between models. Degenerate configurations yield NA.}
\value{A data frame.}
\examples{
\donttest{
if (requireNamespace("gllvm", quietly = TRUE)) {
  set.seed(42)
  x <- matrix(stats::rpois(120, 4), 30, 4,
    dimnames = list(paste0("P", 1:30), paste0("sp", 1:4)))
  e <- data.frame(tr = factor(rep(c("A", "B"), each = 15)), row.names = rownames(x))
  z <- try(EO_gllvm(x, family = "poisson", k = 2, independent = TRUE,
    rationale = "Simulated independent sites", seed = 42), silent = TRUE)
  if (inherits(z, "EO_gllvm") && isTRUE(z$diagnostics$engine_converged)) {
    f <- EO_pcoa(x, distance = "euclidean")
    EO_compare_model_ordination(z, f$site_scores[, 1:2, drop = FALSE])
  }
}
}
}
