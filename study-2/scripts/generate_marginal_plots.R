## Study 2 figures: Fig 2D-F (estimated means) and fig. S7C (perceived AI authorship).
## Brackets show Holm-corrected comparisons with the originals. All values come from
## study2_analysis.Rmd.
## Run from this folder: Rscript generate_marginal_plots.R

source("../../cross-study/figure_panel_theme.R")

sources <- c(ORIGINAL = "Original", CLAUDE = "Claude", GPT = "GPT-5.5", GEMINI = "Gemini")
colours <- c(ORIGINAL = "#aec6cf", CLAUDE = "#2166ac", GPT = "#E69F00", GEMINI = "#d6604d")
outcomes <- c(composite = "Composite measure", deference = "Deference", hire = "Willingness to hire")

means <- read_csv("../data/study2_figure_means.csv", show_col_types = FALSE) %>%
  filter(domain == "all") %>%
  mutate(source = factor(source, names(sources)))
comparisons <- read_csv("../data/study2_figure_comparisons.csv", show_col_types = FALSE) %>%
  filter(domain == "all") %>%
  mutate(xmin = "ORIGINAL", xmax = source, annotations = p_label(p_holm),
         y_position = case_match(source, "CLAUDE" ~ 76, "GPT" ~ 84, "GEMINI" ~ 92))

## Fig 2D-F
files <- c(composite = "00a_composite_marginal", deference = "00b_deference_marginal",
           hire = "00c_consultant_marginal")
for (measure in names(outcomes)) {
  figure <- means %>%
    filter(outcome == measure) %>%
    ggplot(aes(source, mean, fill = source)) +
    geom_col(width = .6, alpha = .9) +
    geom_errorbar(aes(ymin = lower, ymax = upper), width = .18) +
    brackets(filter(comparisons, outcome == measure)) +
    scale_fill_manual(values = colours, guide = "none") +
    scale_x_discrete(labels = sources, expand = expansion(add = .35)) +
    scale_y_continuous(limits = c(0, 100), expand = c(0, 0)) +
    labs(title = outcomes[measure], x = NULL, y = "Mean score (0–100)") +
    theme_panel() +
    theme(axis.text.x = element_text(angle = 20, hjust = 1))
  # Only the first panel shows the y-axis title; in the others it is invisible, so that
  # the three plots line up
  if (measure != "composite") figure <- figure + theme(axis.title.y = element_text(colour = NA))
  save_pdf(figure, paste0("../figures/", files[measure], ".pdf"), 172.3 / 72, 180 / 72)
}

## Fig S7C
figure <- read_csv("../data/study2_figure_ai_authorship.csv", show_col_types = FALSE) %>%
  mutate(source = factor(source, names(sources)),
         outcome = factor(outcomes[outcome], c("Deference", "Composite measure", "Willingness to hire"))) %>%
  ggplot(aes(ai_rating, mean, colour = source, fill = source)) +
  geom_ribbon(aes(ymin = lower, ymax = upper), alpha = .13, colour = NA) +
  geom_line(linewidth = .8) +
  geom_vline(xintercept = 50, linetype = "dashed", colour = "grey50") +
  facet_wrap(~ outcome) +
  scale_colour_manual(values = colours, labels = sources) +
  scale_fill_manual(values = colours, labels = sources) +
  scale_x_continuous(breaks = c(0, 50, 100), expand = expansion(mult = .04)) +
  scale_y_continuous(limits = c(0, 100)) +
  labs(x = "Perceived AI authorship (0 = person ... 100 = AI)", y = "Outcome score",
       colour = "Source", fill = "Source") +
  theme_panel() +
  theme(legend.position = "bottom")
save_pdf(figure, "../figures/00e_ai_attribution_x_outcomes.pdf", full_width, 216 / 72)
