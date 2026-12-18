## Study 1 figures: Fig 2A-B and fig. S1.
## Bars show estimated means with 95% CIs; brackets show Holm-corrected comparisons with
## the originals. Both come from study1_analysis.Rmd.
## Run from this folder: Rscript generate_construct_plot.R

source("../../cross-study/figure_panel_theme.R")

sources <- c(ORIGINAL = "Original", LLM_REWRITE = "LLM rewrite", HUMAN_REWRITE = "Human rewrite")
colours <- c(ORIGINAL = "#aec6cf", LLM_REWRITE = "#2166ac", HUMAN_REWRITE = "#f4a261")
domains <- c("moral", "medical", "financial", "legal")

means <- read_csv("../data/study1_figure_means.csv", show_col_types = FALSE) %>%
  mutate(source = factor(source, names(sources)))
comparisons <- read_csv("../data/study1_figure_comparisons.csv", show_col_types = FALSE) %>%
  mutate(xmin = "ORIGINAL", xmax = source, annotations = p_label(p_holm),
         y_position = ifelse(source == "LLM_REWRITE", 86, 96))

## Fig 2A-B: averaged across domains
for (measure in c("composite", "deference")) {
  figure <- means %>%
    filter(outcome == measure, domain == "all") %>%
    ggplot(aes(source, mean, fill = source)) +
    geom_col(width = .68, alpha = .9) +
    geom_errorbar(aes(ymin = lower, ymax = upper), width = .16) +
    brackets(filter(comparisons, outcome == measure, domain == "all"), tip_length = .008) +
    scale_fill_manual(values = colours, guide = "none") +
    scale_x_discrete(labels = sources) +
    scale_y_continuous(limits = c(0, 108), breaks = seq(0, 100, 25), expand = c(0, 0)) +
    labs(title = ifelse(measure == "composite", "Composite measure", "Deference"), x = NULL,
         y = if (measure == "composite") "Mean score (0–100)") +
    theme_panel() +
    theme(axis.text.x = element_text(angle = 20, hjust = 1))
  save_pdf(figure, paste0("../figures/study1_", measure, "_marginal.pdf"), 130 / 72, 144 / 72)
}

## Fig S1: within each domain
for (measure in c("composite", "deference")) {
  figure <- means %>%
    filter(outcome == measure, domain != "all") %>%
    mutate(domain = factor(domain, domains)) %>%
    ggplot(aes(source, mean, fill = source)) +
    geom_col(width = .68, alpha = .9) +
    geom_errorbar(aes(ymin = lower, ymax = upper), width = .16) +
    facet_wrap(~ domain, nrow = 1) +
    brackets(comparisons %>% filter(outcome == measure, domain != "all") %>%
               mutate(domain = factor(domain, domains)), tip_length = .008) +
    scale_fill_manual(values = colours, guide = "none") +
    scale_x_discrete(labels = sources) +
    scale_y_continuous(limits = c(0, 108), breaks = seq(0, 100, 25), expand = c(0, 0)) +
    labs(title = ifelse(measure == "composite", "Composite measure", "Deference"), x = NULL,
         y = "Mean score (0–100)") +
    theme_panel() +
    theme(axis.text.x = element_text(angle = 25, hjust = 1))
  save_pdf(figure, paste0("../figures/study1_", measure, "_by_source_domain.pdf"), full_width, 3.05)
}
