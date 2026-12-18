## Hedges, boosters, factive and nonfactive verbs (per 100 words) for every
## Study 1-3 explanation. Hedge and booster lists are adapted and extended from
## Hyland (2005); "should" is not counted as a hedge. Factive and nonfactive
## verbs follow Chuey et al. (2024): chuey_* counts only know/understand versus
## believe/think; factive/nonfactive use the extended lists.
## Requires the explanation texts, which are not included in this repository.
## Inputs (environment variables):
##   STUDY1_STIMULI  post_id, original_response, LLM_rewrite, human_rewrite
##   STUDY2_STIMULI  post_id, model_alias, original_response, rewrite
##   STUDY3_STIMULI  item_id, original_response, rewrite
## Output: EPISTEMIC_OUT (default ../text_features/epistemic_markers.csv)
## Run from this folder: Rscript count_epistemic_markers.R

suppressPackageStartupMessages(library(tidyverse))

STUDY1_FILE <- Sys.getenv("STUDY1_STIMULI", "exp1_stimuli.csv")
STUDY2_FILE <- Sys.getenv("STUDY2_STIMULI", "exp2_stimuli_rewrites.csv")
STUDY3_FILE <- Sys.getenv("STUDY3_STIMULI", "exp3_verbal_written_rewrites.csv")
OUT <- Sys.getenv("EPISTEMIC_OUT", "../text_features/epistemic_markers.csv")

## Word lists
HEDGES <- c("almost", "apparent", "apparently", "appear", "appeared", "appears",
  "approximately", "argue", "argued", "argues", "broadly", "could", "couldn't",
  "doubt", "doubtful", "essentially", "estimate", "estimated", "fairly", "generally",
  "indicate", "indicates", "largely", "likely", "mainly", "may", "maybe", "might",
  "mostly", "often", "perhaps", "plausible", "plausibly", "possible", "possibly",
  "presumably", "probable", "probably", "quite", "rather", "relatively", "roughly",
  "seem", "seemed", "seems", "sometimes", "somewhat", "suggest", "suggested",
  "suggests", "tend", "tended", "tends", "typically", "uncertain", "unclear",
  "unlikely", "usually", "would", "wouldn't")
HEDGE_PHRASES <- c("in general", "to some extent", "more or less", "on the whole",
                   "in most cases", "to a certain extent", "it is possible")
BOOSTERS <- c("actually", "always", "certain", "certainly", "clear", "clearly",
  "conclusively", "decidedly", "definite", "definitely", "demonstrate",
  "demonstrated", "demonstrates", "doubtless", "establish", "established",
  "evident", "evidently", "indeed", "inevitable", "inevitably", "must", "never",
  "obvious", "obviously", "prove", "proved", "proves", "proven", "really", "show",
  "showed", "shown", "shows", "sure", "surely", "truly", "undeniable", "undeniably",
  "undisputedly", "undoubtedly", "fundamentally", "essential", "crucial", "inherently")
BOOSTER_PHRASES <- c("of course", "in fact", "without doubt", "no doubt", "beyond doubt",
                     "there is no question")
FACTIVE <- c("know", "knows", "knew", "known", "knowing", "realize", "realizes",
  "realized", "realise", "realised", "recognize", "recognizes", "recognized",
  "notice", "notices", "noticed", "discover", "discovers", "discovered", "remember",
  "remembers", "remembered", "understand", "understands", "understood", "aware")
NONFACTIVE <- c("think", "thinks", "thought", "believe", "believes", "believed",
  "feel", "feels", "felt", "suppose", "supposes", "supposed", "guess", "guessed",
  "assume", "assumes", "assumed", "suspect", "suspects", "imagine", "imagines", "reckon")
CHUEY_FACT <- c("know", "knows", "knew", "known", "knowing",
                "understand", "understands", "understood", "understanding")
CHUEY_OPINION <- c("believe", "believes", "believed", "believing",
                   "think", "thinks", "thought", "thinking")

## Counting
# rates per 100 words; curly apostrophes are straightened before matching
count_markers <- function(text) {
  low <- str_to_lower(str_replace_all(text, "[’‘]", "'"))
  words <- str_extract_all(low, "[a-z]+(?:'[a-z]+)?")[[1]]
  n <- length(words)
  n_phrases <- function(phrases) sum(str_count(low, paste0("\\b", phrases, "\\b")))
  tibble(n_words = n,
         hedges = 100 * (sum(words %in% HEDGES) + n_phrases(HEDGE_PHRASES)) / n,
         boosters = 100 * (sum(words %in% BOOSTERS) + n_phrases(BOOSTER_PHRASES)) / n,
         factive = 100 * sum(words %in% FACTIVE) / n,
         nonfactive = 100 * sum(words %in% NONFACTIVE) / n,
         chuey_fact = 100 * sum(words %in% CHUEY_FACT) / n,
         chuey_opinion = 100 * sum(words %in% CHUEY_OPINION) / n)
}

## Texts
s1 <- read_csv(STUDY1_FILE, show_col_types = FALSE) %>%
  transmute(stimulus_id = post_id, original = original_response,
            LLM_rewrite, human_rewrite) %>%
  pivot_longer(-stimulus_id, names_to = "version", values_to = "text") %>%
  mutate(study = 1L)
# Study 2 has one row per rewrite; each original appears three times
s2_rows <- read_csv(STUDY2_FILE, show_col_types = FALSE)
s2 <- bind_rows(
  s2_rows %>%
    distinct(stimulus_id = post_id, text = original_response) %>%
    mutate(version = "original"),
  s2_rows %>% transmute(stimulus_id = post_id, text = rewrite, version = model_alias)) %>%
  mutate(study = 2L)
s3 <- read_csv(STUDY3_FILE, show_col_types = FALSE) %>%
  transmute(stimulus_id = item_id, original = original_response, rewrite) %>%
  pivot_longer(-stimulus_id, names_to = "version", values_to = "text") %>%
  mutate(study = 3L)

out <- bind_rows(s1, s2, s3) %>%
  mutate(counts = map(text, count_markers)) %>%
  unnest(counts) %>%
  mutate(certainty_balance = boosters - hedges,
         chuey_balance = chuey_fact - chuey_opinion) %>%
  select(study, stimulus_id, version, n_words, hedges, boosters, certainty_balance,
         factive, nonfactive, chuey_fact, chuey_opinion, chuey_balance) %>%
  arrange(study, stimulus_id, version)

write_csv(out, OUT)
cat("wrote", nrow(out), "rows ->", OUT, "\n")
