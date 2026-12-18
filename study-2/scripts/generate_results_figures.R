## Study 2 figures: fig. S2A-B (estimated means within each domain) and fig. S7A
## (percentage of explanations judged AI-generated).
## The means and Holm-corrected comparisons come from study2_analysis.Rmd.
## Run from this folder: Rscript generate_results_figures.R

source("../../cross-study/figure_panel_theme.R")

sources <- c(ORIGINAL = "Original", CLAUDE = "Claude", GPT = "GPT-5.5", GEMINI = "Gemini")
colours <- c(ORIGINAL = "#aec6cf", CLAUDE = "#2166ac", GPT = "#E69F00", GEMINI = "#d6604d")
domains <- c("moral", "medical", "financial", "legal")

means <- read_csv("../data/study2_figure_means.csv", show_col_types = FALSE) %>%
  filter(domain != "all") %>%
  mutate(source = factor(source, names(sources)), domain = factor(domain, domains))
comparisons <- read_csv("../data/study2_figure_comparisons.csv", show_col_types = FALSE) %>%
  filter(domain != "all") %>%
  mutate(domain = factor(domain, domains),
         xmin = "ORIGINAL", xmax = source, annotations = p_label(p_holm),
         y_position = case_match(source, "CLAUDE" ~ 86, "GPT" ~ 96, "GEMINI" ~ 106))

## Fig S2A-B
files <- c(composite = "01_composite_by_source_domain", deference = "02_deference_by_source_domain")
for (measure in names(files)) {
  figure <- means %>%
    filter(outcome == measure) %>%
    ggplot(aes(source, mean, fill = source)) +
    geom_col(width = .68, alpha = .9) +
    geom_errorbar(aes(ymin = lower, ymax = upper), width = .16) +
    facet_wrap(~ domain, nrow = 1) +
    brackets(filter(comparisons, outcome == measure), tip_length = .008) +
    scale_fill_manual(values = colours, guide = "none") +
    scale_x_discrete(labels = sources) +
    scale_y_continuous(limits = c(0, 116), breaks = seq(0, 100, 25), expand = c(0, 0)) +
    labs(title = ifelse(measure == "composite", "Composite measure", "Deference"), x = NULL,
         y = "Mean score (0–100)") +
    theme_panel() +
    theme(axis.text.x = element_text(angle = 25, hjust = 1))
  save_pdf(figure, paste0("../figures/", files[measure], ".pdf"), full_width, 3.05)
}

## Fig S7A: percentage rated above the midpoint, with 95% CIs
judged_ai <- read_csv("../data/study2_data_long_clean.csv", show_col_types = FALSE) %>%
  distinct(participant_id, source = condition) %>%
  left_join(read_csv("../data/study2_data_participants_clean.csv", show_col_types = FALSE),
            by = "participant_id") %>%
  filter(!is.na(ai_attribution_value)) %>%
  group_by(source = factor(source, names(sources))) %>%
  summarise(proportion = mean(ai_attribution_value > 50),
            se = sqrt(proportion * (1 - proportion) / n()))

figure <- ggplot(judged_ai, aes(source, 100 * proportion, fill = source)) +
  geom_col(width = .6, alpha = .9) +
  geom_errorbar(aes(ymin = 100 * (proportion - 1.96 * se), ymax = 100 * (proportion + 1.96 * se)),
                width = .18) +
  geom_hline(yintercept = 50, linetype = "dashed", colour = "grey50") +
  scale_fill_manual(values = colours, guide = "none") +
  scale_x_discrete(labels = sources) +
  scale_y_continuous(limits = c(0, 100), expand = c(0, 0)) +
  labs(title = "Percentage rated as AI-written, by source", x = NULL, y = "% rated above midpoint") +
  theme_panel()
save_pdf(figure, "../figures/09_perceived_ai_authorship_rate.pdf", 252 / 72, 201.6 / 72)
