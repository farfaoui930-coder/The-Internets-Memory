# La mémoire d’Internet — V2

**Analyse exploratoire de l’attention portée à quatre événements dans trois éditions de Wikipédia (2023–2026)**

**Auteur :** Fedi Arfaoui — ESSAI — Année universitaire 2026–2027.

> **État :** branche de préparation V2. Les scripts, données et figures V2 doivent encore être transférés depuis le dossier RStudio avant la publication sur `main`. Les fichiers V1 présents sur la branche principale ne doivent pas être utilisés pour reproduire les résultats V2.

## Problématique

Comment l’attention portée à quatre événements internationaux évolue-t-elle dans le temps selon les éditions arabe, anglaise et française de Wikipédia ?

Les événements retenus sont les séismes en Turquie et en Syrie (6–12 février 2023), la guerre de Gaza (7 octobre 2023–2 décembre 2026, borne d’observation), la panne CrowdStrike (19–25 juillet 2024) et la Coupe du monde des clubs 2025 (14 juin–13 juillet 2025). Les durées différentes font partie de la démarche descriptive mais limitent les comparaisons directes.

## Données et collecte

- **Éditions :** arabe (`ar`), anglaise (`en`) et française (`fr`).
- **Unités étudiées :** 4 événements, 12 articles, validés par leurs identifiants Wikidata.
- **Données attendues :** 3 591 observations quotidiennes ; **disponibles : 3 585** (99,83 %).
- **Données manquantes :** 6 journées au début de la série de Gaza (arabe : 7–11 octobre 2023 ; anglais : 7 octobre 2023). Elles ne sont pas remplacées par zéro.
- **Sources :** API Wikimedia Pageviews, MediaWiki et historiques de renommage des articles.
- **Filtres :** `all-access` (tous les modes d’accès) et `user` (trafic identifié comme humain par Wikimedia).

Certains articles ont changé de titre. Les séries ont été reconstituées à partir de titres historiques et d’extractions quotidiennes. Cette reconstruction peut rester incomplète pour des dates anciennes et ne garantit pas une attribution parfaite des consultations.

## Indicateur principal : part quotidienne des consultations

Pour un événement `e`, une édition linguistique `l` et une journée `t` :

```text
attention(e, l, t) (%) =
   100 × consultations_de_l_article(e, l, t)
       / consultations_totales_de_l_edition(l, t)
```

Le facteur 100 exprime la proportion en **pourcentage**, sans définir de seuil. La moyenne de ces parts quotidiennes est utilisée pour les comparaisons. Les indicateurs complémentaires sont le maximum observé et le délai jusqu’au pic.

Les comparaisons par événement reposent sur les **journées communes aux trois éditions**. L’analyse mensuelle de Gaza utilise uniquement les mois complets de novembre 2023 à novembre 2026.

## Structure prévue du dépôt V2

```text
01_validation_articles.R
02_collect_pageviews.R
03_exploratory_analysis.R
The-Internet-Memory.Rproj
README.md
articles_all.csv
articles_wikidata.csv
validation_summary.csv
event_calendar.csv
collection_plan.csv
total_views_v2.csv
article_cache/
pageviews_v2.csv
pageviews_normalized.csv
coverage_v2.csv
missing_dates_v2.csv
quality_v2.csv
indicators_v2.csv
attention_comparative.csv
gaza_monthly_attention.csv
figures_v2/
  figure1_attention_moyenne.png
  figure2_evolution.png
  figure3_gaza.png
```

Les fichiers `*_raw.csv` et `*_title_history.csv` documentent les reconstructions des articles renommés. Ils peuvent être conservés dans le dépôt pour assurer la traçabilité. Les données V1 archivées localement dans `archive_V1/` ne font pas partie de l’analyse V2.

## Exécution sous R

Récupérer l’ensemble des fichiers V2, **y compris le dossier `article_cache/`**, puis ouvrir le projet RStudio à la racine :

```r
install.packages(c("tidyverse", "httr2"))

source("01_validation_articles.R")
source("02_collect_pageviews.R")
source("03_exploratory_analysis.R")
```

Le script 01 revérifie les articles auprès de Wikimedia et requiert une connexion Internet. Le script 02 **reconsolide les données à partir des fichiers de cache déjà collectés** ; il ne reproduit pas à lui seul l’intégralité des requêtes historiques auprès de l’API. Le script 03 calcule les statistiques et génère les trois figures. Il est important de fournir le cache avec le dépôt.

**Contrôles locaux observés après exécution :** `articles_all.csv` (12 × 4), `pageviews_v2.csv` (3 585 × 7), `pageviews_normalized.csv` (3 585 × 9). Les vérifications ne signalent ni doublons, ni trafic total manquant, ni consultations invalides.

## Lecture des résultats

- Pour les séismes, la part moyenne de l’attention est de 0,113 % en arabe contre 0,017 % en anglais, soit environ 6,6 fois plus.
- Pour CrowdStrike, l’anglais présente la part moyenne la plus élevée parmi les trois éditions (0,0461 %).
- La Coupe du monde des clubs atteint 0,157 % en arabe et 0,142 % en français.
- Pour Gaza, la série mensuelle montre une baisse globale avec des remontées ponctuelles ; les consultations absolues et les parts normalisées ne doivent pas être confondues.

Ces observations concernent **les éditions de Wikipédia**, non les nationalités des lecteurs. Les résultats sont descriptifs et ne permettent pas de conclure à une relation causale.

## Visualisations

1. `figures_v2/figure1_attention_moyenne.png` — part moyenne quotidienne, pour les jours communs.
2. `figures_v2/figure2_evolution.png` — évolution quotidienne des trois événements courts.
3. `figures_v2/figure3_gaza.png` — évolution mensuelle de Gaza sur les mois complets.

## Assistance par intelligence artificielle

L’assistance de ChatGPT a concerné la programmation R, le débogage, la structuration de l’analyse et la rédaction LaTeX. Le taux de 65 % affiché sur le poster est une **estimation déclarative**, pas une mesure technique.

## Références

- [Wikimedia Pageviews](https://wikitech.wikimedia.org/wiki/Analytics/AQS/Pageviews)
- [MediaWiki Action API](https://www.mediawiki.org/wiki/API:Main_page)
- [R](https://www.r-project.org/)
- [ggplot2](https://ggplot2.tidyverse.org/)
