## Certainty and uncertainty in the originals and LLM rewrites of Studies 1-3 (table S11,
## exploratory). Word counts are per 100 words.
## Outputs (../data/):
##   epistemic_rewrite_effects.csv      LLM rewrites vs. originals (table S11)
##   epistemic_rating_associations.csv  whether changes in each measure predict changes in deference
##   epistemic_verbs_objectivity.csv    factive and nonfactive verbs and perceived objectivity
## Run from this folder: Rscript epistemic_language_analysis.R

library(tidyverse)
library(lme4)
library(lmerTest)
options(readr.show_col_types = FALSE)
ctrl <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))

measures <- c("tentat", "certitude", "insight", "cause", "discrep", "differ", "hedges", "boosters",
              "certainty_balance", "factive", "nonfactive")
texts <- read_csv("../data/explanation_features_pooled.csv") %>%
  mutate(pair = paste(study, stimulus_id), extended_balance = factive - nonfactive)

## LLM rewrites vs. originals (table S11) --------------------------------------------

effects <- data.frame()
for (feature in measures) {
  texts$value <- texts[[feature]]
  model <- lmer(value ~ rewrite + study + (1 | pair), data = texts, control = ctrl)
  effect <- summary(model)$coefficients["rewrite", ]
  effects <- rbind(effects, data.frame(
    feature, original = mean(texts$value[texts$rewrite == 0]),
    rewrite = mean(texts$value[texts$rewrite == 1]),
    b = effect["Estimate"], SE = effect["Std. Error"], df = effect["df"], p = effect["Pr(>|t|)"]))
}
# Benjamini-Hochberg (BH) correction across the 11 measures
effects$q <- p.adjust(effects$p, "BH")
effects %>% mutate(across(where(is.numeric), ~ round(.x, 3)))
write_csv(effects, "../data/epistemic_rewrite_effects.csv")

## Do changes in these measures predict changes in deference? ------------------------
## One row per original; the three rewrites in Study 2 are averaged.

pair_changes <- texts %>%
  group_by(study, stimulus_id) %>%
  summarise(across(c(all_of(measures), chuey_fact, chuey_opinion, chuey_balance, extended_balance,
                     deference, objectivity),
                   ~ mean(.x[rewrite == 1]) - .x[rewrite == 0]), .groups = "drop")

associations <- data.frame()
for (feature in measures) {
  pair_changes$change <- pair_changes[[feature]]
  effect <- summary(lm(deference ~ change + study, data = pair_changes))$coefficients["change", ]
  associations <- rbind(associations, data.frame(feature, b = effect["Estimate"],
                                                 SE = effect["Std. Error"], p = effect["Pr(>|t|)"]))
}
associations$q <- p.adjust(associations$p, "BH")
associations %>% mutate(across(where(is.numeric), ~ round(.x, 3)))
write_csv(associations, "../data/epistemic_rating_associations.csv")

## Factive and nonfactive verbs and perceived objectivity ----------------------------
## chuey_fact: "know" and "understand"; chuey_opinion: "believe" and "think" (the verbs in
## Chuey et al., 2024). factive and nonfactive use longer lists of verbs.

verbs <- c("chuey_fact", "chuey_opinion", "chuey_balance", "factive", "nonfactive", "extended_balance")

# Share of explanations with any of these verbs, and the mean frequencies
texts %>%
  group_by(rewrite) %>%
  summarise(any_of_the_four_verbs = mean(chuey_fact + chuey_opinion > 0),
            any_verb = mean(factive + nonfactive > 0), across(all_of(verbs), mean)) %>%
  print(width = Inf)
mean(pair_changes$objectivity)

results <- data.frame()
for (verb in verbs) {
  texts$frequency <- texts[[verb]]
  pair_changes$change <- pair_changes[[verb]]

  # All explanations, without and with a control for domain
  model <- lmer(objectivity ~ frequency + study + (1 | pair), data = texts, control = ctrl)
  model_domain <- lmer(objectivity ~ frequency + study + domain + (1 | pair), data = texts, control = ctrl)
  # Change from the original to the rewrite
  model_change <- lm(objectivity ~ change + study, data = pair_changes)

  results <- rbind(results,
    data.frame(verb, test = "all explanations",
               t(summary(model)$coefficients["frequency", c("Estimate", "Std. Error", "Pr(>|t|)")])),
    data.frame(verb, test = "all explanations, controlling for domain",
               t(summary(model_domain)$coefficients["frequency", c("Estimate", "Std. Error", "Pr(>|t|)")])),
    data.frame(verb, test = "change after rewriting",
               t(summary(model_change)$coefficients["change", c("Estimate", "Std. Error", "Pr(>|t|)")])))
}
results <- results %>%
  rename(b = Estimate, SE = Std..Error, p = Pr...t..) %>%
  group_by(test) %>%
  mutate(q = p.adjust(p, "BH")) %>%
  ungroup() %>%
  arrange(test)
results %>% mutate(across(where(is.numeric), ~ round(.x, 3))) %>% print(n = 18)
write_csv(results, "../data/epistemic_verbs_objectivity.csv")
