## Study 3 figures: Fig 3A-C, fig. S3, and fig. S7B.
## Bars show estimated means with 95% CIs; brackets show Holm-corrected comparisons of
## the rewrites with the originals. Both come from study3_analysis.Rmd.
## Run from this folder: Rscript generate_study3_figures.R

source("../../cross-study/figure_panel_theme.R")

conditions <- c("verbal original" = "Verbal\noriginal", "verbal rewrite" = "Verbal\nrewrite",
                "written original" = "Written\noriginal", "written rewrite" = "Written\nrewrite")
colours <- c("verbal original" = "#aec6cf", "verbal rewrite" = "#2166ac",
             "written original" = "#f4a582", "written rewrite" = "#d6604d")

means <- read_csv("../data/study3_figure_means.csv", show_col_types = FALSE) %>%
  mutate(condition = factor(paste(modality, version), names(conditions)),
         domain = recode(domain, science = "scientific"))
comparisons <- read_csv("../data/study3_figure_comparisons.csv", show_col_types = FALSE) %>%
  mutate(xmin = paste(modality, "original"), xmax = paste(modality, "rewrite"),
         annotations = p_label(p_holm), domain = recode(domain, science = "scientific"))

## Fig 3A-C: averaged across domains
titles <- c(composite = "Composite measure", deference = "Deference", hire = "Willingness to hire")
files <- c(composite = "01a_composite_marginal", deference = "01b_deference_marginal",
           hire = "05_consultant_by_source")
for (measure in names(titles)) {
  figure <- means %>%
    filter(outcome == measure, domain == "all") %>%
    ggplot(aes(condition, mean, fill = condition)) +
    geom_col(width = .65, alpha = .9) +
    geom_errorbar(aes(ymin = lower, ymax = upper), width = .18) +
    brackets(comparisons %>% filter(outcome == measure, domain == "all") %>% mutate(y_position = 80)) +
    scale_fill_manual(values = colours, guide = "none") +
    scale_x_discrete(labels = conditions) +
    scale_y_continuous(limits = c(0, 100), expand = c(0, 0)) +
    labs(title = titles[measure], x = NULL, y = if (measure != "deference") "Mean score (0–100)") +
    theme_panel() +
    theme(axis.text.x = element_text(lineheight = .9))
  save_pdf(figure, paste0("../figures/", files[measure], ".pdf"), 251.2 / 72, 150 / 72)
}

## Fig S3: within each domain
files <- c(composite = "03_composite_by_domain", deference = "04_deference_by_domain")
for (measure in names(files)) {
  figure <- means %>%
    filter(outcome == measure, domain != "all") %>%
    ggplot(aes(condition, mean, fill = condition)) +
    geom_col(width = .65, alpha = .9) +
    geom_errorbar(aes(ymin = lower, ymax = upper), width = .18) +
    facet_wrap(~ domain, nrow = 1) +
    brackets(comparisons %>% filter(outcome == measure, domain != "all") %>%
               mutate(y_position = ifelse(modality == "verbal", 88, 95))) +
    scale_fill_manual(values = colours, guide = "none") +
    scale_x_discrete(labels = conditions) +
    scale_y_continuous(limits = c(0, 105), expand = c(0, 0)) +
    labs(title = titles[measure], x = NULL, y = "Mean score (0–100)") +
    theme_panel() +
    theme(axis.text.x = element_text(lineheight = .9))
  save_pdf(figure, paste0("../figures/", files[measure], ".pdf"), full_width, 3.05)
}

## Fig S7B: perceived AI authorship
figure <- means %>%
  filter(outcome == "ai_rating") %>%
  ggplot(aes(condition, mean, fill = condition)) +
  geom_col(width = .65, alpha = .9) +
  geom_errorbar(aes(ymin = lower, ymax = upper), width = .18) +
  geom_hline(yintercept = 50, linetype = "dashed", colour = "grey50") +
  brackets(comparisons %>% filter(outcome == "ai_rating") %>% mutate(y_position = 80)) +
  scale_fill_manual(values = colours, guide = "none") +
  scale_x_discrete(labels = conditions) +
  scale_y_continuous(limits = c(0, 100), expand = c(0, 0)) +
  labs(title = "Perceived AI authorship, by version and modality", x = NULL,
       y = "Mean perceived AI authorship") +
  theme_panel() +
  theme(axis.text.x = element_text(lineheight = .9))
save_pdf(figure, "../figures/06_ai_authorship_by_source.pdf", 252 / 72, 201.6 / 72)
