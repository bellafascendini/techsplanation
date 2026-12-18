## Fig S13 (initial composite ratings and the rewrite effect, Study 1) and
## fig. S14 (initial objectivity and the rewrite effect, Studies 1-3).
## Each point is one explanation. Left panels use the same participants for both axes;
## right panels use independent halves. The values come from study3_analysis.Rmd.
## Run from this folder: Rscript generate_initial_evaluation_figures.R

source("../../cross-study/figure_panel_theme.R")

## Fig S13
s13 <- read_csv("../data/figure_s13_initial_evaluations.csv", show_col_types = FALSE)
points <- filter(s13, element == "point")
lines  <- filter(s13, element == "line")

# Panels A and B share the same axes
axes <- list(
  geom_hline(yintercept = 0, colour = "grey60", linewidth = .3),
  scale_x_continuous(breaks = seq(10, 100, 10), limits = c(10, 100)),
  scale_y_continuous(breaks = seq(-40, 60, 10), limits = range(points$y) + c(-2, 2)),
  theme_panel())

figure_a <- ggplot(filter(points, panel == "A"), aes(x, y)) +
  axes +
  geom_point(size = .9, colour = "#8a8a85", alpha = .7, stroke = 0) +
  geom_line(data = filter(lines, panel == "A"), colour = "#2a78d6", linewidth = .7) +
  labs(title = "Same participants", x = "Composite rating of the original (all raters)",
       y = "LLM-rewrite effect\n(rewrite minus original, points)")
save_pdf(figure_a, "../figures/initial_evaluations_A_same_participants.pdf", 257 / 72, 214 / 72)

figure_b <- ggplot(filter(points, panel == "B"), aes(x, y)) +
  axes +
  geom_point(size = .9, colour = "#8a8a85", alpha = .7, stroke = 0) +
  geom_line(data = filter(lines, panel == "B"), colour = "#eb6834", linewidth = .7) +
  labs(title = "Independent participant groups",
       x = "Composite rating of the original (rater group 1)",
       y = "LLM-rewrite effect\n(rater group 2, points)")
save_pdf(figure_b, "../figures/initial_evaluations_B_split_half.pdf", 257 / 72, 214 / 72)

## Fig S14
s14 <- read_csv("../data/figure_s14_initial_objectivity.csv", show_col_types = FALSE)
points <- filter(s14, element == "point")
lines  <- filter(s14, element == "line")

# All four panels share the same axes; moral explanations are larger and teal
axes <- list(
  geom_hline(yintercept = 0, colour = "grey60", linewidth = .3),
  scale_colour_manual(values = c("TRUE" = "#1b7a70", "FALSE" = "#8a8a85"), guide = "none"),
  scale_size_manual(values = c("TRUE" = 1.3, "FALSE" = .9), guide = "none"),
  scale_x_continuous(breaks = -4:3, limits = range(points$x) + c(-.2, .2)),
  scale_y_continuous(breaks = seq(-40, 60, 20), limits = range(points$y) + c(-2, 2)),
  theme_panel())

figure_a <- ggplot(filter(points, outcome == "composite", panel == "same"), aes(x, y)) +
  axes +
  geom_point(aes(colour = moral, size = moral), alpha = .8, stroke = 0) +
  geom_line(data = filter(lines, outcome == "composite", panel == "same"),
            colour = "#2a78d6", linewidth = .7) +
  labs(title = "Same participants", x = "Objectivity of the original (SD, all raters)",
       y = "Composite evaluations:\nLLM-rewrite effect (points)")
save_pdf(figure_a, "../figures/initial_objectivity_A_composite_same_participants.pdf", 257 / 72, 214 / 72)

figure_b <- ggplot(filter(points, outcome == "composite", panel == "split"), aes(x, y)) +
  axes +
  geom_point(aes(colour = moral, size = moral), alpha = .8, stroke = 0) +
  geom_line(data = filter(lines, outcome == "composite", panel == "split"),
            colour = "#eb6834", linewidth = .7) +
  labs(title = "Independent participant groups", x = "Objectivity of the original (SD, rater group 1)",
       y = "Composite evaluations:\nLLM-rewrite effect\n(rater group 2, points)")
save_pdf(figure_b, "../figures/initial_objectivity_B_composite_split_half.pdf", 257 / 72, 214 / 72)

figure_c <- ggplot(filter(points, outcome == "deference", panel == "same"), aes(x, y)) +
  axes +
  geom_point(aes(colour = moral, size = moral), alpha = .8, stroke = 0) +
  geom_line(data = filter(lines, outcome == "deference", panel == "same"),
            colour = "#2a78d6", linewidth = .7) +
  labs(x = "Objectivity of the original (SD, all raters)", y = "Deference:\nLLM-rewrite effect (points)")
save_pdf(figure_c, "../figures/initial_objectivity_C_deference_same_participants.pdf", 257 / 72, 200 / 72)

figure_d <- ggplot(filter(points, outcome == "deference", panel == "split"), aes(x, y)) +
  axes +
  geom_point(aes(colour = moral, size = moral), alpha = .8, stroke = 0) +
  geom_line(data = filter(lines, outcome == "deference", panel == "split"),
            colour = "#eb6834", linewidth = .7) +
  labs(x = "Objectivity of the original (SD, rater group 1)",
       y = "Deference:\nLLM-rewrite effect\n(rater group 2, points)")
save_pdf(figure_d, "../figures/initial_objectivity_D_deference_split_half.pdf", 257 / 72, 200 / 72)
