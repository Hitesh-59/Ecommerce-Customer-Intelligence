# Plot helper utilities for the E-Commerce Customer Intelligence Suite.

#' Save a ggplot object to outputs/figures with consistent dimensions.
#'
#' @param plot A ggplot object.
#' @param filename Relative path under outputs/figures/ (e.g. "eda/plot.png").
#' @param width Width in inches.
#' @param height Height in inches.
#' @param dpi Resolution.
#' @return Invisibly returns the path written.
#' @examples
#' \dontrun{
#' save_plot(p, "eda/revenue.png")
#' }
save_plot <- function(plot, filename, width = 10, height = 7, dpi = 300) {
  out_dir <- dirname(filename)
  full_dir <- here::here("outputs", "figures", out_dir)
  if (!dir.exists(full_dir)) {
    dir.create(full_dir, recursive = TRUE, showWarnings = FALSE)
  }
  path <- here::here("outputs", "figures", filename)
  ggplot2::ggsave(
    filename = path,
    plot = plot,
    width = width,
    height = height,
    dpi = dpi
  )
  invisible(path)
}

#' Named vector of brand colours for the five customer segments.
#'
#' @return Named character vector (hex colours).
#' @examples
#' segment_colors()
segment_colors <- function() {
  c(
    "Champions" = "#2E86AB",
    "Loyal Customers" = "#A23B72",
    "Potential Loyalists" = "#F18F01",
    "At-Risk" = "#C73E1D",
    "Lost" = "#6C757D"
  )
}

#' Project ggplot2 theme extending theme_minimal().
#'
#' @return A ggplot2 theme object.
#' @examples
#' ggplot2::ggplot() + theme_project()
theme_project <- function() {
  ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 14),
      plot.subtitle = ggplot2::element_text(colour = "grey40"),
      legend.position = "bottom"
    )
}

#' Format numbers as US currency strings.
#'
#' @param x Numeric vector.
#' @return Character vector.
#' @examples
#' format_currency(c(1234.5, NA))
format_currency <- function(x) {
  ifelse(
    is.na(x),
    NA_character_,
    scales::dollar(x, accuracy = 0.01)
  )
}
