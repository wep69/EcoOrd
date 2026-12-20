\name{EO_indicator}
\alias{EO_indicator}
\alias{EO_simper}
\alias{EO_table.EO_indicator}
\alias{EO_table.EO_simper}
\title{Indicator species and SIMPER}
\usage{
EO_indicator(x, grouping, func = c("IndVal.g", "IndVal"),
  max_order = 1L, permutations = 999, exchangeable = FALSE,
  rationale = NULL, adjust = c("holm", "BH", "BY", "none"),
  seed = NULL, lang = c("en", "pt"))
EO_simper(x, grouping, permutations = 0L, exchangeable = FALSE,
  rationale = NULL, adjust = c("holm", "BH", "BY", "none"),
  seed = NULL, lang = c("en", "pt"))
\method{EO_table}{EO_indicator}(object, what = c("species", "patterns"), ...)
\method{EO_table}{EO_simper}(object, what = c("species", "pairs"), ...)
}
\arguments{
\item{x}{Nonnegative site by species matrix or data frame with at least two species and no empty margins.}
\item{grouping}{Group labels in site order, with at least two sites per group.}
\item{func}{Group-equalized IndVal.g or site-weighted IndVal.}
\item{max_order}{Maximum order of group combinations, between one and the number of groups minus one.}
\item{permutations}{Positive count or EO_permutation_plan. SIMPER also accepts zero for description only.}
\item{exchangeable}{Explicit affirmation that the label permutations are justified.}
\item{rationale}{Nonempty scientific rationale for inferential runs.}
\item{adjust}{Multiplicity adjustment across all species or all species by pair tests, including unavailable tests in the family size.}
\item{seed}{Optional random seed when generating a plan.}
\item{lang}{Interpretation language.}
\item{object}{EO_indicator or EO_simper object.}
\item{what}{Requested table.}
\item{...}{Ignored.}
}
\description{Delegate indicator analysis to optional indicspecies and SIMPER to vegan. No automatic transformations or species removal.}
\details{Indicator analysis reports A, B, their product, and the engine's square root of the product. The p-value tests the best combination search for each species. The all-groups combination is excluded. The patterns table is descriptive. SIMPER partitions mean between-group Bray-Curtis dissimilarity; percentages are undefined for zero overall dissimilarity. Nonfinite average-to-SD ratios are conservatively excluded from inference. Optional SIMPER permutation tests address contributions, not species-specific mean contrasts. High abundance and high variability may dominate contributions. No automatic selection or causal interpretation. Explicit plans must match site IDs and change group membership for at least one draw. Exchangeability is not certified. Holm controls family-wise error under valid individual tests; BH needs appropriate dependence assumptions; BY allows arbitrary dependence. Raw p-values have plug-in Monte Carlo standard errors based on supplied draws (SIMPER count is checked against the engine attribute); no adjusted-p Monte Carlo errors are claimed. Engine null statistics are not exposed. Exact enumeration removes Monte Carlo sampling error conditional on valid draws and plan metadata.}
\value{Objects with full tables, engine result, plan, family size, interpretation, and engine version. Table methods return data frames.}
\references{De Caceres and Legendre (2009), Ecology, \doi{10.1890/08-1823.1}; De Caceres et al. (2010), Oikos, \doi{10.1111/j.1600-0706.2010.18334.x}; Warton et al. (2012), Methods in Ecology and Evolution, \doi{10.1111/j.2041-210X.2011.00127.x}.}
\examples{
\donttest{
if (requireNamespace("indicspecies", quietly = TRUE)) {
  set.seed(42)
  x <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
    dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
  g <- factor(rep(c("A", "B"), each = 6))
  z <- EO_indicator(x, g, permutations = 99, exchangeable = TRUE,
    rationale = "Simulated randomized plots", seed = 42)
  EO_table(z)
}
set.seed(42)
x <- matrix(stats::rpois(60, 6) + 1L, 12, 5,
  dimnames = list(paste0("P", 1:12), paste0("sp", 1:5)))
g <- factor(rep(c("A", "B"), each = 6))
EO_table(EO_simper(x, g))
}
}
