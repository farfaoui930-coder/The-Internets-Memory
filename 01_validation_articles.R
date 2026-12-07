
# ============================================================
# THE INTERNET'S MEMORY - VERSION 2
# Script 01 : Identification et validation des articles
# Periode d'etude : 2023-2026
# ============================================================

library(httr2)
library(tidyverse)

# ------------------------------------------------------------
# 1. Selection des articles
# ------------------------------------------------------------

articles <- tribble(
  ~event, ~language, ~pageid,
  
  "Earthquakes", "ar", 9098588,
  "Earthquakes", "en", 72956318,
  "Earthquakes", "fr", 15444613,
  
  "CrowdStrike", "ar", 9646787,
  "CrowdStrike", "en", 77388395,
  "CrowdStrike", "fr", 16387973,
  
  "FIFA Club World Cup", "ar", 9029152,
  "FIFA Club World Cup", "en", 72507744,
  "FIFA Club World Cup", "fr", 12587124,
  
  "Gaza War", "ar", 9388748,
  "Gaza War", "en", 74998519,
  "Gaza War", "fr", 15911338
)

# ------------------------------------------------------------
# 2. Fonction de validation via MediaWiki API
# ------------------------------------------------------------

check_wikidata <- function(lang, id) {
  
  # Limiter la frequence des requetes
  Sys.sleep(3)
  
  response <- request(
    paste0("https://", lang, ".wikipedia.org/w/api.php")
  ) |>
    req_url_query(
      action = "query",
      prop = "pageprops",
      pageids = id,
      format = "json"
    ) |>
    req_user_agent("InternetMemoryEDA/2.0") |>
    req_retry(
      max_tries = 5,
      backoff = function(tries) 30 * tries
    ) |>
    req_perform()
  
  result <- resp_body_json(response)
  page <- result$query$pages[[1]]
  
  tibble(
    language = lang,
    title = page$title,
    pageid = page$pageid,
    wikidata = page$pageprops$wikibase_item %||% NA_character_
  )
}

# ------------------------------------------------------------
# 3. Validation des 12 articles
# ------------------------------------------------------------

validation_v2 <- pmap_dfr(
  articles,
  function(event, language, pageid) {
    
    check_wikidata(language, pageid) |>
      mutate(event = event, .before = 1)
  }
)

print(validation_v2, n = Inf, width = Inf)

# ------------------------------------------------------------
# 4. Verification de l'equivalence linguistique
# ------------------------------------------------------------

validation_summary <- validation_v2 |>
  group_by(event) |>
  summarise(
    n_articles = n(),
    n_wikidata = n_distinct(wikidata),
    valid = n_articles == 3 &
      n_distinct(language) == 3 &
      n_wikidata == 1 &
      all(!is.na(wikidata)),
    .groups = "drop"
  )

print(validation_summary)

# ------------------------------------------------------------
# 5. Controle de qualite
# ------------------------------------------------------------

stopifnot(
  nrow(validation_v2) == 12,
  n_distinct(validation_v2$event) == 4,
  n_distinct(validation_v2$language) == 3,
  all(validation_summary$valid),
  !anyDuplicated(validation_v2[c("event", "language")])
)

# ------------------------------------------------------------
# 6. Exportation des resultats
# ------------------------------------------------------------

articles_all <- validation_v2 |>
  select(event, language, title, pageid)

write_csv(
  articles_all,
  "articles_all.csv"
)

write_csv(
  validation_v2,
  "articles_wikidata.csv"
)

write_csv(
  validation_summary,
  "validation_summary.csv"
)

# ------------------------------------------------------------
# 7. Resume final
# ------------------------------------------------------------

cat("\n====================================\n")
cat("VALIDATION COMPLETED - VERSION 2\n")
cat("Events:", n_distinct(articles_all$event), "\n")
cat("Languages:", n_distinct(articles_all$language), "\n")
cat("Validated articles:", nrow(articles_all), "\n")
cat("Wikidata validation: SUCCESS\n")
cat("CSV files exported successfully\n")
cat("====================================\n")

