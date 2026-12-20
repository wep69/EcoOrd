\name{EO_publication_table}
\alias{EO_publication_table}
\title{Prepare a scientific publication table}
\usage{
EO_publication_table(object, what = NULL, table_args = list(),
  lang = c("en", "pt"), decimal_mark = NULL, digits = 4L,
  notation = c("fixed", "significant", "scientific"),
  headers = NULL, units = NULL, title = NULL, notes = character())
}
\arguments{
\item{object}{A data frame, fitted EcoOrd table-bearing object, EO_interpretation or EO_metric_bootstrap object. Matrix views require explicit data-frame conversion.}
\item{what}{Exact output name in EO_capabilities()$tables; NULL uses the EO_table default. See \code{EO_publication_catalog()} for original and additional stored test views. For fitted objects, interpretation_metrics and interpretation_tests use stored interpretation. For EO_interpretation choose metrics or tests; for EO_metric_bootstrap choose summary or audit. NULL selects metrics or summary respectively.}
\item{table_args}{Named list of display arguments for EO_table. Only axes, entity, min_prevalence, min_r2 and x are permitted where applicable.}
\item{lang}{Language for generated labels and notes, en or pt.}
\item{decimal_mark}{NULL for language default, or dot or comma.}
\item{digits}{Number of decimal places (fixed) or significant digits (significant/scientific), from 1 to 15.}
\item{notation}{Fixed, significant or scientific notation. Nonzero numbers that would display as zero in fixed notation use scientific notation.}
\item{headers,units}{Optional named character overrides by original column key.}
\item{title}{Optional title, preserved literally; NULL uses a bilingual method/view title for fitted or stored results.}
\item{notes}{Additional literal editorial notes.}
}
\value{An EO_publication_table list with unchanged \code{data}, character \code{display}, column \code{schema} (key, header, unit, role, unit_label, storage and missing count), \code{notes}, \code{source} and formatting \code{settings}. No model or test runs.}
\description{Keep original values separate from editorial strings and column metadata.}
\details{Numeric columns are never rescaled, including proportions and signed adjusted fractions. P-value field names do not certify adjustment provenance. Unknown headers and units are not inferred. Interval endpoints are not recomputed. NA, NaN and infinite values are distinct. Existing character data, identifiers, row names and source attributes are preserved. Exporters must escape literal text for their target format; this function does not create files or modify global options. Formatting is limited to simple atomic columns, factors, Date and POSIXct.}
\examples{
data(dune, package="vegan")
f <- EO_ca(dune)
t <- EO_publication_table(f, lang="pt", digits=3)
t$display
t$schema
EO_publication_table(data.frame(p_raw=c(.05, 1e-9),
  p_adjusted=c(.1, 2e-9), mc_se=c(.007, NA)), notation="fixed")$display
}
