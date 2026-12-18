# Data dictionary

**Conventions.** Blank cells are missing or not applicable; no numeric codes such as `-99` are used. Ratings are on 0–100 scales. Times ending in `_ms` or `_rt` are in milliseconds; `main_task_duration_sec` is in seconds. All tables join on `stimulus_id`.

**Identifiers.** `participant_id` is a random public label (`P0001`, …) that carries no information about the participant or the order of data collection. Numbering restarts in each study, so the pooled scripts prefix IDs with the study. `stimulus_id` is `domain_number` in Studies 1–2 (e.g., `financial_1`) and `modality_number` in Studies 3–4 (e.g., `verbal_000`). Study 4 uses the 56 `written_` explanations from Study 3 with the same IDs.

Study 0 produced the Study 1 human rewrites. Its only data file is `study-1/data/study0_rewriters.csv` (the demographics of the person who wrote each human rewrite); the text features of the rewrites are under `study-1/text_features/`.

---

## Behavioral data (`study-N/data/`)

Each study has three linked tables containing only participants retained under the preregistered exclusion rules. Participant-level variables are stored once, in the participants table; the analysis scripts join them to the item ratings by `participant_id`.

| File | One row per | Contains |
|---|---|---|
| `studyN_data_long_clean.csv` | Item rating (participant × stimulus × item) | Design and rating variables below |
| `studyN_data_participants_clean.csv` | Participant | Domain, demographics, exclusion flags, and (Study 2) post-task items |
| `studyN_data_reading_times_clean.csv` | Stimulus viewing | `participant_id`, `stimulus_id`, `condition`, `domain`, `stimulus_num`, `reading_rt` |

Study 4 also has `study4_data_long_excluded.csv` and `study4_data_participants_excluded.csv`, with the same columns, for the 228 participants who completed the study but met a preregistered exclusion criterion (labels `P1794`–`P2021`). They are used only in the robustness check that repeats the primary analyses with all 2,021 participants who completed the study.

Additional files:

| File | One row per | Contains |
|---|---|---|
| `study-1/data/study0_rewriters.csv` | Study 1 explanation (96) | The Study 0 participant who wrote its human rewrite: `stimulus_id`, `domain`, `age` (years), `gender` (`female`, `male`, `nonbinary`), `education` (`hs`, `some_college`, `associates`, `college` = bachelor's degree, `grad`). One rewriter reported no demographics |
| `study-1/data/study1_exclusion_counts.csv` | Study (`Study 0`, `Study 1`) × domain | Participants who completed the study (`recruited`), `retained`, `excluded`; Study 1 only: the number meeting each preregistered criterion (`failed_attention`, `too_fast`, `zero_variance`) and both of the first two (`attention_and_too_fast`). Study 0 rewriters were replaced after review of their rewrites, so it has no criterion columns |
| `study-2/data/study2_exclusion_counts.csv` | Domain × source (16 cells) | Same columns as the Study 1 file |
| `study-3/data/study3_exclusion_counts.csv` | Domain (4) | Same columns as the Study 1 file |

### Item ratings (long table)

| Variable | Values |
|---|---|
| `condition` | Study 1: `ORIGINAL`, `LLM_REWRITE`, `HUMAN_REWRITE`. Study 2: `ORIGINAL`, `CLAUDE`, `GPT`, `GEMINI`. Study 3: `{verbal,written}_{original,rewrite}`. Study 4: `original`, `rewrite_minus60`, `rewrite_plus20` |
| `modality`, `version` | Study 3: `verbal`/`written` (format of the expert's original) and `original`/`rewrite`. Study 4: `version` only: `original`, `minus60` (rewrite requesting 60% fewer BigWords), `plus20` (rewrite requesting 20% more BigWords) |
| `construct` | `fluency`, `competence`, `truth`, `understanding`, `quality`, `objectivity`, `deference`. The first six average to the composite. Study 4 adds `expertise` (perceived domain expertise), `communication` (communication ability), `certainty` (perceived certainty), and `need_deference` (perceived need for deference), which are not part of the composite |
| `item`, `item_text` | Item number (1–3) and its exact wording |
| `value` | Item response, 0–100 (higher = stronger agreement) |
| `consultant_value` | Studies 2–4: willingness to hire the author as a consultant, 0–100 (Study 2: participants table; Studies 3–4: long table, one per explanation) |
| `ai_attribution_value` | Studies 2–4: perceived likelihood the explanation was AI-generated, 0–100 (stored as for `consultant_value`) |
| `stimulus_num`, `block_position`, `original_idx` | Presentation order |
| `block_rt_ms`, `reading_rt` | Time on the rating block and on the reading screen (ms) |

### Participants table

| Variable | Values |
|---|---|
| `domain` | Studies 1–2: `moral`, `medical`, `financial`, `legal`. Studies 3–4: `financial`, `legal`, `medical`, `science` |
| `cell`, `stimulus_set`, `selected_stimuli` | Counterbalancing assignment |
| `age` | Years |
| `gender` | `female`, `male`, `nonbinary`, `other`, `prefer_not`; open-text self-descriptions removed |
| `education` | Studies 1–3: `some_hs`, `hs`, `some_college`, `college`, `grad`. Study 4 offered more options: `some_hs`, `hs`, `some_college`, `associate`, `bachelor`, `grad`, `prefer_not` |
| `ai_use` | Frequency of AI use: `never`, `monthly`, `weekly`, `daily`, `multiple_daily` (coded 1–5 in the analyses) |
| `llm_uses` | List of selected uses, e.g. `['search_knowledge', 'learning']`; open-text additions removed |
| `hallucination` | Belief about how often LLMs hallucinate, 0–100 |
| `instructions` | Self-reported understanding of the instructions (`yes`, `no`, `confused`) |
| `main_task_duration_sec`, `main_task_too_fast` | Task duration and the speed flag |
| `attention_passed`, `ac_correct`, `ac_incorrect`, `ac_selected`, `ac_options_order`, `ac_passed_json` | Attention-check responses and scoring |
| `zero_variance` | 1 = identical response to every item |
| `excluded_attention`, `excluded_too_fast`, `excluded_zero_var`, `excluded` | Preregistered exclusion flags (all 0 in the `_clean` tables; `excluded` = 1 in the Study 4 `_excluded` tables) |
| `excluded_incomplete` | Study 4: 1 = missing ratings (no participant met it) |
| `null_posttask` | Studies 2–3 (Study 4 had no missing post-task responses): 1 = a consultant or AI-authorship response is missing. These participants are kept in all primary analyses and dropped only from analyses of the missing measure |

Flags are coded 1 = true, 0 = false. Exact timestamps and open-text responses were removed.

---

## Stimulus sources (`study-N/studyN_stimuli_sources.csv`)

One row per stimulus, recording where each explanation came from (the texts are not redistributed).

| Variable | Values |
|---|---|
| `platform` | `reddit`, `quora` (Studies 1–2); `youtube`, `dailymotion`, `harvard_health`, `avvo`, `investopedia`, `intl_accounting_bulletin`, `science_aaas`, `osf` (Study 3). `study4_stimuli_sources.csv` repeats the 56 written rows of the Study 3 file |
| `url` | Link to the item (for Reddit, the comment rather than the thread) |
| `item_id` | Locator within the source: comment or video ID, filename, `Question "…"`, or `Response beginning "…"`; blank if the URL identifies a single text |
| `start_time` | Study 3 videos: start of the excerpt (`m:ss`), also encoded in `url` |
| `retrieved` | Study-level window containing the collection date (`earliest/latest`) |
| `note` | Title of the cited work, or a qualification on the citation |

---

## Text features (`study-N/text_features/`)

Computed on the withheld texts and stored as computed; the generating scripts are in each study's `scripts/` folder.

| File | Rows | One row per | Source/version labels |
|---|---:|---|---|
| `study1_readability.csv`, `study1_liwc.csv` | 288 | Text | `version`: `original`, `LLM_rewrite`, `human_rewrite` (`ColumnID` in LIWC uses `original_response` for originals) |
| `study1_bertscore.csv` | 192 | Rewrite | `version`: `LLM_rewrite`, `human_rewrite` |
| `study2_readability.csv`, `study2_liwc.csv` | 192 | Text | `source`: `original`, `claude`, `openai`, `gemini` |
| `study2_bertscore.csv` | 144 | Rewrite | `source` as above |
| `study3_readability.csv`, `study3_liwc.csv` | 224 | Text | `version`: `original`, `rewrite` (`ColumnID` in LIWC: `original_response`, `rewrite`); `explanation_type`: `verbal`, `written` |
| `study3_bertscore.csv` | 112 | Rewrite | `explanation_type` as above |
| `epistemic_markers.csv` (in `study-3/text_features/`) | 704 | Text, Studies 1–3 | `study` (1–3); `version` as in each study's other feature files (Study 2 uses `claude`, `openai`, `gemini`) |
| `study4_readability.csv`, `study4_liwc.csv` | 168 | Text | `version` (LIWC: `ColumnID`): `original`, `minus60`, `plus20` |
| `study4_bertscore.csv` | 112 | Rewrite | `version`: `minus60`, `plus20` |

BERTScore compares a rewrite with its own original, so it has one row per rewrite and no row for originals.

| Variable | Meaning |
|---|---|
| `fk_ease` | Flesch reading ease (higher = easier) |
| `fk_grade` | Flesch–Kincaid grade level |
| `perplexity` | GPT-2 perplexity (higher = less predictable) |
| `wc`, `WC`, `original_wc`, `rewrite_wc`, `wc_diff` | Word counts (`WC` from LIWC-22) and rewrite − original difference |
| `bertscore_P`, `bertscore_R`, `bertscore_F1` | BERTScore precision, recall, F1 (0–1) |
| `model`, `attempts`, `status` | Rewriting model, number of generation attempts, and acceptance status |
| `Analytic`, `Clout`, `Authentic`, `Tone` | LIWC-22 summary scores (0–100): formal/logical language, confidence and status, spontaneity, emotional positivity. `Tone` is blank for some texts |
| `BigWords` | % of words with 7+ letters |
| `Dic` | % of words in the LIWC dictionary |
| `WPS` | Words per sentence |
| `certitude`, `tentat`, `insight`, `cause`, `discrep`, `differ` | LIWC-22 epistemic categories used in table S11: Certitude, Tentative, Insight, Cause, Discrepancy, Differentiation |
| `n_words` | `epistemic_markers.csv`: words counted by `count_epistemic_markers.R` |
| `hedges`, `boosters`, `certainty_balance` | Hedges and boosters per 100 words (word lists adapted and extended from Hyland, 2005, and listed in `study-3/scripts/count_epistemic_markers.R`); `certainty_balance` = boosters − hedges |
| `factive`, `nonfactive` | Factive (e.g., know, realize, understand) and nonfactive (e.g., think, believe, feel) verbs per 100 words |
| `chuey_fact`, `chuey_opinion`, `chuey_balance` | Only the verbs studied by Chuey et al. (2024): forms of know/understand, forms of believe/think, and their difference, per 100 words |
| other LIWC columns | % of words in each LIWC-22 category (see the LIWC-22 manual); `Segment` and `ColumnID` are LIWC identifiers |

---

## GPT-4 debate corpus (`generalization-gpt4-debates/data/`)

LIWC-22 and readability features for arguments from Salvi et al. (2025), released under CC BY-SA 4.0 (see `generalization-gpt4-debates/LICENSE.md`). `salvi_liwc.csv` has one row per argument, with `topic`, `side`, `role` (`participant`/`opponent`), `author` (`ai`/`human`), and `personalized`; only `opponent` rows are analyzed. `salvi_readability.csv` has one row per analyzed argument, and both files join on `item_id`.

---

## Analysis outputs

Written by the scripts and reports and read by the figure scripts. The README gives the order in which to run them.

| File | Written by | Contains |
|---|---|---|
| `study-N/data/studyN_figure_means.csv` | `studyN_analysis.Rmd` | Estimated means with 95% CIs (`lower`, `upper`) for the bar and point figures, averaged across domains (`domain` = `all`) and within each domain (Studies 1–3) |
| `study-N/data/studyN_figure_comparisons.csv` | same (Studies 1–3) | Holm-corrected p values (`p_holm`) for the rewrite vs. original comparisons shown in those figures |
| `study-N/data/studyN_mediation_estimates.csv` | same | Mediation of deference by the composite: paths `a` and `b` and the `direct` effect with p values, and the `indirect` effect with its 95% Monte Carlo CI (Figs 2C and 3D, figs S2C and S12A) |
| `study-2/data/study2_figure_ai_authorship.csv` | `study2_analysis.Rmd` | Predicted ratings at each level of perceived AI authorship, by source (fig. S7C) |
| `study-3/data/figure_s4_rewrite_effects.csv` | `study3_analysis.Rmd` | LLM-rewrite effect with 95% CI in each study (fig. S4) |
| `study-3/data/serial_mediation_pooled.csv` | same | Paths in the serial mediation model in fig. S6 (`a1`, `a2`, `d21`, `b1`, `b2`, `direct`) with p values |
| `study-3/data/figure_s13_initial_evaluations.csv` | same | Points and ends of the fitted lines in fig. S13: `panel` (`A` same participants, `B` one split-half example), `element`, `x` (mean composite of the original), `y` (rewrite minus original) |
| `study-3/data/figure_s14_initial_objectivity.csv` | same | Points and ends of the fitted lines in fig. S14: `outcome`, `panel`, `element`, `x` (objectivity of the original, z-scored within study), `y`, `moral` |
| `study-4/data/study4_parallel_mediation.csv` | `study4_analysis.Rmd` | Mediation through domain expertise, fluency, and certainty for each comparison, with 95% CIs (fig. S12C) |
| `study-3/data/explanation_features_pooled.csv` | `explanation_text_features_analysis.R` | The 608 originals and LLM rewrites from Studies 1–3 (`rewrite` = 1 for LLM rewrites) with their linguistic features, mean ratings, and number of raters |
| `study-3/data/text_features_by_study.csv` | same | Mean features by study, Study 3 modality, and version (tables S2, S7, and S8) |
| `study-3/data/tf_mediation_single.csv`, `tf_mediation_certainty.csv` | `pooled_text_feature_mediation.R` | Mediation of the LLM-rewrite effect through each linguistic feature, and through each measure of certainty and uncertainty: paths `a` and `b`, `direct`, `total`, and `indirect` effects with 95% Monte Carlo CIs, and the `share` of the total effect (Table 1, fig. S8). `indirect_unsplit` uses path b without separating changes within an explanation from differences between explanations. `b_q` is corrected across the 11 features (Benjamini–Hochberg) |
| `study-3/data/tf_mediation_joint.csv` | same | Share of the rewrite effect accounted for by all 11 features together and by BigWords alone, for texts with scores on all features and for all texts |
| `study-3/data/tf_pair_change_correlations.csv` | same | Correlation between the change in each feature and the change in deference (fig. S9) |
| `study-3/data/table1_rewrite_effects_mediation.csv` | `table1_rewrite_effects_mediation.R` | Table 1: means, rewrite effect (`b`, `SE`, `df`, `p`, `q`), and share mediated with 95% CI for each outcome |
| `study-3/data/table_s9_feature_correlations.csv` | same | Table S9: means, rewrite effect, and Pearson correlations with the mean composite and deference ratings |
| `study-3/data/epistemic_*.csv` | `epistemic_language_analysis.R` | Table S11 (`epistemic_rewrite_effects.csv`), associations with changes in deference, and factive and nonfactive verbs vs. perceived objectivity |
| `study-3/data/expert_lay_*.csv` | `expert_lay_linguistic_analysis.R` | Expert vs. lay originals: differences in the features (`d` with 95% CI), differences in the ratings, and mediation through each feature (fig. S10) |
| `study-3/data/study3_bigwords_by_modality.csv`, `study3_feature_moderation.csv`, `study3_modality_gap_bigwords.csv` | same | Study 3: BigWords by modality; whether the rewrite effect depends on each feature of the original (`original_z`) or on how much rewriting changed it (`change_z`); and the verbal − written difference before and after accounting for BigWords (fig. S11) |
| `figures/effect_sizes_sensitivity.csv` | `cross-study/effect_sizes_sensitivity.R` | One row per study, outcome, and comparison: `estimate`, `SE`, `df`, `p`; `d` (the estimate divided by the square root of the summed variance components) with its 95% CI; and `mde`, the minimum detectable effect in d at 80% power (tables S1 and S3–S5; fig. S5) |
| `generalization-gpt4-debates/figures/salvi_liwc_tests.csv`, `salvi_vs_rewrites_effect_sizes.csv` | `generate_salvi_figures.R` | Paired tests across the 30 topics; standardized GPT-4 − human differences compared with the LLM-rewrite − original differences in Studies 1–3 |

## Power analyses (`study-N/power_analysis/`)

| File | Contents |
|----|----|
| `study1_power_main.csv`, `study1_power_mediation.csv`, `study1_power_sensitivity.csv` | Power for the main effects, the indirect effects, and the main effects at N = 960 with smaller effect sizes, with 95% CIs (1,000 simulated datasets per setting) |
| `study2_power_by_N.csv` | Power by design (between- or within-subjects), sample size, and test (1,000 simulated datasets per setting) |
| `study3_power_by_N.csv`, `study3_power_estimated_sigma.csv` | Power by sample size and test, for three values of `sigma_slope` (how much the rewrite effect varies across explanations) and for the values estimated from Study 1 (2,000 simulated datasets per setting) |
| `study3_mediation_power.csv`, `study3_interaction_frac.csv` | Power for the indirect effect, and for the interaction by the assumed size of the written rewrite effect relative to the verbal one (`frac`) |
| `variance_components.csv` (Study 4) | Standard deviations used in the simulations, by `source`: the Study 4 pilot (`Pilot 2`), the written explanations in Study 3 (`Study 3`), and two scenarios in between |
| `simulations/setting_NN.csv` (Study 4) | One row per simulated study: estimated +20% vs. −60% difference with no true effect (`est`), `se`, `df`, and the random-effects structure retained (`rung`). Settings 33–64 are the in-between scenarios, which were run for N = 1,344 and 1,792 only |
| `power_by_N.csv`, `random_effects_used.csv`, `summary.md`, `power_*.pdf` (Study 4) | Power by sample size, effect size, and alpha, and the share of simulations that used each random-effects structure |
