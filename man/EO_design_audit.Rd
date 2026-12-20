\name{EO_design_audit}
\alias{EO_design_audit}
\title{Audit site identity and declared experimental units}
\usage{
EO_design_audit(site_id, unit_id = site_id,
  design = c("independent", "blocked", "clustered", "repeated", "spatial"),
  block = NULL, time = NULL, coordinates = NULL)
}
\arguments{
\item{site_id}{Unique observation IDs in analysis order.}
\item{unit_id}{Experimental or sampling unit ID per observation.}
\item{design}{Declared dependence structure.}
\item{block}{Optional block ID per observation.}
\item{time}{Optional time per observation.}
\item{coordinates}{Optional finite numeric matrix with two columns in site order.}
}
\description{Diagnostic of identity and dependence before ordination. It does not reorder observations, construct permutations, fit a model or certify exchangeability.}
\value{List with counts, declared design, identity table, metadata, cautions and an explicit non-certification flag. The unrestricted-row candidate flag is only a preliminary screening result.}
\examples{
EO_design_audit(paste0("S", 1:6), rep(1:3, each = 2),
                design = "repeated", time = rep(1:2, 3))
}
