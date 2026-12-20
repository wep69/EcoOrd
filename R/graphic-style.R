#' Publication theme for EcoOrd graphics
#' @param preset Publication, minimal or presentation layout.
#' @param base_size Positive base text size in points; defaults to 11, 11 or 16.
#' @param base_family Font family available on the local device; empty uses its default.
#' @param legend_position Legend location.
#' @return A ggplot2 theme. Does not change the global theme or plot data.
#' @examples
#' EO_plot_theme()
#' ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
#'   ggplot2::geom_point() + EO_plot_theme("presentation")
#' @export
EO_plot_theme <- function(preset=c("publication","minimal","presentation"),
                          base_size=NULL, base_family="", legend_position="right") {
  preset <- match.arg(preset)
  legend_position <- match.arg(legend_position,c("right","left","top","bottom","none"))
  if (is.null(base_size)) base_size <- if (preset=="presentation") 16 else 11
  if (!is.numeric(base_size) || length(base_size)!=1L || !is.finite(base_size) || base_size<=0)
    stop("base_size must be positive and finite.",call.=FALSE)
  if (!is.character(base_family) || length(base_family)!=1L || is.na(base_family))
    stop("base_family must be one character string.",call.=FALSE)
  base <- if (preset=="minimal") ggplot2::theme_minimal(base_size=base_size,base_family=base_family) else
    ggplot2::theme_bw(base_size=base_size,base_family=base_family)
  base + ggplot2::theme(
    panel.grid.major.x=ggplot2::element_blank(), panel.grid.minor=ggplot2::element_blank(),
    axis.title=ggplot2::element_text(face="bold"), strip.text=ggplot2::element_text(face="bold"),
    panel.border=if (preset=="minimal") ggplot2::element_blank() else ggplot2::element_rect(linewidth=.6),
    axis.ticks=ggplot2::element_line(linewidth=.5), legend.key.height=ggplot2::unit(.9,"lines"),
    legend.position=legend_position, plot.margin=ggplot2::margin(7,9,7,7,"pt"))
}

#' Accessible colour and symbol palette
#' @param n Number of colours (nonnegative integer).
#' @param kind Qualitative groups, sequential magnitudes, or diverging signed values.
#' @return List of colours and, for qualitative groups, point shapes; fallback is logical.
#' @details Qualitative colours use Okabe-Ito for up to eight levels. Additional
#'   hues and recycled shapes are not guaranteed distinguishable. Use facets or direct labels.
#'   Sequential and diverging ramps are intended for continuous scales, not group identities.
#' @examples
#' EO_plot_palette(4)
#' EO_plot_palette(9, "diverging")
#' @export
EO_plot_palette <- function(n,kind=c("qualitative","sequential","diverging")) {
  kind <- match.arg(kind)
  if (!is.numeric(n) || length(n)!=1L || !is.finite(n) || n<0 || n!=floor(n) || n>10000)
    stop("n must be an integer from 0 to 10000.",call.=FALSE)
  n <- as.integer(n)
  fallback <- kind=="qualitative" && n>8L
  colours <- if (kind=="qualitative") {
    if (fallback) {
      warning("More than 8 groups: fallback hues and recycled shapes may be harder to distinguish; consider facets or direct labels.",call.=FALSE)
      grDevices::hcl(h=seq(15,375,length.out=n+1L)[seq_len(n)],c=100,l=65)
    } else eo_okabe_ito()[seq_len(n)]
  } else if (!n) character() else if (kind=="sequential") {
    grDevices::colorRampPalette(c("#F2F2F2","#0072B2"))(n)
  } else if (n==1L) "#F2F2F2" else {
    grDevices::colorRampPalette(c("#D55E00","#F2F2F2","#0072B2"))(n)
  }
  list(colours=colours,shapes=if (kind=="qualitative") eo_shapes(n) else NULL,
       kind=kind,fallback=fallback)
}

#' Format numeric plot labels without changing values
#' @param x Numeric vector.
#' @param decimal_mark Decimal point or comma.
#' @param digits Significant digits (1 to 15).
#' @param percent Interpret the input as proportions and display percentages.
#' @return Character vector; nonfinite entries are NA_character_.
#' @examples
#' EO_plot_number(c(.1234,.005), ",", percent=TRUE)
#' EO_plot_number(c(-.5,1e-8), ".")
#' @export
EO_plot_number <- function(x,decimal_mark=c(".",","),digits=6,percent=FALSE) {
  decimal_mark <- match.arg(decimal_mark)
  if (!is.numeric(x) || !is.numeric(digits) || length(digits)!=1L ||
      !is.finite(digits) || digits<1 || digits>15 || digits!=floor(digits) ||
      !is.logical(percent) || length(percent)!=1L || is.na(percent))
    stop("Numeric x, integer digits in 1:15 and logical percent required.",call.=FALSE)
  v <- if (percent) 100*x else x
  out <- rep(NA_character_,length(v)); ok <- is.finite(v)
  if (any(ok)) out[ok] <- trimws(formatC(v[ok],format="g",digits=digits,decimal.mark=decimal_mark))
  if (percent) out[ok] <- paste0(out[ok],"%")
  names(out) <- names(x)
  out
}

#' Plotmath labels for stored statistical results
#' @param statistic Statistic to label; raw and adjusted p-values are distinct.
#' @param value A single numeric value, or NA for unavailable results.
#' @param decimal_mark Decimal point or comma.
#' @param digits Significant digits for display.
#' @return An expression usable in ggplot2 labels. No statistics are calculated.
#' @details The number is a quoted literal within plotmath, so a decimal comma
#'   is rendered as text and never parsed as an R argument separator. Small
#'   positive p-values retain scientific notation instead of rounding to zero.
#' @examples
#' EO_plot_math("r2", .824, ",")
#' EO_plot_math("p_adjusted", .0012)
#' ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
#'   ggplot2::geom_point() + ggplot2::labs(subtitle=EO_plot_math("r2", .75))
#' @export
EO_plot_math <- function(statistic=c("r2","r2_adjusted","p","p_adjusted","stress","mcse"),
                         value,decimal_mark=c(".",","),digits=4) {
  statistic <- match.arg(statistic); decimal_mark <- match.arg(decimal_mark)
  if (!is.numeric(value) || length(value)!=1L || is.infinite(value))
    stop("value must be a single finite numeric value or NA.",call.=FALSE)
  if (statistic %in% c("p","p_adjusted") && !is.na(value) && (value<0 || value>1))
    stop("p-values must be between zero and one.",call.=FALSE)
  if (statistic %in% c("stress","mcse") && !is.na(value) && value<0)
    stop("Stress and MCSE must be nonnegative.",call.=FALSE)
  txt <- EO_plot_number(value,decimal_mark,digits)
  if (is.na(txt)) txt <- "NA"
  if (grepl("[eE][+-]?[0-9]+$",txt)) {
    parts <- strsplit(txt,"[eE]")[[1L]]
    mantissa <- parts[1L]; exponent <- as.integer(parts[2L])
    txt <- bquote(.(mantissa) %*% 10^.(exponent))
  }
  expr <- switch(statistic,r2=bquote(italic(R)^2 == .(txt)),
    r2_adjusted=bquote(italic(R)[adj]^2 == .(txt)),p=bquote(italic(p) == .(txt)),
    p_adjusted=bquote(italic(p)[adj] == .(txt)),stress=bquote(Stress == .(txt)),
    mcse=bquote(SE[MC] == .(txt)))
  as.expression(list(expr))
}

#' Publication export dimensions and raster resolution
#' @param preset Single column, double column or presentation.
#' @param dpi Positive raster resolution in dots per inch.
#' @param units Inches or millimetres.
#' @return Named list of width, height, units and dpi for EO_save_plot.
#' @details Vector PDF and SVG do not have a raster dpi for vector elements.
#'   Journal-specific dimensions and fonts take precedence over these presets.
#' @examples
#' EO_plot_profile("single", units="mm")
#' EO_plot_profile("double", dpi=300)
#' @export
EO_plot_profile <- function(preset=c("single","double","presentation"),dpi=600,units=c("in","mm")) {
  preset <- match.arg(preset); units <- match.arg(units)
  if (!is.numeric(dpi) || length(dpi)!=1L || !is.finite(dpi) || dpi<=0)
    stop("dpi must be positive and finite.",call.=FALSE)
  wh <- switch(preset,single=c(3.5,3),double=c(7,5),presentation=c(10,5.625))
  if (units=="mm") wh <- wh*25.4
  list(width=wh[1L],height=wh[2L],units=units,dpi=dpi)
}

# Helpers for known continuous axes and fixed-precision method labels.
eo_plot_tick_labels <- function(decimal_mark) {
  decimal_mark <- match.arg(decimal_mark,c(".",","))
  function(x) EO_plot_number(x,decimal_mark,digits=10)
}
eo_plot_fixed <- function(x,digits,decimal_mark) {
  ifelse(is.finite(x),formatC(x,format="f",digits=digits,decimal.mark=decimal_mark),"NA")
}
