## Fig S4: the LLM-rewrite effect in each study (rewrite minus original, with 95% CIs).
## The estimates come from study3_analysis.Rmd.
## Run from this folder: Rscript generate_cross_study_forest.R

source("../../cross-study/figure_panel_theme.R")

effects <- read_csv("../data/figure_s4_rewrite_effects.csv", show_col_types = FALSE) %>%
  mutate(study = factor(study, c("Study 3", "Study 2", "Study 1")),
         outcome = factor(outcome, c("composite", "deference", "hire"),
                          c("Composite", "Deference", "Willingness to hire")))

figure <- ggplot(effects, aes(estimate, study, colour = study)) +
  geom_vline(xintercept = 0, linetype = "dashed", colour = "grey65", linewidth = .4) +
  geom_errorbarh(aes(xmin = lower, xmax = upper), height = .22, linewidth = .5) +
  geom_point(size = 1.8) +
  geom_text(aes(x = upper, label = sprintf("%.1f", estimate)), hjust = -.35, size = 7 / .pt) +
  facet_grid(outcome ~ ., scales = "free_y", space = "free", switch = "y") +
  scale_colour_manual(values = c("Study 1" = "#1f5fa8", "Study 2" = "#c26a10", "Study 3" = "#2a8a7a"),
                      guide = "none") +
  scale_x_continuous(limits = c(0, 15), breaks = seq(0, 14, 2), expand = c(0, 0)) +
  labs(x = "LLM-rewrite effect (points, 0–100 scale)", y = NULL) +
  theme_panel() +
  theme(strip.text.y.left = element_text(angle = 0, face = "bold", size = 8, hjust = 0),
        strip.placement = "outside",
        axis.line.y = element_blank(), axis.ticks.y = element_blank())
save_pdf(figure, "../figures/12_cross_study_forest.pdf", 9 / 2.54, 230.3 / 72)
