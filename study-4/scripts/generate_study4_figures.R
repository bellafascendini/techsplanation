## Study 4 figure: Fig 4A-H, one PDF per panel.
## Points show estimated means with 95% CIs, from study4_analysis.Rmd.
## Panels are laid out in two rows: A-D on top, E-H below.
## Run from this folder: Rscript generate_study4_figures.R

source("../../cross-study/figure_panel_theme.R")

versions <- c(minus60 = "−60%\n(10%)", original = "Original\n(27%)", plus20 = "+20%\n(42%)")
colours  <- c(minus60 = "#f47230", original = "#666666", plus20 = "#257de0")
titles   <- c(composite = "Composite", deference = "Deference", hire = "Willingness to hire",
              need_deference = "Need for deference", competence = "Competence",
              expertise = "Domain expertise", fluency = "Fluency",
              communication = "Communication ability")
letters  <- c(composite = "A", deference = "B", hire = "C", need_deference = "D",
              competence = "E", expertise = "F", fluency = "G", communication = "H")

means <- read_csv("../data/study4_figure_means.csv", show_col_types = FALSE) %>%
  rename(outcome = measure) %>%
  mutate(version = factor(version, names(versions)))

for (measure in names(titles)) {
  figure <- means %>%
    filter(outcome == measure) %>%
    ggplot(aes(version, mean, colour = version)) +
    geom_line(aes(group = 1), colour = "grey80", linewidth = .4) +
    geom_pointrange(aes(ymin = lower, ymax = upper), size = .25, linewidth = .5) +
    scale_colour_manual(values = colours, guide = "none") +
    scale_x_discrete(labels = versions) +
    scale_y_continuous(limits = c(50, 80), expand = c(0, 0)) +
    labs(title = titles[measure], x = NULL, y = "Mean score (0–100)") +
    theme_panel() +
    theme(axis.text.x = element_text(lineheight = .9), plot.margin = margin(5, 3, 1, 1))

  # Only the first panel in each row (A and E) shows the y-axis title, and only the bottom
  # row (E-H) shows the version labels. The missing text is invisible rather than removed,
  # so that all the plots line up.
  if (!measure %in% c("composite", "competence")) {
    figure <- figure + theme(axis.title.y = element_text(colour = NA))
  }
  if (measure %in% c("composite", "deference", "hire", "need_deference")) {
    figure <- figure + theme(axis.text.x = element_text(colour = NA, lineheight = .9))
  }
  save_pdf(figure, paste0("../figures/fig4_", letters[measure], "_", measure, ".pdf"),
           520 / 3 / 72, 340 / 3 / 72)
}
