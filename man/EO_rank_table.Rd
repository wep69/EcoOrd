\name{EO_rank_table}
\alias{EO_rank_table}
\title{Rank and filter ordination metrics without renormalization}
\usage{
EO_rank_table(table, metric, top_n = NULL, ties = c("include", "first"),
  min_cos2 = NULL, min_prevalence = NULL, min_r2 = NULL,
  rarity = c("all", "rare", "nonrare"), absolute = FALSE,
  lang = c("en", "pt"))
}
\arguments{
\item{table}{Data frame from EO_table or the contribution interfaces.}
\item{metric}{Numeric metric named in EO_metric_dictionary.}
\item{top_n}{NULL or a positive integer per axis, or for the entire table without axes.}
\item{ties}{Include all exact ties at the cutoff, or first by stable entity ID.}
\item{min_cos2}{Minimum intrinsic cos2 or environmental lc_cos2, if present.}
\item{min_prevalence}{Minimum prevalence, if present.}
\item{min_r2}{Minimum selected-basis species R-squared, if present.}
\item{rarity}{Keep all, only rare, or only nonrare species using the stored flag.}
\item{absolute}{Rank by absolute magnitude rather than signed value.}
\item{lang}{Language of ranking metadata, en or pt.}
}
\description{Order entities by a declared metric, retaining original denominators and making display filters explicit.}
\value{Ranked subset with original metrics, rank_input, rank_eligible, rank_value and cumulative_input. Attributes record ranking and source metadata.}
\details{Nonfinite metrics and undefined active filters are excluded from the display. Ranks are competition ranks for ties='include' and ordinal ranks for ties='first'. Cumulative values are computed before filters and top_n, only for additive nonnegative metrics within axes. Exact ties share the end-of-tie cumulative value under ties='include'. Input tables already subsetted cannot recover omitted entities. No denominator, inference or model is changed.}
\examples{
data(dune, package="vegan")
f <- EO_ca(dune)
EO_rank_table(EO_table(f, "contributions", entity="species"),
              "contribution_relative", top_n=3)
}
