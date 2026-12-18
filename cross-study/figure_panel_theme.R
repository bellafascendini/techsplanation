## Settings shared by the figure scripts: sizes, theme, significance labels, and saving.
## Panels are drawn at their printed size and assembled (with panel letters) afterwards.

library(tidyverse)
library(ggsignif)

full_width <- 520 / 72    # inches (18.3 cm, two journal columns)

# geom_text() and geom_signif() use millimetres, so point sizes are divided by .pt:
# size = 8 / .pt gives 8-point text

theme_panel <- function() {
  theme_minimal(base_size = 8) +
    theme(plot.title = element_text(face = "bold", size = 8, hjust = .5, margin = margin(b = 3)),
          axis.title = element_text(size = 8),
          axis.text = element_text(size = 7, colour = "grey20"),
          strip.text = element_text(face = "bold", size = 8, margin = margin(b = 3, t = 2)),
          legend.title = element_text(size = 8),
          legend.text = element_text(size = 8),
          legend.key.size = unit(8, "pt"),
          legend.box.spacing = unit(4, "pt"),
          panel.grid = element_blank(),
          axis.line = element_line(linewidth = .3, colour = "grey25"),
          axis.ticks = element_line(linewidth = .3, colour = "grey25"),
          axis.ticks.length = unit(2, "pt"),
          plot.margin = margin(2, 2, 2, 2))
}

# Stars, or nothing if p >= .05
stars <- function(p) {
  case_when(is.na(p) ~ "", p < .001 ~ "***", p < .01 ~ "**", p < .05 ~ "*", TRUE ~ "")
}

# Stars, or the p value if p >= .05
p_label <- function(p) {
  case_when(p < .05 ~ stars(p),
            p > .995 ~ "p > 0.99",
            round(p, 2) == .05 ~ sprintf("p = %.3f", p),
            TRUE ~ sprintf("p = %.2f", p))
}

# Significance brackets. `data` has the columns xmin, xmax, y_position, and annotations.
# p values sit slightly higher above the bracket than stars do.
brackets <- function(data, tip_length = .01) {
  bracket <- aes(xmin = xmin, xmax = xmax, annotations = annotations, y_position = y_position)
  with_stars <- filter(data, str_detect(annotations, "\\*"))
  with_p     <- filter(data, str_detect(annotations, "p"))
  list(
    if (nrow(with_stars) > 0)
      geom_signif(data = with_stars, bracket, manual = TRUE, inherit.aes = FALSE,
                  tip_length = tip_length, textsize = 8 / .pt, vjust = .1),
    if (nrow(with_p) > 0)
      geom_signif(data = with_p, bracket, manual = TRUE, inherit.aes = FALSE,
                  tip_length = tip_length, textsize = 8 / .pt, vjust = -.3))
}

# Save a figure as a PDF (width and height in inches)
save_pdf <- function(plot, file, width, height) {
  if (capabilities("aqua")) {
    quartz(file = file, type = "pdf", width = width, height = height)    # macOS
  } else {
    cairo_pdf(file, width = width, height = height)
  }
  print(plot)
  invisible(dev.off())
}
