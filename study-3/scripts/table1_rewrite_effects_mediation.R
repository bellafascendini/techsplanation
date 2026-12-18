## Values for Table 1 (how LLM rewriting changes each linguistic measure, and how much of
## the rewrite effect each measure accounts for) and table S9 (correlations with ratings).
## Outputs (../data/): table1_rewrite_effects_mediation.csv, table_s9_feature_correlations.csv
## Run from this folder, after pooled_text_feature_mediation.R and epistemic_language_analysis.R:
##   Rscript table1_rewrite_effects_mediation.R

library(tidyverse)
library(lme4)
library(lmerTest)
options(readr.show_col_types = FALSE)
ctrl <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))

features <- c("Analytic", "Clout", "Authentic", "Tone", "BigWords", "WPS", "Dic", "perplexity",
              "fk_ease", "fk_grade", "wc")
texts <- read_csv("../data/explanation_features_pooled.csv") %>%
  mutate(pair = paste(study, stimulus_id))

## LLM rewrites vs. originals on the 11 linguistic features --------------------------

effects <- data.frame()
for (feature in features) {
  texts$value <- texts[[feature]]
  model <- lmer(value ~ rewrite + study + (1 | pair), data = texts, control = ctrl)
  effect <- summary(model)$coefficients["rewrite", ]
  effects <- rbind(effects, data.frame(
    feature,
    original = mean(texts$value[texts$rewrite == 0], na.rm = TRUE),
    rewrite  = mean(texts$value[texts$rewrite == 1], na.rm = TRUE),
    b = effect["Estimate"], SE = effect["Std. Error"], df = effect["df"], p = effect["Pr(>|t|)"]))
}
# Benjamini-Hochberg (BH) correction across the 11 features
effects$q <- p.adjust(effects$p, "BH")

## Table 1 ---------------------------------------------------------------------------

# The measures of certainty and uncertainty were tested in epistemic_language_analysis.R
certainty_effects <- read_csv("../data/epistemic_rewrite_effects.csv") %>%
  filter(feature %in% c("certitude", "tentat", "hedges", "boosters", "certainty_balance", "factive",
                        "nonfactive"))
bertscore <- data.frame(feature = "bertscore_F1", rewrite = mean(texts$bertscore_F1, na.rm = TRUE))

# Mediation, with BH correction across all 18 measures for each outcome
mediation <- bind_rows(read_csv("../data/tf_mediation_single.csv"),
                       read_csv("../data/tf_mediation_certainty.csv")) %>%
  group_by(outcome) %>%
  mutate(b_q = p.adjust(b_p, "BH"), mediates = (ci_low > 0 | ci_high < 0) & b_q < .05) %>%
  ungroup() %>%
  select(feature, outcome, share, share_low, share_high, mediates) %>%
  pivot_wider(names_from = outcome, values_from = c(share, share_low, share_high, mediates))

table1 <- bind_rows(effects, certainty_effects, bertscore) %>%
  left_join(mediation, by = "feature")
table1 %>% mutate(across(where(is.numeric), ~ round(.x, 3)))
write_csv(table1, "../data/table1_rewrite_effects_mediation.csv")

## Table S9 --------------------------------------------------------------------------

correlations <- texts %>%
  select(all_of(features), bertscore_F1, composite, deference) %>%
  pivot_longer(-c(composite, deference), names_to = "feature", values_to = "value") %>%
  filter(!is.na(value)) %>%
  group_by(feature) %>%
  summarise(n = n(),
            r_composite = cor(value, composite), p_composite = cor.test(value, composite)$p.value,
            r_deference = cor(value, deference), p_deference = cor.test(value, deference)$p.value) %>%
  mutate(q_composite = p.adjust(p_composite, "BH"), q_deference = p.adjust(p_deference, "BH"))

table_s9 <- bind_rows(effects, bertscore) %>%
  select(feature, original, rewrite, b, q) %>%
  left_join(correlations, by = "feature")
table_s9 %>% mutate(across(where(is.numeric), ~ round(.x, 3)))
write_csv(table_s9, "../data/table_s9_feature_correlations.csv")
