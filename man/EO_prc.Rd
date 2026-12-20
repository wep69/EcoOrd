\name{EO_prc}
\alias{EO_prc}
\title{Principal response curves for complete repeated profiles}
\usage{
EO_prc(x, treatment, time, unit_id, reference, block = NULL,
  time_levels = NULL, transform = c("none", "log1p", "hellinger"),
  permutations = NULL, axis = 1L, lang = c("en", "pt"))
}
\arguments{
\item{x}{Nonnegative numeric observations by species matrix.}
\item{treatment}{Treatment per observation, constant within each unit.}
\item{time}{Sampling time per observation. Numeric times are sorted, factor levels retained.}
\item{unit_id}{Independent experimental unit for each observation.}
\item{reference}{Explicit observed reference treatment label.}
\item{block}{Optional randomization block per observation, constant within unit.}
\item{time_levels}{Explicit chronological ordering of observed times; required for character times.}
\item{transform}{None, log1p, or Hellinger transformation, explicitly chosen.}
\item{permutations}{NULL for descriptive fit or an explicit EO_permutation_plan preserving whole profiles, time positions and blocks.}
\item{axis}{Available positive constrained axis for curves and weights.}
\item{lang}{Interpretation language.}
}
\description{Wraps vegan::prc and extracts site-scaled canonical curves and species weights relative to the reference treatment.}
\details{Requires complete repeated profiles, at least two times and two independent units per treatment. Blocks constrain permutation indices, not the fitted model. Numeric permutation counts are refused. The global test covers treatment and treatment-by-time variation after conditioning on time. The first-axis test is separate; neither is an isolated interaction test. No multiplicity adjustment is applied. Nonfinite or unverified null statistics suppress p-values. The Monte Carlo SE is approximate for sampled permutations. Whole-profile permutation checks do not certify residual exchangeability. Curves are categorical time contrasts, not interpolated predictions. Relative squared weights sum to 100 percent but are not cos-squared, species-level effects or tests. Axis signs are arbitrary. Bootstrap and general report integration are pending.}
\value{An EO_prc object with engine, curves, species, inertia, axes, tests, engine_tests, test_errors, audit, settings and interpretation.}
\references{Van den Brink PJ and ter Braak CJF (1999). Environmental Toxicology and Chemistry 18:138-148. \doi{10.1002/etc.5620180207}.}
\examples{
set.seed(12)
u <- rep(1:6, each = 3)
t <- rep(1:3, 6)
g <- rep(rep(c("control", "treated"), each = 3), each = 3)
x <- matrix(rpois(18 * 4, 10), 18, 4)
z <- EO_prc(x, g, t, u, reference = "control")
EO_table(z, "curves")
EO_plot_prc(z)
}
