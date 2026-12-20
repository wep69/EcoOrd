\name{EO_interpret}
\alias{EO_interpret}
\title{Bilingual scientific interpretation of fitted results}
\usage{EO_interpret(object, lang = NULL, alpha = 0.05, digits = 4L, max_rows = 10L)}
\arguments{
\item{object}{A fitted EcoOrd object listed by \code{EO_capabilities()}, or an EO_test, EO_envfit or EO_cca_compare object.}
\item{lang}{Language, \code{"pt"} or \code{"en"}. Defaults to the stored language, otherwise English.}
\item{alpha}{Reference threshold for reading reported p-values, not a new test or selection rule.}
\item{digits}{Significant digits for narrative display, 2 to 10.}
\item{max_rows}{Maximum number of metrics and tests in each narrative section. Tables retain all rows.}
}
\description{Summarize stored results without refitting, performing tests, selecting axes or changing the fitted object. Descriptive metrics, raw and adjusted p-values, Monte Carlo error and cautions are distinct.}
\details{Identifiers and stable machine-readable column names remain unchanged across languages. The count_basis column distinguishes requested counts, generated counts, engine-reported counts, conditional counts and counts per component. Monte Carlo error refers to raw p-values only and is not uncertainty of an effect estimate. Missing quantities are not estimated automatically. The original object and its native tables remain authoritative.}
\value{An EO_interpretation list with method, lang, alpha, metrics, tests, ordination, inference and complementary (method-specific diagnostics), cautions and text. Numerical values retain their scale.}
\examples{
data(dune, package = "vegan")
fit <- EO_ca(dune)
result <- EO_interpret(fit, lang = "pt")
result$text
}
