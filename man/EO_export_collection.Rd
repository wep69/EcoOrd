\name{EO_export_collection}
\alias{EO_export_collection}
\title{Export a collection of prepared scientific tables}
\usage{
EO_export_collection(tables, directory, formats = "html", lang = c("en", "pt"),
  longtable = TRUE, docx_options = list(), csv_options = list())
}
\arguments{
\item{tables}{Nonempty list of prepared publication tables, in publication order. Names are fallback titles only.}
\item{directory}{New destination directory with existing parent.}
\item{formats}{Unique subset of html, latex, docx, xlsx and csv.}
\item{lang}{Language of fallback captions and numbering. The stored table language and formatting are retained.}
\item{longtable}{Logical; use longtable for LaTeX.}
\item{docx_options}{Word options passed to \code{EO_export_table()}, except table_number.}
\item{csv_options}{CSV options passed to \code{EO_export_table()}.}
}
\value{Invisibly, a list with directory, manifest and manifest_file.}
\description{Export prepared publication tables in multiple formats, with numbering and an integrity manifest, without new statistical calculations.}
\details{Each table produces one file per format. This does not combine Word documents or workbooks. The metadata text records title, schema, settings, notes and source class/view. CSV has no embedded caption. MD5 checks the payload bytes but does not authenticate the sender. The manifest does not hash itself. The session record describes the export session, not the historical fitting environment. No complete model or source attributes are serialized. Explicit tables may disclose identifiers. An existing destination is refused; failed exports remove the staging directory. Concurrent writes to the same path are unsupported.}
\examples{
a <- EO_publication_table(data.frame(term=c("A","B"), p_raw=c(.03,.2)))
d <- tempfile("eo-tables-")
z <- EO_export_collection(list(Results=a), d, formats=c("html","csv"))
z$manifest
unlink(d, recursive=TRUE)
}
