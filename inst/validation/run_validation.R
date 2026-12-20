#!/usr/bin/env Rscript
# EcoOrd validation executor (Phase 6C, updated Phase 7E for API 0.6.0) -------
#
# Usage (from a shell):
#   Rscript run_validation.R --profile static|smoke|full \
#       [--pkg /path/to/pkg] [--workdir /path/to/work] \
#       [--logdir /path/to/logs]
#
# Profiles:
#   static - structural/documentary integrity only; no package install,
#            no vignette rendering. Fast.
#   smoke  - static + install of an independent copy into a fresh library,
#            essential test files, and numeric spot-checks (dune PCoA
#            percentages and NMDS stress against the frozen values, dune CCA
#            constrained share 36.9% and partial-CCA conditional share 29.7%
#            against the Phase 7E frozen values, and EO_report_bundle()
#            end to end). If the install fails, the
#            numeric checks still run via pkgload::load_all() on the
#            copy and are recorded as smoke-r-loadall - evidence for
#            the numbers, explicitly NOT a substitute for the install.
#   full   - smoke + R CMD build, R CMD check --as-cran, the full testthat
#            suite, and the manual PDF.
#
# Environment notes (this VM): R CMD check needs
#   _R_CHECK_FORCE_SUGGESTS_=false (adespatial and BiodiversityR do not
#   install here: libudunits2-dev is missing for the former, Tcl/Tk for
#   the latter) and LC_ALL=C.utf8 (en_US.UTF-8 does not exist on this VM).
#   TMPDIR must point at a writable directory with room (~/workspace/tmp/Rtmp).
#
# Every run works on an INDEPENDENT COPY of the package directory (never
# the working copy itself) and, when it installs anything, into a FRESH
# temporary library. Each step writes its own log file under --logdir.
#
# Outcome vocabulary (one per check, recorded in the summary):
#   PASS    - the check ran and met its criterion.
#   FAIL    - the check ran and did not meet its criterion (a real defect
#             or a known pending item; see the detail column).
#   MISSING - a required dependency (R package or external program) is
#             absent, so the check could not run. Not a package defect
#             by itself; the missing item is named.
#   MANUAL  - the check cannot be automated in this environment (e.g. it
#             needs Windows, visual inspection, or a human decision).
#             The summary names what a human must do.
#   ERROR   - the executor itself failed (bad path, I/O error); not a
#             package verdict.
#
# Exit code: 0 when no check is FAIL or ERROR; 1 otherwise. MISSING and
# MANUAL do not fail the run, but they are listed in the summary so a
# release decision cannot mistake them for passes.

# ---------------------------------------------------------------- utilities --
args <- commandArgs(trailingOnly = TRUE)
opt <- function(name, default = NULL) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit)) return(sub(paste0("^--", name, "="), "", hit[1L]))
  hit <- which(args == paste0("--", name))
  if (length(hit) && hit[1L] < length(args)) return(args[hit[1L] + 1L])
  default
}

profile <- opt("profile", "static")
if (profile %in% c("smoke", "full")) {
  stop("Use run_local_validation.py for smoke/full on this candidate. See VALIDACAO_LOCAL_01G.md.", call. = FALSE)
}
if (!profile %in% c("static", "smoke", "full")) {
  cat("Unknown --profile:", profile, " (use static|smoke|full)\n")
  quit(status = 2)
}
pkg.dir <- opt("pkg", NULL)
if (is.null(pkg.dir)) {
  # default: the package directory that contains this script
  # (inst/validation/run_validation.R -> package root)
  ca <- commandArgs(trailingOnly = FALSE)
  ff <- grep("^--file=", ca, value = TRUE)
  script.dir <- if (length(ff)) dirname(normalizePath(sub("^--file=", "", ff[1L])))
                else getwd()
  pkg.dir <- normalizePath(file.path(script.dir, "..", ".."), mustWork = FALSE)
}
pkg.dir <- normalizePath(pkg.dir, mustWork = TRUE)
workdir <- opt("workdir", file.path(tempdir(), paste0("eo-validation-", profile)))
logdir <- opt("logdir", file.path(getwd(), "logs"))
dir.create(workdir, showWarnings = FALSE, recursive = TRUE)
dir.create(logdir, showWarnings = FALSE, recursive = TRUE)
if (is.null(Sys.getenv("TMPDIR")) || !nzchar(Sys.getenv("TMPDIR")))
  Sys.setenv(TMPDIR = file.path(path.expand("~"), "workspace", "tmp", "Rtmp"))
dir.create(Sys.getenv("TMPDIR"), showWarnings = FALSE, recursive = TRUE)

stamp <- format(Sys.time(), "%Y%m%d-%H%M%S", tz = "UTC")
run.tag <- paste0(profile, "-", stamp)
results <- list()
logf <- function(name) file.path(logdir, paste0(run.tag, "-", name, ".log"))
note <- function(id, status, detail = "") {
  results[[id]] <<- list(id = id, status = status, detail = detail)
  cat(sprintf("[%s] %s: %s\n", status, id, detail))
}
# Run a shell command, tee its output to a log file, return its exit code.
run_cmd <- function(cmd, log) {
  full <- paste0(cmd, " > ", shQuote(log), " 2>&1")
  system(full)
}
rscript <- normalizePath(file.path(R.home("bin"), "Rscript"), mustWork = FALSE)
if (!file.exists(rscript)) rscript <- "Rscript"
r_bin <- normalizePath(file.path(R.home("bin"), "R"), mustWork = FALSE)
if (!file.exists(r_bin)) r_bin <- "R"

cat("EcoOrd validation executor\n")
cat("profile :", profile, "\n")
cat("package :", pkg.dir, "\n")
cat("workdir :", workdir, "\n")
cat("logdir  :", logdir, "\n")
cat("R       :", R.version.string, "\n")
cat("run tag :", run.tag, "\n\n")

# ------------------------------------------------------------- static checks --
static_checks <- function(pkg) {
  desc <- file.path(pkg, "DESCRIPTION")
  if (!file.exists(desc)) {
    note("static-description", "ERROR", "DESCRIPTION not found.")
    return(invisible(NULL))
  }
  dcf <- read.dcf(desc)
  ver <- dcf[1L, "Version"]
  # The expected version is the one declared in DESCRIPTION itself
  # (single source of truth): the check validates that a well-formed
  # version is present and records it, so a future bump cannot stale
  # the executor again with a hard-coded expectation.
  ver.ok <- !is.na(ver) && grepl("^[0-9]+[.][0-9]+[.][0-9]+([.][0-9]+)?$", unname(ver))
  note("static-version", if (ver.ok) "PASS" else "FAIL",
       paste("DESCRIPTION Version =", ver, "(expected: version declared in DESCRIPTION)"))

  rfiles <- sort(list.files(file.path(pkg, "R"), pattern = "[.]R$", full.names = TRUE))
  parse.err <- NULL
  for (f in rfiles) {
    ok <- tryCatch({ parse(f); TRUE }, error = function(e) e)
    if (inherits(ok, "error")) { parse.err <- paste(basename(f), conditionMessage(ok)); break }
  }
  note("static-parse", if (is.null(parse.err)) "PASS" else "FAIL",
       if (is.null(parse.err)) paste(length(rfiles), "R files parse.")
       else paste("parse error:", parse.err))

  # When a Collate field exists it must list every R file (R CMD INSTALL
  # errors otherwise). EcoOrd has no Collate field: R uses file order,
  # which is fine, and the check records that.
  collate <- if ("Collate" %in% colnames(dcf)) dcf[1L, "Collate"] else NA_character_
  if (is.na(collate)) {
    note("static-collate", "PASS", "No Collate field in DESCRIPTION; R uses file order.")
  } else {
    collate.files <- gsub("'", "", trimws(strsplit(collate, "\n")[[1L]]))
    missing.collate <- setdiff(basename(rfiles), collate.files)
    note("static-collate",
         if (!length(missing.collate)) "PASS" else "FAIL",
         if (!length(missing.collate)) "Every R file is listed in Collate."
         else paste("R files missing from Collate (R CMD INSTALL fails on them):",
                    paste(missing.collate, collapse = ", ")))
  }

  # Every @export in roxygen must have an export() in NAMESPACE, and
  # every export() must have a man/*.Rd (shared pages count by alias).
  ns.path <- file.path(pkg, "NAMESPACE")
  ns.txt <- if (file.exists(ns.path)) readLines(ns.path, warn = FALSE) else character()
  ns.exports <- sub('^export\\(([^)]+)\\).*$', "\\1",
                    grep("^export\\(", ns.txt, value = TRUE))
  # S3 methods are registered with S3method(generic, method); they need
  # no export().
  s3.lines <- grep("^S3method\\(", ns.txt, value = TRUE)
  s3.names <- vapply(s3.lines, function(l) {
    m <- regmatches(l, regexec("^S3method\\(([^,]+),\\s*([^)]+)\\)", l))[[1L]]
    if (length(m) >= 3L) paste0(trimws(m[2L]), ".", trimws(m[3L])) else ""
  }, character(1L))
  registered <- unique(c(ns.exports, s3.names[nzchar(s3.names)]))
  get_roxygen_exports <- function(files) {
    out <- character()
    for (f in files) {
      x <- readLines(f, warn = FALSE)
      for (i in seq_along(x)) {
        if (grepl("^#' @export", x[i])) {
          j <- i + 1L
          while (j <= length(x) && grepl("^#'", x[j])) j <- j + 1L
          if (j <= length(x)) {
            m <- regmatches(x[j], regexec("^([A-Za-z0-9_.]+)\\s*(<-|=)\\s*function", x[j]))[[1L]]
            if (length(m) >= 2L) out <- c(out, m[2L])
          }
        }
      }
    }
    unique(out)
  }
  rox.exports <- get_roxygen_exports(rfiles)
  missing.ns <- setdiff(rox.exports, registered)
  note("static-namespace-exports",
       if (!length(missing.ns)) "PASS" else "FAIL",
       if (!length(missing.ns)) paste(length(ns.exports), "exports in NAMESPACE cover all roxygen @export tags.")
       else paste("roxygen @export without NAMESPACE export():",
                  paste(missing.ns, collapse = ", ")))
  rd.files <- list.files(file.path(pkg, "man"), pattern = "[.]Rd$", full.names = TRUE)
  rd.aliases <- unlist(lapply(rd.files, function(f) {
    x <- readLines(f, warn = FALSE)
    sub("^\\\\alias\\{([^}]*)\\}.*$", "\\1", grep("^\\\\alias\\{", x, value = TRUE))
  }))
  missing.rd <- setdiff(ns.exports, rd.aliases)
  note("static-man-pages",
       if (!length(missing.rd)) "PASS" else "FAIL",
       if (!length(missing.rd)) paste(length(rd.files), "man pages cover all", length(ns.exports), "exports (by alias).")
       else paste("exports without a man page (alias):", paste(missing.rd, collapse = ", ")))

  # No ACCOUNT placeholder anywhere in the package sources (excluding
  # this executor and the criteria files, which mention the URL in
  # their own check strings).
  src.files <- list.files(pkg, pattern = "[.](R|Rd|md|Rmd|csv)$", recursive = TRUE,
                          full.names = TRUE)
  src.files <- src.files[!grepl("inst/validation/(run_validation[.]R|criteria[.](csv|md))$",
                                src.files)]
  hits <- character()
  for (f in src.files) {
    x <- tryCatch(readLines(f, warn = FALSE), error = function(e) character())
    if (any(grepl("github.com/ACCOUNT", x, fixed = TRUE))) hits <- c(hits, f)
  }
  note("static-no-account-placeholder",
       if (!length(hits)) "PASS" else "FAIL",
       if (!length(hits)) "No github.com/ACCOUNT placeholder in the package."
       else paste("ACCOUNT placeholder in:", paste(basename(hits), collapse = ", ")))

  # LICENSE in the repo root, excluded from the tarball via .Rbuildignore.
  lic <- file.exists(file.path(pkg, "LICENSE"))
  rb <- file.path(pkg, ".Rbuildignore")
  rb.txt <- if (file.exists(rb)) readLines(rb, warn = FALSE) else character()
  lic.excluded <- any(grepl("LICENSE", rb.txt, fixed = TRUE))
  note("static-license",
       if (lic && lic.excluded) "PASS" else "FAIL",
       paste0("LICENSE present: ", lic, "; excluded from tarball via .Rbuildignore: ", lic.excluded,
              " (GitHub detects the licence from the repo root; the tarball ships without it)."))

  # Vignettes: require the 57 source chapters through 08E.
  vig.dir <- file.path(pkg, "vignettes")
  vig <- if (dir.exists(vig.dir)) list.files(vig.dir, pattern = "[.]Rmd$") else character()
  note("static-vignettes",
       if (length(vig) >= 57L && all(sprintf("v%02d", 0:56) %in% substr(vig, 1L, 3L))) "PASS" else "FAIL",
       paste(length(vig), "vignettes found (minimum 57, with v00-v56)."))

  # Infographics: 28 SVG expected (Phases 6B + 7E scope).
  svg <- list.files(file.path(pkg, "inst", "infographics"), pattern = "[.]svg$",
                    recursive = TRUE)
  note("static-infographics",
       if (length(svg) >= 28L) "PASS" else "FAIL",
       paste(length(svg), "SVG infographics found (expected 28, Phases 6B + 7E scope)."))

  # Cheatsheets and Cookbook (Phase 6D/6E scope): count PDFs/Markdown
  # artefacts shipped in inst/ or vignettes/.
  cs <- list.files(pkg, pattern = "cheatsheet|cookbook", recursive = TRUE,
                   ignore.case = TRUE)
  note("static-cheatsheets",
       if (length(cs) >= 9L) "PASS" else "FAIL",
       paste(length(cs), "cheatsheet/cookbook artefacts found (expected 9 cheatsheets + Cookbook, Phases 6D/6E/7E).",
             if (length(cs) < 9L) "Pending Phases 6D/6E." else ""))

  # Test files parse.
  tfiles <- sort(list.files(file.path(pkg, "tests", "testthat"),
                            pattern = "^test-.*[.]R$", full.names = TRUE))
  terr <- NULL
  for (f in tfiles) {
    ok <- tryCatch({ parse(f); TRUE }, error = function(e) e)
    if (inherits(ok, "error")) { terr <- paste(basename(f), conditionMessage(ok)); break }
  }
  note("static-test-parse", if (is.null(terr)) "PASS" else "FAIL",
       if (is.null(terr)) paste(length(tfiles), "test files parse.")
       else paste("parse error:", terr))

  # Every .Rd page carries examples (three-example rule, skill P0-11).
  # The package overview page (EcoOrd-package.Rd) is exempt: it documents
  # the package, not a function.
  rd.noex <- character()
  for (f in rd.files) {
    if (grepl("-package[.]Rd$", f)) next
    x <- readLines(f, warn = FALSE)
    if (!any(grepl("^\\\\examples\\{", x))) rd.noex <- c(rd.noex, basename(f))
  }
  note("static-examples",
       if (!length(rd.noex)) "PASS" else "FAIL",
       if (!length(rd.noex)) paste(length(rd.files), "man pages all carry \\examples.")
       else paste("man pages without \\examples:", paste(rd.noex, collapse = ", ")))

  # NEWS mentions the current version.
  news <- file.path(pkg, "NEWS.md")
  news.txt <- if (file.exists(news)) paste(readLines(news, warn = FALSE), collapse = "\n") else ""
  note("static-news",
       if (grepl(unname(ver), news.txt, fixed = TRUE)) "PASS" else "FAIL",
       paste("NEWS.md mentions version", ver, ":", grepl(unname(ver), news.txt, fixed = TRUE)))
}

# Copy the package to an independent directory (never the working copy).
copy_pkg <- function(pkg, dest) {
  if (dir.exists(dest)) unlink(dest, recursive = TRUE)
  dir.create(dest, recursive = TRUE, showWarnings = FALSE)
  # file.copy with hidden files: list all entries including dotfiles.
  entries <- list.files(pkg, all.files = TRUE, no.. = TRUE, full.names = FALSE)
  # Exclude build artefacts that must not travel with the copy.
  entries <- setdiff(entries, c("EcoOrd.Rcheck"))
  ok <- file.copy(file.path(pkg, entries), dest, recursive = TRUE)
  if (!all(ok)) stop("copy failed for: ", paste(entries[!ok], collapse = ", "))
  # The copy IS the package root: the entries of pkg/ were copied into
  # dest itself (not into dest/<basename>).
  normalizePath(dest)
}

# Numeric spot-checks + EO_report_bundle() end to end, run inside a
# package namespace (installed package or load_all fallback).
smoke_r_script <- function() {
  paste(
    "library(EcoOrd)",
    "data(dune, package = 'vegan')",
    "data(dune.env, package = 'vegan')",
    "eo <- EO_pcoa(dune, distance = 'bray', correction = 'lingoes')",
    "tab <- EO_table(eo)",
    "cat('PCoA axis1 pct:', sprintf('%.2f', tab$pct_inertia[1L]), '\\n')",
    "cat('PCoA axis2 pct:', sprintf('%.2f', tab$pct_inertia[2L]), '\\n')",
    "cat('PCoA axis3 pct:', sprintf('%.2f', tab$pct_inertia[3L]), '\\n')",
    "cat('broken-stick axis3:', sprintf('%.2f', tab$broken_stick_pct[3L]), '\\n')",
    "stopifnot(abs(tab$pct_inertia[1L] - 29.54) < 0.01)",
    "stopifnot(abs(tab$pct_inertia[2L] - 18.23) < 0.01)",
    "stopifnot(abs(tab$pct_inertia[3L] - 9.10) < 0.01)",
    "stopifnot(abs(tab$broken_stick_pct[3L] - 10.49) < 0.01)",
    "nm <- EO_nmds(dune, distance = 'bray', k = 2, nstarts = 5, seed = 1)",
    "cat('NMDS stress:', sprintf('%.4f', nm$stress), '\\n')",
    "stopifnot(abs(nm$stress - 0.1183) < 0.0001)",
    "cc <- EO_cca(dune, ~ Management + A1, data = dune.env, permutations = 19, seed = 1)",
    "cat('CCA constrained share:', sprintf('%.4f', cc$constrained_inertia / cc$total_inertia), '\\n')",
    "stopifnot(abs(cc$constrained_inertia / cc$total_inertia - 0.3687) < 0.001)",
    "pc <- EO_cca(dune, ~ Management + Condition(Moisture), data = dune.env, permutations = 19, seed = 1)",
    "cat('Partial CCA conditional share:', sprintf('%.4f', pc$conditional_inertia / pc$total_inertia), '\\n')",
    "stopifnot(abs(pc$conditional_inertia / pc$total_inertia - 0.2970) < 0.001)",
    "bt <- EO_bootstrap(eo, context = 'sites', B = 19, seed = 1)",
    "stopifnot(bt$B.used == 19L)",
    "f <- EO_report_bundle(eo, bootstrap = bt, group = dune.env$Management,",
    "                      file = file.path(tempdir(), 'eo-smoke-report.html'),",
    "                      overwrite = TRUE)",
    "stopifnot(file.exists(f))",
    "html <- paste(readLines(f, warn = FALSE), collapse = '\\n')",
    "stopifnot(grepl('data:image/png;base64,', html, fixed = TRUE))",
    "stopifnot(!grepl('MARKER', html, fixed = TRUE))",
    "cat('SMOKE-R-OK\\n')",
    sep = "\n"
  )
}

smoke_checks <- function(pkg.copy, workdir, tag) {
  lib.dir <- file.path(workdir, "lib")
  dir.create(lib.dir, showWarnings = FALSE, recursive = TRUE)
  inst.log <- logf("smoke-install")
  cmd <- paste(shQuote(r_bin), "CMD INSTALL",
               paste0("--library=", shQuote(lib.dir)),
               shQuote(pkg.copy))
  ec <- run_cmd(cmd, inst.log)
  installed <- ec == 0L
  note("smoke-install", if (installed) "PASS" else "FAIL",
       if (installed) "R CMD INSTALL of the independent copy succeeded."
       else paste("R CMD INSTALL exit", ec, "- see", basename(inst.log)))
  r.log <- logf("smoke-r")
  script <- file.path(workdir, "smoke-r.R")
  writeLines(smoke_r_script(), script)
  if (installed) {
    cmd <- paste(shQuote(rscript), shQuote(script))
    env <- paste0("R_LIBS=", shQuote(paste(c(lib.dir, .libPaths()), collapse = .Platform$path.sep)),
                  " TMPDIR=", shQuote(Sys.getenv("TMPDIR")),
                  " LC_ALL=C.utf8")
    ec <- run_cmd(paste(env, cmd), r.log)
    txt <- paste(readLines(r.log, warn = FALSE), collapse = "\n")
    ok <- ec == 0L && grepl("SMOKE-R-OK", txt, fixed = TRUE)
    note("smoke-r", if (ok) "PASS" else "FAIL",
         if (ok) "Numeric spot-checks (dune PCoA 29.54/18.23/9.10, broken-stick 10.49, NMDS stress 0.1183, CCA constrained share 0.3687, partial-CCA conditional share 0.2970, bootstrap B.used 19) and EO_report_bundle() end to end passed on the installed copy."
         else paste("smoke R script exit", ec, "- see", basename(r.log)))
  } else {
    # Fallback: evidence for the numbers via load_all, explicitly NOT
    # a substitute for the install (load_all ignores install-time
    # failures such as a missing Collate entry).
    fb.log <- logf("smoke-r-loadall")
    fb.script <- file.path(workdir, "smoke-r-loadall.R")
    writeLines(c(paste0("pkgload::load_all(", shQuote(pkg.copy), ", quiet = TRUE)"),
                 smoke_r_script()[-1L]), fb.script)
    ec <- run_cmd(paste(shQuote(rscript), shQuote(fb.script)), fb.log)
    txt <- paste(readLines(fb.log, warn = FALSE), collapse = "\n")
    ok <- ec == 0L && grepl("SMOKE-R-OK", txt, fixed = TRUE)
    note("smoke-r-loadall", if (ok) "PASS" else "FAIL",
         paste("Install failed, so the numeric checks ran via pkgload::load_all() on the copy:",
               if (ok) "numbers reproduced - evidence only, NOT a substitute for the install."
               else paste("also failed (exit", ec, ") - see", basename(fb.log))))
  }
  # The report-bundle test file on the copy (installed package or load_all).
  tt.log <- logf("smoke-testthat")
  tt.script <- file.path(workdir, "smoke-testthat.R")
  tt.body <- c(
    if (installed) paste0(".libPaths(c(", shQuote(lib.dir), ", .libPaths()))") else
      paste0("pkgload::load_all(", shQuote(pkg.copy), ", quiet = TRUE)"),
    "library(EcoOrd)",
    "library(testthat)",
    paste0("testthat::test_file(",
           shQuote(file.path(pkg.copy, "tests", "testthat", "test-report-bundle.R")),
           ", reporter = 'summary')")
  )
  writeLines(tt.body, tt.script)
  ec <- run_cmd(paste(shQuote(rscript), shQuote(tt.script)), tt.log)
  txt <- paste(readLines(tt.log, warn = FALSE), collapse = "\n")
  # The summary reporter prints a "Failed" section only when a test
  # fails or errors; a bare "Failed to connect to bus" (timedatectl,
  # no systemd) is environmental noise and must not match.
  ok <- ec == 0L && !grepl("══ Failed", txt, fixed = TRUE)
  note("smoke-testthat", if (ok) "PASS" else "FAIL",
       if (ok) "test-report-bundle.R passed on the copy."
       else paste("test-report-bundle.R problems (exit", ec, ") - see", basename(tt.log)))
}

# ------------------------------------------------------------------ summary --
write_summary <- function() {
  statuses <- vapply(results, function(r) r$status, character(1L))
  n.pass <- sum(statuses == "PASS")
  n.fail <- sum(statuses == "FAIL")
  n.miss <- sum(statuses == "MISSING")
  n.man <- sum(statuses == "MANUAL")
  n.err <- sum(statuses == "ERROR")
  sm <- file.path(logdir, paste0(run.tag, "-summary.md"))
  lines <- c(
    paste0("# EcoOrd validation - ", profile, " (", run.tag, ")"),
    "",
    paste0("- Package: ", pkg.dir),
    paste0("- R: ", R.version.string),
    paste0("- Generated (UTC): ", format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC")),
    paste0("- Result: ", n.pass, " PASS / ", n.fail, " FAIL / ", n.miss,
           " MISSING / ", n.man, " MANUAL / ", n.err, " ERROR"),
    "",
    "| Check | Status | Detail |",
    "|---|---|---|"
  )
  for (r in results) {
    lines <- c(lines, paste0("| ", r$id, " | ", r$status, " | ",
                            gsub("|", "/", r$detail, fixed = TRUE), " |"))
  }
  lines <- c(lines, "",
             paste0("Recommendation: ",
                    if (n.fail > 0L || n.err > 0L) "NO-GO - resolve the FAIL/ERROR items above."
                    else if (n.miss > 0L || n.man > 0L) "CONDITIONAL GO - MISSING/MANUAL items are recorded, not passed."
                    else "STRUCTURAL CHECKS ONLY; runtime and scientific gates not assessed."))
  writeLines(lines, sm)
  cat("\nSummary:", sm, "\n")
  cat(sprintf("Result: %d PASS / %d FAIL / %d MISSING / %d MANUAL / %d ERROR\n",
              n.pass, n.fail, n.miss, n.man, n.err))
  invisible(list(n.fail = n.fail, n.err = n.err, summary = sm))
}

# ---------------------------------------------------------------------- main --
static_checks(pkg.dir)

if (profile %in% c("smoke", "full")) {
  copy.dest <- file.path(workdir, "pkg-copy")
  pkg.copy <- tryCatch(copy_pkg(pkg.dir, copy.dest), error = function(e) e)
  copy.ok <- !inherits(pkg.copy, "error")
  if (!copy.ok) {
    note("copy-pkg", "ERROR", conditionMessage(pkg.copy))
  } else {
    smoke_checks(pkg.copy, workdir, run.tag)
  }
} else {
  copy.ok <- FALSE
  pkg.copy <- NULL
}

if (profile == "full" && isTRUE(copy.ok)) {
  # Full testthat suite on the installed copy (via test_dir on the
  # installed package namespace).
  lib.dir <- file.path(workdir, "lib")
  tt.log <- logf("full-testthat")
  tt.script <- file.path(workdir, "full-testthat.R")
  writeLines(c(
    paste0(".libPaths(c(", shQuote(lib.dir), ", .libPaths()))"),
    "library(EcoOrd)",
    "library(testthat)",
    paste0("res <- as.data.frame(testthat::test_dir(",
           shQuote(file.path(pkg.copy, "tests", "testthat")),
           ", reporter = 'silent'))"),
    "cat(sprintf('TESTTHAT files: %d passed: %d failed: %d warnings: %d skipped: %d\\n', nrow(res), sum(res$passed), sum(res$failed), sum(res$warning), sum(res$skipped)))",
    "if (any(res$failed > 0)) quit(status = 1)"
  ), tt.script)
  ec <- run_cmd(paste(shQuote(rscript), shQuote(tt.script)), tt.log)
  txt <- paste(readLines(tt.log, warn = FALSE), collapse = "\n")
  m <- regmatches(txt, regexec("TESTTHAT files: ([0-9]+) passed: ([0-9]+) failed: ([0-9]+) warnings: ([0-9]+) skipped: ([0-9]+)", txt))[[1L]]
  if (length(m) == 6L) {
    note("full-testthat", if (m[4L] == "0") "PASS" else "FAIL",
         paste0(m[2L], " test files, ", m[3L], " expectations passed, ", m[4L],
                " failed, ", m[5L], " warnings, ", m[6L], " skipped."))
  } else {
    note("full-testthat", "FAIL",
         paste("could not parse the testthat summary (exit", ec, ") - see", basename(tt.log)))
  }

  # R CMD build on the independent copy.
  build.log <- logf("full-build")
  build.dir <- file.path(workdir, "build")
  dir.create(build.dir, showWarnings = FALSE, recursive = TRUE)
  ec <- run_cmd(paste("cd", shQuote(build.dir), "&&", shQuote(r_bin), "CMD build",
                      shQuote(pkg.copy)), build.log)
  tarball <- list.files(build.dir, pattern = "[.]tar[.]gz$", full.names = TRUE)
  if (ec == 0L && length(tarball) == 1L) {
    sha <- system2("sha256sum", shQuote(tarball), stdout = TRUE)
    note("full-build", "PASS",
         paste("R CMD build succeeded:", basename(tarball), "- SHA-256:",
               strsplit(sha, " ")[[1L]][1L]))
  } else {
    note("full-build", "FAIL",
         paste("R CMD build exit", ec, "- see", basename(build.log)))
  }

  # R CMD check --as-cran on the built tarball.
  if (ec == 0L && length(tarball) == 1L) {
    check.log <- logf("full-check")
    env <- paste0("_R_CHECK_FORCE_SUGGESTS_=false LC_ALL=C.utf8 TMPDIR=",
                  shQuote(Sys.getenv("TMPDIR")))
    check.dir <- file.path(workdir, "check")
    dir.create(check.dir, showWarnings = FALSE, recursive = TRUE)
    ec2 <- run_cmd(paste("cd", shQuote(check.dir), "&&", env, shQuote(r_bin),
                         "CMD check --as-cran", shQuote(tarball)), check.log)
    txt <- paste(readLines(check.log, warn = FALSE), collapse = "\n")
    # R omits zero counts from the Status line ("Status: 1 ERROR, 3 NOTEs"
    # has no WARNINGS segment), so each count is parsed separately with
    # a missing segment defaulting to 0.
    status.line <- regmatches(txt, regexec("Status: [^\n]*", txt))[[1L]]
    get_count <- function(pat) {
      m <- regmatches(txt, regexec(pat, txt))[[1L]]
      if (length(m) >= 2L) m[2L] else "0"
    }
    if (length(status.line) == 1L) {
      n.err <- get_count("([0-9]+) ERROR")
      n.warn <- get_count("([0-9]+) WARNING")
      n.note <- get_count("([0-9]+) NOTE")
      st <- paste0(n.err, " ERROR / ", n.warn, " WARNING / ", n.note, " NOTE")
      note("full-check", if (n.err == "0" && n.warn == "0") "PASS" else "FAIL",
           paste("R CMD check --as-cran status:", st,
                 "(expected 0 ERROR / 0 WARNING and 4 NOTEs: new submission + 404 URLs, unused Imports (graphics, methods, permute), HTML validation skipped without tidy, plus, on a loaded machine, the slow-example timing NOTE for EO_cca_compare (7.914 s) and EO_cca_nonlinear (5.473 s) in Phase 7C).",
                 "Check exit code:", ec2))
      note("full-check-manual",
           if (grepl("checking PDF version of manual.*OK", txt)) "PASS" else "FAIL",
           if (grepl("checking PDF version of manual.*OK", txt)) "Manual PDF built OK in the check."
           else "Manual PDF line not found as OK in the check log - see full-check log.")
    } else {
      note("full-check", "FAIL",
           paste("could not parse the check Status line (exit", ec2, ") - see", basename(check.log)))
      note("full-check-manual", "FAIL", "Check log unparsable - see full-check log.")
    }
    # SHA-256 of the tarball (release identity).
    sha <- system2("sha256sum", shQuote(tarball), stdout = TRUE)
    note("full-tarball-sha", "PASS",
         paste("Tarball:", basename(tarball), "SHA-256:",
               strsplit(sha, " ")[[1L]][1L]))
  } else {
    note("full-check", "FAIL", "Skipped: no tarball was built.")
    note("full-check-manual", "FAIL", "Skipped: no tarball was built.")
    note("full-tarball-sha", "FAIL", "Skipped: no tarball was built.")
  }

  # Windows 11 validation cannot run on Linux: MANUAL by design.
  note("full-windows", "MANUAL",
       "R CMD check on Windows 11 must be run by a human following inst/validation/windows-11-validation-guide.md; record the evidence in working/logs/ (prefix 90-).")
}

if (profile == "full" && !isTRUE(copy.ok)) {
  note("full-testthat", "ERROR", "Skipped: the independent package copy could not be made.")
  note("full-build", "ERROR", "Skipped: the independent package copy could not be made.")
  note("full-check", "ERROR", "Skipped: the independent package copy could not be made.")
  note("full-check-manual", "ERROR", "Skipped: the independent package copy could not be made.")
  note("full-tarball-sha", "ERROR", "Skipped: the independent package copy could not be made.")
  note("full-windows", "MANUAL",
       "R CMD check on Windows 11 must be run by a human following inst/validation/windows-11-validation-guide.md; record the evidence in working/logs/ (prefix 90-).")
}

res <- write_summary()
quit(status = if (res$n.fail > 0L || res$n.err > 0L) 1L else 0L)
