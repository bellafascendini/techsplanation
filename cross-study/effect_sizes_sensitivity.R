## Standardized effect sizes and sensitivity for Studies 1-3 (tables S1, S3, S4, and S5;
## fig. S5). Study 4 (table S12) is in study4_analysis.Rmd.
##
## d is the difference between conditions divided by the total SD: the square root of the
## summed participant, explanation, and residual variances from a model with random
## intercepts only (Westfall, Kenny & Judd, 2014). The minimum detectable effect (MDE) is
## for 80% power with a two-sided alpha of .05.
##
## Run from this folder: Rscript effect_sizes_sensitivity.R

library(tidyverse)
library(lme4)
library(lmerTest)
library(emmeans)
source("figure_panel_theme.R")

ctrl <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
emm_options(lmer.df = "satterthwaite", lmerTest.limit = 60000)

## Data: one row per participant and explanation -------------------------------------

ratings1 <- read_csv("../study-1/data/study1_data_long_clean.csv", show_col_types = FALSE) %>%
  left_join(read_csv("../study-1/data/study1_data_participants_clean.csv", show_col_types = FALSE),
            by = "participant_id") %>%
  mutate(study = "Study 1")
ratings2 <- read_csv("../study-2/data/study2_data_long_clean.csv", show_col_types = FALSE) %>%
  left_join(read_csv("../study-2/data/study2_data_participants_clean.csv", show_col_types = FALSE),
            by = "participant_id") %>%
  mutate(study = "Study 2")
ratings3 <- read_csv("../study-3/data/study3_data_long_clean.csv", show_col_types = FALSE) %>%
  left_join(read_csv("../study-3/data/study3_data_participants_clean.csv", show_col_types = FALSE),
            by = "participant_id") %>%
  mutate(study = "Study 3")

data <- bind_rows(ratings1, ratings2, ratings3) %>%
  group_by(study, participant_id = paste(study, participant_id), stimulus_id = paste(study, stimulus_id),
           condition, modality, domain, hire = consultant_value, construct) %>%
  summarise(score = mean(value), .groups = "drop") %>%
  pivot_wider(names_from = construct, values_from = score) %>%
  mutate(composite = (fluency + competence + truth + understanding + quality + objectivity) / 6,
         version = ifelse(condition %in% c("ORIGINAL", "verbal_original", "written_original"),
                          "original", "rewrite"))

study1 <- filter(data, study == "Study 1") %>%
  mutate(condition = factor(condition, c("ORIGINAL", "LLM_REWRITE", "HUMAN_REWRITE")),
         domain = factor(domain))
study2 <- filter(data, study == "Study 2") %>%
  mutate(condition = factor(condition, c("ORIGINAL", "CLAUDE", "GPT", "GEMINI")), domain = factor(domain))
study3 <- filter(data, study == "Study 3") %>%
  mutate(version = factor(version), modality = factor(modality), domain = factor(domain))
# Studies 1-3 combined, without the human rewrites from Study 1
pooled <- filter(data, condition != "HUMAN_REWRITE") %>%
  mutate(version = factor(version), study = factor(study))

## Effect sizes ----------------------------------------------------------------------
## For each outcome: the comparisons from the model in the study report, and the total SD
## from a model with random intercepts only.

results <- data.frame()

# Study 1 (table S1)
comparisons <- list("LLM – original" = c(-1, 1, 0), "Human – original" = c(-1, 0, 1),
                    "LLM – human" = c(0, 1, -1))
for (outcome in c("fluency", "competence", "truth", "understanding", "quality", "objectivity",
                  "composite", "deference")) {
  study1$rating <- study1[[outcome]]
  model <- lmer(rating ~ condition * domain + (1 | participant_id) + (condition | stimulus_id),
                data = study1, control = ctrl)
  intercepts <- lmer(rating ~ condition * domain + (1 | participant_id) + (1 | stimulus_id),
                     data = study1, control = ctrl)
  effect <- summary(contrast(emmeans(model, ~ condition), comparisons), infer = TRUE)
  effect$total_sd <- sqrt(sum(as.data.frame(VarCorr(intercepts))$vcov))
  results <- rbind(results, data.frame(study = "Study 1", outcome, effect))
}

# Study 2 (table S3). Participants rated one explanation each, and the models with random
# slopes were singular, so there are only random intercepts for explanations.
comparisons <- list("Claude Opus 4.7 – original" = c(-1, 1, 0, 0),
                    "GPT-5.5 – original" = c(-1, 0, 1, 0),
                    "Gemini 3.1 Pro – original" = c(-1, 0, 0, 1))
for (outcome in c("composite", "deference", "hire")) {
  study2$rating <- study2[[outcome]]
  model <- lmer(rating ~ condition * domain + (1 | stimulus_id), data = study2, control = ctrl)
  effect <- summary(contrast(emmeans(model, ~ condition), comparisons), infer = TRUE)
  effect$total_sd <- sqrt(sum(as.data.frame(VarCorr(model))$vcov))
  results <- rbind(results, data.frame(study = "Study 2", outcome, effect))
}

# Study 3 (table S4). Order of the means: verbal original and rewrite, written original
# and rewrite
comparisons <- list("Overall" = c(-1/2, 1/2, -1/2, 1/2), "Verbal" = c(-1, 1, 0, 0),
                    "Written" = c(0, 0, -1, 1), "Verbal – written interaction" = c(-1, 1, 1, -1))
for (outcome in c("composite", "deference", "hire")) {
  study3$rating <- study3[[outcome]]
  model <- lmer(rating ~ version * modality + domain + (1 | participant_id) + (version | stimulus_id),
                data = study3, control = ctrl)
  intercepts <- lmer(rating ~ version * modality + domain + (1 | participant_id) + (1 | stimulus_id),
                     data = study3, control = ctrl)
  effect <- summary(contrast(emmeans(model, ~ version * modality), comparisons), infer = TRUE)
  effect$total_sd <- sqrt(sum(as.data.frame(VarCorr(intercepts))$vcov))
  results <- rbind(results, data.frame(study = "Study 3", outcome, effect))
}

# Studies 1-3 combined (table S5)
for (outcome in c("composite", "deference")) {
  pooled$rating <- pooled[[outcome]]
  model <- lmer(rating ~ version + study + (1 | participant_id) + (version | stimulus_id),
                data = pooled, control = ctrl)
  intercepts <- lmer(rating ~ version + study + (1 | participant_id) + (1 | stimulus_id),
                     data = pooled, control = ctrl)
  effect <- summary(contrast(emmeans(model, ~ version), list("LLM – original" = c(-1, 1))), infer = TRUE)
  effect$total_sd <- sqrt(sum(as.data.frame(VarCorr(intercepts))$vcov))
  results <- rbind(results, data.frame(study = "Studies 1–3", outcome, effect))
}

results <- results %>%
  mutate(d = estimate / total_sd, d_lower = lower.CL / total_sd, d_upper = upper.CL / total_sd,
         mde = (qt(.975, df) + qt(.80, df)) * SE / total_sd) %>%
  select(study, outcome, contrast, estimate, SE, df, p = p.value, d, d_lower, d_upper, mde)
write_csv(results, "../figures/effect_sizes_sensitivity.csv")
results %>% mutate(across(d:mde, ~ round(.x, 3))) %>% select(study, outcome, contrast, d:mde)

## Fig S5 ----------------------------------------------------------------------------

rows <- c("LLM – original" = "LLM – original", "Claude Opus 4.7 – original" = "Claude – original",
          "GPT-5.5 – original" = "GPT-5.5 – original", "Gemini 3.1 Pro – original" = "Gemini – original",
          "Overall" = "Overall", "Verbal" = "Verbal", "Written" = "Written")
outcomes <- c(composite = "Composite", deference = "Deference", hire = "Willingness to hire")
studies <- c("Study 1", "Study 2", "Study 3", "Studies 1–3")

effects <- results %>%
  filter(contrast %in% names(rows), outcome %in% names(outcomes)) %>%
  mutate(row = factor(rows[as.character(contrast)], rev(rows)), study = factor(study, studies),
         outcome = factor(outcomes[outcome], outcomes))
not_measured <- data.frame(study = factor(c("Study 1", "Studies 1–3"), studies),
                           row = factor("LLM – original", rev(rows)),
                           outcome = factor("Willingness to hire", outcomes),
                           label = c("not measured", "not measured in Study 1"))

figure <- ggplot(effects, aes(d, row)) +
  geom_vline(xintercept = 0, colour = "#5f5e5a", linewidth = .3) +
  geom_linerange(aes(xmin = d_lower, xmax = d_upper), colour = "#2a78d6", linewidth = .6) +
  geom_point(colour = "#2a78d6", size = 1.5) +
  geom_point(aes(x = mde, shape = "Minimum detectable d (80% power)"), colour = "#eb6834", size = 1.7,
             stroke = .6) +
  geom_text(data = not_measured, aes(x = .3, y = row, label = label), colour = "#5f5e5a", size = 7 / .pt) +
  facet_grid(study ~ outcome, scales = "free_y", space = "free_y", switch = "y") +
  scale_shape_manual(values = 4) +
  scale_x_continuous(breaks = seq(0, .6, .2), limits = c(-.12, .68)) +
  labs(x = "Standardized effect of LLM rewriting (d, 95% CI)", y = NULL) +
  theme_panel() +
  theme(legend.position = "bottom", legend.title = element_blank(), legend.margin = margin(0, 0, 0, 0),
        strip.placement = "outside", strip.text.y.left = element_text(angle = 0, hjust = 1),
        panel.spacing.y = unit(6, "pt"), axis.text.y = element_text(size = 7, colour = "#0b0b0b"))
save_pdf(figure, "../figures/effect_sizes_sensitivity.pdf", full_width, 266.4 / 72)
