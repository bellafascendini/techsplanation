## Linguistic features of GPT-4 and human debate arguments (data from Salvi et al., 2025):
## 300 GPT-4 and 300 human opening arguments by the opponent on 30 topics. The two are
## compared with paired t tests on the means for each topic, and the differences are
## compared with those between the LLM rewrites and originals in Studies 1-3.
## Outputs (figures/): salvi_liwc_tests.csv, salvi_vs_rewrites_effect_sizes.csv,
##   salvi_liwc_features.pdf
## Run from this folder: Rscript generate_salvi_figures.R

source("../cross-study/figure_panel_theme.R")

labels <- c(Analytic   = "Analytic\n(logical, formal thinking)",
            Clout      = "Clout\n(confidence, social status)",
            Authentic  = "Authentic\n(spontaneity)",
            Tone       = "Tone\n(emotional positivity)",
            BigWords   = "BigWords\n(% words 7+ letters)",
            WPS        = "Words per sentence",
            certitude  = "Certitude\n(% certainty words)",
            Dic        = "Dictionary words\n(% captured by LIWC)",
            WC         = "Word count",
            fk_ease    = "Flesch reading ease\n(higher = easier)",
            fk_grade   = "Flesch–Kincaid grade level",
            perplexity = "GPT-2 perplexity\n(higher = less predictable)")

# The five features that each mediated more than 10% of the LLM-rewrite effect on deference
main_features <- c("BigWords", "fk_ease", "Dic", "fk_grade", "Analytic")

arguments <- read_csv("data/salvi_liwc.csv", show_col_types = FALSE) %>%
  filter(role == "opponent") %>%
  inner_join(read_csv("data/salvi_readability.csv", show_col_types = FALSE) %>%
               select(item_id, fk_ease, fk_grade, perplexity), by = "item_id") %>%
  mutate(author = factor(author, c("human", "ai"), c("Human", "GPT-4")))
count(arguments, author)
n_distinct(arguments$topic)

## GPT-4 vs. human arguments on the same topics --------------------------------------

topic_means <- arguments %>%
  pivot_longer(all_of(names(labels)), names_to = "feature") %>%
  filter(!is.na(value)) %>%
  group_by(feature, topic, author) %>%
  summarise(mean = mean(value), .groups = "drop") %>%
  pivot_wider(names_from = author, values_from = mean) %>%
  drop_na()

tests <- topic_means %>%
  group_by(feature) %>%
  summarise(n_topics = n(), mean_human = mean(Human), mean_gpt4 = mean(`GPT-4`),
            delta = mean(`GPT-4` - Human), d = delta / sd(`GPT-4` - Human),
            t = t.test(`GPT-4`, Human, paired = TRUE)$statistic,
            p = t.test(`GPT-4`, Human, paired = TRUE)$p.value) %>%
  mutate(main_feature = feature %in% main_features) %>%
  arrange(desc(main_feature), p)
print(tests, width = Inf)
write_csv(tests, "figures/salvi_liwc_tests.csv")

## Are the differences as large as those between LLM rewrites and originals? ---------
## Cohen's d: the difference divided by the pooled SD of the individual texts.

rewrites <- read_csv("../study-3/data/explanation_features_pooled.csv", show_col_types = FALSE)

sizes <- data.frame()
for (feature in main_features) {
  human    <- arguments[[feature]][arguments$author == "Human"]
  gpt4     <- arguments[[feature]][arguments$author == "GPT-4"]
  original <- rewrites[[feature]][rewrites$rewrite == 0]
  rewrite  <- rewrites[[feature]][rewrites$rewrite == 1]

  sd_debates  <- sqrt(((length(human) - 1) * var(human) + (length(gpt4) - 1) * var(gpt4)) /
                        (length(human) + length(gpt4) - 2))
  sd_rewrites <- sqrt(((length(original) - 1) * var(original) + (length(rewrite) - 1) * var(rewrite)) /
                        (length(original) + length(rewrite) - 2))
  sizes <- rbind(sizes, data.frame(
    feature, mean_human = mean(human), mean_gpt4 = mean(gpt4),
    d_debates = (mean(gpt4) - mean(human)) / sd_debates,
    mean_original = mean(original), mean_rewrite = mean(rewrite),
    d_rewrites = (mean(rewrite) - mean(original)) / sd_rewrites))
}
sizes$ratio <- sizes$d_debates / sizes$d_rewrites
sizes
write_csv(sizes, "figures/salvi_vs_rewrites_effect_sizes.csv")

## Figure ----------------------------------------------------------------------------

figure <- arguments %>%
  pivot_longer(all_of(names(labels)), names_to = "feature") %>%
  filter(!is.na(value)) %>%
  group_by(feature, author) %>%
  summarise(mean = mean(value), se = sd(value) / sqrt(n()), .groups = "drop") %>%
  left_join(select(tests, feature, delta, p, main_feature), by = "feature") %>%
  mutate(panel = sprintf("%s\nΔ = %+.2f, %s", labels[feature], delta, p_label(p)),
         panel = fct_reorder(panel, -abs(delta))) %>%
  ggplot(aes(author, mean, group = 1, colour = main_feature)) +
  geom_line(linewidth = .6) +
  geom_errorbar(aes(ymin = mean - se, ymax = mean + se), width = .12, linewidth = .35) +
  geom_point(size = 1.6) +
  scale_colour_manual(values = c("TRUE" = "#2166ac", "FALSE" = "grey55"), guide = "none") +
  facet_wrap(~ panel, ncol = 3, scales = "free_y") +
  labs(x = NULL, y = "Mean feature value",
       title = "Linguistic features of human and GPT-4 arguments on the same policy topics",
       caption = "* p < 0.05   ** p < 0.01   *** p < 0.001; exact p shown otherwise") +
  theme_panel() +
  theme(panel.spacing = unit(9, "pt"),
        plot.caption = element_text(size = 7, colour = "grey40", hjust = 0))
save_pdf(figure, "figures/salvi_liwc_features.pdf", full_width, 8)
