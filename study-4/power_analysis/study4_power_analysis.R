#!/usr/bin/env Rscript
# Study 4 power analysis (simulation).
#
# Design: each participant rates three written expert explanations from one
# domain, one per condition (-60% rewrite, original, +20% rewrite); 56 cells,
# so every explanation appears equally often in every condition.
#
# Data are simulated as
#   score = participant + explanation + explanation x condition + residual,
# with standard deviations estimated from the second pilot (-60% vs +20%
# rewrites of the same explanations) and, for comparison, from the
# Study 3 written explanations. The original is assumed to vary across
# explanations as much as the two rewrites do. Two in-between scenarios use
# the pilot 2 values with the explanation x condition SD set to 3 or 5.
#
# Each simulated study is analysed with the preregistered model
#   score ~ condition + domain + (1 | participant) + (condition | explanation)
# with orthonormal (polynomial) contrasts for condition and the preregistered
# fallback: drop the random-effect correlations, then drop random slopes one
# at a time starting with the smallest variance, then random intercepts only.
# The +20% vs -60% contrast is tested with Satterthwaite degrees of freedom.
# REML variance estimates, the fallback choice, standard errors and degrees of
# freedom do not depend on the fixed effects, so each study is simulated once
# under no effect and the estimate is shifted by each effect size.
#
# Usage:
#   Rscript study4_power_analysis.R --prepare     variance components from the data (needs the
#                                                 pilot data, not included in this repository)
#   Rscript study4_power_analysis.R --setting I   simulations for setting I (1-64;
#                                                 33-64 are the in-between scenarios);
#                                                 needs only lmerTest
#   Rscript study4_power_analysis.R --combine     power table and power curve
#   Rscript study4_power_analysis.R               all three steps
# N_SIMS (default 1000) sets the simulations per setting.
# Outputs: this folder

suppressPackageStartupMessages({
  library(lmerTest)
  library(parallel)
})

N_SIMS <- as.integer(Sys.getenv("N_SIMS", "1000"))
REPS_GRID <- c(4, 8, 12, 16, 24, 32, 40, 60)
EFFECTS <- c(2, 2.5, 3, 4, 5, 6)
ALPHAS <- c(.05, .025)
INTERMEDIATE_SD <- c(3, 5)
SOURCES <- c("Pilot 2", "Study 3", sprintf("Intermediate (SD %g)", INTERMEDIATE_SD))
CORES <- as.integer(Sys.getenv("SLURM_CPUS_PER_TASK", max(1, detectCores() - 1)))

script_file <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
SCRIPT_DIR <- if (length(script_file)) dirname(normalizePath(script_file)) else getwd()
REPO <- normalizePath(file.path(SCRIPT_DIR, "..", ".."))
OUT <- SCRIPT_DIR
SIM_DIR <- file.path(OUT, "simulations")
VC_FILE <- file.path(OUT, "variance_components.csv")
dir.create(SIM_DIR, recursive = TRUE, showWarnings = FALSE)

# ---- step 1: variance components ------------------------------------------

prepare <- function() {
  suppressPackageStartupMessages(library(tidyverse))
  COMPOSITE <- c("fluency", "competence", "truth", "understanding", "quality", "objectivity")
  components <- function(d, source, pid, stim, cond) {
    map_dfr(c("composite", "deference"), function(dv) {
      f <- as.formula(sprintf("%s ~ %s + (1|%s) + (1|%s) + (1|%s:%s)", dv, cond, pid, stim, stim, cond))
      m <- suppressMessages(lmer(f, data = d, REML = TRUE))
      v <- as.data.frame(VarCorr(m))
      tibble(source = source, outcome = dv,
             sd_participant = v$sdcor[v$grp == pid],
             sd_item = v$sdcor[v$grp == stim],
             sd_item_condition = v$sdcor[v$grp == paste0(stim, ":", cond)],
             sd_residual = sigma(m))
    })
  }
  pilot2 <- read_csv(file.path(SCRIPT_DIR, "study4_pilot_ratings.csv"), show_col_types = FALSE)
  s3 <- read_csv(file.path(REPO, "study-3", "data", "study3_data_long_clean.csv"), show_col_types = FALSE) %>%
    left_join(read_csv(file.path(REPO, "study-3", "data", "study3_data_participants_clean.csv"),
                       show_col_types = FALSE) %>% select(participant_id, excluded),
              by = "participant_id") %>%
    filter(excluded == 0, modality == "written", construct %in% c(COMPOSITE, "deference")) %>%
    group_by(participant_id, stimulus_id, version, construct) %>%
    summarise(v = mean(value), .groups = "drop") %>%
    pivot_wider(names_from = construct, values_from = v) %>%
    mutate(composite = rowMeans(across(all_of(COMPOSITE))))
  vc <- bind_rows(components(pilot2, "Pilot 2", "participant_id", "stimulus_id", "version"),
                  components(s3, "Study 3", "participant_id", "stimulus_id", "version"))
  vc <- bind_rows(vc, map_dfr(INTERMEDIATE_SD, function(x)
    vc %>% filter(source == "Pilot 2") %>%
      mutate(source = sprintf("Intermediate (SD %g)", x), sd_item_condition = x)))
  write_csv(vc, VC_FILE)
  print(vc)
}

settings <- function() {
  vc <- read.csv(VC_FILE)
  g <- merge(vc, data.frame(reps = REPS_GRID))
  g <- g[order(match(g$source, SOURCES), g$outcome, g$reps), ]
  rownames(g) <- NULL
  g
}

# ---- step 2: simulations ----------------------------------------------------

POLY <- contr.poly(3)  # rows: -60%, original, +20%; orthonormal
ctrl <- lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))

design_for <- function(reps) {
  g <- expand.grid(slot = 1:3, rep = seq_len(reps), q = 0:13, domain = 1:4)
  g$participant <- as.integer(interaction(g$rep, g$q, g$domain, drop = TRUE))
  g$item <- (g$domain - 1) * 14 + (g$q + g$slot - 1) %% 14 + 1
  g$c1 <- POLY[g$slot, 1]
  g$c2 <- POLY[g$slot, 2]
  g$domain <- factor(g$domain)
  contrasts(g$domain) <- contr.sum(4)
  g
}

ok_fit <- function(m) !is.null(m) && !isSingular(m) && length(m@optinfo$conv$lme4$messages) == 0
fit <- function(re, d) suppressMessages(suppressWarnings(tryCatch(
  lmer(as.formula(paste("y ~ c1 + c2 + domain + (1 | participant) +", re)),
       data = d, REML = TRUE, control = ctrl), error = function(e) NULL)))

fit_prereg <- function(d) {
  m <- fit("(1 + c1 + c2 | item)", d)
  if (ok_fit(m)) return(list(m = m, rung = "maximal"))
  m_zc <- fit("(1 + c1 + c2 || item)", d)
  if (ok_fit(m_zc)) return(list(m = m_zc, rung = "zero-correlation"))
  keep <- c("c1", "c2")
  if (!is.null(m_zc)) {
    v <- as.data.frame(VarCorr(m_zc))
    keep <- names(sort(setNames(v$vcov, v$var1)[c("c1", "c2")], decreasing = TRUE))
  }
  m <- fit(sprintf("(1 + %s || item)", keep[1]), d)
  if (ok_fit(m)) return(list(m = m, rung = paste("slope", keep[1], "only")))
  list(m = fit("(1 | item)", d), rung = "intercepts only")
}

simulate_once <- function(design, p) {
  u_part <- rnorm(max(design$participant), 0, p$sd_participant)
  u_item <- rnorm(56, 0, p$sd_item)
  u_ic <- matrix(rnorm(56 * 3, 0, p$sd_item_condition), 56, 3)
  design$y <- u_part[design$participant] + u_item[design$item] +
    u_ic[cbind(design$item, design$slot)] + rnorm(nrow(design), 0, p$sd_residual)
  f <- fit_prereg(design)
  co <- coef(summary(f$m))["c1", ]
  # +20% minus -60% = sqrt(2) x the linear coefficient
  data.frame(est = sqrt(2) * co[["Estimate"]], se = sqrt(2) * co[["Std. Error"]],
             df = co[["df"]], rung = f$rung)
}

run_setting <- function(i) {
  s <- settings()[i, ]
  RNGkind("L'Ecuyer-CMRG")
  set.seed(2026 + i)
  design <- design_for(s$reps)
  t0 <- Sys.time()
  sims <- do.call(rbind, mclapply(seq_len(N_SIMS), function(k) simulate_once(design, s),
                                  mc.cores = CORES, mc.set.seed = TRUE))
  sims <- cbind(source = s$source, outcome = s$outcome, N = s$reps * 56, sims)
  write.csv(sims, file.path(SIM_DIR, sprintf("setting_%02d.csv", i)), row.names = FALSE)
  cat(sprintf("Setting %d (%s, %s, N = %d): %d simulations on %d cores in %.1f minutes\n",
              i, s$source, s$outcome, s$reps * 56, N_SIMS, CORES,
              as.numeric(difftime(Sys.time(), t0, units = "mins"))))
}

# ---- step 3: power table and curve -------------------------------------------

combine <- function() {
  suppressPackageStartupMessages(library(tidyverse))
  vc <- read_csv(VC_FILE, show_col_types = FALSE)
  files <- list.files(SIM_DIR, "^setting_\\d+\\.csv$", full.names = TRUE)
  sims <- map_dfr(files, read_csv, show_col_types = FALSE)
  results <- sims %>%
    expand_grid(effect = EFFECTS, alpha = ALPHAS) %>%
    group_by(source, outcome, N, effect, alpha) %>%
    summarise(n_sims = n(), power = mean(abs(est + effect) / se > qt(1 - alpha / 2, df)),
              mc_se = sqrt(power * (1 - power) / n_sims), mean_se = mean(se), .groups = "drop")
  write_csv(results, file.path(OUT, "power_by_N.csv"))
  sims %>% count(source, outcome, N, rung) %>%
    group_by(source, outcome, N) %>% mutate(share = n / sum(n)) %>% ungroup() %>%
    write_csv(file.path(OUT, "random_effects_used.csv"))

  g <- results %>% filter(alpha == .025, source %in% c("Pilot 2", "Study 3")) %>%
    mutate(outcome = recode(outcome, composite = "Composite", deference = "Deference"),
           source = factor(source, c("Pilot 2", "Study 3"),
                           c("Variances from pilot 2", "Variances from Study 3"))) %>%
    ggplot(aes(N, power, colour = factor(effect))) +
    geom_hline(yintercept = .8, linetype = 2, colour = "grey50") +
    geom_line() + geom_point(size = 1) +
    facet_grid(outcome ~ source) +
    scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, .2)) +
    scale_colour_viridis_d(end = .9) +
    labs(x = "Total participants", y = "Power",
         colour = "+20% vs -60%\n(rating points)",
         title = "Power for the +20% vs -60% contrast",
         subtitle = "Two-sided, alpha = .025 (Holm across the two primary tests)") +
    theme_bw(base_size = 9) + theme(plot.title = element_text(hjust = 0.5),
                                    plot.subtitle = element_text(hjust = 0.5))
  ggsave(file.path(OUT, "power_curve.pdf"), g, width = 7.5, height = 5)

  # Power for a 2.5-point effect (about the pilot estimate) under every scenario
  sc <- results %>% filter(alpha == .025, effect == 2.5) %>%
    mutate(outcome = recode(outcome, composite = "Composite", deference = "Deference"),
           source = factor(source, SOURCES,
                           c("Pilot 2 (SD 7-9)", "Study 3 (SD 1.2-1.4)", "In-between (SD 3)",
                             "In-between (SD 5)")),
           source = fct_relevel(source, "Study 3 (SD 1.2-1.4)", "In-between (SD 3)",
                                "In-between (SD 5)", "Pilot 2 (SD 7-9)"))
  g2 <- ggplot(sc, aes(N, power, colour = source)) +
    geom_vline(xintercept = c(1344, 1792), colour = "grey80") +
    geom_hline(yintercept = .8, linetype = 2, colour = "grey50") +
    geom_line() + geom_point(size = 1.6) +
    facet_wrap(~ outcome) +
    scale_y_continuous(limits = c(0, 1), breaks = seq(0, 1, .2)) +
    scale_x_continuous(breaks = c(224, 896, 1344, 1792, 2240, 3360)) +
    scale_colour_manual(values = c("#2a9d8f", "#e9c46a", "#f4a261", "#b5403a")) +
    labs(x = "Total participants", y = "Power", colour = "Variation of the effect\nacross explanations",
         title = "Power for a 2.5-point +20% vs -60% difference",
         subtitle = "Two-sided, alpha = .025; grey lines at N = 1,344 and 1,792") +
    theme_bw(base_size = 9) + theme(plot.title = element_text(hjust = 0.5),
                                    plot.subtitle = element_text(hjust = 0.5),
                                    axis.text.x = element_text(angle = 45, hjust = 1))
  ggsave(file.path(OUT, "power_by_scenario.pdf"), g2, width = 7.5, height = 3.6)

  fmt <- function(df) {
    df <- df %>% mutate(across(where(is.numeric), ~ round(.x, 3)))
    c(paste("|", paste(names(df), collapse = " | "), "|"),
      paste0("|", strrep("---|", ncol(df))),
      apply(df, 1, function(r) paste("|", paste(r, collapse = " | "), "|")))
  }
  tables <- results %>% group_split(source, alpha) %>%
    map(function(t) c(sprintf("### %s variances, alpha = %s", t$source[1], t$alpha[1]), "",
                      fmt(t %>% select(outcome, effect, N, power) %>%
                            pivot_wider(names_from = N, values_from = power, names_prefix = "N=")), ""))
  writeLines(c(
    "# Study 4 power analysis: three conditions within person", "",
    sprintf("Share of %s simulated studies per setting in which the +20%% vs -60%% contrast",
            paste(unique(results$n_sims), collapse = "/")),
    "was significant (two-sided). alpha = .025 is the Holm threshold for the smaller",
    "of the two primary p values (a lower bound on power under Holm).", "",
    "## Variance components (SDs)", "", fmt(vc), "",
    "## Power by total sample size", "", unlist(tables)),
    file.path(OUT, "summary.md"))
  cat("Combined", length(files), "settings into", OUT, "\n")
}

# ---- main ---------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
if (identical(args, "--prepare")) {
  prepare()
} else if (length(args) == 2 && args[1] == "--setting") {
  run_setting(as.integer(args[2]))
} else if (identical(args, "--combine")) {
  combine()
} else if (length(args) == 0) {
  prepare()
  for (i in seq_len(nrow(settings()))) run_setting(i)
  combine()
} else {
  stop("Usage: Rscript study4_power_analysis.R [--prepare | --setting I | --combine]")
}
