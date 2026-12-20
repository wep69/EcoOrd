\name{EO_rlq}
\alias{EO_rlq}
\alias{EO_table.EO_rlq}
\title{Three-table RLQ ordination}
\usage{
EO_rlq(R, L, Q, axes = 2L, presence_absence = FALSE, lang = c("en", "pt"))
\method{EO_table}{EO_rlq}(object,
  what = c("axes", "sites", "species", "environment", "traits"), ...)
}
\arguments{
\item{R}{Site by environmental variable data. Numeric variables or unordered factors.}
\item{L}{Nonnegative site by species matrix or data frame with no empty margins.}
\item{Q}{Species by trait data. Numeric variables or unordered factors.}
\item{axes}{Positive integer count of retained dimensions.}
\item{presence_absence}{Explicitly transform L into presence and absence.}
\item{lang}{Interpretation language.}
\item{object}{EO_rlq object.}
\item{what}{Requested table.}
\item{...}{Ignored.}
}
\description{Delegates RLQ to ade4 using correspondence analysis of L and weighted Hill-Smith analyses of R and Q.}
\details{Rows of R and Q must match the row and column identifiers of L in order. Missing, constant, ordered or unsupported variables and unused factor levels are refused. Eigenvalue percentages refer to total RLQ co-inertia, not abundance explained. Scores have panel-specific geometry and arbitrary signs. No standalone PCA or inference is added.}
\value{EO_rlq object with engine, input and duality diagrams, axis and score tables, bilingual interpretation and engine version. The table method returns a data frame.}
\references{Dray et al. (2014). Ecology. \doi{10.1890/13-0196.1}.}
\examples{
\donttest{
if (requireNamespace("ade4", quietly = TRUE)) {
  set.seed(42)
  L <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
    dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
  R <- data.frame(pH = runif(12), moisture = runif(12), row.names = rownames(L))
  Q <- data.frame(height = runif(5), mass = runif(5), row.names = colnames(L))
  z <- EO_rlq(R, L, Q)
  EO_table(z)
}
}
}
