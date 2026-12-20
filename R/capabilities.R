#' Method capabilities and installed engine versions
#'
#' Inspect implemented table-bearing workflows without fitting a model or loading
#' optional engines. The matrix describes code paths, not validated scientific
#' performance. Installed versions do not guarantee API compatibility.
#' @return Data frame of classes, engines, roles, table outputs, figure functions,
#'   inference, bootstrap and report support, limitations and installed versions.
#'   Report support is primary, auxiliary (test argument), or no. Bootstrap
#'   support is conditional on method and context. `scientific_report` describes
#'   the interpretation-only supplementary route, distinct from native report support. Table names describe outputs;
#'   legacy defaults for CAP, NMDS, varpart and forward selection differ from
#'   their output names. `complementary_views` lists complementary graphics; `diagnostic_views` lists direct stored diagnostic graphics. Metric support columns come from the contribution
#'   registry; metric_report describes explicitly supplied results, not
#'   automatic computation. `figure_report` records the explicitly supplied
#'   static figure route for classes with a declared graphical interface.
#'   publication_report indicates the explicitly supplied prepared table route.
#'   Non-table utilities are not included.
#' @examples
#' caps <- EO_capabilities()
#' caps[caps$class == "EO_prc", ]
#' caps[caps$bootstrap == "yes", c("class", "scope")]
#' @export
EO_capabilities <- function() {
  path <- system.file("validation", "method-capabilities-02I.csv", package = "EcoOrd", mustWork = TRUE)
  d <- utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE)
  version <- function(pkg) tryCatch(as.character(utils::packageVersion(pkg)),
                                    error = function(e) NA_character_)
  d$engine_versions <- vapply(strsplit(d$engines, ",", fixed = TRUE), function(pkgs) {
    v <- vapply(pkgs, version, character(1L))
    paste(paste0(pkgs, "=", ifelse(is.na(v), "not installed", v)), collapse = "; ")
  }, character(1L))
  d$engines_installed <- vapply(strsplit(d$engines, ",", fixed = TRUE), function(pkgs) {
    all(!is.na(vapply(pkgs, version, character(1L))))
  }, logical(1L))
  d$scientific_report <- ifelse(d$report == "primary", "primary_or_supplementary", "supplementary")
  metrics <- utils::read.csv(system.file("validation", "contribution-capabilities-04G.csv",
    package="EcoOrd", mustWork=TRUE), stringsAsFactors=FALSE, check.names=FALSE)
  if (anyDuplicated(metrics$class) || !setequal(metrics$class,d$class))
    stop("Metric capability registry does not match method classes.",call.=FALSE)
  ix <- match(d$class,metrics$class)
  for (k in setdiff(names(metrics),"class")) d[[if (startsWith(k,"metric_")) k else paste0("metric_",k)]] <- metrics[[k]][ix]
  d$figure_report <- ifelse(d$plot != "none" | d$complementary_views != "none" |
    d$diagnostic_views != "none", "supplied_static_figure", "no_native_view")
  d$publication_report <- "explicit_prepared_table"
  d$validation <- "candidate; runtime and scientific gates pending"
  d
}
