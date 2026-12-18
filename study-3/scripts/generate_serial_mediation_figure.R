## Fig S6: serial mediation of the LLM-rewrite effect on deference through fluency and
## truth, Studies 1-3 combined. The estimates come from study3_analysis.Rmd.
## Run from this folder: Rscript generate_serial_mediation_figure.R

source("../../cross-study/figure_panel_theme.R")
library(ggtext)
library(grid)

paths <- read_csv("../data/serial_mediation_pooled.csv", show_col_types = FALSE)
estimates <- setNames(sprintf("%.2f%s", paths$estimate, p_label(paths$p)), paths$path)

box <- roundrectGrob(r = unit(2, "pt"), gp = gpar(col = "#1a1a1a", fill = "white", lwd = 1))
box_labels <- tribble(
  ~x, ~y, ~label,
  14, 30, "LLM rewrite\n(vs. original)",
  32, 76, "Perceived\nfluency",
  68, 76, "Perceived\ntruth",
  86, 30, "Deference")

# Positions run from 0 to 100 on both axes
# Arrows; the path through fluency and then truth is thicker
arrows <- tribble(
  ~x,   ~y,   ~xend, ~yend, ~width,
  26.5, 30,   73.5,  30,    .4,       # direct effect
  24,   40.5, 62,    65.5,  .4,       # rewrite to truth
  38,   65.5, 76,    40.5,  .4,       # fluency to deference
  19,   40.5, 27,    65.5,  .75,      # rewrite to fluency
  44.5, 76,   55.5,  76,    .75,      # fluency to truth
  73,   65.5, 81,    40.5,  .75)      # truth to deference

# Coefficients, with the subscripts in smaller type
labels <- tribble(
  ~x,   ~y,   ~hjust, ~angle, ~label,
  21.5, 58,   1,      0,      paste("<i>a</i><sub><span style='font-size:6pt'>1</span></sub> =", estimates["a1"]),
  50,   81.5, .5,     0,      paste("<i>d</i><sub><span style='font-size:6pt'>21</span></sub> =", estimates["d21"]),
  78.5, 58,   0,      0,      paste("<i>b</i><sub><span style='font-size:6pt'>2</span></sub> =", estimates["b2"]),
  33.5, 53,   .5,     19.7,   paste("<i>a</i><sub><span style='font-size:6pt'>2</span></sub> =", estimates["a2"]),
  66.5, 53,   .5,     -19.7,  paste("<i>b</i><sub><span style='font-size:6pt'>1</span></sub> =", estimates["b1"]))

figure <- ggplot() +
  geom_segment(data = arrows, aes(x, y, xend = xend, yend = yend, linewidth = width),
               colour = "#2166ac",
               arrow = arrow(angle = 20, length = unit(3.5, "pt"), type = "closed")) +
  scale_linewidth_identity() +
  annotation_custom(box, xmin = 1.5, xmax = 26.5, ymin = 19.5, ymax = 40.5) +
  annotation_custom(box, xmin = 20, xmax = 44, ymin = 66, ymax = 86) +
  annotation_custom(box, xmin = 56, xmax = 80, ymin = 66, ymax = 86) +
  annotation_custom(box, xmin = 73.5, xmax = 98.5, ymin = 19.5, ymax = 40.5) +
  geom_text(data = box_labels, aes(x, y, label = label), size = 8 / .pt, colour = "#1a1a1a",
            lineheight = .93) +
  geom_richtext(data = labels, aes(x, y, label = label, hjust = hjust, angle = angle),
                size = 7 / .pt, colour = "#2166ac", fill = NA, label.colour = NA,
                label.padding = unit(0, "pt")) +
  annotate("text", x = 50, y = 24, parse = TRUE, size = 7 / .pt, colour = "#2166ac",
           label = paste0("italic('c′')*' = ", estimates["direct"], "'")) +
  coord_cartesian(xlim = c(0, 100), ylim = c(19, 89), expand = FALSE, clip = "off") +
  theme_void() +
  theme(plot.margin = margin(4, 4, 4, 4), plot.background = element_rect(fill = "white", colour = NA))
save_pdf(figure, "../figures/serial_mediation.pdf", full_width, 2.75)
