## Linguistic-feature figures (figs S8-S11) and the images of Table 1 and table S9.
## The values come from pooled_text_feature_mediation.R, table1_rewrite_effects_mediation.R,
## and expert_lay_linguistic_analysis.R.
## Run from this folder: Rscript generate_linguistic_feature_figures.R

source("../../cross-study/figure_panel_theme.R")
options(readr.show_col_types = FALSE)

half_width <- 257 / 72    # inches

mediation <- read_csv("../data/tf_mediation_single.csv")
texts     <- read_csv("../data/explanation_features_pooled.csv")

# Replaces hyphens with minus signs
minus <- function(x) str_replace(x, "^-", "−")

## Fig S8: share of the rewrite effect mediated by each feature ----------------------
## The labels and the two panels are drawn in one plot. On the x axis, the labels take up
## 0-160; a share of p% is at 172 + p for the composite and at 280 + p for deference.

rows <- tribble(
  ~y,     ~feature,     ~label,                                          ~group,
  -1,     NA,           "Lexical complexity",                            "Lexical complexity",
  -2,     "BigWords",   "BigWords (% words with 7+ letters)",            "Lexical complexity",
  -3,     "fk_ease",    "Reading ease (higher = easier)",                "Lexical complexity",
  -4,     "Dic",        "Dictionary words (% captured by LIWC)",         "Lexical complexity",
  -5,     "fk_grade",   "Grade level (U.S. school grade)",               "Lexical complexity",
  -6.5,   NA,           "Analytic style",                                "Analytic style",
  -7.5,   "Analytic",   "Analytic (logical/formal thinking)",            "Analytic style",
  -8.5,   "Clout",      "Clout (leadership/status)",                     "Analytic style",
  -10,    NA,           "Length",                                        "Length",
  -11,    "WPS",        "Words per sentence (average length)",           "Length",
  -12,    "wc",         "Word count",                                    "Length",
  -13.5,  NA,           "Other properties",                              "Other properties",
  -14.5,  "Authentic",  "Authentic (honesty/genuineness)",               "Other properties",
  -15.5,  "Tone",       "Tone (positive vs. negative)",                  "Other properties",
  -16.5,  "perplexity", "GPT-2 perplexity (higher = less predictable)",  "Other properties")
headings <- filter(rows, is.na(feature))
feature_rows <- filter(rows, !is.na(feature))
bands <- rows %>% group_by(group) %>% summarise(bottom = min(y) - .5, top = max(y) + .5)

points <- inner_join(mediation, feature_rows, by = "feature") %>%
  mutate(start = ifelse(outcome == "composite", 172, 280))

figure <- ggplot() +
  geom_rect(data = bands, aes(xmin = 0, xmax = 370, ymin = bottom, ymax = top), fill = "#e5e6e8") +
  annotate("segment", x = c(172, 280), xend = c(172, 280), y = -17, yend = -.5, colour = "grey65",
           linewidth = .3) +
  geom_errorbarh(data = points, aes(xmin = start + 100 * share_low, xmax = start + 100 * share_high,
                                    y = y, colour = group), height = 0, linewidth = .6) +
  geom_point(data = points, aes(start + 100 * share, y, colour = group), size = 1.6) +
  geom_text(data = feature_rows, aes(6, y, label = label), hjust = 0, size = 7 / .pt, colour = "grey20") +
  geom_text(data = headings, aes(80, y, label = label), fontface = "bold", size = 7 / .pt,
            colour = "grey20") +
  annotate("text", x = c(211, 319), y = .3, label = c("Composite", "Deference"), fontface = "bold",
           size = 8 / .pt, colour = "grey10") +
  scale_colour_manual(values = c("Lexical complexity" = "#2166ac", "Analytic style" = "#E69F00",
                                 "Length" = "#7a7a7a", "Other properties" = "#bdbdbd"), guide = "none") +
  scale_x_continuous(breaks = c(172, 197, 222, 247, 280, 305, 330, 355),
                     labels = c(0, 25, 50, 75, 0, 25, 50, 75), limits = c(0, 370), expand = c(0, 0)) +
  scale_y_continuous(expand = expansion(add = c(.15, .3))) +
  coord_cartesian(clip = "off") +
  labs(x = "Share of the rewrite effect mediated (%)", y = NULL) +
  theme_panel() +
  theme(axis.line = element_blank(), axis.ticks.y = element_blank(), axis.text.y = element_blank(),
        axis.title.x = element_text(hjust = 265 / 370), plot.margin = margin(4, 2, 2, 2))
save_pdf(figure, "../../figures/linguistic_feature_mediation.pdf", full_width, 310 / 72)

## Fig S9: change in each feature and change in deference ----------------------------
## One point per original; the three rewrites in Study 2 are averaged.

short_labels <- c(BigWords = "BigWords", fk_ease = "Reading ease", fk_grade = "Grade level",
                  Dic = "Dictionary words", Analytic = "Analytic", Clout = "Clout",
                  WPS = "Words/sentence", wc = "Word count", Tone = "Tone", Authentic = "Authentic",
                  perplexity = "Perplexity")
changes <- texts %>%
  pivot_longer(all_of(names(short_labels)), names_to = "feature") %>%
  group_by(study, stimulus_id, feature) %>%
  summarise(feature_change = mean(value[rewrite == 1]) - value[rewrite == 0],
            deference_change = mean(deference[rewrite == 1]) - deference[rewrite == 0],
            .groups = "drop") %>%
  drop_na() %>%
  left_join(filter(mediation, outcome == "deference"), by = "feature") %>%
  mutate(panel = sprintf("%s\n(ab = %.2f)", short_labels[feature], indirect),
         panel = fct_reorder(panel, -abs(indirect)))

figure <- ggplot(changes, aes(feature_change, deference_change)) +
  geom_hline(yintercept = 0, colour = "grey85", linewidth = .3) +
  geom_vline(xintercept = 0, colour = "grey85", linewidth = .3) +
  geom_point(aes(colour = study), alpha = .45, size = .7) +
  geom_smooth(method = "lm", formula = y ~ x, colour = "black", linewidth = .5) +
  facet_wrap(~ panel, ncol = 4, scales = "free_x") +
  scale_colour_manual(values = c("Study 1" = "#1f5fa8", "Study 2" = "#c26a10", "Study 3" = "#2a8a7a"),
                      name = NULL) +
  labs(x = "Change in feature (LLM rewrite - original)", y = "Change in deference") +
  theme_panel() +
  theme(legend.position = "bottom", panel.spacing.x = unit(11, "pt"), panel.spacing.y = unit(7, "pt"),
        strip.text = element_text(size = 7))
save_pdf(figure, "../../figures/linguistic_feature_pooled.pdf", full_width, 5.2)

## Table 1 ---------------------------------------------------------------------------
## Positions are in points: y is the height of each row, x the center of each column.

table1 <- tribble(
  ~y,    ~feature,            ~label,
  -39,   NA,                  "Lexical complexity",
  -52,   "BigWords",          "BigWords (% words with 7+ letters)",
  -65,   "fk_ease",           "Reading ease (higher = easier)",
  -78,   "Dic",               "Dictionary words (% captured by LIWC)",
  -91,   "fk_grade",          "Grade level (U.S. school grade)",
  -109,  NA,                  "Analytic style",
  -122,  "Analytic",          "Analytic (logical, formal thinking)",
  -135,  "Clout",             "Clout (leadership, status)",
  -153,  NA,                  "Certainty and uncertainty",
  -166,  "certitude",         "Certitude (e.g., “clearly”, “really”)",
  -179,  "tentat",            "Tentative (e.g., “maybe”, “perhaps”)",
  -192,  "hedges",            "Hedges (e.g., “may”, “likely”)",
  -205,  "boosters",          "Boosters (e.g., “certainly”, “in fact”)",
  -218,  "certainty_balance", "Certainty balance (boosters − hedges)",
  -231,  "factive",           "Factive verbs (e.g., “know”, “realize”)",
  -244,  "nonfactive",        "Nonfactive verbs (e.g., “think”, “believe”)",
  -262,  NA,                  "Length",
  -275,  "WPS",               "Words per sentence",
  -288,  "wc",                "Word count",
  -306,  NA,                  "Other properties",
  -319,  "Authentic",         "Authentic (honesty, genuineness)",
  -332,  "Tone",              "Tone (positive vs. negative)",
  -345,  "perplexity",        "GPT-2 perplexity (higher = less predictable)",
  -358,  "bertscore_F1",      "BERTScore F1 (meaning kept; rewrites only)") %>%
  left_join(read_csv("../data/table1_rewrite_effects_mediation.csv"), by = "feature")
headings <- filter(table1, is.na(feature))
table1 <- filter(table1, !is.na(feature)) %>%
  mutate(original_text = ifelse(is.na(original), "—", minus(sprintf("%.2f", original))),
         rewrite_text = ifelse(feature == "bertscore_F1", sprintf("%.3f", rewrite),
                               minus(sprintf("%.2f", rewrite))))

# Percentages without "-0"
percent <- function(x) minus(round(100 * x) + 0)

shares <- table1 %>%
  select(feature, y, starts_with(c("share", "mediates"))) %>%
  rename(share_estimate_composite = share_composite, share_estimate_deference = share_deference) %>%
  pivot_longer(-c(feature, y), names_to = c(".value", "outcome"),
               names_pattern = "(.*)_(composite|deference)") %>%
  mutate(x = ifelse(outcome == "composite", 400, 478),
         text = ifelse(is.na(share_estimate), "—",
                       paste0(percent(share_estimate), "% [", percent(share_low), ", ",
                              percent(share_high), "]")),
         face = ifelse(mediates %in% TRUE, "bold", "plain"),
         text_colour = ifelse(abs(share_estimate) > .3, "white", "#1a1a1a"))

figure <- ggplot() +
  # Column headings and lines
  annotate("text", x = c(244, 290, 330), y = -8, label = c("Human", "LLM", "Rewrite"), size = 8 / .pt,
           colour = "#1a1a1a") +
  annotate("text", x = c(244, 290, 330), y = -18, label = c("original", "rewrite", "effect"),
           size = 8 / .pt, colour = "#1a1a1a") +
  annotate("text", x = c(400, 478), y = -8, label = c("Composite", "Deference"), fontface = "bold",
           size = 8 / .pt, colour = "#1a1a1a") +
  annotate("text", x = 439, y = -18, label = "% of the LLM-rewrite effect mediated [95% CI]",
           size = 7 / .pt, colour = "#555555") +
  annotate("segment", x = 0, xend = 520, y = c(-25, -366.5), yend = c(-25, -366.5), linewidth = .45,
           colour = "#1a1a1a") +
  # Rows
  geom_text(data = headings, aes(4, y, label = label), hjust = 0, size = 8 / .pt, fontface = "bold",
            colour = "#1a1a1a") +
  geom_text(data = table1, aes(12, y, label = label), hjust = 0, size = 7 / .pt, colour = "#1a1a1a") +
  geom_text(data = table1, aes(244, y, label = original_text), size = 7 / .pt, colour = "#1a1a1a") +
  geom_text(data = table1, aes(290, y, label = rewrite_text), size = 7 / .pt, colour = "#1a1a1a") +
  geom_text(data = table1, aes(330, y + 1.5, label = stars(q)), size = 8 / .pt, colour = "#1a1a1a") +
  geom_tile(data = shares, aes(x, y, fill = 100 * share_estimate), width = 72, height = 11) +
  geom_text(data = shares, aes(x, y, label = text, colour = text_colour, fontface = face), size = 7 / .pt) +
  scale_colour_identity(na.value = "grey50") +
  scale_fill_gradient2(low = "#b2182b", mid = "#f2f2f0", high = "#2166ac", limits = c(-70, 70),
                       oob = scales::squish, na.value = "white", breaks = c(-70, 0, 70),
                       labels = c("−70%", "0", "+70%"), name = "Share of the LLM-rewrite effect mediated") +
  guides(fill = guide_colourbar(title.position = "bottom", title.hjust = .5, barwidth = unit(110, "pt"),
                                barheight = unit(5, "pt"), ticks.colour = "#1a1a1a",
                                frame.colour = "#1a1a1a")) +
  scale_x_continuous(limits = c(0, 520), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-367.5, 0), expand = c(0, 0)) +
  theme_void() +
  theme(legend.position = "bottom", legend.justification = "left",
        legend.text = element_text(size = 7, colour = "#1a1a1a"),
        legend.title = element_text(size = 7, colour = "#1a1a1a"),
        legend.margin = margin(2, 0, 0, 4), plot.margin = margin(0, 0, 0, 0))
save_pdf(figure, "../../figures/table1_rewrite_effects_mediation.pdf", full_width, 400.5 / 72)

## Table S9 --------------------------------------------------------------------------

labels <- c(BigWords = "LIWC-22 BigWords", Dic = "LIWC-22 Dictionary words",
            Analytic = "LIWC-22 Analytic", fk_ease = "Flesch reading ease",
            fk_grade = "Flesch–Kincaid grade level", wc = "Word count", perplexity = "GPT-2 perplexity",
            bertscore_F1 = "BERTScore F1", Clout = "LIWC-22 Clout", Authentic = "LIWC-22 Authentic",
            Tone = "LIWC-22 Tone", WPS = "LIWC-22 words per sentence")
table_s9 <- read_csv("../data/table_s9_feature_correlations.csv") %>%
  arrange(desc(r_composite)) %>%
  mutate(y = .5 - row_number(), label = labels[feature],
         original_text = ifelse(is.na(original), "—", sprintf("%.2f", original)),
         rewrite_text = ifelse(feature == "bertscore_F1", sprintf("%.3f", rewrite),
                               sprintf("%.2f", rewrite)))
correlations <- table_s9 %>%
  select(y, r_composite, r_deference, q_composite, q_deference) %>%
  pivot_longer(-y, names_to = c(".value", "outcome"), names_sep = "_") %>%
  mutate(x = ifelse(outcome == "composite", .70, .88),
         # White text on the darkest tiles
         text_colour = ifelse(r > .23 | r < -.2, "white", "#1a1a1a"))

figure <- ggplot() +
  # Column headings and lines
  annotate("text", x = c(.335, .45, .54, .70, .88), y = 1.15, vjust = 0, size = 9 / .pt,
           label = c("Human", "LLM", "Rewrite", "Composite", "Deference"), colour = "#1a1a1a") +
  annotate("text", x = c(.335, .45, .54), y = .55, vjust = 0, size = 9 / .pt,
           label = c("original", "rewrite", "effect"), colour = "#1a1a1a") +
  annotate("text", x = c(.70, .88), y = .55, vjust = 0, size = 8 / .pt, label = "Pearson's r",
           colour = "#57564f") +
  annotate("segment", x = 0, xend = 1, y = c(.3, -12), yend = c(.3, -12), linewidth = .35,
           colour = "#1a1a1a") +
  # Rows
  geom_text(data = table_s9, aes(.048, y, label = label), hjust = 0, size = 9 / .pt, colour = "#1a1a1a") +
  geom_text(data = table_s9, aes(.335, y, label = original_text), size = 9 / .pt, colour = "#1a1a1a") +
  geom_text(data = table_s9, aes(.45, y, label = rewrite_text), size = 9 / .pt, colour = "#1a1a1a") +
  geom_text(data = table_s9, aes(.54, y + .1, label = stars(q)), size = 9 / .pt, colour = "#1a1a1a") +
  geom_tile(data = correlations, aes(x, y, fill = r), width = .128, height = .8, colour = "white",
            linewidth = .5) +
  geom_text(data = correlations, aes(x, y, label = minus(sprintf("%+.2f", r)), colour = text_colour),
            size = 9 / .pt) +
  geom_text(data = correlations, aes(x + .052, y + .13, label = stars(q), colour = text_colour),
            size = 7.5 / .pt, hjust = 1) +
  annotate("text", x = .985, y = -12.7, hjust = 1, size = 7 / .pt, colour = "#57564f",
           label = "n = 608 explanations: 256 human originals, 352 LLM rewrites.") +
  scale_colour_identity() +
  scale_fill_gradientn(colours = c("#b2182b", "#f0efec", "#2166ac"), limits = c(-.35, .35),
                       oob = scales::squish, breaks = c(-.35, 0, .35), labels = c("−0.35", "0", "+0.35"),
                       name = "Pearson's r") +
  guides(fill = guide_colourbar(title.position = "bottom", title.hjust = .5, barwidth = unit(135.6, "pt"),
                                barheight = unit(4, "pt"), ticks.colour = "#1a1a1a",
                                frame.colour = "#1a1a1a")) +
  scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-13, 1.6), expand = c(0, 0)) +
  theme_void() +
  theme(legend.position = "bottom", legend.justification = c(.03, 1),
        legend.text = element_text(size = 7, colour = "#1a1a1a"),
        legend.title = element_text(size = 7, colour = "#1a1a1a"),
        legend.margin = margin(0, 0, 4, 0), plot.margin = margin(4, 0, 0, 0))
save_pdf(figure, "../../figures/table_s9_feature_correlations.pdf", 7.2441, 5)

## Fig S10A: linguistic features of lay and expert originals -------------------------

groups <- c(lay = "Lay", expert_verbal = "Expert\nverbal", expert_written = "Expert\nwritten")
panels <- c(BigWords = "BigWords (%)", fk_ease = "Reading ease", Dic = "Dictionary words (%)",
            Analytic = "Analytic", perplexity = "GPT-2 perplexity", wc = "Word count")

originals <- texts %>%
  filter(version == "original", domain %in% c("financial", "legal", "medical")) %>%
  mutate(group = case_when(study != "Study 3" ~ "lay",
                           str_starts(stimulus_id, "verbal") ~ "expert_verbal",
                           TRUE ~ "expert_written"),
         group = factor(group, names(groups))) %>%
  pivot_longer(all_of(names(panels)), names_to = "feature") %>%
  filter(!is.na(value)) %>%
  mutate(panel = factor(panels[feature], panels))
means <- originals %>%
  group_by(feature, panel, group) %>%
  summarise(mean = mean(value), se = sd(value) / sqrt(n()), .groups = "drop")

# Stars for expert vs. lay explanations, slightly above each interval
feature_differences <- read_csv("../data/expert_lay_feature_differences.csv")
star_labels <- originals %>%
  group_by(feature) %>%
  summarise(range = max(value) - min(value)) %>%
  inner_join(means, by = "feature") %>%
  inner_join(feature_differences, by = c("feature", "group" = "contrast")) %>%
  mutate(group = factor(group, names(groups)), y = mean + 1.96 * se + .03 * range)

set.seed(7)    # positions of the jittered points
figure <- ggplot(originals, aes(group, value, colour = group)) +
  geom_jitter(width = .14, height = 0, size = .45, alpha = .4, stroke = 0) +
  geom_errorbar(data = means, aes(y = mean, ymin = mean - 1.96 * se, ymax = mean + 1.96 * se), width = 0,
                linewidth = .6) +
  geom_point(data = means, aes(y = mean), size = 1.6) +
  geom_text(data = star_labels, aes(y = y, label = stars(q)), colour = "grey15", size = 8 / .pt,
            vjust = 0) +
  scale_colour_manual(values = c(lay = "grey55", expert_verbal = "#f08c5e", expert_written = "#c4460f"),
                      guide = "none") +
  scale_x_discrete(labels = groups) +
  scale_y_continuous(expand = expansion(mult = c(.04, .1))) +
  facet_wrap(~ panel, scales = "free_y", nrow = 2) +
  labs(x = NULL, y = NULL) +
  theme_panel() +
  theme(axis.line.x = element_blank(), axis.ticks.x = element_blank(),
        panel.spacing.x = unit(10, "pt"), panel.spacing.y = unit(8, "pt"))
save_pdf(figure, "../../figures/expert_lay_features.pdf", full_width, 190 / 72)

## Fig S10B: share of each difference in ratings accounted for by each feature -------

columns <- c(rewrite = "LLM rewrite\nvs original", expert_all = "Expert\nvs lay",
             written_vs_verbal = "Expert written\nvs verbal")
feature_labels <- setNames(feature_rows$label, feature_rows$feature)

shares <- bind_rows(mutate(mediation, contrast = "rewrite"),
                    read_csv("../data/expert_lay_mediation.csv")) %>%
  filter(contrast %in% names(columns)) %>%
  mutate(column = factor(columns[contrast], columns),
         row = factor(feature_labels[feature], rev(feature_labels)),
         outcome = str_to_sentence(outcome),
         text = paste0(percent(share), "%"),
         # Gray tiles and text if the feature is not a significant mediator
         fill = ifelse(mediates, 100 * share, NA),
         text_colour = case_when(!mediates ~ "grey55", share > .35 ~ "white", TRUE ~ "grey10"))

figure <- ggplot(shares, aes(column, row)) +
  geom_tile(aes(fill = fill), colour = "white", linewidth = .8) +
  geom_text(aes(label = text, colour = text_colour), size = 7 / .pt) +
  scale_colour_identity() +
  scale_fill_gradient(low = "#cde2fb", high = "#104281", limits = c(0, 70), oob = scales::squish,
                      na.value = "grey95", breaks = c(0, 20, 40, 60), labels = c("0%", "20%", "40%", "60%"),
                      name = "% of effect accounted for (gray = not significant)") +
  scale_x_discrete(position = "top", expand = c(0, 0)) +
  scale_y_discrete(expand = c(0, 0)) +
  facet_wrap(~ outcome) +
  labs(x = NULL, y = NULL) +
  theme_panel() +
  theme(axis.line = element_blank(), axis.ticks = element_blank(),
        axis.text.x.top = element_text(size = 7, lineheight = .95),
        strip.placement = "outside", panel.spacing.x = unit(8, "pt"),
        legend.position = "bottom", legend.title.position = "top",
        legend.title = element_text(size = 8, hjust = .5),
        legend.key.width = unit(40, "pt"), legend.key.height = unit(6, "pt"))
save_pdf(figure, "../../figures/expert_lay_mediation.pdf", full_width, 235 / 72)

## Fig S11 ---------------------------------------------------------------------------

modality_colours <- c("Verbal expert" = "#2a78d6", "Written expert" = "#eb6834")

# A: BigWords in expert vs. lay originals
figure <- feature_differences %>%
  filter(feature == "BigWords", contrast != "expert_all", contrast != "written_vs_verbal") %>%
  mutate(group = ifelse(contrast == "expert_verbal", "Verbal expert", "Written expert")) %>%
  ggplot(aes(group, d, fill = group)) +
  geom_hline(yintercept = 0, colour = "grey60", linewidth = .3) +
  geom_col(width = .55) +
  geom_errorbar(aes(ymin = d_low, ymax = d_high), width = .12, linewidth = .4) +
  geom_text(aes(y = d_high, label = stars(q)), vjust = -.2, size = 8 / .pt) +
  scale_fill_manual(values = modality_colours, guide = "none") +
  scale_y_continuous(expand = expansion(mult = c(.05, .12))) +
  labs(x = NULL, y = "Expert − layperson\nBigWords (Cohen's d)") +
  theme_panel()
save_pdf(figure, "../../figures/expert_lay_bigwords.pdf", half_width, 200 / 72)

# B: composite ratings of expert vs. lay originals
figure <- read_csv("../data/expert_lay_rating_differences.csv") %>%
  filter(outcome == "composite", contrast != "expert_all", contrast != "written_vs_verbal") %>%
  mutate(group = ifelse(contrast == "expert_verbal", "Verbal expert", "Written expert")) %>%
  ggplot(aes(group, b, fill = group)) +
  geom_hline(yintercept = 0, colour = "grey60", linewidth = .3) +
  geom_col(width = .55) +
  geom_errorbar(aes(ymin = low, ymax = high), width = .12, linewidth = .4) +
  geom_text(aes(y = high, label = stars(p)), vjust = -.2, size = 8 / .pt) +
  scale_fill_manual(values = modality_colours, guide = "none") +
  scale_y_continuous(expand = expansion(mult = c(.05, .12))) +
  labs(x = NULL, y = "Expert − layperson\ncomposite ratings (points)") +
  theme_panel()
save_pdf(figure, "../../figures/expert_lay_composite.pdf", half_width, 200 / 72)

# C: BigWords in the Study 3 originals and rewrites
figure <- read_csv("../data/study3_bigwords_by_modality.csv") %>%
  filter(version != "change") %>%
  mutate(group = ifelse(modality == "verbal", "Verbal expert", "Written expert"),
         version = ifelse(version == "original", "Original", "LLM rewrite"),
         version = factor(version, c("Original", "LLM rewrite"))) %>%
  ggplot(aes(version, mean, colour = group, group = group)) +
  geom_line(linewidth = .6, position = position_dodge(.08)) +
  geom_pointrange(aes(ymin = low, ymax = high), size = .25, linewidth = .5,
                  position = position_dodge(.08)) +
  scale_colour_manual(values = modality_colours, name = NULL) +
  labs(x = NULL, y = "BigWords (%)") +
  theme_panel() +
  theme(legend.position = "inside", legend.position.inside = c(.03, .98),
        legend.justification = c(0, 1), legend.title = element_blank(),
        legend.margin = margin(0, 0, 0, 0))
save_pdf(figure, "../../figures/study3_bigwords_by_modality.pdf", half_width, 200 / 72)

# D: verbal-written difference in the rewrite effect, with and without BigWords
figure <- read_csv("../data/study3_modality_gap_bigwords.csv") %>%
  mutate(model = ifelse(model == "unadjusted", "Unadjusted", "Accounting for BigWords"),
         model = factor(model, c("Unadjusted", "Accounting for BigWords")),
         outcome = str_to_sentence(outcome)) %>%
  ggplot(aes(outcome, estimate, fill = model)) +
  geom_col(width = .7, position = position_dodge(.78)) +
  geom_errorbar(aes(ymin = low, ymax = high), width = .15, linewidth = .4,
                position = position_dodge(.78)) +
  scale_fill_manual(values = c("Unadjusted" = "#55565a", "Accounting for BigWords" = "#4f9a92"),
                    name = NULL) +
  scale_y_continuous(expand = expansion(mult = c(0, .25))) +
  labs(x = NULL, y = "Verbal − written\nLLM-rewrite effect (points)") +
  theme_panel() +
  theme(legend.position = "inside", legend.position.inside = c(.98, .99),
        legend.justification = c(1, 1), legend.title = element_blank(),
        legend.margin = margin(0, 0, 0, 0))
save_pdf(figure, "../../figures/study3_verbal_written_gap.pdf", half_width, 200 / 72)
