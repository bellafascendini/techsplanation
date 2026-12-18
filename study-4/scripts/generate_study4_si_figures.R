## Study 4 supplementary figures: fig. S12B (perceived AI authorship) and fig. S12C
## (mediation through domain expertise, fluency, and certainty). The values come from
## study4_analysis.Rmd. Fig. S12A is drawn by cross-study/mediation_path_diagrams.R.
## Run from this folder: Rscript generate_study4_si_figures.R

source("../../cross-study/figure_panel_theme.R")

## Fig S12B
versions <- c(minus60 = "−60% rewrite\n(10%)", original = "Original\n(27%)",
              plus20 = "+20% rewrite\n(42%)")
figure <- read_csv("../data/study4_figure_means.csv", show_col_types = FALSE) %>%
  filter(measure == "ai_rating") %>%
  ggplot(aes(version, mean, colour = version)) +
  geom_line(aes(group = 1), colour = "grey80", linewidth = .4) +
  geom_pointrange(aes(ymin = lower, ymax = upper), size = .25, linewidth = .5) +
  scale_colour_manual(values = c(minus60 = "#f47230", original = "#666666", plus20 = "#257de0"),
                      guide = "none") +
  scale_x_discrete(labels = versions) +
  labs(title = "Perceived AI authorship", x = "Version (mean BigWords)", y = "Mean score (0–100)") +
  theme_panel() +
  theme(axis.text.x = element_text(lineheight = .9), plot.margin = margin(4, 8, 2, 2))
save_pdf(figure, "../figures/figS12_B_ai_authorship.pdf", 260 / 72, 160 / 72)

## Fig S12C
figure <- read_csv("../data/study4_parallel_mediation.csv", show_col_types = FALSE) %>%
  mutate(path = factor(path, c("total", "direct", "total indirect", "certainty", "fluency", "expertise"),
                       c("Total (c)", "Direct (c′)", "Total indirect", "Certainty", "Fluency",
                         "Domain expertise")),
         contrast = factor(contrast, c("+20% vs -60%", "original vs -60%", "+20% vs original"),
                           c("+20% vs −60%", "Original vs −60%", "+20% vs original"))) %>%
  ggplot(aes(estimate, path)) +
  geom_vline(xintercept = 0, colour = "grey60", linewidth = .3) +
  geom_pointrange(aes(xmin = lower, xmax = upper), size = .25, linewidth = .5) +
  facet_wrap(~ contrast, nrow = 1) +
  labs(x = "Effect on deference (points)", y = NULL) +
  theme_panel() +
  theme(panel.spacing.x = unit(10, "pt"))
save_pdf(figure, "../figures/figS12_C_parallel_mediation.pdf", full_width, 144 / 72)
