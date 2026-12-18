## Linguistic features of lay and expert explanations (fig. S10), and BigWords and the
## verbal-written difference in Study 3 (fig. S11). Exploratory.
## Outputs (../data/):
##   expert_lay_feature_differences.csv, expert_lay_rating_differences.csv,
##   expert_lay_mediation.csv, study3_bigwords_by_modality.csv,
##   study3_feature_moderation.csv, study3_modality_gap_bigwords.csv
## Run from this folder, after explanation_text_features_analysis.R:
##   Rscript expert_lay_linguistic_analysis.R

library(tidyverse)
library(lme4)
library(lmerTest)
library(emmeans)
library(sandwich)    # robust (HC3) standard errors
options(readr.show_col_types = FALSE)
ctrl <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
emm_options(lmer.df = "satterthwaite", lmerTest.limit = 60000)

features <- c("Analytic", "Clout", "Authentic", "Tone", "BigWords", "WPS", "Dic", "perplexity",
              "fk_ease", "fk_grade", "wc")

## Data ------------------------------------------------------------------------------

texts <- read_csv("../data/explanation_features_pooled.csv")

# One row per participant and explanation
study1 <- read_csv("../../study-1/data/study1_data_long_clean.csv") %>%
  mutate(study = "Study 1", version = recode(condition, ORIGINAL = "original"))
study2 <- read_csv("../../study-2/data/study2_data_long_clean.csv") %>%
  mutate(study = "Study 2", version = recode(condition, ORIGINAL = "original"))
study3 <- read_csv("../data/study3_data_long_clean.csv") %>%
  mutate(study = "Study 3")

ratings <- bind_rows(study1, study2, study3) %>%
  group_by(study, participant_id = paste(study, participant_id), stimulus_id, version, construct) %>%
  summarise(score = mean(value), .groups = "drop") %>%
  pivot_wider(names_from = construct, values_from = score) %>%
  mutate(composite = (fluency + competence + truth + understanding + quality + objectivity) / 6) %>%
  select(study, participant_id, stimulus_id, version, composite, deference)

## 1. Lay (Studies 1-2) and expert (Study 3) originals -------------------------------
## Only the three domains that all the studies share.

originals <- texts %>%
  filter(version == "original", domain %in% c("financial", "legal", "medical")) %>%
  mutate(group = case_when(study != "Study 3" ~ "lay",
                           str_starts(stimulus_id, "verbal") ~ "expert_verbal",
                           TRUE ~ "expert_written"),
         explanation = paste(study, stimulus_id)) %>%
  select(study, stimulus_id, version, explanation, group, domain, all_of(features))
count(originals, group)

original_ratings <- inner_join(ratings, originals, by = c("study", "stimulus_id", "version"))

# Each comparison is the first group (or groups) minus the last one
comparisons <- list(expert_all        = c("expert_verbal", "expert_written", "lay"),
                    expert_verbal     = c("expert_verbal", "lay"),
                    expert_written    = c("expert_written", "lay"),
                    written_vs_verbal = c("expert_written", "expert_verbal"))

### Differences in the linguistic features
# d is the difference divided by the SD within each group and domain
feature_differences <- data.frame()
for (comparison in names(comparisons)) {
  groups <- comparisons[[comparison]]
  for (feature in features) {
    compared <- originals %>%
      filter(group %in% groups) %>%
      mutate(value = .data[[feature]], difference = ifelse(group == last(groups), 0, 1)) %>%
      filter(!is.na(value))
    model    <- lm(value ~ difference + domain, data = compared)
    estimate <- coef(model)["difference"]
    SE       <- sqrt(vcovHC(model, type = "HC3")["difference", "difference"])
    sd_within <- sd(resid(lm(value ~ group * domain, data = compared)))
    t_critical <- qt(.975, df.residual(model))

    feature_differences <- rbind(feature_differences, data.frame(
      contrast = comparison, feature, diff = estimate, SE,
      p = 2 * pt(-abs(estimate / SE), df.residual(model)),
      d = estimate / sd_within,
      d_low = (estimate - t_critical * SE) / sd_within,
      d_high = (estimate + t_critical * SE) / sd_within, row.names = NULL))
  }
}
# Benjamini-Hochberg (BH) correction across the 11 features
feature_differences <- feature_differences %>%
  group_by(contrast) %>%
  mutate(q = p.adjust(p, "BH")) %>%
  ungroup()
feature_differences %>% filter(feature == "BigWords")
write_csv(feature_differences, "../data/expert_lay_feature_differences.csv")

### Differences in the ratings
# Study 3 participants rated one verbal and one written original, and participants in
# Studies 1-2 rated one original. Random effects for participants are therefore only
# included when a comparison has both verbal and written explanations.
rating_differences <- data.frame()
for (comparison in names(comparisons)) {
  groups <- comparisons[[comparison]]
  for (outcome in c("composite", "deference")) {
    compared <- original_ratings %>%
      filter(group %in% groups) %>%
      mutate(rating = .data[[outcome]], difference = ifelse(group == last(groups), 0, 1))
    if (comparison %in% c("expert_all", "written_vs_verbal")) {
      model <- lmer(rating ~ difference + domain + (1 | participant_id) + (1 | explanation),
                    data = compared, control = ctrl)
    } else {
      model <- lmer(rating ~ difference + domain + (1 | explanation), data = compared, control = ctrl)
    }
    effect <- summary(model)$coefficients["difference", ]
    t_critical <- qt(.975, effect["df"])

    rating_differences <- rbind(rating_differences, data.frame(
      contrast = comparison, outcome, b = effect["Estimate"], SE = effect["Std. Error"],
      df = effect["df"], low = effect["Estimate"] - t_critical * effect["Std. Error"],
      high = effect["Estimate"] + t_critical * effect["Std. Error"], p = effect["Pr(>|t|)"],
      row.names = NULL))
  }
}
rating_differences
write_csv(rating_differences, "../data/expert_lay_rating_differences.csv")

### Do the linguistic features account for the differences in the ratings?
# Path a is the difference in the feature (from above); path b is how the feature relates
# to the ratings. Intervals are from 5,000 Monte Carlo draws.
set.seed(42)
mediation <- data.frame()
for (comparison in names(comparisons)) {
  groups <- comparisons[[comparison]]
  for (feature in features) {
    a <- feature_differences[feature_differences$contrast == comparison &
                               feature_differences$feature == feature, ]

    for (outcome in c("composite", "deference")) {
      compared <- original_ratings %>%
        filter(group %in% groups) %>%
        mutate(rating = .data[[outcome]], value = .data[[feature]],
               difference = ifelse(group == last(groups), 0, 1)) %>%
        filter(!is.na(value))
      if (comparison %in% c("expert_all", "written_vs_verbal")) {
        b_model <- lmer(rating ~ value + difference + domain + (1 | participant_id) +
                          (1 | explanation), data = compared, control = ctrl)
        total_model <- lmer(rating ~ difference + domain + (1 | participant_id) + (1 | explanation),
                            data = compared, control = ctrl)
      } else {
        b_model <- lmer(rating ~ value + difference + domain + (1 | explanation),
                        data = compared, control = ctrl)
        total_model <- lmer(rating ~ difference + domain + (1 | explanation),
                            data = compared, control = ctrl)
      }
      b      <- summary(b_model)$coefficients["value", ]
      direct <- summary(b_model)$coefficients["difference", ]
      total  <- summary(total_model)$coefficients["difference", ]

      indirect <- a$diff * b["Estimate"]
      draws <- rnorm(5000, a$diff, a$SE) * rnorm(5000, b["Estimate"], b["Std. Error"])
      share_low  <- quantile(draws / rnorm(5000, total["Estimate"], total["Std. Error"]), .025)
      share_high <- quantile(draws / rnorm(5000, total["Estimate"], total["Std. Error"]), .975)

      mediation <- rbind(mediation, data.frame(
        contrast = comparison, feature, outcome, a = a$diff, a_p = a$p,
        b = b["Estimate"], b_p = b["Pr(>|t|)"],
        direct = direct["Estimate"], total = total["Estimate"], total_p = total["Pr(>|t|)"],
        indirect, ci_low = quantile(draws, .025), ci_high = quantile(draws, .975),
        share = indirect / total["Estimate"], share_low, share_high, row.names = NULL))
    }
  }
}
# A feature counts as a mediator if its interval excludes zero and path b is significant
# after BH correction across the 11 features
mediation <- mediation %>%
  group_by(contrast, outcome) %>%
  mutate(b_q = p.adjust(b_p, "BH"), mediates = (ci_low > 0 | ci_high < 0) & b_q < .05) %>%
  ungroup()
mediation %>%
  filter(feature == "BigWords", contrast == "expert_all") %>%
  select(outcome, indirect, ci_low, ci_high, share, mediates)
write_csv(mediation, "../data/expert_lay_mediation.csv")

## 2. Study 3: BigWords and the verbal-written difference ----------------------------

# For each original: its features, and how much rewriting changed them (averaged across
# the three rewrites in Study 2), as z-scores across the 256 originals in Studies 1-3
feature_changes <- texts %>%
  pivot_longer(c(BigWords, fk_ease, Dic, fk_grade, Analytic), names_to = "feature") %>%
  group_by(study, stimulus_id, feature) %>%
  summarise(original = value[rewrite == 0], rewritten = mean(value[rewrite == 1]), .groups = "drop") %>%
  mutate(change = rewritten - original) %>%
  group_by(feature) %>%
  mutate(original_z = (original - mean(original)) / sd(original),
         change_z = (change - mean(change)) / sd(change)) %>%
  ungroup() %>%
  filter(study == "Study 3")

### BigWords in verbal and written explanations (fig. S11C)
bigwords_by_modality <- feature_changes %>%
  filter(feature == "BigWords") %>%
  mutate(modality = str_extract(stimulus_id, "verbal|written")) %>%
  pivot_longer(c(original, rewritten, change), names_to = "version", values_to = "BigWords") %>%
  group_by(modality, version) %>%
  summarise(mean = mean(BigWords), sd = sd(BigWords), n = n(), .groups = "drop") %>%
  mutate(low = mean - 1.96 * sd / sqrt(n), high = mean + 1.96 * sd / sqrt(n))
bigwords_by_modality
write_csv(bigwords_by_modality, "../data/study3_bigwords_by_modality.csv")

### Does the rewrite effect depend on the original's features, or on how much they changed?
ratings3 <- ratings %>%
  filter(study == "Study 3") %>%
  left_join(distinct(texts, study, stimulus_id, domain), by = c("study", "stimulus_id")) %>%
  mutate(modality = factor(str_extract(stimulus_id, "verbal|written")),
         version = factor(version, c("original", "rewrite")),
         domain = factor(domain))
contrasts(ratings3$modality) <- contr.sum(2)

moderation <- data.frame()
for (current_feature in c("BigWords", "fk_ease", "Dic", "fk_grade", "Analytic")) {
  data <- inner_join(ratings3, filter(feature_changes, feature == current_feature),
                     by = c("study", "stimulus_id"))
  for (moderator in c("original_z", "change_z")) {
    for (outcome in c("composite", "deference")) {
      data$rating <- data[[outcome]]
      data$moderator <- data[[moderator]]
      model <- lmer(rating ~ version * moderator + version * modality + domain +
                      (1 | participant_id) + (version | stimulus_id),
                    data = data, control = ctrl)
      effect <- summary(model)$coefficients["versionrewrite:moderator", ]
      moderation <- rbind(moderation, data.frame(
        feature = current_feature, moderator, outcome, b = effect["Estimate"],
        SE = effect["Std. Error"], p = effect["Pr(>|t|)"], row.names = NULL))
    }
  }
}
# BH correction across the five features
moderation <- moderation %>%
  group_by(moderator, outcome) %>%
  mutate(q = p.adjust(p, "BH")) %>%
  ungroup()
moderation
write_csv(moderation, "../data/study3_feature_moderation.csv")

### How much of the verbal-written difference in the rewrite effect remains after
### accounting for BigWords? (fig. S11D)
data <- inner_join(ratings3, filter(feature_changes, feature == "BigWords"),
                   by = c("study", "stimulus_id"))
verbal_minus_written <- list("verbal - written" = c(-1, 1, 1, -1))

gap <- data.frame()
for (outcome in c("composite", "deference")) {
  data$rating <- data[[outcome]]
  unadjusted <- lmer(rating ~ version * modality + domain + (1 | participant_id) +
                       (version | stimulus_id), data = data, control = ctrl)
  adjusted <- lmer(rating ~ version * modality + version * original_z + version * change_z + domain +
                     (1 | participant_id) + (version | stimulus_id), data = data, control = ctrl)
  gap <- rbind(gap,
    data.frame(outcome, model = "unadjusted",
               summary(contrast(emmeans(unadjusted, ~ version * modality), verbal_minus_written))),
    data.frame(outcome, model = "accounting for BigWords",
               summary(contrast(emmeans(adjusted, ~ version * modality), verbal_minus_written))))
}
gap <- gap %>%
  mutate(low = estimate - 1.96 * SE, high = estimate + 1.96 * SE) %>%
  group_by(outcome) %>%
  mutate(reduction = 1 - estimate / estimate[model == "unadjusted"]) %>%
  ungroup() %>%
  select(outcome, model, estimate, SE, df, low, high, p = p.value, reduction)
gap
write_csv(gap, "../data/study3_modality_gap_bigwords.csv")
