## One row per explanation (608 originals and LLM rewrites across Studies 1-3), with its
## mean ratings and its automated text features. The other linguistic-feature scripts read
## this file. Also saves the mean features in each study (tables S2, S7, and S8).
## Outputs (../data/): explanation_features_pooled.csv, text_features_by_study.csv
## Run from this folder: Rscript explanation_text_features_analysis.R

library(tidyverse)
options(readr.show_col_types = FALSE)

## Mean ratings of each explanation --------------------------------------------------

# Versions are named as in the text-feature files
study1 <- read_csv("../../study-1/data/study1_data_long_clean.csv") %>%
  left_join(read_csv("../../study-1/data/study1_data_participants_clean.csv"), by = "participant_id") %>%
  filter(condition != "HUMAN_REWRITE") %>%
  mutate(study = "Study 1",
         version = recode(condition, ORIGINAL = "original", LLM_REWRITE = "LLM_rewrite"))
study2 <- read_csv("../../study-2/data/study2_data_long_clean.csv") %>%
  left_join(read_csv("../../study-2/data/study2_data_participants_clean.csv"), by = "participant_id") %>%
  mutate(study = "Study 2",
         version = recode(condition, ORIGINAL = "original", CLAUDE = "claude", GPT = "openai",
                          GEMINI = "gemini"))
study3 <- read_csv("../data/study3_data_long_clean.csv") %>%
  left_join(read_csv("../data/study3_data_participants_clean.csv"), by = "participant_id") %>%
  mutate(study = "Study 3")

ratings <- bind_rows(study1, study2, study3) %>%
  group_by(study, participant_id, stimulus_id, version, domain, construct) %>%
  summarise(score = mean(value), .groups = "drop") %>%
  pivot_wider(names_from = construct, values_from = score) %>%
  mutate(composite = (fluency + competence + truth + understanding + quality + objectivity) / 6) %>%
  group_by(study, stimulus_id, version, domain) %>%
  summarise(composite = mean(composite), deference = mean(deference), objectivity = mean(objectivity),
            n_raters = n(), .groups = "drop")

## Text features ---------------------------------------------------------------------

liwc <- bind_rows(
  read_csv("../../study-1/text_features/study1_liwc.csv") %>% mutate(study = "Study 1", version = ColumnID),
  read_csv("../../study-2/text_features/study2_liwc.csv") %>% mutate(study = "Study 2", version = source),
  read_csv("../text_features/study3_liwc.csv") %>% mutate(study = "Study 3", version = ColumnID)) %>%
  mutate(version = recode(version, original_response = "original")) %>%
  select(study, stimulus_id, version, Analytic, Clout, Authentic, Tone, BigWords, WPS, Dic, WC,
         certitude, tentat, insight, cause, discrep, differ)

readability <- bind_rows(
  read_csv("../../study-1/text_features/study1_readability.csv") %>% mutate(study = "Study 1"),
  read_csv("../../study-2/text_features/study2_readability.csv") %>% mutate(study = "Study 2", version = source),
  read_csv("../text_features/study3_readability.csv") %>% mutate(study = "Study 3")) %>%
  select(study, stimulus_id, version, wc, perplexity, fk_ease, fk_grade)

bertscore <- bind_rows(
  read_csv("../../study-1/text_features/study1_bertscore.csv") %>% mutate(study = "Study 1"),
  read_csv("../../study-2/text_features/study2_bertscore.csv") %>% mutate(study = "Study 2", version = source),
  read_csv("../text_features/study3_bertscore.csv") %>% mutate(study = "Study 3", version = "rewrite")) %>%
  select(study, stimulus_id, version, bertscore_F1)

# Hedges, boosters, and factive and nonfactive verbs, per 100 words
epistemic <- read_csv("../text_features/epistemic_markers.csv") %>%
  mutate(study = paste("Study", study)) %>%
  select(study, stimulus_id, version, hedges, boosters, certainty_balance, factive, nonfactive,
         chuey_fact, chuey_opinion, chuey_balance)

## Combine and save ------------------------------------------------------------------

explanations <- ratings %>%
  left_join(liwc, by = c("study", "stimulus_id", "version")) %>%
  left_join(readability, by = c("study", "stimulus_id", "version")) %>%
  left_join(bertscore, by = c("study", "stimulus_id", "version")) %>%
  left_join(epistemic, by = c("study", "stimulus_id", "version")) %>%
  # The Study 2 readability file has no word counts, so those come from LIWC-22
  mutate(wc = coalesce(wc, WC),
         rewrite = ifelse(version == "original", 0, 1)) %>%
  select(study, stimulus_id, version, rewrite, domain, composite, deference, objectivity, n_raters,
         Analytic, Clout, Authentic, Tone, BigWords, WPS, Dic, perplexity, fk_ease, fk_grade, wc,
         bertscore_F1, certitude, tentat, insight, cause, discrep, differ, hedges, boosters,
         certainty_balance, factive, nonfactive, chuey_fact, chuey_opinion, chuey_balance)
write_csv(explanations, "../data/explanation_features_pooled.csv")

count(explanations, study, version)

## Mean features in each study (tables S2, S7, and S8; includes the human rewrites in Study 1)

features_by_study <- liwc %>%
  left_join(readability, by = c("study", "stimulus_id", "version")) %>%
  left_join(bertscore, by = c("study", "stimulus_id", "version")) %>%
  mutate(modality = ifelse(study == "Study 3", str_extract(stimulus_id, "verbal|written"), NA)) %>%
  group_by(study, modality, version) %>%
  summarise(n = n(), across(c(Analytic, Clout, Authentic, Tone, WPS, BigWords, certitude, Dic, perplexity,
                              fk_ease, fk_grade, bertscore_F1), ~ mean(.x, na.rm = TRUE)),
            .groups = "drop")
print(features_by_study, width = Inf)
write_csv(features_by_study, "../data/text_features_by_study.csv")
