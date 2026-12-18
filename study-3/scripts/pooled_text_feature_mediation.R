## Do changes in linguistic features account for the LLM-rewrite effect? (Studies 1-3,
## exploratory; Table 1 and figs S8-S10)
## Outputs (../data/):
##   tf_mediation_single.csv          mediation through each linguistic feature
##   tf_mediation_certainty.csv       the same for the measures of certainty and uncertainty
##   tf_mediation_joint.csv           all features together, and BigWords alone
##   tf_pair_change_correlations.csv  change in each feature and change in deference
## Run from this folder: Rscript pooled_text_feature_mediation.R

library(tidyverse)
library(lme4)
library(lmerTest)
options(readr.show_col_types = FALSE)
ctrl <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))

features <- c("Analytic", "Clout", "Authentic", "Tone", "BigWords", "WPS", "Dic", "perplexity",
              "fk_ease", "fk_grade", "wc")
certainty <- c("certitude", "tentat", "hedges", "boosters", "certainty_balance", "factive", "nonfactive")

## Data ------------------------------------------------------------------------------

# One row per explanation. `pair` links each original to its rewrite(s).
texts <- read_csv("../data/explanation_features_pooled.csv") %>%
  mutate(pair = paste(study, stimulus_id))

# One row per participant and explanation
study1 <- read_csv("../../study-1/data/study1_data_long_clean.csv") %>%
  mutate(study = "Study 1",
         version = recode(condition, ORIGINAL = "original", LLM_REWRITE = "LLM_rewrite"))
study2 <- read_csv("../../study-2/data/study2_data_long_clean.csv") %>%
  mutate(study = "Study 2",
         version = recode(condition, ORIGINAL = "original", CLAUDE = "claude", GPT = "openai",
                          GEMINI = "gemini"))
study3 <- read_csv("../data/study3_data_long_clean.csv") %>% mutate(study = "Study 3")

ratings <- bind_rows(study1, study2, study3) %>%
  group_by(study, participant_id = paste(study, participant_id), stimulus_id, version, construct) %>%
  summarise(score = mean(value), .groups = "drop") %>%
  pivot_wider(names_from = construct, values_from = score) %>%
  mutate(composite = (fluency + competence + truth + understanding + quality + objectivity) / 6) %>%
  select(study, participant_id, stimulus_id, version, composite, deference) %>%
  inner_join(select(texts, -composite, -deference, -objectivity), by = c("study", "stimulus_id", "version"))

## 1. Mediation through each feature -------------------------------------------------
## Path a: how much rewriting changes the feature. Path b: how ratings relate to that
## change. Each feature is split into the average of an original and its rewrites
## (`average`) and how far each text is from that average (`change`), so that path b
## compares versions of the same explanation.

feature_mediation <- function(feature, outcome) {
  # Texts: path a
  text_data <- texts %>% mutate(feature = .data[[feature]]) %>% filter(!is.na(feature))
  a_model <- lmer(feature ~ rewrite + study + (1 | pair), data = text_data, control = ctrl)
  a <- summary(a_model)$coefficients["rewrite", ]

  # Ratings: path b, and the direct and total effects of rewriting
  rating_data <- ratings %>%
    mutate(feature = .data[[feature]], rating = .data[[outcome]]) %>%
    group_by(pair) %>%
    mutate(average = mean(feature, na.rm = TRUE), change = feature - average) %>%
    ungroup() %>%
    filter(!is.na(feature))
  b_model <- lmer(rating ~ change + average + rewrite + study + (1 | participant_id) + (1 | pair),
                  data = rating_data, control = ctrl)
  total_model <- lmer(rating ~ rewrite + study + (1 | participant_id) + (1 | pair),
                      data = rating_data, control = ctrl)
  b      <- summary(b_model)$coefficients["change", ]
  direct <- summary(b_model)$coefficients["rewrite", ]
  total  <- summary(total_model)$coefficients["rewrite", ]

  # For comparison: path b without splitting the feature
  unsplit_model <- lmer(rating ~ feature + rewrite + study + (1 | participant_id) + (1 | pair),
                        data = rating_data, control = ctrl)
  b_unsplit <- summary(unsplit_model)$coefficients["feature", ]

  # Indirect effects, with 95% intervals from 5,000 Monte Carlo draws
  a_draws       <- rnorm(5000, a["Estimate"], a["Std. Error"])
  draws         <- a_draws * rnorm(5000, b["Estimate"], b["Std. Error"])
  unsplit_draws <- a_draws * rnorm(5000, b_unsplit["Estimate"], b_unsplit["Std. Error"])
  share_draws   <- draws / rnorm(5000, total["Estimate"], total["Std. Error"])

  indirect <- a["Estimate"] * b["Estimate"]
  data.frame(feature, outcome, n_texts = nrow(text_data),
             a = a["Estimate"], a_p = a["Pr(>|t|)"], b = b["Estimate"], b_p = b["Pr(>|t|)"],
             direct = direct["Estimate"], direct_p = direct["Pr(>|t|)"], total = total["Estimate"],
             indirect, ci_low = quantile(draws, .025), ci_high = quantile(draws, .975),
             share = indirect / total["Estimate"],
             share_low = quantile(share_draws, .025), share_high = quantile(share_draws, .975),
             indirect_unsplit = a["Estimate"] * b_unsplit["Estimate"],
             unsplit_low = quantile(unsplit_draws, .025), unsplit_high = quantile(unsplit_draws, .975),
             row.names = NULL)
}

# The 11 linguistic features. A feature counts as a mediator if its interval excludes zero
# and path b is significant after Benjamini-Hochberg (BH) correction across the features.
set.seed(42)
single <- data.frame()
for (feature in features) {
  for (outcome in c("composite", "deference")) {
    single <- rbind(single, feature_mediation(feature, outcome))
  }
}
single <- single %>%
  group_by(outcome) %>%
  mutate(b_q = p.adjust(b_p, "BH"), mediates = (ci_low > 0 | ci_high < 0) & b_q < .05) %>%
  ungroup()
write_csv(single, "../data/tf_mediation_single.csv")
single %>% select(feature, outcome, indirect, ci_low, ci_high, share, mediates) %>% as.data.frame()

# The measures of certainty and uncertainty. BigWords is repeated first, to check that it
# gives the same result as above.
set.seed(42)
feature_mediation("BigWords", "deference") %>% select(feature, outcome, indirect, share)
certainty_results <- data.frame()
for (feature in certainty) {
  for (outcome in c("composite", "deference")) {
    certainty_results <- rbind(certainty_results, feature_mediation(feature, outcome))
  }
}
write_csv(certainty_results, "../data/tf_mediation_certainty.csv")

## 2. All features together ----------------------------------------------------------
## How much smaller is the rewrite effect once the changes in the features are included?

changes <- ratings %>%
  group_by(pair) %>%
  mutate(across(all_of(features), ~ .x - mean(.x, na.rm = TRUE))) %>%
  ungroup()
complete <- drop_na(changes, all_of(features))    # texts with a score on all 11 features

joint <- data.frame()
for (outcome in c("composite", "deference")) {
  complete$rating <- complete[[outcome]]
  changes$rating  <- changes[[outcome]]

  total <- lmer(rating ~ rewrite + study + (1 | participant_id) + (1 | pair),
                data = complete, control = ctrl)
  all_features <- lmer(rating ~ Analytic + Clout + Authentic + Tone + BigWords + WPS + Dic + perplexity +
                         fk_ease + fk_grade + wc + rewrite + study + (1 | participant_id) + (1 | pair),
                       data = complete, control = ctrl)
  bigwords <- lmer(rating ~ BigWords + rewrite + study + (1 | participant_id) + (1 | pair),
                   data = complete, control = ctrl)

  # BigWords alone, with every text
  total_everything <- lmer(rating ~ rewrite + study + (1 | participant_id) + (1 | pair),
                           data = changes, control = ctrl)
  bigwords_everything <- lmer(rating ~ BigWords + rewrite + study + (1 | participant_id) + (1 | pair),
                              data = changes, control = ctrl)

  joint <- rbind(joint, data.frame(
    outcome,
    texts = c("texts with all features", "texts with all features", "all texts"),
    model = c("all 11 features", "BigWords alone", "BigWords alone"),
    share = c(1 - fixef(all_features)["rewrite"] / fixef(total)["rewrite"],
              1 - fixef(bigwords)["rewrite"] / fixef(total)["rewrite"],
              1 - fixef(bigwords_everything)["rewrite"] / fixef(total_everything)["rewrite"])))
}
joint
write_csv(joint, "../data/tf_mediation_joint.csv")

## 3. Do explanations whose features changed more also gain more deference? ----------
## One row per original; the three rewrites in Study 2 are averaged.

mean_deference <- ratings %>%
  group_by(study, stimulus_id, version) %>%
  summarise(mean_deference = mean(deference), .groups = "drop")

pair_changes <- texts %>%
  left_join(mean_deference, by = c("study", "stimulus_id", "version")) %>%
  pivot_longer(all_of(features), names_to = "feature", values_to = "value") %>%
  group_by(study, feature, pair) %>%
  summarise(feature_change = mean(value[rewrite == 1]) - value[rewrite == 0],
            deference_change = mean(mean_deference[rewrite == 1]) - mean_deference[rewrite == 0],
            .groups = "drop") %>%
  drop_na()

correlations <- pair_changes %>%
  group_by(feature) %>%
  summarise(n = n(), r = cor(feature_change, deference_change),
            p = cor.test(feature_change, deference_change)$p.value) %>%
  arrange(p)
correlations
write_csv(correlations, "../data/tf_pair_change_correlations.csv")
