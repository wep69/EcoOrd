## Publication graphics for ordinations (Phase 5) -------------------------
## EO_plot(), EO_scree(), EO_shepard(), EO_biplot(), EO_dist_heatmap(),
## EO_contrib_plot(), EO_plot_3d(), EO_plot_alt_text(), EO_save_plot().
## Design follows SK_plot()/SK_plot_alt_text()/SK_save_plot() (ScottKnottX
## Phase 4): Okabe-Ito colourblind-safe palette, a consolidated theme
## whose sizes are fixed in points so the figure is identical at 300 dpi,
## 600 dpi and in PDF/SVG, and alt text generated from the data the
## figure draws, stored in the ggplot labels and as an attribute, with a
## `.alt.txt` sidecar written by EO_save_plot().

## Okabe-Ito palette ------------------------------------------------------

#' Okabe-Ito colourblind-safe palette
#'
#' The eight colours of Okabe & Ito (2008, *Color Universal Design*),
#' in the order adopted here (most distinguishable first; black last,
#' so the plotted groups stay coloured by default). The same sequence
#' feeds site colours and fills, so a group keeps its colour in every
#' panel and display mode.
#'
#' @return Character vector of eight hexadecimal colours.
#' @keywords internal
#' @noRd
eo_okabe_ito <- function() {
  c("#0072B2", "#E69F00", "#009E73", "#D55E00",
    "#CC79A7", "#56B4E9", "#F0E442", "#000000")
}

#' Colours for `n` groups
#'
#' Up to eight groups use the Okabe-Ito palette. More than eight levels
#' fall back to evenly spaced hues (`grDevices::hcl()`) with a warning,
#' instead of silently reusing a colour.
#'
#' @param n Number of colours needed.
#' @return Character vector of length `n`.
#' @keywords internal
#' @noRd
eo_palette <- function(n) EO_plot_palette(n)$colours

#' Shapes for grouped points
#'
#' Filled shapes that stay legible at publication sizes; recycled with a
#' warning-free note in the documentation only when there are more
#' groups than shapes (shapes repeat, colours do not).
#'
#' @param n Number of shapes needed.
#' @return Integer vector of point shapes.
#' @keywords internal
#' @noRd
eo_shapes <- function(n) {
  shapes <- c(16L, 17L, 15L, 18L, 3L, 4L, 8L, 7L)
  rep(shapes, length.out = n)
}

## Publication theme ------------------------------------------------------

#' Consolidated publication theme
#'
#' Base `ggplot2::theme_bw()`, grid lines on the y axis only, bold axis
#' and strip titles, panel border 0.6 pt, ticks 0.5 pt, legend key
#' 0.9 lines, plot margins 7/9/7/7 pt so labels are not clipped.
#' Sizes are fixed in points at `base_size = 11` (figure 7 x 5 in), so
#' the figure is identical at 300 dpi, 600 dpi and in PDF/SVG vector
#' output. Recommended widths follow the usual journal columns: 3.5 in
#' (89 mm, single column) or 7 in (178 mm, double column).
#'
#' @param base_size Base font size in points.
#' @return A ggplot2 theme object.
#' @keywords internal
#' @noRd
eo_theme_publication <- function(base_size = 11) EO_plot_theme(base_size=base_size)

#' Format a number with three significant figures (alt text)
#'
#' @param x A single numeric value.
#' @return Character string, `"NA"` when not finite.
#' @keywords internal
#' @noRd
eo_alt_num <- function(x) {
  if (length(x) != 1L || !is.finite(x)) return("NA")
  format(signif(x, 3), trim = TRUE, scientific = FALSE)
}

## Score extraction --------------------------------------------------------

#' Axis labels and inertia of an ordination object
#'
#' @param object An EcoOrd ordination object.
#' @param axes Integer vector of axes to label.
#' @return A list with `labels` (character, one per axis, with the
#'   percentage of inertia when the method has eigenvalues),
#'   `short` (axis names without percentages), `pct` (numeric
#'   percentages, `NA` for NMDS), `method` (short method name) and
#'   `note` (extra caption text, e.g. NMDS stress) and `caption` (the
#'   short caption actually drawn; the NMDS note is too long for the
#'   caption and is shortened there, the full note stays in the alt text).
#' @keywords internal
#' @noRd
eo_axis_info <- function(object, axes, decimal_mark=".") {
  decimal_mark <- match.arg(decimal_mark,c(".",","))
  pct_label <- function(x) ifelse(is.finite(x),paste0(" (",eo_plot_fixed(x,1,decimal_mark),"%)"),"")
  cls <- class(object)[1L]
  pct_of <- function(tab, idx) {
    if (!all(c("pct_inertia") %in% names(tab))) return(rep(NA_real_, length(idx)))
    tab$pct_inertia[idx]
  }
  if (inherits(object, "EO_pcoa")) {
    tab <- EO_table(object)
    pct <- pct_of(tab, axes)
    lab <- paste0("PCoA ",axes,pct_label(pct))
    return(list(labels = lab, short = paste0("PCoA", axes), pct = pct,
                method = "principal coordinates analysis (PCoA)",
                note = "Percentages use the positive eigenvalue sum of the fitted distance geometry.",
                caption = if (any(object$eigenvalues < -sqrt(.Machine$double.eps))) "Percentages of positive inertia; negative eigenvalues excluded." else ""))
  }
  if (inherits(object, "EO_ca")) {
    tab <- EO_table(object)
    pct <- pct_of(tab, axes)
    lab <- paste0("CA ",axes,pct_label(pct))
    return(list(labels = lab, short = paste0("CA", axes), pct = pct,
                method = "correspondence analysis (CA)", note = "",
                caption = ""))
  }
  if (inherits(object, "EO_dca")) {
    tab <- EO_table(object)
    pct <- pct_of(tab, axes)
    lab <- paste0("DCA ",axes,pct_label(pct))
    return(list(labels = lab, short = paste0("DCA", axes), pct = pct,
                method = "detrended correspondence analysis (DCA)",
                note = "DCA contributions are descriptive (rescaled scores).",
                caption = "DCA contributions are descriptive (rescaled scores)."))
  }
  if (inherits(object, "EO_cca")) {
    tab <- EO_table(object)
    pct <- pct_of(tab, axes)
    lab <- paste0(tab$axis[axes],pct_label(pct))
    return(list(labels = lab, short = tab$axis[axes], pct = pct,
                method = "canonical correspondence analysis (CCA)",
                note = paste0("Percentages are of total inertia; the ",
                              "constrained share of each axis is in ",
                              "EO_table()."),
                caption = ""))
  }
  if (inherits(object, "EO_cca_nonlinear")) {
    tab <- EO_table(object)
    pct <- pct_of(tab, axes)
    lab <- paste0(tab$axis[axes],pct_label(pct))
    return(list(labels = lab, short = tab$axis[axes], pct = pct,
                method = paste0("nonlinear canonical correspondence ",
                                "analysis (NCCA, Zhou et al. 2023)"),
                note = paste0("Percentages are of total variance; the ",
                              "biplot strategy is ",
                              object$biplot_strategy, "."),
                caption = ""))
  }
  if (inherits(object, c("EO_dbrda", "EO_rda"))) {
    tab <- EO_table(object)
    if (inherits(object, "EO_dbrda")) tab <- tab[tab$eigenvalue > 0, , drop = FALSE]
    pct <- pct_of(tab, axes)
    prefix <- if (inherits(object, "EO_dbrda")) "dbRDA" else "RDA"
    lab <- paste0(tab$axis[axes],pct_label(pct))
    return(list(labels = lab, short = tab$axis[axes], pct = pct,
                method = if (inherits(object, "EO_dbrda")) {
                  "distance-based redundancy analysis (dbRDA)"
                } else {
                  "redundancy analysis (RDA)"
                }, note = if (inherits(object,"EO_dbrda")) "Percentages use signed total inertia; only real positive axes are drawn." else "Percentages use total inertia, including conditioned inertia.",
                caption = if (inherits(object,"EO_dbrda") && any(c(object$eigenvalues_constrained,object$eigenvalues_unconstrained)<0)) "Percentages of signed total inertia; imaginary axes not shown." else ""))
  }
  if (inherits(object, "EO_nmds")) {
    lab <- paste0("NMDS ", axes)
    note <- sprintf("Stress = %s (k = %d). NMDS axes carry no inertia; ",
                    eo_plot_fixed(object$stress,4,decimal_mark), object$k)
    note <- paste0(note, "only the rank order of the dissimilarities is preserved.")
    ## The full note is too long for a caption: ggplot2 right-aligns
    ## captions, so a long one overflows to the left and is clipped.
    ## The caption keeps only the stress; the full note stays in the
    ## alt text.
    caption <- sprintf("Stress = %s (k = %d).", eo_plot_fixed(object$stress,4,decimal_mark), object$k)
    return(list(labels = lab, short = paste0("NMDS", axes),
                pct = rep(NA_real_, length(axes)),
                method = "non-metric multidimensional scaling (NMDS)",
                note = note, caption = caption))
  }
  if (inherits(object, "EO_cap")) {
    cc <- object$canonical_correlations
    share <- 100 * cc^2 / sum(cc^2)
    if (max(axes) > length(cc)) {
      stop("`axes` exceeds the ", length(cc), " canonical axes available.",
           call. = FALSE)
    }
    lab <- paste0("LD ",axes, ifelse(is.finite(share[axes]),paste0(" (",eo_plot_fixed(share[axes],1,decimal_mark),"% of squared canonical correlations)"),""))
    return(list(labels = lab, short = paste0("LD", axes), pct = share[axes],
                method = "canonical analysis of principal coordinates (CAP)",
                note = paste0("Percentages are shares of the squared canonical ",
                              "correlations, not inertia."),
                caption = paste0("Percentages are shares of the squared canonical ",
                                 "correlations, not inertia.")))
  }
  stop("No axis information for objects of class ",
       paste(class(object), collapse = ", "), ".", call. = FALSE)
}

#' Site-score matrix of an ordination object
#'
#' @param object An EcoOrd ordination object.
#' @param axes Integer vector of axes (positions in the score matrix).
#' @param scaling Scaling for CA/RDA (1 or 2); ignored otherwise.
#' @return Numeric matrix of site scores (sites x axes).
#' @keywords internal
#' @noRd
eo_plot_site_scores <- function(object, axes, scaling = 1) {
  mat <- NULL
  from_fit <- FALSE
  if (inherits(object, "EO_pcoa") || inherits(object, "EO_nmds") ||
      inherits(object, "EO_dca")) {
    mat <- object$site_scores
  } else if (inherits(object, "EO_ca")) {
    mat <- if (scaling == 1L) object$site_scores1 else object$site_scores2
  } else if (inherits(object, "EO_cca")) {
    mat <- if (scaling == 1L) object$site_scores1 else object$site_scores2
    ## Only the constrained axes are stored; recover the requested axes
    ## (constrained, then unconstrained) from the fit.
    if (max(axes) > ncol(mat) && !is.null(object$fit)) {
      mat <- vegan::scores(object$fit, display = "sites",
                           scaling = scaling, choices = axes)
      from_fit <- TRUE
    }
  } else if (inherits(object, "EO_cca_nonlinear")) {
    ## The NCCA stores all its axes; there is no vegan fit to recover
    ## more from.
    mat <- if (scaling == 1L) object$site_scores1 else object$site_scores2
  } else if (inherits(object, "EO_dbrda")) {
    mat <- object$site_scores
    ## Only the first two axes are stored (vegan::scores() defaults to
    ## choices 1:2); recover the requested axes from the fit.
    if (max(axes) > ncol(mat) && !is.null(object$fit)) {
      mat <- vegan::scores(object$fit, display = "sites", choices = axes)
      from_fit <- TRUE
    }
  } else if (inherits(object, "EO_rda")) {
    mat <- if (scaling == 1L) object$site_scores1 else object$site_scores2
    ## Only the constrained axes are stored; recover the requested axes
    ## (constrained, then unconstrained) from the fit.
    if (max(axes) > ncol(mat) && !is.null(object$fit)) {
      mat <- vegan::scores(object$fit, display = "sites",
                           scaling = scaling, choices = axes)
      from_fit <- TRUE
    }
  } else if (inherits(object, "EO_cap")) {
    mat <- object$canonical_scores
    if (max(axes) > length(object$canonical_correlations)) {
      stop("`axes` exceeds the ", length(object$canonical_correlations),
           " canonical axes available.", call. = FALSE)
    }
  } else {
    stop("`EO_plot()` does not accept objects of class ",
         paste(class(object), collapse = ", "), ".", call. = FALSE)
  }
  mat <- as.matrix(mat)
  if (!from_fit) {
    if (max(axes) > ncol(mat) || min(axes) < 1L) {
      stop("`axes` must be between 1 and ", ncol(mat), " for this ordination.",
           call. = FALSE)
    }
  }
  ## dbRDA site scores from vegan carry NA column names on the
  ## unconstrained axes; give them the EO_table() axis names instead.
  info <- eo_axis_info(object, axes)
  out <- if (from_fit) mat else mat[, axes, drop = FALSE]
  colnames(out) <- info$short
  out
}

#' Species-score matrix of an ordination object
#'
#' PCoA, dbRDA and CAP have no species scores, so this returns `NULL`
#' for them; the reason is given by `eo_species_unavailable_reason()`.
#'
#' @param object An EcoOrd ordination object.
#' @param axes Integer vector of axes.
#' @param scaling Scaling for CA/RDA (1 or 2); ignored otherwise.
#' @return Numeric matrix of species scores, or `NULL`.
#' @keywords internal
#' @noRd
eo_plot_species_scores <- function(object, axes, scaling = 1) {
  mat <- NULL
  if (inherits(object, "EO_nmds")) {
    mat <- object$species_scores
  } else if (inherits(object, "EO_ca")) {
    mat <- if (scaling == 1L) object$species_scores1 else object$species_scores2
  } else if (inherits(object, "EO_dca")) {
    mat <- object$species_scores
  } else if (inherits(object, "EO_cca")) {
    mat <- if (scaling == 1L) object$species_scores1 else object$species_scores2
    if (!is.null(mat) && max(axes) > ncol(mat) && !is.null(object$fit)) {
      mat <- vegan::scores(object$fit, display = "species",
                           scaling = scaling, choices = axes)
      out <- as.matrix(mat)
      info <- eo_axis_info(object, axes)
      colnames(out) <- info$short
      return(out)
    }
  } else if (inherits(object, "EO_cca_nonlinear")) {
    mat <- if (scaling == 1L) object$species_scores1 else object$species_scores2
  } else if (inherits(object, "EO_rda")) {
    mat <- if (scaling == 1L) object$species_scores1 else object$species_scores2
    if (!is.null(mat) && max(axes) > ncol(mat) && !is.null(object$fit)) {
      mat <- vegan::scores(object$fit, display = "species",
                           scaling = scaling, choices = axes)
      out <- as.matrix(mat)
      info <- eo_axis_info(object, axes)
      colnames(out) <- info$short
      return(out)
    }
  } else {
    return(NULL)
  }
  if (is.null(mat)) return(NULL)
  mat <- as.matrix(mat)
  if (max(axes) > ncol(mat)) return(NULL)
  out <- mat[, axes, drop = FALSE]
  info <- eo_axis_info(object, axes)
  colnames(out) <- info$short
  out
}

#' Why species scores are unavailable for an ordination object
#'
#' @param object An EcoOrd ordination object.
#' @param axes Integer vector of axes.
#' @return A character string with the reason.
#' @keywords internal
#' @noRd
eo_species_unavailable_reason <- function(object, axes) {
  if (inherits(object, c("EO_pcoa", "EO_dbrda", "EO_cap"))) {
    return(paste0(class(object)[1L],
                  " has no species scores, so species cannot be drawn."))
  }
  mat <- eo_plot_species_scores(object, axes)
  if (is.null(mat)) {
    return(paste0("No species scores are stored in this ",
                  class(object)[1L], " object (e.g. an NMDS fitted ",
                  "from a dissimilarity only, or `axes` beyond the ",
                  "species scores)."))
  }
  ""
}

#' Species contributions summed over the plotted axes
#'
#' Used to rank species for selective labelling: contributions from
#' `EO_table(what = "species")` when available, otherwise the distance
#' of the species score from the origin.
#'
#' @param object An EcoOrd ordination object.
#' @param sp Numeric matrix of species scores (species x axes).
#' @param axes Integer vector of plotted axes.
#' @return Named numeric vector of ranking scores (one per species).
#' @keywords internal
#' @noRd
eo_species_rank <- function(object, sp, axes) {
  tab <- tryCatch(EO_table(object, what = "species", axes = axes),
                  error = function(e) NULL)
  if (!is.null(tab) && all(c("species", "ctr") %in% names(tab))) {
    agg <- tapply(tab$ctr, tab$species, sum)
    rn <- rownames(sp)
    out <- as.numeric(agg[rn])
    names(out) <- rn
    out[is.na(out)] <- 0
    return(out)
  }
  out <- sqrt(rowSums(sp^2))
  names(out) <- rownames(sp)
  out
}

#' Greedy de-overlap selection of labels
#'
#' Species are considered in decreasing rank; a label is kept only when
#' its position is at least `min_dist` (in units of the plot ranges)
#' away from every label already kept. This avoids overlapping labels
#' without an extra package dependency.
#'
#' @param x,y Numeric coordinates of the candidate labels.
#' @param rank Numeric ranking (higher is labelled first).
#' @param max_labels Maximum number of labels to keep.
#' @param min_dist Minimum separation in range units (default 0.12).
#' @return Logical vector of the same length as `x`.
#' @keywords internal
#' @noRd
eo_select_labels <- function(x, y, rank, max_labels = 10, min_dist = 0.12) {
  n <- length(x)
  keep <- rep(FALSE, n)
  if (n == 0L || max_labels <= 0L) return(keep)
  rx <- diff(range(x, finite = TRUE))
  ry <- diff(range(y, finite = TRUE))
  if (!is.finite(rx) || rx <= 0) rx <- 1
  if (!is.finite(ry) || ry <= 0) ry <- 1
  ord <- order(rank, decreasing = TRUE)
  kept_x <- numeric(0)
  kept_y <- numeric(0)
  for (i in ord) {
    if (sum(keep) >= max_labels) break
    if (!is.finite(x[i]) || !is.finite(y[i])) next
    nx <- (x[i] - min(x, finite = TRUE)) / rx
    ny <- (y[i] - min(y, finite = TRUE)) / ry
    if (length(kept_x) == 0L) {
      keep[i] <- TRUE
      kept_x <- c(kept_x, nx)
      kept_y <- c(kept_y, ny)
    } else {
      d <- sqrt((kept_x - nx)^2 + (kept_y - ny)^2)
      if (min(d) >= min_dist) {
        keep[i] <- TRUE
        kept_x <- c(kept_x, nx)
        kept_y <- c(kept_y, ny)
      }
    }
  }
  keep
}

#' Text box of a label, and collision tests
#'
#' `EO_plot()` uses `coord_fixed()`, so one data unit is the same
#' physical length on both axes and the text width in x units is set
#' by the y range: a size-3 character is about 0.059 in wide and the
#' panel of a 7 x 5 in figure is about 4.3 in high, so a label spans
#' about `0.015 * y_range` data units per character horizontally and
#' `0.03 * y_range` vertically. (`ry` here is the rendered y range,
#' including the axis expansion.) These are approximations, but they
#' are good enough to keep a label from sitting on top of a point or
#' another label.
#'
#' @keywords internal
#' @noRd
eo_text_box <- function(x, y, label, rx, ry, hjust = 0, vjust = 0) {
  w <- 0.015 * ry * nchar(label)
  h <- 0.03 * ry
  c(x - hjust * w, x + (1 - hjust) * w, y - vjust * h, y + (1 - vjust) * h)
}

#' @keywords internal
#' @noRd
eo_box_hits_points <- function(box, pts, pad_x = 0, pad_y = 0) {
  any(pts$x >= box[1L] - pad_x & pts$x <= box[2L] + pad_x &
      pts$y >= box[3L] - pad_y & pts$y <= box[4L] + pad_y)
}

#' @keywords internal
#' @noRd
eo_boxes_overlap <- function(b1, b2) {
  b1[1L] <= b2[2L] && b2[1L] <= b1[2L] && b1[3L] <= b2[4L] && b2[3L] <= b1[4L]
}

#' Label anchor positions that avoid the drawn points
#'
#' A species label is anchored up and to the right of its point
#' (0.03 of each axis range). When the text box of the label (about
#' 0.02 of the x range per character wide, 0.03 of the y range high)
#' covers any drawn point (a site, or another species point) or any
#' label already placed, the anchor is moved: first up in steps of
#' 0.05 of the y range (up to three steps), then below the point, and
#' finally further up. The first position whose box is clear wins; if
#' none is clear, the position covering the fewest points and labels
#' is kept. The label's own species point is ignored. Labels are
#' never placed to the left of their point: a long label there ends
#' up far from its point and reads as the label of a neighbour.
#'
#' @param lab Data frame of the labels to draw (`x`, `y`, `label`).
#' @param sites Data frame of the site points (`x`, `y`).
#' @param species Data frame of all species points (`x`, `y`).
#' @return `lab` with the label anchor columns `lx`, `ly` and `hjust`.
#' @keywords internal
#' @noRd
eo_label_anchors <- function(lab, sites, species) {
  pts <- rbind(data.frame(x = sites$x, y = sites$y),
               data.frame(x = species$x, y = species$y))
  ## The axis range is set by all drawn points, not by the sites
  ## alone, so the label box (in data units) is measured against the
  ## combined range.
  rx <- diff(range(pts$x, finite = TRUE))
  ry <- diff(range(pts$y, finite = TRUE))
  if (!is.finite(rx) || rx <= 0) rx <- 1
  if (!is.finite(ry) || ry <= 0) ry <- 1
  ## Text width in data units depends on the rendered axis range,
  ## which includes the expansion added later (up to ~0.30 on the
  ## right in x, 0.14 below and 0.18 above in y). Measure the label
  ## boxes against that expanded range, or labels that look clear
  ## here overlap in the rendered figure. Anchor positions stay
  ## data-based.
  rxb <- rx * 1.45
  ryb <- ry * 1.32
  lab$lx <- lab$x + 0.03 * rx
  lab$ly <- lab$y + 0.03 * ry
  lab$hjust <- 0
  n_hits <- function(box, others) {
    sum(others$x >= box[1L] - 0.01 * rxb & others$x <= box[2L] + 0.01 * rxb &
        others$y >= box[3L] - 0.01 * ryb & others$y <= box[4L] + 0.01 * ryb)
  }
  placed <- list()
  for (i in seq_len(nrow(lab))) {
    own <- which(pts$x == lab$x[i] & pts$y == lab$y[i])
    others <- if (length(own) == 0L) pts else pts[-own, , drop = FALSE]
    ## Candidates in order of increasing displacement from the point:
    ## up and to the right (the text stays next to its point), then
    ## below the point, then further up. Placing a long label to the
    ## left of its point was tried and rejected: the text ends up
    ## more than a fifth of the axis range away from its point and
    ## reads as the label of a neighbouring point.
    candidates <- list(
      list(lx = lab$x[i] + 0.03 * rx, ly = lab$y[i] + 0.03 * ry, hjust = 0),
      list(lx = lab$x[i] + 0.03 * rx, ly = lab$y[i] + 0.08 * ry, hjust = 0),
      list(lx = lab$x[i] + 0.03 * rx, ly = lab$y[i] + 0.13 * ry, hjust = 0),
      list(lx = lab$x[i] + 0.03 * rx, ly = lab$y[i] + 0.18 * ry, hjust = 0),
      list(lx = lab$x[i] + 0.03 * rx, ly = lab$y[i] - 0.06 * ry, hjust = 0),
      list(lx = lab$x[i] + 0.03 * rx, ly = lab$y[i] - 0.11 * ry, hjust = 0),
      list(lx = lab$x[i] + 0.03 * rx, ly = lab$y[i] + 0.23 * ry, hjust = 0),
      list(lx = lab$x[i] + 0.03 * rx, ly = lab$y[i] + 0.28 * ry, hjust = 0)
    )
    best <- candidates[[1L]]
    best_hits <- Inf
    best_box <- NULL
    for (cand in candidates) {
      box <- eo_text_box(cand$lx, cand$ly, lab$label[i], rxb, ryb,
                         hjust = cand$hjust)
      hits <- n_hits(box, others) +
        sum(vapply(placed, function(b) eo_boxes_overlap(box, b), logical(1L)))
      if (hits < best_hits) {
        best <- cand
        best_hits <- hits
        best_box <- box
      }
      if (hits == 0L) break
    }
    lab$lx[i] <- best$lx
    lab$ly[i] <- best$ly
    lab$hjust[i] <- best$hjust
    placed[[length(placed) + 1L]] <- best_box
  }
  lab
}

#' Environmental arrows for a plot
#'
#' Two sources, matched positionally to the two plotted axes:
#' (1) an `EO_envfit` object -- its arrow coordinates are direction
#' cosines times `sqrt(R^2)` (the vegan convention); they are multiplied
#' by `arrow_scale = 0.6 * min(range of the site scores) / (longest
#' arrow length)`, so the longest arrow spans 60% of the smaller plot
#' range; (2) for dbRDA, the `biplot_scores` stored in the object, which
#' vegan already returns in ordination units and which are drawn as
#' stored. Only arrows with adjusted p < 0.05 are drawn when
#' `significant_only` is `TRUE`.
#'
#' @param object The ordination object (for dbRDA biplot scores).
#' @param envfit An `"EO_envfit"` object, or `NULL`.
#' @param site_scores Numeric matrix of plotted site scores (2 columns).
#' @param axes Integer vector of the two plotted axes.
#' @param significant_only Draw only arrows with adjusted p < 0.05.
#' @return Data frame with `variable`, `x`, `y`, `r2`, `p_value`,
#'   `p_adj` and `source`, or `NULL`.
#' @keywords internal
#' @noRd
eo_env_arrows <- function(object, envfit, site_scores, axes,
                          significant_only = TRUE) {
  if (!is.null(envfit)) {
    if (!inherits(envfit, "EO_envfit")) {
      stop("`envfit` must be an object of class \"EO_envfit\".", call. = FALSE)
    }
    vec <- envfit$vectors
    if (is.null(vec) || nrow(vec) == 0L) return(NULL)
    fixed <- c("variable", "r2", "p_value", "mc_se", "p_adj", "nperm", "nperm_basis")
    coord_cols <- setdiff(names(vec), fixed)
    # Metadata columns added over time must never be mistaken for coordinates.
    coord_cols <- coord_cols[vapply(vec[coord_cols], is.numeric, logical(1))]
    if (length(coord_cols) < 2L) return(NULL)
    ## Arrows were fitted on `envfit$choices`; match them positionally
    ## to the plotted axes when the choices agree, otherwise still use
    ## them positionally and say so in the alt text.
    coords <- as.matrix(vec[, coord_cols[seq_len(2L)], drop = FALSE])
    len <- sqrt(rowSums(coords^2))
    longest <- max(len, na.rm = TRUE)
    rng <- min(diff(range(site_scores[, 1L], finite = TRUE)),
               diff(range(site_scores[, 2L], finite = TRUE)))
    scale <- if (is.finite(longest) && longest > 0 && is.finite(rng) && rng > 0) {
      0.6 * rng / longest
    } else {
      1
    }
    out <- data.frame(
      variable = vec$variable,
      x = coords[, 1L] * scale,
      y = coords[, 2L] * scale,
      r2 = vec$r2,
      p_value = vec$p_value,
      p_adj = vec$p_adj,
      source = "envfit",
      stringsAsFactors = FALSE
    )
    if (isTRUE(significant_only)) {
      out <- out[!is.na(out$p_adj) & out$p_adj < 0.05, , drop = FALSE]
    }
    attr(out, "arrow_scale") <- scale
    return(out)
  }
  if (inherits(object, "EO_dbrda") && !is.null(object$biplot_scores)) {
    bp <- as.matrix(object$biplot_scores)
    if (ncol(bp) < 2L) return(NULL)
    out <- data.frame(
      variable = rownames(bp),
      x = bp[, 1L],
      y = bp[, 2L],
      r2 = NA_real_,
      p_value = NA_real_,
      p_adj = NA_real_,
      source = "biplot",
      stringsAsFactors = FALSE
    )
    attr(out, "arrow_scale") <- 1
    return(out)
  }
  if (inherits(object, "EO_cca") && !is.null(object$biplot_scores)) {
    ## CCA triplot arrows: the biplot scores stored in the object
    ## (scaling 2, vegan convention), drawn as stored. Only the
    ## constrained axes carry arrows.
    bp <- as.matrix(object$biplot_scores)
    if (ncol(bp) < 2L || max(axes) > ncol(bp)) return(NULL)
    out <- data.frame(
      variable = rownames(bp),
      x = bp[, axes[1L]],
      y = bp[, axes[2L]],
      r2 = NA_real_,
      p_value = NA_real_,
      p_adj = NA_real_,
      source = "biplot",
      stringsAsFactors = FALSE
    )
    attr(out, "arrow_scale") <- 1
    return(out)
  }
  if (inherits(object, "EO_cca_nonlinear") && !is.null(object$biplot_scores)) {
    ## NCCA triplot arrows: the scaling-2 biplot scores stored in the
    ## object. With strategy 2 each arrow is an original variable and
    ## its coordinate is the multiple correlation of eq. 11 of Zhou
    ## et al. (2023); with strategy 1 each arrow is a column of X*
    ## and its coordinate is the weighted correlation with the axis.
    ## The arrows are correlations (not regression coefficients), so
    ## they are drawn as stored, without the envfit rescaling.
    bp <- as.matrix(object$biplot_scores)
    if (ncol(bp) < 2L || max(axes) > ncol(bp)) return(NULL)
    out <- data.frame(
      variable = rownames(bp),
      x = bp[, axes[1L]],
      y = bp[, axes[2L]],
      r2 = NA_real_,
      p_value = NA_real_,
      p_adj = NA_real_,
      source = "biplot",
      stringsAsFactors = FALSE
    )
    attr(out, "arrow_scale") <- 1
    return(out)
  }
  NULL
}

#' Bootstrap ellipse polygons from aligned replicate scores
#'
#' For each site, the covariance of its aligned bootstrap scores on the
#' two plotted axes gives a 95% (or `level`) ellipse:
#' centre = mean of the draws, radii from the eigenvalues of the
#' covariance matrix times `qchisq(level, 2)`. Sites with fewer than 10
#' finite draws on either axis are skipped (their `n_used` is too small
#' for a covariance) and counted in the `skipped` attribute.
#'
#' @param boot An `"EO_bootstrap"` object.
#' @param axes Integer vector of the two plotted axes.
#' @param level Confidence level of the ellipses.
#' @return Data frame with `x`, `y`, `site` (and `group` when supplied
#'   through `group`), or `NULL` when no site qualifies.
#' @keywords internal
#' @noRd
eo_boot_ellipses <- function(boot, axes, level = 0.95, group = NULL) {
  if (!inherits(boot, "EO_bootstrap")) {
    stop("`bootstrap` must be an object of class \"EO_bootstrap\".",
         call. = FALSE)
  }
  bs <- boot$boot_scores
  if (is.null(bs) || length(dim(bs)) != 3L) return(NULL)
  ax_names <- paste0("Axis", axes)
  cols <- match(ax_names, dimnames(bs)[[3L]])
  if (any(is.na(cols))) {
    warning("The bootstrap object has no scores for axis ",
            paste(axes[is.na(cols)], collapse = ", "),
            "; no ellipses are drawn.", call. = FALSE)
    return(NULL)
  }
  sites <- dimnames(bs)[[2L]]
  n_pts <- 60L
  ang <- seq(0, 2 * pi, length.out = n_pts + 1L)[seq_len(n_pts)]
  unit <- cbind(cos(ang), sin(ang))
  crit <- stats::qchisq(level, df = 2L)
  rows <- list()
  skipped <- 0L
  for (s in seq_along(sites)) {
    draws <- cbind(bs[, s, cols[1L]], bs[, s, cols[2L]])
    draws <- draws[stats::complete.cases(draws), , drop = FALSE]
    if (nrow(draws) < 10L) {
      skipped <- skipped + 1L
      next
    }
    cv <- tryCatch(stats::cov(draws), error = function(e) NULL)
    if (is.null(cv) || any(!is.finite(cv)) || det(cv) <= 0) {
      skipped <- skipped + 1L
      next
    }
    ev <- eigen(cv, symmetric = TRUE)
    axes_len <- sqrt(pmax(ev$values, 0) * crit)
    pts <- unit %*% diag(axes_len) %*% t(ev$vectors)
    pts <- sweep(pts, 2L, colMeans(draws), `+`)
    df <- data.frame(x = pts[, 1L], y = pts[, 2L], site = sites[s],
                     stringsAsFactors = FALSE)
    if (!is.null(group)) df$group <- group[s]
    rows[[length(rows) + 1L]] <- df
  }
  if (length(rows) == 0L) return(NULL)
  out <- do.call(rbind, rows)
  attr(out, "skipped") <- skipped
  attr(out, "level") <- level
  attr(out, "B_used") <- boot$B.used
  out
}

## Ordination plot ---------------------------------------------------------

#' Alt text for an ordination plot
#'
#' Builds the alternative text of an `EO_plot()` figure from the data
#' the figure draws, so the text never diverges from the figure: method,
#' axes with their percentages of inertia, number of sites, group levels
#' when groups are drawn, species labels that are actually shown,
#' significant environmental arrows with their R-squared, and the
#' bootstrap ellipses (level and number of replicates used). The text is
#' stored both in the ggplot labels (`labs(alt = ...)`, ggplot2 >= 3.5)
#' and as the `eo_alt_text` attribute, so it survives adding layers or
#' themes with `+`.
#'
#' @param info Axis information from `eo_axis_info()`.
#' @param n_sites Number of plotted sites.
#' @param group Group vector used for colour/shape, or `NULL`.
#' @param species_labels Character vector of species labels actually
#'   drawn, or `NULL`.
#' @param arrows Environmental arrows data frame from `eo_env_arrows()`,
#'   or `NULL`.
#' @param ellipses Ellipse data frame from `eo_boot_ellipses()`, or `NULL`.
#' @param facet Facet vector used, or `NULL`.
#' @return A single character string.
#' @keywords internal
#' @noRd
eo_build_alt_text <- function(info, n_sites, group = NULL,
                              species_labels = NULL, arrows = NULL,
                              ellipses = NULL, facet = NULL) {
  intro <- paste0(
    "EcoOrd figure: ", info$method, ". ",
    n_sites, if (n_sites == 1L) " site" else " sites",
    " plotted on ", paste(info$labels, collapse = " by "), ".")
  if (nzchar(info$note)) intro <- paste(intro, info$note)
  parts <- intro
  if (!is.null(group)) {
    lv <- levels(as.factor(group))
    parts <- paste0(parts, " Sites are coloured and shaped by group (",
                    paste(lv, collapse = ", "), ").")
  }
  if (!is.null(facet)) {
    lv <- levels(as.factor(facet))
    parts <- paste0(parts, " Faceted by ", paste(lv, collapse = ", "), ".")
  }
  if (!is.null(species_labels) && length(species_labels) > 0L) {
    if (length(species_labels) <= 10L) {
      parts <- paste0(parts, " Labelled species: ",
                      paste(species_labels, collapse = ", "), ".")
    } else {
      parts <- paste0(parts, " ", length(species_labels),
                      " species labelled (top contributors).")
    }
  }
  if (!is.null(arrows) && nrow(arrows) > 0L) {
    src <- if (all(arrows$source == "biplot")) {
      "Predictor biplot arrows (drawn in ordination units as returned by vegan)"
    } else {
      paste0("Environmental arrows (envfit; arrow length = direction times ",
             "sqrt(R-squared), rescaled so the longest arrow spans 60% of ",
             "the smaller plot range)")
    }
    if (all(is.na(arrows$r2))) {
      arr_txt <- paste(arrows$variable, collapse = ", ")
      parts <- paste0(parts, " ", src, ": ", arr_txt, ".")
    } else {
      arr_txt <- paste(sprintf("%s (R2 = %s)", arrows$variable,
                               eo_alt_num(arrows$r2)), collapse = "; ")
      parts <- paste0(parts, " ", src, ", significant only (adjusted p < 0.05): ",
                      arr_txt, ".")
    }
  }
  if (!is.null(ellipses)) {
    parts <- paste0(parts, " Bootstrap confidence ellipses (level ",
                    attr(ellipses, "level"), ", ", attr(ellipses, "B_used"),
                    " replicates used) are drawn around the site scores.")
  }
  parts
}

#' Ordination plot (2D)
#'
#' @description
#' `EO_plot()` draws a publication-ready 2D ordination plot with
#' `ggplot2`: site points coloured and shaped by group, species as
#' points or arrows with selective labelling, environmental arrows with
#' a documented scale, bootstrap confidence ellipses, and axes labelled
#' with their percentage of inertia. The returned ggplot object is
#' editable (add layers or themes with `+`); the alt text it carries
#' (see `EO_plot_alt_text()`) and the consolidated table
#' `EO_table()` -- the accessible textual version of the figure -- are
#' the screen-reader alternatives.
#'
#' @details
#' **Palette and theme.** Groups use the Okabe-Ito colourblind-safe
#' palette (see `eo_okabe_ito()` in the source; more than eight groups
#' fall back to evenly spaced hues with a warning). The theme is the
#' consolidated publication theme: base `theme_bw()` at 11 pt, grid
#' lines on the y axis only, bold axis and strip titles, panel border
#' 0.6 pt, margins 7/9/7/7 pt; sizes are fixed in points, so the figure
#' is identical at 300 dpi, 600 dpi and in PDF/SVG. Recommended widths
#' are 3.5 in (89 mm, single column) or 7 in (178 mm, double column).
#'
#' **Axes.** Axis labels carry the percentage of inertia from
#' `EO_table()` (over positive eigenvalues for PCoA). NMDS axes carry
#' no inertia: the label is the dimension and the stress is given in
#' the caption. CAP axes carry the share of the squared canonical
#' correlations. DCA percentages use additive eigenvalues relative to total inertia, when available.
#'
#' **Species.** `display = "species"` draws species scores. PCoA, dbRDA
#' and CAP have no species scores: requesting species alone for them
#' draws sites only, with a warning; requesting species together with
#' sites (the default) draws sites only and says so in the alt text. `species_labels = "selective"` (default)
#' labels only the highest-contribution species (contributions from
#' `EO_table(what = "species")` when available, otherwise distance from
#' the origin), at most `max_labels`, keeping labels at least 0.12 plot
#' ranges apart so they do not overlap; `"all"` labels every species
#' (use only with few species); `"none"` draws species points without
#' labels.
#'
#' **Environmental arrows.** Pass an `"EO_envfit"` object in `envfit`:
#' its arrows are direction cosines times `sqrt(R^2)` (the vegan
#' convention), multiplied by `0.6 * min(range of the site scores) /
#' (longest arrow length)`, so the longest arrow spans 60% of the
#' smaller plot range. With `envfit_significant = TRUE` (default) only
#' arrows with adjusted p < 0.05 are drawn. For dbRDA, when `envfit` is
#' `NULL`, the predictor biplot scores stored in the object are drawn
#' as stored (vegan returns them in ordination units). For CCA, when
#' `envfit` is `NULL`, the biplot scores stored in the object
#' (scaling 2) are drawn as stored, giving the CCA triplot (sites,
#' species, environmental arrows); only the constrained axes carry
#' arrows. For the nonlinear CCA the same holds with the biplot
#' scores of `EO_cca_nonlinear()`: with biplot strategy 2 each arrow
#' is an original variable (multiple correlation, eq. 11 of Zhou et
#' al. 2023), with strategy 1 each arrow is a column of `X*`.
#'
#' **Bootstrap ellipses.** Pass an `"EO_bootstrap"` object in
#' `bootstrap`: for each site, the covariance of its aligned bootstrap
#' scores on the two plotted axes gives an ellipse at level
#' `ellipse_level` (centre = mean of the draws, radii from the
#' eigenvalues of the covariance times `qchisq(level, 2)`). Sites with
#' fewer than 10 finite draws are skipped. Ellipses follow the group
#' colour when `group` is given.
#'
#' **Scaling.** `scaling = 1` (default) uses scaling-1 scores for CA,
#' CCA and RDA (distances between sites are approximations of their
#' dissimilarities; species scores are weighted averages); `scaling = 2`
#' uses scaling-2 scores (species correlations). It is ignored for the
#' other methods.
#'
#' @param object An ordination object of class `"EO_pcoa"`,
#'   `"EO_nmds"`, `"EO_ca"`, `"EO_dca"`, `"EO_dbrda"`, `"EO_cap"`,
#'   `"EO_rda"`, `"EO_cca"` or `"EO_cca_nonlinear"`.
#' @param axes Integer vector of the two axes to plot (default `c(1, 2)`).
#' @param display What to draw: `"sites"`, `"species"`, or both
#'   (default).
#' @param group Grouping vector for site colour and shape (one value per
#'   site), or `NULL`.
#' @param facet Faceting vector (one value per site), or `NULL`.
#' @param envfit An `"EO_envfit"` object whose arrows are drawn, or
#'   `NULL`.
#' @param bootstrap An `"EO_bootstrap"` object whose aligned replicate
#'   scores give the confidence ellipses, or `NULL`.
#' @param scaling Scaling for CA/RDA: `1` or `2`.
#' @param species_labels `"selective"` (default), `"all"` or `"none"`.
#' @param max_labels Maximum number of selective species labels.
#' @param ellipse_level Confidence level of the bootstrap ellipses.
#' @param envfit_significant Draw only environmental arrows with
#'   adjusted p < 0.05 (default `TRUE`).
#' @param point_size Size of the site points.
#' @param decimal_mark Decimal separator for method labels and continuous position ticks; does not translate the full plot.
#' @param ... Ignored.
#'
#' @return A ggplot object with the alt text in its labels
#'   (`plot$labels$alt`) and in the `eo_alt_text` attribute.
#'
#' @seealso `EO_plot_alt_text()`, `EO_save_plot()`, `EO_table()` (the
#'   accessible textual version of the figure), `EO_biplot()`,
#'   `EO_plot_3d()`.
#'
#' @examples
#' # Ecological example: PCoA of the dune meadow vegetation, sites
#' # coloured by management
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   EO_plot(eo, group = dune.env$Management)
#' }
#'
#' # Agronomic example: RDA triplot of the soil microbiota (DBC),
#' # sites by cropping system, species, and environmental arrows
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' env_soil <- data.frame(
#'   system = rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4),
#'   block = factor(rep(1:4, 3)))
#' eo_rda <- EO_rda(x_soil, ~ system + block, data = env_soil)
#' ef_soil <- EO_envfit(eo_rda, env_soil["system"], permutations = 99, seed = 1)
#' EO_plot(eo_rda, group = env_soil$system, envfit = ef_soil)
#'
#' # Diagnostic example: PCoA of the community simulated along a known
#' # gradient, with bootstrap confidence ellipses (B = 19)
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_pcoa(sim$x, distance = "bray", correction = "none")
#' bt_g <- EO_bootstrap(eo_g, context = "sites", B = 19, seed = 1)
#' EO_plot(eo_g, bootstrap = bt_g)
#'
#' @export
EO_plot <- function(object, axes = c(1, 2),
                    display = c("sites", "species"),
                    group = NULL, facet = NULL, envfit = NULL,
                    bootstrap = NULL, scaling = 1,
                    species_labels = c("selective", "all", "none"),
                    max_labels = 10, ellipse_level = 0.95,
                    envfit_significant = TRUE, point_size = 2.5, ..., decimal_mark=c(".",",")) {
  decimal_mark <- match.arg(decimal_mark)
  display <- match.arg(display, several.ok = TRUE)
  species_labels <- match.arg(species_labels)
  if (length(axes) != 2L) stop("`axes` must select exactly two axes.", call. = FALSE)
  axes <- as.integer(axes)
  if (!scaling %in% c(1, 2)) stop("`scaling` must be 1 or 2.", call. = FALSE)
  info <- eo_axis_info(object, axes, decimal_mark)
  site_mat <- eo_plot_site_scores(object, axes, scaling = scaling)
  n_sites <- nrow(site_mat)
  if (!is.null(group)) {
    if (length(group) != n_sites) {
      stop("`group` has length ", length(group), " but the ordination has ",
           n_sites, " sites.", call. = FALSE)
    }
    group <- as.factor(group)
  }
  if (!is.null(facet)) {
    if (length(facet) != n_sites) {
      stop("`facet` has length ", length(facet), " but the ordination has ",
           n_sites, " sites.", call. = FALSE)
    }
    facet <- as.factor(facet)
  }
  site_df <- data.frame(
    x = site_mat[, 1L], y = site_mat[, 2L],
    site = rownames(site_mat),
    stringsAsFactors = FALSE
  )
  if (!is.null(group)) site_df$group <- group
  if (!is.null(facet)) site_df$facet <- facet

  sp_mat <- NULL
  sp_labels_drawn <- NULL
  sp_note <- NULL
  if ("species" %in% display) {
    sp_mat <- eo_plot_species_scores(object, axes, scaling = scaling)
    if (is.null(sp_mat)) {
      ## Requested species alone: warn. Requested together with sites
      ## (the default): draw sites only and say so in the alt text,
      ## so the default plot of a PCoA/dbRDA/CAP stays quiet.
      if (identical(display, "species")) {
        warning(eo_species_unavailable_reason(object, axes),
                " Drawing sites only.", call. = FALSE)
      } else {
        sp_note <- paste0(" Species are not drawn: ",
                          eo_species_unavailable_reason(object, axes))
      }
    }
  }
  sp_df <- NULL
  if (!is.null(sp_mat)) {
    sp_df <- data.frame(
      x = sp_mat[, 1L], y = sp_mat[, 2L],
      species = rownames(sp_mat),
      stringsAsFactors = FALSE
    )
    rank <- eo_species_rank(object, sp_mat, axes)
    if (species_labels == "all") {
      sp_df$label <- sp_df$species
    } else if (species_labels == "selective") {
      keep <- eo_select_labels(sp_df$x, sp_df$y, rank, max_labels = max_labels)
      sp_df$label <- ifelse(keep, sp_df$species, "")
    } else {
      sp_df$label <- ""
    }
    sp_labels_drawn <- sp_df$species[nzchar(sp_df$label)]
  }

  arrows <- eo_env_arrows(object, envfit, site_mat, axes,
                          significant_only = envfit_significant)
  ellipses <- NULL
  if (!is.null(bootstrap)) {
    ellipses <- eo_boot_ellipses(bootstrap, axes, level = ellipse_level,
                                 group = if (is.null(group)) NULL else group)
  }

  alt <- eo_build_alt_text(info, n_sites, group = group,
                           species_labels = sp_labels_drawn,
                           arrows = arrows, ellipses = ellipses,
                           facet = facet)
  if (!is.null(sp_note)) alt <- paste0(alt, sp_note)
  caption <- if (nzchar(info$caption)) info$caption else NULL

  p <- ggplot2::ggplot(site_df, ggplot2::aes(x = .data$x, y = .data$y))
  if (!is.null(ellipses)) {
    if (!is.null(group)) {
      p <- p + ggplot2::geom_polygon(
        data = ellipses,
        ggplot2::aes(x = .data$x, y = .data$y, group = .data$site,
                     fill = .data$group, colour = .data$group),
        alpha = 0.10, linewidth = 0.4, show.legend = FALSE)
    } else {
      p <- p + ggplot2::geom_polygon(
        data = ellipses,
        ggplot2::aes(x = .data$x, y = .data$y, group = .data$site),
        fill = "#0072B2", colour = "#0072B2", alpha = 0.10,
        linewidth = 0.4, show.legend = FALSE)
    }
    ## The polygon maps `fill` to the group but has no fill scale, so
    ## ggplot2 adds a default one at build time and draws a second
    ## ("group") legend. Suppress it: the Group legend of the points
    ## is the only one.
    p <- p + ggplot2::guides(fill = "none")
  }
  lab_df <- NULL
  if (!is.null(sp_df)) {
    p <- p + ggplot2::geom_point(
      data = sp_df, ggplot2::aes(x = .data$x, y = .data$y),
      colour = "#D55E00", shape = 4, size = point_size * 0.8,
      show.legend = FALSE)
    if (any(nzchar(sp_df$label))) {
      lab_df <- sp_df[nzchar(sp_df$label), , drop = FALSE]
      lab_df <- eo_label_anchors(lab_df, site_df, sp_df)
      p <- p + ggplot2::geom_text(
        data = lab_df,
        ggplot2::aes(x = .data$lx, y = .data$ly, label = .data$label,
                     hjust = .data$hjust),
        colour = "#D55E00", size = 3, vjust = 0,
        show.legend = FALSE)
    }
  }
  if (!is.null(arrows) && nrow(arrows) > 0L) {
    ## Place each arrow label just beyond the tip, along the arrow
    ## direction, with the text extending away from the tip, so the
    ## label neither covers the arrow line nor a nearby point. When
    ## the text box would cover a drawn point, a species label or
    ## another arrow label, the label is pushed further out along the
    ## arrow direction (up to four steps).
    all_pts <- data.frame(x = site_df$x, y = site_df$y)
    if (!is.null(sp_df)) {
      all_pts <- rbind(all_pts, data.frame(x = sp_df$x, y = sp_df$y))
    }
    ## The axis range is set by all drawn points.
    rx <- diff(range(all_pts$x, finite = TRUE))
    ry <- diff(range(all_pts$y, finite = TRUE))
    ## Label boxes are measured against the expanded rendered range
    ## (see eo_label_anchors); the arrow offset step stays data-based.
    rxb <- rx * 1.45
    ryb <- ry * 1.32
    ux <- arrows$x / rx
    uy <- arrows$y / ry
    len <- sqrt(ux^2 + uy^2)
    len[len == 0] <- 1
    ux <- ux / len
    uy <- uy / len
    sp_boxes <- list()
    if (!is.null(lab_df) && nrow(lab_df) > 0L) {
      sp_boxes <- lapply(seq_len(nrow(lab_df)), function(i) {
        eo_text_box(lab_df$lx[i], lab_df$ly[i], lab_df$label[i], rxb, ryb)
      })
    }
    arr_boxes <- list()
    arrows$lab_x <- arrows$x
    arrows$lab_y <- arrows$y
    arrows$hjust <- 0.5
    arrows$vjust <- 0.5
    for (a in seq_len(nrow(arrows))) {
      mult <- 0.05
      for (try in 1:4) {
        lx <- arrows$x[a] + mult * min(rx, ry) * ux[a]
        ly <- arrows$y[a] + mult * min(rx, ry) * uy[a]
        hj <- 0.5 - 0.5 * ux[a]
        vj <- 0.5 - 0.5 * uy[a]
        box <- eo_text_box(lx, ly, arrows$variable[a], rxb, ryb, hj, vj)
        hit_pt <- eo_box_hits_points(box, all_pts, 0.01 * rxb, 0.01 * ryb)
        hit_lab <- any(vapply(sp_boxes, function(b) eo_boxes_overlap(box, b),
                              logical(1L)))
        hit_arr <- any(vapply(arr_boxes, function(b) eo_boxes_overlap(box, b),
                              logical(1L)))
        if (!hit_pt && !hit_lab && !hit_arr) break
        mult <- mult + 0.05
      }
      arrows$lab_x[a] <- lx
      arrows$lab_y[a] <- ly
      arrows$hjust[a] <- hj
      arrows$vjust[a] <- vj
      arr_boxes[[length(arr_boxes) + 1L]] <-
        eo_text_box(lx, ly, arrows$variable[a], rxb, ryb, hj, vj)
    }
    p <- p + ggplot2::geom_segment(
      data = arrows,
      ggplot2::aes(x = 0, y = 0, xend = .data$x, yend = .data$y),
      arrow = ggplot2::arrow(length = ggplot2::unit(0.15, "cm")),
      colour = "#009E73", linewidth = 0.6, show.legend = FALSE) +
      ggplot2::geom_text(
        data = arrows,
        ggplot2::aes(x = .data$lab_x, y = .data$lab_y,
                     label = .data$variable,
                     hjust = .data$hjust, vjust = .data$vjust),
        colour = "#009E73", size = 3,
        show.legend = FALSE)
  }
  if (!is.null(group)) {
    lv <- levels(group)
    pal <- eo_palette(length(lv))
    p <- p + ggplot2::geom_point(
      ggplot2::aes(colour = .data$group, shape = .data$group),
      size = point_size, show.legend = TRUE) +
      ggplot2::scale_colour_manual(values = stats::setNames(pal, lv),
                                   name = "Group") +
      ggplot2::scale_shape_manual(values = stats::setNames(eo_shapes(length(lv)), lv),
                                  name = "Group")
  } else {
    p <- p + ggplot2::geom_point(colour = "#0072B2", size = point_size,
                                 show.legend = FALSE)
  }
  ## Species labels and arrow labels extend up and to the right of
  ## their anchors; give them room so they are not clipped at the
  ## panel edge (the default 5% expansion cuts long labels). With
  ## `coord_fixed()`, a label's width in x units grows with the y
  ## range (see `eo_text_box()`), so the room on each side grows with
  ## the longest label drawn and with the y/x range ratio. A label
  ## placed to the left of its point (an arrow label with
  ## `hjust > 0.5`) needs the same room on the left.
  if ((!is.null(sp_df) && any(nzchar(sp_df$label))) ||
      (!is.null(arrows) && nrow(arrows) > 0L)) {
    lab_chars <- 0L
    if (!is.null(sp_df)) {
      lab_chars <- max(lab_chars, max(nchar(sp_df$label), 0L))
    }
    if (!is.null(arrows) && nrow(arrows) > 0L) {
      lab_chars <- max(lab_chars, max(nchar(arrows$variable), 0L))
    }
    xr <- range(site_df$x, finite = TRUE)
    yr <- range(site_df$y, finite = TRUE)
    if (!is.null(sp_df)) {
      xr <- range(c(xr, sp_df$x), finite = TRUE)
      yr <- range(c(yr, sp_df$y), finite = TRUE)
    }
    rxd <- diff(xr)
    ryd <- diff(yr)
    if (!is.finite(rxd) || rxd <= 0) rxd <- 1
    if (!is.finite(ryd) || ryd <= 0) ryd <- 1
    ## 0.05 for the anchor offset and a margin, plus the label width
    ## (0.015 * rendered y range per character, in units of the x
    ## range).
    side_room <- function(nch) {
      max(0.16, 0.05 + 0.015 * (1.32 * ryd / rxd) * nch)
    }
    right_mult <- side_room(lab_chars)
    left_chars <- 0L
    if (!is.null(lab_df) && nrow(lab_df) > 0L && any(lab_df$hjust == 1)) {
      left_chars <- max(left_chars,
                        max(nchar(lab_df$label[lab_df$hjust == 1]), 0L))
    }
    if (!is.null(arrows) && nrow(arrows) > 0L && any(arrows$hjust > 0.5)) {
      left_chars <- max(left_chars,
                        max(nchar(arrows$variable[arrows$hjust > 0.5]), 0L))
    }
    left_mult <- if (left_chars > 0L) side_room(left_chars) else 0.04
    p <- p +
      ggplot2::scale_x_continuous(
        expand = ggplot2::expansion(mult = c(left_mult, right_mult)),
        labels = eo_plot_tick_labels(decimal_mark)) +
      ggplot2::scale_y_continuous(
        expand = ggplot2::expansion(mult = c(0.14, 0.18)),
        labels = eo_plot_tick_labels(decimal_mark))
  } else {
    p <- p + ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark)) +
      ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark))
  }
  p <- p +
    ggplot2::labs(x = info$labels[1L], y = info$labels[2L],
                  caption = caption, alt = alt) +
    eo_theme_publication() +
    ggplot2::coord_fixed()
  if (!is.null(facet)) {
    p <- p + ggplot2::facet_wrap(~ .data$facet)
  }
  attr(p, "eo_alt_text") <- alt
  p
}

## Alt text and saving ------------------------------------------------------

#' Retrieve the alt text of an EcoOrd plot
#'
#' Returns the alternative text generated by `EO_plot()` (and the other
#' `EO_*` plot functions) from the data the figure draws. The text is
#' stored in the ggplot labels (`labs(alt = ...)`) and as the
#' `eo_alt_text` attribute, so it survives adding layers or themes with
#' `+`; `EO_save_plot()` writes it to a sidecar `.alt.txt` file next to
#' the figure.
#'
#' @param plot A ggplot object returned by an `EO_*` plot function, a
#'   plotly object returned by `EO_plot_3d()`, an `EO_plot_panel`, or a list of them.
#' @return A single character string, a list of strings for a list of
#'   plots, or `NULL` when the plot carries no alt text (e.g. a plot
#'   not made by an `EO_*` plot function).
#'
#' @examples
#' # Ecological example: alt text of a PCoA plot of the dune vegetation
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   p <- EO_plot(eo, group = dune.env$Management)
#'   EO_plot_alt_text(p)
#' }
#'
#' # Agronomic example: alt text survives adding a layer with `+`
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
#' p_soil <- EO_plot(eo_soil) + ggplot2::ggtitle("Soil microbiota (DBC)")
#' EO_plot_alt_text(p_soil)
#'
#' # Diagnostic example: a plot not made by EcoOrd carries no alt text
#' p_plain <- ggplot2::ggplot(data.frame(x = 1:3, y = 1:3),
#'                            ggplot2::aes(x, y)) + ggplot2::geom_point()
#' EO_plot_alt_text(p_plain)
#'
#' @export
EO_plot_alt_text <- function(plot) {
  if (inherits(plot, "EO_plot_panel")) return(attr(plot,"eo_alt_text",exact=TRUE))
  if (inherits(plot, "ggplot")) {
    alt <- plot$labels$alt
    if (is.null(alt) || !length(alt) || !nzchar(alt)) alt <- attr(plot, "eo_alt_text")
    if (is.null(alt) || !length(alt) || !nzchar(alt)) return(NULL)
    return(alt)
  }
  if (inherits(plot, "plotly")) {
    alt <- attr(plot, "eo_alt_text")
    if (is.null(alt) || !length(alt) || !nzchar(alt)) return(NULL)
    return(alt)
  }
  if (is.list(plot)) return(lapply(plot, EO_plot_alt_text))
  stop("'plot' must be a ggplot or plotly object returned by an EO_* plot function.",
       call. = FALSE)
}

# Runtime probe for the Cairo SVG device. capabilities("cairo") reports
# compile-time support only: on macOS CRAN builds the cairo module needs
# XQuartz and, without it, svg() warns and writes no file.
eo_svg_device_ok <- function() {
  if (!isTRUE(capabilities("cairo"))) return(FALSE)
  f <- tempfile(fileext = ".svg")
  on.exit(unlink(f), add = TRUE)
  before <- grDevices::dev.cur()
  ok <- FALSE
  tryCatch(
    withCallingHandlers({
      grDevices::svg(f)
      if (!identical(grDevices::dev.cur(), before)) grDevices::dev.off()
      ok <- file.exists(f) && isTRUE(file.info(f)$size > 0)
    }, warning = function(w) invokeRestart("muffleWarning")),
    error = function(e) NULL)
  ok
}

#' Save an EcoOrd plot for publication
#'
#' PDF and SVG are written as vector graphics (the `dpi` argument is
#' ignored for them). SVG uses base R Cairo when available at run time (probed
#' by actually opening the device; on macOS it needs XQuartz) unless a device
#' is supplied; otherwise ggsave requires an available SVG device. Raster formats (PNG, TIFF, JPEG) default to 600
#' dpi; the requested resolution is written into the file metadata (PNG
#' `pHYs` chunk, TIFF resolution tags), so a 7 x 5 in figure at 600 dpi
#' is stored as 4200 x 3000 px. JPEG files written by the R jpeg device
#' carry no dpi metadata (only the pixel dimensions are exact), so
#' prefer PNG or TIFF when the journal checks dpi from the file. The
#' default PDF device uses the standard PDF base-14 fonts (Helvetica),
#' which are not embedded; for fully embedded fonts pass
#' `device = grDevices::cairo_pdf`. TIFF files can be compressed with
#' `compression = "lzw"`. Recommended sizes follow the usual journal
#' columns: 3.5 in (89 mm, single column) or 7 in (178 mm, double
#' column) wide.
#'
#' When the plot was made by an `EO_*` plot function it carries alt text
#' (see `EO_plot_alt_text()`); with `alt.text = TRUE` (the default)
#' that text is written to a sidecar file next to the figure with the
#' same base name and the suffix `.alt.txt` (e.g. `figure.png` ->
#' `figure.alt.txt`), for submission alongside the figure or for
#' screen-reader use. Vector formats do not embed alt text in the file
#' itself; the sidecar is the accessible copy. A plotly object from
#' `EO_plot_3d()` is saved as a self-contained HTML file (`.html`
#' extension required) with the same `.alt.txt` sidecar.
#'
#' @param plot A ggplot object returned by an `EO_*` plot function, or
#'   a plotly object returned by `EO_plot_3d()`, or an `EO_plot_panel`.
#' @param filename Output filename.
#' @param width,height Dimensions.
#' @param units Units used by `ggplot2::ggsave()`.
#' @param dpi Raster resolution.
#' @param alt.text Write the plot alt text to a sidecar `.alt.txt` file
#'   when the plot carries one.
#' @param ... Additional arguments passed to `ggplot2::ggsave()` (ggplot
#'   plots) or to `htmlwidgets::saveWidget()` (plotly plots).
#' @return The filename invisibly.
#'
#' @examples
#' # Ecological example: save a PCoA plot of the dune vegetation as PNG
#' # at 300 dpi, with the .alt.txt sidecar
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   p <- EO_plot(eo, group = dune.env$Management)
#'   f <- file.path(tempdir(), "dune-pcoa.png")
#'   EO_save_plot(p, f, dpi = 300)
#'   file.exists(f)
#'   file.exists(sub("\\.png$", ".alt.txt", f))
#' }
#'
#' # Agronomic example: save a soil-microbiota plot as PDF (vector;
#' # dpi is ignored) with the sidecar
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
#' f_pdf <- file.path(tempdir(), "soil-pcoa.pdf")
#' EO_save_plot(EO_plot(eo_soil), f_pdf)
#' file.exists(f_pdf)
#'
#' # Diagnostic example: `alt.text = FALSE` writes no sidecar
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_pcoa(sim$x, distance = "bray", correction = "none")
#' f2 <- file.path(tempdir(), "gradient-pcoa.png")
#' EO_save_plot(EO_plot(eo_g), f2, dpi = 300, alt.text = FALSE)
#' file.exists(sub("\\.png$", ".alt.txt", f2))
#'
#' @export
EO_save_plot <- function(plot, filename, width = 7, height = 5,
                         units = "in", dpi = 600, alt.text = TRUE, ...) {
  if (inherits(plot, "plotly")) {
    if (!grepl("\\.html$", filename, ignore.case = TRUE)) {
      stop("A plotly object from `EO_plot_3d()` must be saved with a ",
           "`.html` filename.", call. = FALSE)
    }
    if (!requireNamespace("htmlwidgets", quietly = TRUE)) {
      stop("Saving a plotly object needs the 'htmlwidgets' package.",
           call. = FALSE)
    }
    htmlwidgets::saveWidget(plot, file = filename, selfcontained = TRUE, ...)
  } else if (inherits(plot, c("ggplot", "EO_plot_panel"))) {
    if (inherits(plot,"EO_plot_panel") && !tolower(tools::file_ext(filename)) %in% c("png","tif","tiff","pdf","svg"))
      stop("Panel export requires PNG, TIFF, PDF or SVG.",call.=FALSE)
    # Base R Cairo SVG is vector output and avoids a hidden svglite dependency.
    # Preserve an explicitly supplied device and fall back to ggsave otherwise.
    if (grepl("\\.svg$", filename, ignore.case = TRUE) &&
        !"device" %in% names(list(...)) && isTRUE(eo_svg_device_ok())) {
      ggplot2::ggsave(filename = filename, plot = plot, width = width,
                      height = height, units = units, dpi = dpi,
                      device = grDevices::svg, ...)
    } else {
      ggplot2::ggsave(filename = filename, plot = plot, width = width,
                      height = height, units = units, dpi = dpi, ...)
    }
  } else {
    stop("'plot' must be a ggplot or plotly object returned by an EO_* plot function.",
         call. = FALSE)
  }
  if (isTRUE(alt.text)) {
    alt <- EO_plot_alt_text(plot)
    if (is.character(alt) && length(alt) == 1L && nzchar(alt)) {
      alt.file <- paste0(tools::file_path_sans_ext(filename), ".alt.txt")
      writeLines(enc2utf8(alt), con = alt.file, useBytes = TRUE)
    }
  }
  invisible(filename)
}

## Scree plot ----------------------------------------------------------------

#' Scree plot with the broken-stick criterion
#'
#' @description
#' `EO_scree()` draws the scree plot of an ordination: bars of the
#' percentage of inertia per axis, the expected percentage under the
#' broken-stick null model (Frontier 1976; Legendre & Legendre 2012,
#' section 9.1) as a line, and the axes retained by the broken-stick
#' criterion highlighted. The numbers are exactly those of
#' `EO_table()` -- the plot is a graphical view of that table, which
#' stays the accessible textual version.
#'
#' @details
#' The broken-stick expectation for axis `k` of `p` axes is 100 times
#' (1/p) times the sum of 1/i for i = k, ..., p. An axis is retained
#' when its observed percentage exceeds the expected one. Percentages
#' are over positive eigenvalues for PCoA. NMDS has no eigenvalues, so
#' `EO_scree()` refuses NMDS objects (use `EO_shepard()` instead);
#' CAP has no eigenvalues either (use `EO_table()` for the accuracy
#' by `m`).
#'
#' @param object An ordination object of class `"EO_pcoa"`, `"EO_ca"`,
#'   `"EO_dca"`, `"EO_dbrda"`, `"EO_rda"`, `"EO_cca"` or
#'   `"EO_cca_nonlinear"`.
#' @param max_axes Maximum number of axes drawn (default 10).
#' @param ... Ignored.
#'
#' @return A ggplot object with the alt text in its labels
#'   (`plot$labels$alt`) and in the `eo_alt_text` attribute.
#'
#' @seealso `EO_table()`, `EO_shepard()`.
#'
#' @examples
#' # Ecological example: scree plot of the PCoA of the dune vegetation
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   EO_scree(eo)
#' }
#'
#' # Agronomic example: scree plot of the PCoA of the soil microbiota
#' # (DBC)
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
#' EO_scree(eo_soil)
#'
#' # Diagnostic example: scree plot of the CA of the community simulated
#' # along a known gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_ca(sim$x)
#' EO_scree(eo_g)
#'
#' @export
EO_scree <- function(object, max_axes = 10, ...) {
  tab <- tryCatch(EO_table(object),
                  error = function(e) {
                    stop("`EO_scree()` needs eigenvalues: ",
                         conditionMessage(e), call. = FALSE)
                  })
  if (!all(c("pct_inertia", "broken_stick_pct",
             "retained_broken_stick") %in% names(tab))) {
    stop("`EO_scree()` needs eigenvalues: this object has none ",
         "(NMDS has stress instead -- use `EO_shepard()`; CAP has ",
         "classification accuracy -- use `EO_table()`).", call. = FALSE)
  }
  if (inherits(object, "EO_dca") && !any(is.finite(tab$pct_inertia)))
    stop("DCA additive inertia unavailable; refit with EO_dca before drawing a scree plot.", call. = FALSE)
  k <- min(max_axes, nrow(tab))
  df <- tab[seq_len(k), , drop = FALSE]
  df$axis <- factor(df$axis, levels = df$axis)
  df_bs <- df[is.finite(df$broken_stick_pct), , drop = FALSE]
  df$retained <- ifelse(is.na(df$retained_broken_stick), "Not applicable",
                        ifelse(df$retained_broken_stick, "Retained", "Not retained"))
  alt <- paste0(
    "EcoOrd figure: scree plot of ", class(object)[1L], ". ",
    "Percentage of inertia per axis (bars) and the broken-stick ",
    "expectation (line). Axes retained by the broken-stick criterion: ",
    paste(df$axis[which(df$retained_broken_stick)], collapse = ", "),
    ". Axis 1: ", eo_alt_num(df$pct_inertia[1L]),
    "% (broken-stick ", eo_alt_num(df$broken_stick_pct[1L]), "%).")
  if (inherits(object, "EO_dca")) alt <- paste0(
    "DCA additive inertia as a percentage of total inertia. No broken-stick criterion on truncated spectrum. Axis 1: ",
    eo_alt_num(df$pct_inertia[1L]), "%.")
  ## `fill` lives only on the bars: the top-level aesthetic used to
  ## leak into the line/point layers, which then drew a black point
  ## over each fill key in the legend and duplicated the
  ## "Broken-stick" title.
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$axis)) +
    ggplot2::geom_col(ggplot2::aes(y = .data$pct_inertia,
                                   fill = .data$retained), width = 0.7) +
    ggplot2::geom_line(data = df_bs, ggplot2::aes(y = .data$broken_stick_pct,
                                    group = 1,
                                    colour = "Broken-stick expectation"),
                       linewidth = 0.8, na.rm = TRUE) +
    ggplot2::geom_point(data = df_bs, ggplot2::aes(y = .data$broken_stick_pct,
                                     colour = "Broken-stick expectation"),
                        size = 2, na.rm = TRUE) +
    ggplot2::scale_fill_manual(
      values = c("Retained" = "#0072B2", "Not retained" = "#999999",
                 "Not applicable" = "#BBBBBB"),
      name = "Broken-stick criterion") +
    ggplot2::scale_colour_manual(values = c("Broken-stick expectation" = "#D55E00"),
                                 name = "") +
    ggplot2::labs(x = "Axis", y = "Percentage of inertia (%)",
                  alt = alt) +
    eo_theme_publication() +
    ## Axis names such as "dbRDA1" are six characters wide; drawn
    ## horizontally they run into each other at ten bars, so the
    ## tick labels are angled 45 degrees. This must come after
    ## `eo_theme_publication()`, which sets `axis.text.x` itself.
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45,
                                                       hjust = 1))
  attr(p, "eo_alt_text") <- alt
  p
}

## Shepard diagram ------------------------------------------------------------

#' Shepard diagram of an NMDS solution
#'
#' @description
#' `EO_shepard()` draws the Shepard diagram of an NMDS solution:
#' observed dissimilarities against ordination distances (points), with
#' the fitted monotone regression (disparities, `dhat`) as a step line.
#' The subtitle reports the final stress and, only for verified global stress-1
#' on the proportion scale, the descriptive non-metric fit
#' `R^2 = 1 - stress^2`. This is not regression or predictive R-squared.
#' The numbers are those of the `EO_nmds` object, whose
#' stress table in `EO_table()` stays the accessible textual version.
#'
#' @param object An object of class `"EO_nmds"` with Shepard data
#'   (fitted from a community matrix or a dissimilarity).
#' @param decimal_mark Decimal separator for method labels and continuous position ticks; does not translate the full plot.
#' @param ... Ignored.
#'
#' @return A ggplot object with the alt text in its labels
#'   (`plot$labels$alt`) and in the `eo_alt_text` attribute.
#'
#' @seealso `EO_nmds()`, `EO_scree()`, `EO_table()`.
#'
#' @examples
#' # Ecological example: Shepard diagram of the NMDS of the dune
#' # vegetation
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_nmds(dune, distance = "bray", k = 2, nstarts = 5, seed = 1)
#'   EO_shepard(eo)
#' }
#'
#' # Agronomic example: Shepard diagram of the NMDS of the weed flora
#' # (DIC)
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' eo_weed <- EO_nmds(x_weed, distance = "bray", k = 2, nstarts = 5, seed = 1)
#' EO_shepard(eo_weed)
#'
#' # Diagnostic example: Shepard diagram of the NMDS of the community
#' # simulated along a known gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_nmds(sim$x, distance = "bray", k = 2, nstarts = 5, seed = 1)
#' EO_shepard(eo_g)
#'
#' @export
EO_shepard <- function(object, ..., decimal_mark=c(".",",")) {
  decimal_mark <- match.arg(decimal_mark)
  if (!inherits(object, "EO_nmds")) {
    stop("`EO_shepard()` needs an object of class \"EO_nmds\".", call. = FALSE)
  }
  sh <- object$shepard
  if (is.null(sh) || nrow(sh) == 0L) {
    stop("This NMDS object has no Shepard data.", call. = FALSE)
  }
  known <- isTRUE(object$stress1_proportion) && is.finite(object$stress) && object$stress >= 0 && object$stress <= 1
  r2 <- if (known) 1 - object$stress^2 else NA_real_
  alt <- paste0(
    "EcoOrd figure: Shepard diagram of a ", object$k,
    "-dimensional NMDS. Observed dissimilarity (x axis) against ",
    "ordination distance (y axis); the step line is the fitted monotone ",
    "regression (disparities). Final stress ", eo_alt_num(object$stress),
    if (known) paste0("; non-metric fit R-squared (1 - stress^2) ", eo_plot_fixed(r2,3,decimal_mark), ".") else "; non-metric fit R-squared unavailable for unverified stress definition.")
  ord <- order(sh$dissimilarity)
  line_df <- sh[ord, , drop = FALSE]
  p <- ggplot2::ggplot(sh, ggplot2::aes(x = .data$dissimilarity,
                                        y = .data$ordination_distance)) +
    ggplot2::geom_point(colour = "#56B4E9", size = 1.5, alpha = 0.7) +
    ggplot2::geom_step(data = line_df,
                       ggplot2::aes(y = .data$dhat),
                       colour = "#0072B2", linewidth = 0.9) +
    ggplot2::labs(
      x = "Observed dissimilarity",
      y = "Ordination distance",
      subtitle = paste0(sprintf("NMDS, k = %d; stress = %s",object$k,eo_plot_fixed(object$stress,4,decimal_mark)),
                        if (known) paste0("; non-metric R\u00b2 = ",eo_plot_fixed(r2,3,decimal_mark)) else "; non-metric fit R2 unavailable"),
      alt = alt) +
    eo_theme_publication()
  p <- p + ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark)) +
    ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark))
  attr(p, "eo_alt_text") <- alt
  p
}

## Biplot / triplot -----------------------------------------------------------

#' Biplot and triplot
#'
#' @description
#' `EO_biplot()` draws sites and species together (a biplot), and sites,
#' species and environmental arrows together when `envfit` is supplied
#' (a triplot). It is `EO_plot()` with `display = c("sites", "species")`
#' and the species labels selective by default; see `EO_plot()` for the
#' palette, theme, arrow scale and labelling rules. For dbRDA, when
#' `envfit` is `NULL`, the predictor biplot scores stored in the object
#' are drawn as stored (vegan returns them in ordination units). For
#' CCA, when `envfit` is `NULL`, the biplot scores stored in the
#' object (scaling 2) are drawn as stored, giving the CCA triplot.
#' For the nonlinear CCA the biplot scores of `EO_cca_nonlinear()`
#' are drawn the same way (strategy 2: one arrow per original
#' variable; strategy 1: one arrow per column of `X*`).
#'
#' @details
#' The arrow scale is documented in `EO_plot()`: envfit arrows are
#' direction cosines times `sqrt(R^2)`, rescaled so the longest arrow
#' spans 60% of the smaller plot range. Species scores are scaling-1 by
#' default (`scaling = 1`); use `scaling = 2` for species correlations.
#' PCoA, dbRDA and CAP have no species scores: for them `EO_biplot()`
#' warns and draws sites only (dbRDA with its biplot arrows).
#'
#' @param object An ordination object of class `"EO_pcoa"`,
#'   `"EO_nmds"`, `"EO_ca"`, `"EO_dca"`, `"EO_dbrda"`, `"EO_cap"`,
#'   `"EO_rda"`, `"EO_cca"` or `"EO_cca_nonlinear"`.
#' @param axes Integer vector of the two axes to plot (default `c(1, 2)`).
#' @param scaling Scaling for CA/RDA: `1` or `2`.
#' @param envfit An `"EO_envfit"` object whose arrows are drawn, or
#'   `NULL`.
#' @param species_labels `"selective"` (default), `"all"` or `"none"`.
#' @param max_labels Maximum number of selective species labels.
#' @param group Grouping vector for site colour and shape (one value per
#'   site), or `NULL`.
#' @param envfit_significant Draw only environmental arrows with
#'   adjusted p < 0.05 (default `TRUE`).
#' @param decimal_mark Decimal separator for method labels and continuous position ticks; does not translate the full plot.
#' @param ... Ignored.
#'
#' @return A ggplot object with the alt text in its labels
#'   (`plot$labels$alt`) and in the `eo_alt_text` attribute.
#'
#' @seealso `EO_plot()`, `EO_envfit()`.
#'
#' @examples
#' # Ecological example: RDA triplot of the dune vegetation (Hellinger)
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_rda(dune, ~ Management + A1, data = dune.env)
#'   ef <- EO_envfit(eo, dune.env[, c("A1", "Moisture")],
#'                   permutations = 99, seed = 1)
#'   EO_biplot(eo, group = dune.env$Management, envfit = ef)
#' }
#'
#' # Agronomic example: RDA biplot of the soil microbiota (DBC) without
#' # environmental arrows
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' env_soil <- data.frame(
#'   system = rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4),
#'   block = factor(rep(1:4, 3)))
#' eo_soil <- EO_rda(x_soil, ~ system + block, data = env_soil)
#' EO_biplot(eo_soil, group = env_soil$system)
#'
#' # Diagnostic example: CA biplot of the community simulated along a
#' # known gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_ca(sim$x)
#' EO_biplot(eo_g)
#'
#' @export
EO_biplot <- function(object, axes = c(1, 2), scaling = 1, envfit = NULL,
                      species_labels = c("selective", "all", "none"),
                      max_labels = 10, group = NULL,
                      envfit_significant = TRUE, ..., decimal_mark=c(".",",")) {
  decimal_mark <- match.arg(decimal_mark)
  EO_plot(object, axes = axes, display = c("sites", "species"),
          group = group, envfit = envfit, scaling = scaling,
          species_labels = species_labels, max_labels = max_labels,
          envfit_significant = envfit_significant, decimal_mark=decimal_mark)
}

## Dissimilarity heatmap -------------------------------------------------------

#' Ordered heatmap of a dissimilarity matrix
#'
#' @description
#' `EO_dist_heatmap()` draws the dissimilarity matrix as a heatmap,
#' with rows and columns ordered by the first-axis site scores of the
#' ordination (sites with similar scores sit together), or, when
#' `group` is given, by group and then by the first-axis score within
#' the group. The fill is a white-to-blue gradient (Okabe-Ito blue,
#' `#0072B2`). The numbers are the dissimilarities themselves; the
#' ordering criterion is stated in the alt text and in the caption.
#'
#' @details
#' With more than 30 sites the site names are dropped from the axes
#' (they would overlap) and the heatmap is read as a pattern of blocks.
#' The dissimilarity used is the one stored in the ordination object
#' (`$distance` for PCoA/dbRDA, `$dist` for NMDS); a `"dist"` object or
#' a symmetric dissimilarity matrix can also be passed directly, in
#' which case the ordering is by hierarchical clustering
#' (`stats::hclust()`) instead.
#'
#' @param object An ordination object of class `"EO_pcoa"`, `"EO_nmds"`
#'   or `"EO_dbrda"`, a `"dist"` object, or a symmetric dissimilarity
#'   matrix.
#' @param group Grouping vector (one value per site), used for the
#'   ordering when the object is an ordination, or `NULL`.
#' @param ... Ignored.
#'
#' @return A ggplot object with the alt text in its labels
#'   (`plot$labels$alt`) and in the `eo_alt_text` attribute.
#'
#' @seealso `EO_plot()`.
#'
#' @examples
#' # Ecological example: Bray-Curtis heatmap of the dune vegetation,
#' # ordered by the first PCoA axis
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   EO_dist_heatmap(eo)
#' }
#'
#' # Agronomic example: heatmap of the soil microbiota (DBC), ordered by
#' # cropping system and then by the first PCoA axis
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' system <- rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)
#' eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
#' EO_dist_heatmap(eo_soil, group = system)
#'
#' # Diagnostic example: heatmap of the community simulated along a known
#' # gradient, from the NMDS dissimilarity
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' eo_g <- EO_nmds(sim$x, distance = "bray", k = 2, nstarts = 5, seed = 1)
#' EO_dist_heatmap(eo_g)
#'
#' @export
EO_dist_heatmap <- function(object, group = NULL, ...) {
  d <- NULL
  order_by <- NULL
  order_note <- NULL
  if (inherits(object, c("EO_pcoa", "EO_dbrda"))) {
    d <- if (inherits(object, "EO_dbrda")) object$Y else object$distance
    order_by <- eo_plot_site_scores(object, 1L)[, 1L]
    order_note <- "ordered by the first-axis site scores"
  } else if (inherits(object, "EO_nmds")) {
    d <- object$dist
    order_by <- eo_plot_site_scores(object, 1L)[, 1L]
    order_note <- "ordered by the first-axis site scores"
  } else if (inherits(object, "dist")) {
    d <- object
  } else if (is.matrix(object)) {
    d <- eo_as_dist(object)
  } else {
    stop("`EO_dist_heatmap()` needs an \"EO_pcoa\", \"EO_nmds\" or ",
         "\"EO_dbrda\" object, a \"dist\" object, or a symmetric ",
         "dissimilarity matrix.", call. = FALSE)
  }
  m <- as.matrix(d)
  n <- nrow(m)
  if (!is.null(group)) {
    if (is.null(order_by)) {
      stop("`group` can only order an ordination object.", call. = FALSE)
    }
    if (length(group) != n) {
      stop("`group` has length ", length(group), " but there are ", n,
           " sites.", call. = FALSE)
    }
    ord <- order(as.factor(group), order_by)
    order_note <- "ordered by group and then by the first-axis site scores within the group"
  } else if (!is.null(order_by)) {
    ord <- order(order_by)
  } else {
    hc <- stats::hclust(d)
    ord <- hc$order
    order_note <- "ordered by hierarchical clustering"
  }
  m <- m[ord, ord, drop = FALSE]
  labs <- rownames(m)
  if (is.null(labs)) labs <- paste0("Site", seq_len(n))
  df <- data.frame(
    x = rep(labs, each = n),
    y = rep(labs, times = n),
    value = as.vector(m),
    stringsAsFactors = FALSE
  )
  df$x <- factor(df$x, levels = labs)
  df$y <- factor(df$y, levels = rev(labs))
  alt <- paste0(
    "EcoOrd figure: dissimilarity heatmap, ", n, " sites, ", order_note,
    ". Dissimilarity ranges from ", eo_alt_num(min(m)), " to ",
    eo_alt_num(max(m)), " (mean ", eo_alt_num(mean(m)), ").")
  show_text <- n <= 30L
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$x, y = .data$y,
                                        fill = .data$value)) +
    ggplot2::geom_tile() +
    ggplot2::scale_fill_gradient(low = "white", high = "#0072B2",
                                 name = "Dissimilarity") +
    ggplot2::labs(x = NULL, y = NULL,
                  caption = paste0("Rows and columns ", order_note, "."),
                  alt = alt) +
    eo_theme_publication() +
    ggplot2::theme(axis.text.x = if (show_text) {
      ggplot2::element_text(angle = 45, hjust = 1)
    } else {
      ggplot2::element_blank()
    },
    axis.text.y = if (show_text) {
      ggplot2::element_text()
    } else {
      ggplot2::element_blank()
    },
    axis.ticks = ggplot2::element_blank(),
    panel.grid = ggplot2::element_blank())
  attr(p, "eo_alt_text") <- alt
  p
}

## Contribution plot ------------------------------------------------------------

#' Contributions of species to the axes
#'
#' @description
#' `EO_contrib_plot()` draws, for each plotted axis, the absolute
#' contributions (`ctr`, share of the axis inertia) of the top species
#' from `EO_table(what = "species")`. The numbers are exactly those of
#' that table, which stays the accessible textual version of the figure.
#'
#' @details
#' Species contributions are available for CA, DCA, RDA, CCA and NCCA. For DCA
#' they are descriptive (the scores are rescaled, so the contributions
#' are not CA contributions; see `EO_dca()`). PCoA, NMDS, dbRDA and CAP
#' have no species contributions and are refused with a message.
#'
#' @param object An ordination object of class `"EO_ca"`, `"EO_dca"`,
#'   `"EO_rda"`, `"EO_cca"` or `"EO_cca_nonlinear"`.
#' @param axes Axes to plot (default `1:2`).
#' @param top_n Number of top species per axis (default 10).
#' @param ... Ignored.
#'
#' @return A ggplot object with the alt text in its labels
#'   (`plot$labels$alt`) and in the `eo_alt_text` attribute.
#'
#' @seealso `EO_table()`, `EO_plot()`.
#'
#' @examples
#' # Ecological example: species contributions of the CA of the dune
#' # vegetation
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   eo <- EO_ca(dune)
#'   EO_contrib_plot(eo)
#' }
#'
#' # Agronomic example: species contributions of the DCA of the weed
#' # flora (DIC)
#' x_weed <- EcoOrd:::eo_sim_weed_dic(seed = 20261209)
#' eo_weed <- EO_dca(x_weed)
#' EO_contrib_plot(eo_weed)
#'
#' # Diagnostic example: species contributions of the RDA of the
#' # community simulated along a known gradient
#' sim <- EcoOrd:::eo_sim_gradient(seed = 20261211)
#' env_g <- data.frame(gradient = sim$gradient)
#' eo_g <- EO_rda(sim$x, ~ gradient, data = env_g)
#' EO_contrib_plot(eo_g)
#'
#' @export
EO_contrib_plot <- function(object, axes = 1:2, top_n = 10, ...) {
  if (!inherits(object, c("EO_ca", "EO_dca", "EO_rda", "EO_cca",
                      "EO_cca_nonlinear"))) {
    stop("`EO_contrib_plot()` needs an object of class \"EO_ca\", ",
         "\"EO_dca\", \"EO_rda\", \"EO_cca\" or \"EO_cca_nonlinear\": ",
         "this object has no species contributions.", call. = FALSE)
  }
  tab <- EO_table(object, what = "species", axes = axes)
  axes_lab <- unique(tab$axis)
  tops <- do.call(rbind, lapply(axes_lab, function(ax) {
    sub <- tab[tab$axis == ax, , drop = FALSE]
    sub <- sub[order(sub$ctr, decreasing = TRUE), , drop = FALSE]
    utils::head(sub, top_n)
  }))
  rownames(tops) <- NULL
  ## Order the bars within each axis separately (largest at the top):
  ## a single species factor ordered by the pooled contributions
  ## leaves the bars unsorted inside each facet.
  tops$key <- paste(tops$axis, tops$species, sep = "\r")
  ord <- tops[order(tops$axis, tops$ctr), , drop = FALSE]
  tops$key <- factor(tops$key, levels = ord$key)
  key_labels <- stats::setNames(as.character(tops$species), tops$key)
  tops$axis <- factor(tops$axis, levels = axes_lab)
  top_txt <- vapply(axes_lab, function(ax) {
    sub <- tops[tops$axis == ax, , drop = FALSE]
    sub <- sub[order(sub$ctr, decreasing = TRUE), , drop = FALSE]
    paste0(ax, ": ", sub$species[1L], " (", eo_alt_num(sub$ctr[1L]), ")")
  }, character(1))
  alt <- paste0(
    "EcoOrd figure: species contributions (share of axis inertia) for ",
    paste(axes_lab, collapse = ", "), ". Top species per axis: ",
    paste(top_txt, collapse = "; "), ".")
  p <- ggplot2::ggplot(tops, ggplot2::aes(x = .data$key,
                                          y = .data$ctr)) +
    ggplot2::geom_col(fill = "#0072B2", width = 0.7) +
    ggplot2::facet_wrap(~ .data$axis, scales = "free") +
    ggplot2::coord_flip() +
    ggplot2::scale_x_discrete(labels = key_labels) +
    ggplot2::labs(x = NULL, y = "Absolute contribution (share of axis inertia)",
                  alt = alt) +
    eo_theme_publication()
  attr(p, "eo_alt_text") <- alt
  p
}

## 3D plot -----------------------------------------------------------------------

#' Justification of a 3D plot
#'
#' A 3D plot is only justified when the third axis carries real
#' information. The criterion is registered here and in the report, one
#' per method family:
#'
#' * Eigenvalue methods (PCoA, CA, dbRDA, RDA, CCA): the third axis is
#'   justified when its percentage of inertia is at least 5%, **or**
#'   when it is retained by the broken-stick criterion (observed
#'   percentage above the broken-stick expectation). Both numbers come
#'   from `EO_table()`.
#' * CAP: the third canonical axis is justified when its share of the
#'   squared canonical correlations is at least 5%.
#' * NMDS: there is no inertia, so the criterion is on stress: the 3D
#'   solution is justified when the median stress at k = 3 is below
#'   0.10 **and** at least 25% below the median stress at k = 2
#'   (from the stress table in `EO_table()`). Also requires a comparable
#'   default screen, fitted k = 3, n > 7 and final stress below 0.10.
#' * DCA: no automatic justification from the truncated spectrum.
#'
#' When the criterion fails, `EO_plot_3d()` refuses with a structured
#' error of class `"EO_plot3d_not_justified"` (unless
#' `require_justification = FALSE`, in which case it warns with the
#' same class and draws the plot anyway). A 3D plot is never decorative.
#'
#' @param object An EcoOrd ordination object.
#' @param axes Integer vector of the three axes (default `1:3`).
#' @return A list with `justified` (logical), `criterion` (character),
#'   and the numbers used (`pct3`, `broken_stick3`, `share3`,
#'   `stress2`, `stress3`, as applicable).
#' @keywords internal
#' @noRd
eo_justify_3d <- function(object, axes = 1:3) {
  if (inherits(object, c("EO_rda", "EO_dbrda", "EO_cca"))) return(eo_constrained_3d(object, axes))
  if (inherits(object, "EO_nmds")) {
    tab <- EO_table(object)
    s2 <- tab$stress_median[tab$k == 2L]
    s3 <- tab$stress_median[tab$k == 3L]
    n <- if (is.matrix(object$site_scores)) nrow(object$site_scores) else object$n_sites
    justified <- isTRUE(object$stress_screen_comparable) &&
      isTRUE(object$k == 3L) && isTRUE(n > 7L) &&
      isTRUE(object$stress1_proportion) && isTRUE(object$stress < 0.10) &&
      isTRUE(object$stress >= 0) &&
      length(s3) == 1L && length(s2) == 1L &&
      is.finite(s3) && is.finite(s2) && s2 > 0 && s3 >= 0 &&
      s3 < 0.10 && s3 <= 0.75 * s2
    return(list(
      justified = isTRUE(justified),
      criterion = paste0("NMDS: comparable default stress-1 screen; fitted k = 3, n > 7, ",
                         "final and median k = 3 stress below 0.10, ",
                         "median at least 25% below k = 2"),
      stress2 = if (length(s2)) s2 else NA_real_,
      stress3 = if (length(s3)) s3 else NA_real_))
  }
  if (inherits(object, "EO_cap")) {
    cc <- object$canonical_correlations
    if (length(cc) < 3L) {
      return(list(justified = FALSE,
                  criterion = "CAP: third canonical axis share of squared canonical correlations >= 5%",
                  share3 = NA_real_))
    }
    share3 <- 100 * cc[3L]^2 / sum(cc^2)
    return(list(
      justified = is.finite(share3) && share3 >= 5,
      criterion = paste0("CAP: third canonical axis share of squared ",
                         "canonical correlations >= 5%"),
      share3 = share3))
  }
  tab <- EO_table(object)
  if (!all(c("pct_inertia", "broken_stick_pct") %in% names(tab))) {
    stop("`EO_plot_3d()` needs eigenvalues or an NMDS stress table.",
         call. = FALSE)
  }
  if (inherits(object, "EO_dbrda")) {
    if (any(tab$eigenvalue < 0)) {
      return(list(justified = FALSE,
                  criterion = "Indefinite dbRDA spectrum: ordinary inertia-based 3D justification unavailable"))
    }
    tab <- tab[tab$eigenvalue > 0, , drop = FALSE]
  }
  if (inherits(object, "EO_dca")) {
    return(list(justified = FALSE,
      criterion = "DCA: no automatic 3D justification from a truncated spectrum; inspect gradients and sensitivity"))
  }
  pct3 <- tab$pct_inertia[axes[3L]]
  bs3 <- tab$broken_stick_pct[axes[3L]]
  justified <- is.finite(pct3) &&
    (pct3 >= 5 || (is.finite(bs3) && pct3 > bs3))
  list(
    justified = isTRUE(justified),
    criterion = paste0("Third-axis inertia >= 5% or retained by broken-stick"),
    pct3 = pct3,
    broken_stick3 = bs3)
}

#' Interactive 3D ordination plot (justified only)
#'
#' @description
#' `EO_plot_3d()` draws an interactive 3D scatter of the first three
#' axes with `plotly` (rotation, zoom, identification of sites on
#' hover). A 3D plot is only justified when the third axis carries real
#' information -- see the criterion below; when it does not, the
#' function refuses (or warns with `require_justification = FALSE`).
#' With `interactive = FALSE`, or when `plotly` is not installed, a
#' static `ggplot2` fallback is returned instead: axes 1 and 2, with
#' the point size proportional to the (rescaled) third-axis score, so
#' the third dimension stays visible in print.
#'
#' @details
#' **Justification criterion (registered).** Eigenvalue methods (PCoA,
#' CA, dbRDA, RDA, CCA): the third axis is justified when its percentage
#' of inertia is at least 5%, or when it is retained by the broken-stick
#' criterion. CAP: the third canonical axis is justified when its share
#' of the squared canonical correlations is at least 5%. NMDS: the 3D
#' solution is justified when the median stress at k = 3 is below 0.10
#' and at least 25% below the median stress at k = 2, with comparable default
#' stress-1 screening, a fitted k = 3, n > 7 and final stress below 0.10.
#' For RDA, dbRDA and CCA, automatic justification requires three real
#' constrained axes, a complete positive constrained spectrum, and the
#' third displayed axis at least 5% of total inertia or above its
#' constrained broken-stick expectation.
#' DCA has no automatic justification from its truncated spectrum. When the criterion fails, `EO_plot_3d()` stops
#' with a structured error of class `"EO_plot3d_not_justified"` giving
#' the numbers, unless `require_justification = FALSE`, in which case
#' it warns with the same class and draws the plot anyway.
#'
#' **Static fallback.** When `interactive = FALSE` or `plotly` is not
#' installed, the returned ggplot shows axes 1 and 2 with point size
#' mapped to the third-axis score rescaled to the interval 1--4; the
#' caption states that it is the static fallback. The interactive
#' plotly object carries its alt text as the `eo_alt_text` attribute
#' (see `EO_plot_alt_text()`); save it with `EO_save_plot()` to an
#' `.html` file.
#'
#' @param object An ordination object of class `"EO_pcoa"`,
#'   `"EO_nmds"`, `"EO_ca"`, `"EO_dca"`, `"EO_dbrda"`, `"EO_cap"`,
#'   `"EO_rda"`, `"EO_cca"` or `"EO_cca_nonlinear"`.
#' @param axes Integer vector of the three axes to plot (default `1:3`).
#' @param group Grouping vector for point colour (one value per site),
#'   or `NULL`.
#' @param interactive Use `plotly` when available (default `TRUE`).
#' @param require_justification Refuse (error) when the 3D criterion
#'   fails (default `TRUE`); with `FALSE`, warn and draw anyway.
#' @param decimal_mark Decimal separator for method labels and continuous position ticks; does not translate the full plot.
#' @param ... Ignored.
#'
#' @return A plotly object (class `c("EO_plot_3d", "plotly",
#'   "htmlwidget")`) with the alt text in the `eo_alt_text` attribute,
#'   or a ggplot object (static fallback) with the alt text in its
#'   labels.
#'
#' @seealso `EO_plot()`, `EO_plot_alt_text()`, `EO_save_plot()`,
#'   `EO_table()`.
#'
#' @examples
#' # Ecological example: interactive 3D PCoA of the dune vegetation --
#' # axis 3 carries 9.1% of the inertia, so the 3D plot is justified
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo <- EO_pcoa(dune, distance = "bray", correction = "lingoes")
#'   EO_plot_3d(eo, group = dune.env$Management)
#' }
#'
#' # Agronomic example: static fallback of the 3D PCoA of the soil
#' # microbiota (DBC) -- axis 3 carries 12.4% of the inertia
#' x_soil <- EcoOrd:::eo_sim_soil_dbc(seed = 20261210)
#' system <- rep(c("Soja_milho", "Pastagem", "Mata_nativa"), each = 4)
#' eo_soil <- EO_pcoa(x_soil, distance = "bray", correction = "lingoes")
#' EO_plot_3d(eo_soil, group = system, interactive = FALSE)
#'
#' # Diagnostic example: dbRDA of the dune vegetation -- axis 3 carries
#' # only 4.3% of the inertia and is not retained by broken-stick, so
#' # the 3D plot is NOT justified; with `require_justification = FALSE`
#' # it warns and draws anyway
#' if (requireNamespace("vegan", quietly = TRUE)) {
#'   data(dune, package = "vegan")
#'   data(dune.env, package = "vegan")
#'   eo_db <- EO_dbrda(dune, ~ Management + A1, data = dune.env,
#'                     distance = "bray")
#'   EO_plot_3d(eo_db, require_justification = FALSE, interactive = FALSE)
#' }
#'
#' @export
EO_plot_3d <- function(object, axes = 1:3, group = NULL,
                       interactive = TRUE, require_justification = TRUE,
                       ..., decimal_mark=c(".",",")) {
  decimal_mark <- match.arg(decimal_mark)
  if (!is.numeric(axes) || length(axes) != 3L || any(!is.finite(axes)) ||
      any(axes != floor(axes)) || any(axes < 1) || anyDuplicated(axes))
    stop("`axes` must select exactly three distinct positive integer axes.", call. = FALSE)
  axes <- as.integer(axes)
  ## How many axes does this ordination actually have? (dbRDA/RDA store
  ## only some scores, but the fit holds them all.)
  n_axes <- if (inherits(object, "EO_nmds")) {
    object$k
  } else if (inherits(object, "EO_cap")) {
    length(object$canonical_correlations)
  } else if (inherits(object, "EO_dbrda")) {
    sum(c(object$eigenvalues_constrained, object$eigenvalues_unconstrained) > 0)
  } else if (inherits(object, c("EO_rda", "EO_cca"))) {
    length(object$eigenvalues_constrained) +
      length(object$eigenvalues_unconstrained)
  } else if (inherits(object, "EO_cca_nonlinear")) {
    length(object$eigenvalues)
  } else if (inherits(object, "EO_ca")) {
    ncol(object$site_scores1)
  } else if (inherits(object, "EO_pcoa") || inherits(object, "EO_dca")) {
    ncol(object$site_scores)
  } else {
    stop("`EO_plot_3d()` does not accept objects of class ",
         paste(class(object), collapse = ", "), ".", call. = FALSE)
  }
  if (max(axes) > n_axes) {
    extra <- if (inherits(object, "EO_nmds")) {
      paste0(" This NMDS solution has only ", object$k,
             " dimensions; refit with k = 3 to draw a 3D plot.")
    } else {
      ""
    }
    stop("`axes` asks for axis ", max(axes), " but this ordination has ",
         "only ", n_axes, " axes.", extra, call. = FALSE)
  }
  just <- eo_justify_3d(object, axes)
  if (!isTRUE(just$justified)) {
    nums <- paste(
      c(if (!is.null(just$pct3)) sprintf("axis-3 inertia %.2f%%", just$pct3),
        if (!is.null(just$broken_stick3)) sprintf("broken-stick %.2f%%", just$broken_stick3),
        if (!is.null(just$share3)) sprintf("axis-3 share %.2f%%", just$share3),
        if (!is.null(just$stress2)) sprintf("median stress k = 2: %.4f", just$stress2),
        if (!is.null(just$stress3)) sprintf("median stress k = 3: %.4f", just$stress3)),
      collapse = "; ")
    msg <- paste0("A 3D plot is not justified for this ordination (",
                  just$criterion, "; ", nums, "). ",
                  "Use axes 1-2 with `EO_plot()`, or set ",
                  "`require_justification = FALSE` to draw it anyway.")
    if (isTRUE(require_justification)) {
      stop(structure(list(message = msg, call = NULL),
                     class = c("EO_plot3d_not_justified", "error", "condition")))
    }
    warning(structure(list(message = msg, call = NULL),
                      class = c("EO_plot3d_not_justified", "warning", "condition")))
  }
  info <- eo_axis_info(object, axes, decimal_mark)
  site_mat <- eo_plot_site_scores(object, axes)
  n_sites <- nrow(site_mat)
  if (!is.null(group)) {
    if (length(group) != n_sites) {
      stop("`group` has length ", length(group), " but the ordination has ",
           n_sites, " sites.", call. = FALSE)
    }
    group <- as.factor(group)
  }
  df <- data.frame(
    x = site_mat[, 1L], y = site_mat[, 2L], z = site_mat[, 3L],
    site = rownames(site_mat),
    stringsAsFactors = FALSE
  )
  if (!is.null(group)) df$group <- group
  alt <- paste0(
    "EcoOrd figure: interactive 3D plot of ", info$method, ", ",
    paste(info$labels, collapse = ", "), ". ", n_sites, " sites. ",
    "Justification: ", just$criterion, ".")
  if (!is.null(group)) {
    alt <- paste0(alt, " Sites coloured by group (",
                  paste(levels(group), collapse = ", "), ").")
  }
  use_plotly <- isTRUE(interactive) && requireNamespace("plotly", quietly = TRUE)
  if (use_plotly) {
    pal <- if (!is.null(group)) eo_palette(nlevels(group)) else "#0072B2"
    p <- plotly::plot_ly(df, x = ~x, y = ~y, z = ~z,
                         color = if (!is.null(group)) ~group else NULL,
                         colors = pal,
                         text = ~site, hoverinfo = "text+x+y+z",
                         type = "scatter3d", mode = "markers",
                         marker = list(size = 4))
    p <- plotly::layout(
      p,
      separators = if (decimal_mark==",") ",." else ".,",
      scene = list(xaxis = list(title = info$labels[1L]),
                   yaxis = list(title = info$labels[2L]),
                   zaxis = list(title = info$labels[3L])))
    class(p) <- c("EO_plot_3d", class(p))
    attr(p, "eo_alt_text") <- alt
    attr(p, "eo_justification") <- just
    return(p)
  }
  if (isTRUE(interactive)) {
    warning("Package 'plotly' is not installed: returning the static ",
            "ggplot2 fallback instead of an interactive 3D plot.",
            call. = FALSE)
  }
  zr <- range(df$z, finite = TRUE)
  df$size3 <- if (diff(zr) > 0) {
    1 + 3 * (df$z - zr[1L]) / diff(zr)
  } else {
    rep(2.5, nrow(df))
  }
  alt_static <- paste0(alt, " Static fallback: axes 1 and 2 are drawn, ",
                       "with point size proportional to the rescaled ",
                       "third-axis score.")
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$x, y = .data$y))
  if (!is.null(group)) {
    lv <- levels(group)
    pal <- eo_palette(length(lv))
    p <- p + ggplot2::geom_point(
      ggplot2::aes(colour = .data$group, shape = .data$group,
                   size = .data$size3), show.legend = TRUE) +
      ggplot2::scale_colour_manual(values = stats::setNames(pal, lv),
                                   name = "Group") +
      ggplot2::scale_shape_manual(values = stats::setNames(eo_shapes(length(lv)), lv),
                                  name = "Group") +
      ggplot2::scale_size_continuous(name = "Axis 3 (rescaled)") +
      ## The size aesthetic shrinks the Group legend keys to the
      ## smallest point size; restore readable keys. Colour and
      ## shape share one merged "Group" legend, so the override is
      ## given once: repeating it on the shape guide warns
      ## "Duplicated `override.aes` is ignored".
      ggplot2::guides(colour = ggplot2::guide_legend(
                        override.aes = list(size = 3)))
  } else {
    p <- p + ggplot2::geom_point(
      ggplot2::aes(size = .data$size3), colour = "#0072B2",
      show.legend = TRUE) +
      ggplot2::scale_size_continuous(name = "Axis 3 (rescaled)")
  }
  p <- p +
    ggplot2::labs(x = info$labels[1L], y = info$labels[2L],
                  caption = "Static fallback of the 3D plot: point size is the rescaled third-axis score.",
                  alt = alt_static) +
    eo_theme_publication()
  p <- p + ggplot2::scale_x_continuous(labels=eo_plot_tick_labels(decimal_mark)) +
    ggplot2::scale_y_continuous(labels=eo_plot_tick_labels(decimal_mark))
  attr(p, "eo_alt_text") <- alt_static
  attr(p, "eo_justification") <- just
  p
}
