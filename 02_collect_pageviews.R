
# ============================================================
# THE INTERNET'S MEMORY - V2
# Script 02 : Consolidation des données collectées
# ============================================================

library(tidyverse)

# 1. Importation des fichiers de référence

articles <- read_csv(
  "articles_all.csv",
  show_col_types = FALSE
)

event_calendar <- read_csv(
  "event_calendar.csv",
  show_col_types = FALSE
)

total_views_v2 <- read_csv(
  "total_views_v2.csv",
  show_col_types = FALSE
)

# 2. Importation des consultations collectées
# Source : Wikimedia Pageviews API
# Granularité : quotidienne
# Accès : all-access
# Agent : user
#
# Les fichiers du cache contiennent les séries
# collectées et reconstruites à partir des titres historiques.

cache_files <- file.path(
  "article_cache",
  paste0(articles$pageid, ".csv")
)

stopifnot(
  nrow(articles) == 12,
  all(file.exists(cache_files))
)

pageviews_v2 <- map_dfr(
  cache_files,
  function(path) {
    read_csv(
      path,
      col_types = cols(
        event = col_character(),
        language = col_character(),
        title = col_character(),
        pageid = col_double(),
        timestamp = col_character(),
        views = col_double(),
        date = col_date()
      )
    )
  }
) |>
  arrange(event, language, date)

# 3. Construction du calendrier attendu

expected_dates <- articles |>
  left_join(event_calendar, by = "event") |>
  rowwise() |>
  mutate(
    date = list(
      seq.Date(start_date, end_date, by = "day")
    )
  ) |>
  ungroup() |>
  unnest(date) |>
  select(event, language, pageid, date)

keys <- c("event", "language", "pageid", "date")

# 4. Identification des journées manquantes

missing_dates <- expected_dates |>
  anti_join(pageviews_v2, by = keys)

unexpected_dates <- pageviews_v2 |>
  anti_join(expected_dates, by = keys)

# 5. Couverture temporelle

coverage_v2 <- expected_dates |>
  left_join(
    pageviews_v2 |>
      select(all_of(keys), views),
    by = keys
  ) |>
  group_by(event, language) |>
  summarise(
    expected_days = n(),
    observed_days = sum(!is.na(views)),
    missing_days = sum(is.na(views)),
    coverage_pct = 100 * observed_days / expected_days,
    .groups = "drop"
  )

# 6. Contrôles de qualité

stopifnot(
  nrow(unexpected_dates) == 0,
  anyDuplicated(pageviews_v2[keys]) == 0,
  anyDuplicated(total_views_v2[c("language", "date")]) == 0,
  all(!is.na(pageviews_v2$views)),
  all(pageviews_v2$views >= 0),
  all(!is.na(total_views_v2$total_views)),
  all(total_views_v2$total_views > 0)
)

# 7. Sauvegarde

write_csv(pageviews_v2, "pageviews_v2.csv")
write_csv(coverage_v2, "coverage_v2.csv")
write_csv(missing_dates, "missing_dates_v2.csv")

print(dim(pageviews_v2))
print(coverage_v2, n = Inf)
print(missing_dates, n = Inf)

message("Consolidation terminee.")

