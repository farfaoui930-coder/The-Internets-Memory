
# ============================================================
# THE INTERNET'S MEMORY - V2
# Script 03 : Analyse exploratoire des données
# ============================================================

library(tidyverse)
library(lubridate)

# 1. Importation des données

pageviews_v2 <- read_csv(
  "pageviews_v2.csv",
  show_col_types = FALSE
)

total_views_v2 <- read_csv(
  "total_views_v2.csv",
  show_col_types = FALSE
)

event_calendar <- read_csv(
  "event_calendar.csv",
  show_col_types = FALSE
)

# 2. Normalisation
# Attention = consultations de l'article /
# consultations totales de l'edition * 100

pageviews_normalized <- pageviews_v2 |>
  left_join(
    total_views_v2 |>
      select(language, date, total_views),
    by = c("language", "date")
  ) |>
  mutate(
    attention_pct = 100 * views / total_views
  )

# 3. Contrôle de qualité

quality_v2 <- pageviews_normalized |>
  summarise(
    observations = n(),
    articles = n_distinct(pageid),
    events = n_distinct(event),
    languages = n_distinct(language),
    duplicates = sum(
      duplicated(pick(event, language, date))
    ),
    missing_total = sum(is.na(total_views)),
    invalid_total = sum(total_views <= 0, na.rm = TRUE),
    invalid_views = sum(
      is.na(views) | views < 0 |
        views > total_views,
      na.rm = TRUE
    ),
    missing_attention = sum(is.na(attention_pct))
  )

stopifnot(
  quality_v2$duplicates == 0,
  quality_v2$missing_total == 0,
  quality_v2$invalid_total == 0,
  quality_v2$invalid_views == 0,
  quality_v2$missing_attention == 0
)

# 4. Indicateurs statistiques

indicators_v2 <- pageviews_normalized |>
  arrange(date) |>
  group_by(event, language) |>
  summarise(
    observed_days = n(),
    total_article_views = sum(views),
    mean_daily_views = mean(views),
    mean_attention = mean(attention_pct),
    median_attention = median(attention_pct),
    sd_attention = sd(attention_pct),
    peak_attention = max(attention_pct),
    peak_date = date[which.max(attention_pct)],
    .groups = "drop"
  ) |>
  left_join(event_calendar, by = "event") |>
  mutate(
    delay_to_peak = as.integer(peak_date - start_date),
    coverage_pct = 100 * observed_days / duration
  )

# 5. Preparation des visualisations

event_labels <- c(
  "Earthquakes" = "Séismes Turquie-Syrie",
  "CrowdStrike" = "Panne CrowdStrike",
  "FIFA Club World Cup" = "Coupe du monde des clubs",
  "Gaza War" = "Guerre de Gaza"
)

language_labels <- c(
  "ar" = "Arabe",
  "en" = "Anglais",
  "fr" = "Français"
)

colors <- c(
  "Arabe" = "#16A34A",
  "Anglais" = "#2563EB",
  "Français" = "#EA580C"
)

dir.create("figures_v2", showWarnings = FALSE)

# Conservation des journées communes aux trois éditions

plot_data <- pageviews_normalized |>
  group_by(event, date) |>
  filter(n_distinct(language) == 3) |>
  ungroup() |>
  mutate(
    evenement = recode(event, !!!event_labels),
    langue = recode(language, !!!language_labels)
  )

theme_poster <- theme_minimal(base_size = 15) +
  theme(
    plot.title = element_text(face = "bold"),
    legend.position = "bottom",
    panel.grid.minor = element_blank(),
    strip.text = element_text(face = "bold")
  )

# 6. Figure 1 : Attention moyenne

plot1_data <- plot_data |>
  group_by(evenement, langue) |>
  summarise(
    attention_moyenne = mean(attention_pct),
    .groups = "drop"
  )

plot1 <- ggplot(
  plot1_data,
  aes(
    x = evenement,
    y = attention_moyenne,
    fill = langue
  )
) +
  geom_col(
    position = position_dodge(width = 0.8),
    width = 0.7
  ) +
  scale_fill_manual(values = colors) +
  labs(
    title = "Attention moyenne selon les événements",
    x = "Événement",
    y = "Part moyenne des consultations (%)",
    fill = "Langue"
  ) +
  theme_poster +
  theme(
    axis.text.x = element_text(
      angle = 15,
      hjust = 1
    )
  )

ggsave(
  "figures_v2/figure1_attention_moyenne.png",
  plot1,
  width = 12,
  height = 7,
  dpi = 300
)

# 7. Figure 2 : Evolution quotidienne

plot2_data <- plot_data |>
  filter(event != "Gaza War") |>
  left_join(event_calendar, by = "event") |>
  mutate(
    jour = as.integer(date - start_date)
  )

plot2 <- ggplot(
  plot2_data,
  aes(
    x = jour,
    y = attention_pct,
    color = langue
  )
) +
  geom_line(linewidth = 1.1) +
  geom_point(size = 1.8) +
  facet_wrap(
    ~ evenement,
    scales = "free_x",
    ncol = 1
  ) +
  scale_color_manual(values = colors) +
  labs(
    title = "Évolution quotidienne de l'attention",
    x = "Nombre de jours depuis le début",
    y = "Part des consultations (%)",
    color = "Langue"
  ) +
  theme_poster

ggsave(
  "figures_v2/figure2_evolution.png",
  plot2,
  width = 11,
  height = 10,
  dpi = 300
)

# 8. Figure 3 : Evolution mensuelle de Gaza

plot3_data <- plot_data |>
  filter(event == "Gaza War") |>
  mutate(
    mois = floor_date(date, "month")
  ) |>
  group_by(mois, langue) |>
  summarise(
    attention_moyenne = mean(attention_pct),
    jours_observes = n(),
    .groups = "drop"
  ) |>
  filter(
    jours_observes == days_in_month(mois)
  )

plot3 <- ggplot(
  plot3_data,
  aes(
    x = mois,
    y = attention_moyenne,
    color = langue
  )
) +
  geom_line(linewidth = 1.2) +
  geom_point(size = 1.8) +
  scale_color_manual(values = colors) +
  scale_x_date(
    date_breaks = "4 months",
    date_labels = "%m/%Y"
  ) +
  labs(
    title = "Attention portée à la guerre de Gaza",
    subtitle = "Évolution mensuelle sur les mois complets",
    x = "Mois",
    y = "Part moyenne des consultations (%)",
    color = "Langue"
  ) +
  theme_poster

ggsave(
  "figures_v2/figure3_gaza.png",
  plot3,
  width = 12,
  height = 7,
  dpi = 300
)

# 9. Exportation des résultats

write_csv(
  pageviews_normalized,
  "pageviews_normalized.csv"
)

write_csv(quality_v2, "quality_v2.csv")
write_csv(indicators_v2, "indicators_v2.csv")
write_csv(plot1_data, "attention_comparative.csv")
write_csv(plot3_data, "gaza_monthly_attention.csv")

# 10. Affichage des résultats

print(quality_v2, width = Inf)
print(indicators_v2, n = Inf)
print(plot1)
print(plot2)
print(plot3)

message("Analyse terminee.")

