\name{EO_permdisp}
\alias{EO_permdisp}
\alias{EO_permanova_diagnostic}
\title{Multivariate dispersion and joint one-factor PERMANOVA diagnostics}
\usage{
EO_permdisp(x, grouping, distance = "bray", type = c("median", "centroid"),
  bias.adjust = FALSE, sqrt.dist = FALSE, add = FALSE, permutations = 999,
  seed = NULL, strata = NULL, lang = c("en", "pt"), alpha = 0.05)
EO_permanova_diagnostic(x, grouping, distance = "bray",
  type = c("median", "centroid"), bias.adjust = FALSE, sqrt.dist = FALSE,
  add = FALSE, permutations = 999, seed = NULL, strata = NULL,
  lang = c("en", "pt"), alpha = 0.05)
}
\arguments{
\item{x}{Community matrix or dist object.}
\item{grouping}{Group for each site, in site order. At least two sites per group.}
\item{distance}{Dissimilarity for community matrices.}
\item{type}{Spatial median or centroid.}
\item{bias.adjust}{Apply small-sample correction.}
\item{sqrt.dist}{Take square roots of dissimilarities.}
\item{add}{FALSE, TRUE (Lingoes), "lingoes" or "cailliez".}
\item{permutations}{Positive count or explicit EO_permutation_plan.}
\item{seed}{Optional seed.}
\item{strata}{Optional blocks for numeric permutation input.}
\item{lang}{Interpretation language, en or pt.}
\item{alpha}{Descriptive significance threshold.}
}
\description{Wraps vegan's betadisper and permutest. The joint function fits one-factor PERMANOVA on the same distance geometry and reports separate hypotheses.}
\details{Shared permutation indices do not establish residual exchangeability for both hypotheses. No automatic pretest or adjustment across hypotheses is performed. Full enumeration removes Monte Carlo sampling error, not inferential uncertainty. Non-finite permutation statistics or degenerate residual variance suppress dispersion inference. Pairwise tests and multifactor dispersion models are not implemented.}
\value{An EO_test object. Dispersion returns group summaries, observed site distances, engine objects, permutation counts, warnings, interpretation and settings. Joint diagnostics return the original PERMANOVA table plus dispersion and joint_table.}
\references{Anderson MJ (2006). Distance-based tests for homogeneity of multivariate dispersions. Biometrics. \doi{10.1111/j.1541-0420.2005.00440.x}.}
\examples{
data(dune, package = "vegan")
data(dune.env, package = "vegan")
z <- EO_permanova_diagnostic(dune, dune.env$Management,
  permutations = 99, seed = 1)
EO_table(z)
EO_plot_dispersion(z)
}
