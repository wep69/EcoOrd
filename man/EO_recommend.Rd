\name{EO_recommend}
\alias{EO_recommend}
\title{Conditional method guidance without fitting}
\usage{
EO_recommend(x, goal = c("explore", "environment", "groups",
  "discrimination", "temporal", "spatial", "traits", "indicator",
  "decomposition", "latent", "community"),
  data_type = c("auto", "count", "binary", "abundance", "traits"),
  environment = NULL, grouping = NULL, design = NULL,
  gradient_length = NULL, traits = NULL, equal_effort = NA,
  lang = c("en", "pt"))
}
\arguments{
\item{x}{Finite numeric matrix or data frame of sites by variables.}
\item{goal}{Scientific question: exploration, environment, groups, discrimination, temporal response, spatial structure, functional traits, indicator associations, decomposition, latent models, or community GLM inference.}
\item{data_type}{Declared measurement type. Auto detects numerical patterns only. Declare quantitative traits explicitly.}
\item{environment}{Optional aligned site by predictor table.}
\item{grouping}{Optional group per site.}
\item{design}{Optional result of \code{EO_design_audit()} with identical site IDs in order.}
\item{gradient_length}{Optional first detrended and rescaled DCA gradient length in SD units. Not estimated here.}
\item{traits}{Optional species by trait table, with species IDs matching x columns.}
\item{equal_effort}{Logical or NA if unknown. Declaration, not a test.}
\item{lang}{English or Portuguese.}
}
\description{Descriptive data checks and conditional candidates based on the question, data and declared design. No fit, RNG, transformations, corrections, or selection.}
\details{Candidate status conditional does not certify method eligibility or exchangeability. Blocked indicates a missing prerequisite or engine. No packages are installed. DCA thresholds are heuristic. The distance options are not rankings. PCA and classical discriminant analysis are routed outside EcoOrd. A declaration of independent units does not establish randomization or valid inference.}
\value{List with profile, methods, distances, design_status, inference_certified (always false), cautions and next_steps, of class EO_recommend.}
\examples{
data(dune, package = "vegan")
EO_recommend(dune, goal = "explore", lang = "pt")$methods
}
