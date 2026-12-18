## Mediation path diagrams: Fig 2C (Study 1), fig. S2C (Study 2), Fig 3D (Study 3), and
## fig. S12A (Study 4). The estimates come from the study reports.
## Run from this folder: Rscript mediation_path_diagrams.R

source("figure_panel_theme.R")
library(grid)

# Draws one diagram from a row of estimates and saves it (width and height in points)
draw_mediation <- function(estimates, rewrite_label, file, width, height,
                           composite_label = "Composite\nmeasure", composite_size = 8, title = NULL) {
  box <- roundrectGrob(r = unit(2, "pt"), gp = gpar(col = "#1a1a1a", fill = "white", lwd = 1.1))
  arrowhead <- arrow(angle = 20, length = unit(4, "pt"), type = "closed")

  # Positions run from 0 to 100 on both axes
  figure <- ggplot() +
    # Boxes
    annotation_custom(box, xmin = .5, xmax = 31.5, ymin = 18.5, ymax = 49.5) +
    annotation_custom(box, xmin = 34.5, xmax = 65.5, ymin = 59.5, ymax = 90.5) +
    annotation_custom(box, xmin = 68.5, xmax = 99.5, ymin = 18.5, ymax = 49.5) +
    annotate("text", x = 16, y = 34, label = rewrite_label, size = 7 / .pt, lineheight = .93) +
    annotate("text", x = 50, y = 75, label = composite_label, size = composite_size / .pt,
             lineheight = .91) +
    annotate("text", x = 84, y = 34, label = "Deference", size = 8 / .pt) +
    # Arrows: direct effect (dashed), path a, and path b
    annotate("segment", x = 32, xend = 68, y = 34, yend = 34, colour = "#bcbcbc", linewidth = .45,
             linetype = "22", arrow = arrowhead) +
    annotate("segment", x = 31, xend = 40, y = 50, yend = 60, colour = "#2166ac", linewidth = .7,
             arrow = arrowhead) +
    annotate("segment", x = 60, xend = 69, y = 60, yend = 50, colour = "#2166ac", linewidth = .7,
             arrow = arrowhead) +
    # Estimates
    annotate("text", x = 31, y = 66, hjust = 1, size = 7 / .pt, colour = "#2166ac", parse = TRUE,
             label = sprintf("italic(a)*' = %.2f%s'", estimates$a, stars(estimates$a_p))) +
    annotate("text", x = 69, y = 66, hjust = 0, size = 7 / .pt, colour = "#2166ac", parse = TRUE,
             label = sprintf("italic(b)*' = %.2f%s'", estimates$b, stars(estimates$b_p))) +
    annotate("text", x = 50, y = 16, vjust = 1, size = 7 / .pt, colour = "#8a8a8a", parse = TRUE,
             label = str_replace(sprintf("italic('c′')*' = %.2f (p = %.2f)'", estimates$direct,
                                         estimates$direct_p), "-", "−")) +
    annotate("text", x = 50, y = 4, fontface = "bold", size = 7 / .pt,
             label = sprintf("indirect ab = %.2f   [%.2f, %.2f]", estimates$indirect,
                             estimates$ci_low, estimates$ci_high)) +
    annotate("text", x = 50, y = 99, vjust = 1, label = title, fontface = "bold", size = 8 / .pt,
             colour = "#2166ac") +
    coord_cartesian(xlim = c(0, 100), ylim = c(0, 100), expand = FALSE, clip = "off") +
    theme_void() +
    theme(plot.margin = margin(2, 2, 2, 2))
  save_pdf(figure, file, width / 72, height / 72)
}

study1 <- read_csv("../study-1/data/study1_mediation_estimates.csv", show_col_types = FALSE)
study2 <- read_csv("../study-2/data/study2_mediation_estimates.csv", show_col_types = FALSE)
study3 <- read_csv("../study-3/data/study3_mediation_estimates.csv", show_col_types = FALSE)
study4 <- read_csv("../study-4/data/study4_mediation_estimates.csv", show_col_types = FALSE)

draw_mediation(study1, "LLM rewrite\n(vs. original)", "../study-1/figures/fig_med_study1.pdf", 260, 144,
               composite_label = paste0("Composite measure:\nfluency, objectivity,\nquality, ",
                                        "truth/rightness,\nunderstanding,\ncompetence"),
               composite_size = 7)
draw_mediation(filter(study2, llm == "Claude"), "Claude\nrewrite\n(vs. original)",
               "../study-2/figures/fig_med_study2_claude.pdf", 166.2, 136.8, title = "Claude")
draw_mediation(filter(study2, llm == "GPT-5.5"), "GPT-5.5\nrewrite\n(vs. original)",
               "../study-2/figures/fig_med_study2_gpt55.pdf", 166.2, 136.8, title = "GPT-5.5")
draw_mediation(filter(study2, llm == "Gemini"), "Gemini\nrewrite\n(vs. original)",
               "../study-2/figures/fig_med_study2_gemini.pdf", 166.2, 136.8, title = "Gemini")
draw_mediation(study3, "LLM rewrite\n(vs. expert\noriginal)", "../study-3/figures/fig_med_study3.pdf",
               251.2, 150)
draw_mediation(study4, "+20% rewrite\n(vs. −60%)", "../study-4/figures/figS12_A_mediation.pdf", 260, 160)
