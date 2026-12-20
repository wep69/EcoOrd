# Identity contracts. Do not reorder or drop data implicitly.
eo_validate_ids <- function(ids, what, n = NULL) {
  if (is.null(ids)) return(invisible(NULL))
  if ((!is.null(n) && length(ids) != n) || anyNA(ids) ||
      any(!nzchar(trimws(ids))) || (is.numeric(ids) && any(!is.finite(ids))) || anyDuplicated(ids)) {
    stop(what, " must be unique, non-empty and non-missing, one per entity.",
         call. = FALSE)
  }
  invisible(ids)
}

eo_positional_ids <- function(ids, n) {
  is.null(ids) || identical(as.character(ids), as.character(seq_len(n))) ||
    identical(as.character(ids), paste0("Site", seq_len(n)))
}

eo_check_site_order <- function(reference, other, n, what) {
  eo_validate_ids(reference, "reference site IDs", n)
  eo_validate_ids(other, paste0(what, " site IDs"), n)
  if (is.null(reference) || is.null(other)) return(invisible("positional"))
  if (identical(as.character(reference), as.character(other))) {
    return(invisible("matching_labels"))
  }
  # A permutation of the same labels is unsafe even for numeric IDs.
  if (setequal(reference, other) ||
      (!eo_positional_ids(reference, n) && !eo_positional_ids(other, n))) {
    stop(what, " site IDs do not match the reference in the same order. ",
         "Align them explicitly before analysis.", call. = FALSE)
  }
  invisible("positional")
}

eo_validate_site_factor <- function(x, n, ids = NULL, what = "grouping", min_levels = 1L) {
  if (!is.atomic(x) || !is.null(dim(x)) || length(x) != n || anyNA(x) ||
      any(!nzchar(trimws(as.character(x)))) ||
      (is.numeric(x) && any(!is.finite(x)))) {
    stop("`", what, "` must have one entry per site, without missing or invalid labels.", call. = FALSE)
  }
  eo_check_site_order(ids, names(x), n, what)
  out <- droplevels(factor(x))
  if (nlevels(out) < min_levels) {
    stop("`", what, "` has too few observed levels (minimum ", min_levels, ").", call. = FALSE)
  }
  out
}

eo_validate_strata <- function(x, n, ids = NULL) {
  out <- eo_validate_site_factor(x, n, ids, "strata")
  if (all(table(out) == 1L)) {
    stop("`strata` leaves no non-identity within-stratum permutations.", call. = FALSE)
  }
  out
}

eo_check_distance_pair <- function(x, y, what) {
  n <- attr(x, "Size")
  if (attr(y, "Size") != n) stop(what, " has a different number of sites.", call. = FALSE)
  eo_check_site_order(attr(x, "Labels"), attr(y, "Labels"), n, what)
}

#' Audit site identity and declared experimental units
#'
#' Diagnostic only. Does not fit models, construct permutations, reorder
#' observations or certify exchangeability. A blocked design is not proof
#' that permutations within blocks are valid for every hypothesis.
#' @param site_id Unique site or observation IDs in analysis order.
#' @param unit_id Experimental or sampling unit ID per observation.
#' @param design Declared dependence structure.
#' @param block Optional block ID per observation.
#' @param time Optional time per observation.
#' @param coordinates Optional numeric matrix with two columns in site order.
#' @return List of counts, declared design, identity table and cautions.
#' @export
EO_design_audit <- function(site_id, unit_id = site_id,
                            design = c("independent", "blocked", "clustered", "repeated", "spatial"),
                            block = NULL, time = NULL, coordinates = NULL) {
  design <- match.arg(design)
  n <- length(site_id)
  if (!is.atomic(site_id) || !is.null(dim(site_id)) || n < 3L) {
    stop("`site_id` must contain at least three observation IDs.", call. = FALSE)
  }
  eo_validate_ids(site_id, "site IDs", n)
  unit <- eo_validate_site_factor(unit_id, n, site_id, "unit_id")
  if (design == "blocked" && is.null(block)) stop("Blocked design requires `block`.", call. = FALSE)
  if (design == "repeated" && is.null(time)) stop("Repeated design requires `time`.", call. = FALSE)
  if (design == "spatial" && is.null(coordinates)) stop("Spatial design requires `coordinates`.", call. = FALSE)
  if (!is.null(block)) block <- eo_validate_site_factor(block, n, site_id, "block")
  if (!is.null(time)) {
    if (length(time) != n || !is.atomic(time) || !is.null(dim(time)) || anyNA(time) ||
        (is.numeric(time) && any(!is.finite(time)))) stop("Invalid `time`.", call. = FALSE)
    eo_check_site_order(site_id, names(time), n, "time")
  }
  if (!is.null(coordinates)) {
    if (!is.matrix(coordinates) || !is.numeric(coordinates) ||
        !identical(dim(coordinates), c(n, 2L)) || any(!is.finite(coordinates))) {
      stop("`coordinates` must be a finite numeric n x 2 matrix.", call. = FALSE)
    }
    eo_check_site_order(site_id, rownames(coordinates), n, "coordinates")
  }
  repeated <- anyDuplicated(as.character(unit)) > 0L
  caution <- "Exchangeability is hypothesis-specific and cannot be established from IDs alone."
  if (repeated) caution <- c(caution, "Multiple observations per unit: row-wise resampling can cause pseudoreplication.")
  if (design == "blocked") caution <- c(caution, "Check treatment randomization and the correct error stratum before restricting permutations within blocks.")
  if (design %in% c("clustered", "repeated", "spatial")) {
    caution <- c(caution, "Use a design-specific resampling scheme; unrestricted row permutations and within-stratum site bootstrap are not generally valid.")
  }
  if (design == "independent" && repeated) caution <- c(caution, "Declared independent design conflicts with repeated unit IDs.")
  list(design = design, n_sites = n, n_units = nlevels(unit),
       repeated_units = repeated, identity = data.frame(site_id = as.character(site_id),
       unit_id = as.character(unit), block = if (is.null(block)) rep(NA_character_, n) else as.character(block),
       stringsAsFactors = FALSE), time = time, coordinates = coordinates,
       caution = caution, exchangeability_certified = FALSE,
       unrestricted_rows_candidate = design == "independent" && !repeated && is.null(block) && is.null(time) && is.null(coordinates))
}
