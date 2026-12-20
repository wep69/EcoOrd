\name{EO_export_table}
\alias{EO_export_table}
\title{Export a prepared scientific table}
\usage{
EO_export_table(table, file, format = NULL, standalone = TRUE,
  longtable = TRUE, overwrite = FALSE, docx_options = list(), csv_options = list())
}
\arguments{
\item{table}{An object from \code{EO_publication_table()}.}
\item{file}{Destination ending in .html, .htm, .tex, .docx, .xlsx or .csv.}
\item{format}{NULL to infer from extension, or html, latex, docx, xlsx or csv.}
\item{standalone}{For HTML, include the document wrapper. For LaTeX, include a document preamble for LuaLaTeX or XeLaTeX.}
\item{longtable}{For LaTeX, repeat headers across pages using longtable. FALSE uses a nonfloating tabular, suitable for short tables.}
\item{overwrite}{Allow replacing an existing file. Default FALSE.}
\item{docx_options}{Named list of Word options: template (existing DOCX), orientation (portrait or landscape; new documents only), table_number (positive integer or NULL), font_family, font_size, caption_style, notes_style, and table_width (inches, optional). See details.}
\item{csv_options}{Named list with locale (international or br) and bom (logical, default FALSE). CSV exports original column keys and values.}
}
\value{Invisibly, the normalized path to the written file.}
\description{Export a prepared EO_publication_table to HTML, LaTeX, Word, XLSX or CSV.}
\details{A consistency check rejects stale editorial strings and missing-value counts before export. Date/time strings are not regenerated. Numbered collections use literal LaTeX captions without a second visible number. No numeric values, display strings, row order or notes are changed in the source object. Literal text is escaped; arbitrary markup is not accepted. Numeric scientific notation is displayed as a power of ten in LaTeX, retaining the displayed mantissa and decimal separator. HTML preserves the original editorial strings. Explicit unit labels appear in headers. Longtable breaks across pages, not across columns; very wide tables may require a landscape layout or explicit column selection. LaTeX fragments require booktabs, longtable (if enabled), and textcomp; use a Unicode-capable engine and suitable fonts. Literal line breaks and tabs in LaTeX text are replaced by spaces. No compiler is invoked. Word requires optional officer and flextable. Word tables are editable, with repeated headers and three horizontal rules. Numeric scientific notation uses superscript runs. Word requires \code{standalone=TRUE}; longtable is ignored. Template content is retained and the table appended; template orientation and margins are not overridden. Explicit caption and notes styles must exist in the template. table_number is literal, not a SEQ field. Complex template layouts and very wide tables need visual review. XLSX requires optional openxlsx (>= 4.2.5) and creates six sheets with data, display, schema, metadata, row IDs and exceptions. Excel precision is limited. CSV uses original keys and 17 significant digits, UTF-8 and CRLF. Locale br uses semicolons and decimal commas. Potential formula-like text is rejected; use XLSX for literal text. CSV has no embedded schema, row names or metadata. Both formats require standalone. Dates are text and timestamps use UTC with up to six fractional seconds.}
\examples{
t <- EO_publication_table(data.frame(term=c("A & B", "C"),
  p_raw=c(0.01234,1e-9), r2=c(.3,.5)), lang="pt")
h <- EO_export_table(t, tempfile(fileext=".html"))
x <- EO_export_table(t, tempfile(fileext=".tex"))
unlink(c(h,x))
}
