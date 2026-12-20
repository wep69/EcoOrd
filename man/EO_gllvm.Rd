\name{EO_gllvm}
\alias{EO_gllvm}
\alias{EO_mvabund}
\alias{EO_table.EO_gllvm}
\alias{EO_table.EO_mvabund}
\title{Pilot model-based community analysis}
\usage{
EO_gllvm(x, environment = NULL,
  family = c("negative.binomial", "poisson", "binomial"),
  k = 2L, n_init = 3L, method = c("VA", "LA"), independent = FALSE,
  rationale = NULL, seed = NULL, lang = c("en", "pt"))
EO_mvabund(x, environment,
  family = c("negative.binomial", "poisson", "binomial"),
  B = 0L, adjust = c("holm", "BH", "BY", "none"), independent = FALSE,
  rationale = NULL, seed = NULL, lang = c("en", "pt"))
\method{EO_table}{EO_gllvm}(object, what = c("diagnostics", "sites", "species",
  "residuals", "observed"), ...)
\method{EO_table}{EO_mvabund}(object, what = c("diagnostics", "tests", "species",
  "coefficients", "residuals", "observed"), ...)
}
\arguments{
\item{x}{Raw nonnegative integer site by species matrix. Binary only for binomial. Constant species are refused; all-zero sites are retained.}
\item{environment}{Data frame of numeric or factor predictors with exact site row names in the same order. All columns enter additively with intercept. NULL is allowed for GLLVM.}
\item{family}{Response family selected explicitly.}
\item{k}{Fixed number of unconstrained latent dimensions.}
\item{n_init}{Number of initial fits.}
\item{method}{Variational or Laplace approximation.}
\item{independent}{Explicit declaration of independent sites; not a certificate of independence.}
\item{rationale}{Scientific justification for independence and sampling.}
\item{seed}{Optional integer seed; stored with the vector of GLLVM start seeds.}
\item{lang}{Interpretation language.}
\item{B}{PIT-trap resampling draws, zero for descriptive fit or at least 19 for inference.}
\item{adjust}{Holm, BH, BY or no adjustment over the species-level global tests.}
\item{object}{Fitted object.}
\item{what}{Table name.}
\item{...}{Ignored.}
}
\description{Pilot adapters to optional gllvm and mvabund for independent observations with equal sampling effort. No silent data transformation, filtering, or family selection.}
\details{GLLVM fits species-specific fixed effects and unconstrained latent variables. Latent scores and loadings are not classical inertia or cos-squared contributions. The reported optimizer convergence flag and gradient do not certify convergence. Hessian and standard errors are not evaluated in the pilot. The residual table uses the link scale for fitted predictors and randomized quantile residuals. mvabund compares intercept-only and full additive models with a likelihood-ratio statistic and PIT-trap resampling; this is not simple label permutation. Species tests address all predictors jointly. Raw p-values and approximate Monte Carlo errors are withheld when the engine count, finite null statistics or diagnostic evidence are incomplete. Adjusted p-values have no individual binomial Monte Carlo error. BH requires suitable dependence assumptions; BY allows arbitrary dependence, conditional on valid raw tests. No offsets, unequal effort, repeated measures, random effects, automatic model selection, per-term inference or calibrated confidence intervals are provided. Review residual plots, separation, gradients and dispersion before scientific use. The observed variance-to-mean ratio is descriptive, not a fitted dispersion test.}
\value{An EO_gllvm or EO_mvabund list with native model, engine version, tables, warnings and interpretation. Table methods return data frames.}
\references{Korhonen et al. (2025), PeerJ, \doi{10.7717/peerj.20338}; Wang et al. (2012), Methods in Ecology and Evolution, \doi{10.1111/j.2041-210X.2012.00190.x}.}
\examples{
\donttest{
if (requireNamespace("gllvm", quietly = TRUE)) {
  set.seed(42)
  x <- matrix(stats::rpois(120, 4), 30, 4,
    dimnames = list(paste0("P", 1:30), paste0("sp", 1:4)))
  e <- data.frame(tr = factor(rep(c("A", "B"), each = 15)), row.names = rownames(x))
  z <- try(EO_gllvm(x, family = "poisson", k = 2, independent = TRUE,
    rationale = "Simulated independent sites", seed = 42), silent = TRUE)
  if (inherits(z, "EO_gllvm")) EO_table(z, "diagnostics")
}
if (requireNamespace("mvabund", quietly = TRUE)) {
  set.seed(42)
  x <- matrix(stats::rpois(120, 4), 30, 4,
    dimnames = list(paste0("P", 1:30), paste0("sp", 1:4)))
  e <- data.frame(tr = factor(rep(c("A", "B"), each = 15)), row.names = rownames(x))
  z <- EO_mvabund(x, e, family = "poisson", independent = TRUE,
    rationale = "Simulated independent sites", seed = 42)
  EO_table(z, "coefficients")
}
}
}
