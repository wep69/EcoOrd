# Native dependency inventory and validation. No installation or online requests.
args <- commandArgs(TRUE)
stopifnot(length(args) == 2L, args[2] %in% c("smoke", "full"))
d <- read.dcf(file.path(args[1], "DESCRIPTION"))
fields <- intersect(c("Depends", "Imports", "LinkingTo", "Suggests"), colnames(d))
rows <- list()
for (field in fields) {
  if (is.na(d[1, field])) next
  entries <- trimws(strsplit(d[1, field], ",", fixed=TRUE)[[1]])
  for (entry in entries) {
    name <- sub("[[:space:](].*$", "", entry)
    minimum <- if (grepl(">=", entry, fixed=TRUE)) trimws(sub(".*>= *([^)]*).*", "\\1", entry)) else NA_character_
    if (grepl("(", entry, fixed=TRUE) && is.na(minimum)) stop("Unsupported dependency constraint: ", entry)
    required <- field != "Suggests" || args[2] == "full" || name == "testthat"
    problem <- ""
    version <- path <- NA_character_
    if (name == "R") {
      version <- as.character(getRversion()); path <- R.home()
    } else {
      # Loading checks shared libraries and immediate runtime dependency availability.
      tryCatch({
        ns <- loadNamespace(name)
        version <- as.character(getNamespaceVersion(ns)); path <- getNamespaceInfo(ns, "path")
      }, error=function(e) problem <<- conditionMessage(e))
    }
    ok <- !is.na(version) && (is.na(minimum) || package_version(version) >= package_version(minimum))
    status <- if (ok) "PASS" else if (required) "FAIL" else "OPTIONAL_UNAVAILABLE"
    rows[[length(rows)+1L]] <- data.frame(package=name, field=field, minimum=minimum,
      required=required, version=version, path=path, status=status, diagnostic=problem,
      stringsAsFactors=FALSE)
  }
}
res <- do.call(rbind, rows)
utils::write.csv(res, "dependencies-10A.csv", row.names=FALSE, fileEncoding="UTF-8")
# All visible installations (including duplicates), not a lockfile.
ip <- as.data.frame(utils::installed.packages(fields=c("SystemRequirements", "NeedsCompilation")), stringsAsFactors=FALSE)
keep <- intersect(c("Package", "Version", "LibPath", "Priority", "Depends", "Imports", "LinkingTo", "Suggests", "Built", "NeedsCompilation", "SystemRequirements"), names(ip))
utils::write.csv(ip[,keep,drop=FALSE], "installed-packages-10A.csv", row.names=FALSE, fileEncoding="UTF-8")
print(res)
cat("Library paths:\n"); print(.libPaths())
cat("External tools (PATH discovery only; Rtools may be configured by R CMD):\n")
print(Sys.which(c("make", "gcc", "g++", "gfortran", "pandoc", "pdflatex", "texi2dvi", "tidy")))
print(Sys.info()); print(sessionInfo())
if (requireNamespace("rmarkdown", quietly=TRUE)) {
  cat("Pandoc via rmarkdown: "); print(rmarkdown::find_pandoc())
}
if (any(res$status == "FAIL")) stop("Missing or too old required dependencies: ", paste(res$package[res$status=="FAIL"],collapse=", "))
if (args[2] == "full" && (!requireNamespace("rmarkdown", quietly=TRUE) || !rmarkdown::pandoc_available())) stop("Pandoc unavailable")
