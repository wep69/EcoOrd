\name{EO_table.EO_prc}
\alias{EO_table.EO_prc}
\title{Tables of principal response curves}
\usage{\method{EO_table}{EO_prc}(object, what = c("axes", "curves", "species", "inertia", "tests"), ...)}
\arguments{
\item{object}{EO_prc object.}
\item{what}{Table to return.}
\item{...}{Ignored.}
}
\description{Extracts constrained-axis eigenvalues, treatment-time contrasts, species weights, inertia decomposition or permutation tests.}
\value{A data frame.}
\examples{
set.seed(42)
u <- rep(1:6, each = 3)
tt <- rep(1:3, 6)
g <- rep(rep(c("Control", "Treatment"), each = 3), each = 3)
x <- matrix(stats::rpois(90, 10) + 1L, 18, 5)
rownames(x) <- paste0("P", 1:18)
colnames(x) <- paste0("sp", 1:5)
z <- EO_prc(x, g, tt, u, reference = "Control")
EO_table(z, "curves")
}
