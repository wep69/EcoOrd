\name{EO_permutation_plan}
\alias{EO_permutation_plan}
\title{Construct an explicit site permutation plan}
\usage{
EO_permutation_plan(design, permutations = 999, control = NULL,
                    seed = NULL, rationale = NULL)
}
\arguments{
\item{design}{An audit from \code{EO_design_audit()}.}
\item{permutations}{Requested positive number of non-observed permutations.}
\item{control}{A \code{permute::how()} object. Required for dependent designs.}
\item{seed}{Optional seed.}
\item{rationale}{Nonempty description of the randomization hypothesis for dependent designs.}
}
\description{Constructs and records index permutations using permute. Complete enumeration is distinguished from Monte Carlo sampling. Exchangeability is not certified by the plan.}
\value{An EO_permutation_plan list with indices, site IDs, requested and generated counts, unique counts, total admissible arrangements and mode.}
\details{Supply the plan as the permutations argument of EO_test, EO_envfit, EO_rda, EO_dbrda, EO_cca or EO_forward_sel. Site IDs must match exactly. Do not combine the plan with a separate strata argument. A dependent design requires explicit control and rationale; this is not proof of exchangeability. Exact plans report zero Monte Carlo error when the engine null distribution confirms the count. For envfit, valid counts by variable are not returned by vegan; the reported count is generated, and the Monte Carlo error is unavailable for exact plans. Sampled plans use the package's binomial plug-in approximation. The latter does not account for finite population correction. Unknown denominators yield NA.}
\examples{
a <- EO_design_audit(paste0("P", 1:6))
plan <- EO_permutation_plan(a, 19, seed = 1)
plan$n_generated
}
