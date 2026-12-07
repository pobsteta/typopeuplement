# Plafond de hauteur h_pot de Marsannay-la-Cote sur l'emprise `aoi` (couverture reelle dite dans la fiche) de sylvigenese (mission 197).
# Usage : Rscript inst/scripts/marsannay_hpot.R <archive_station.zip> <dossier_sylvigenese_inputs> <dossier_de_sortie>
# Lecture seule sur les entrees ; rien n'est ecrit dans sylvigenese. Aucun telechargement.
args <- commandArgs(trailingOnly = TRUE)
zip_station <- args[1]; entrees <- args[2]; sortie <- args[3]
pkgload::load_all(".", quiet = TRUE)
tmp <- tempfile("station"); utils::unzip(zip_station, exdir = tmp)
dossier_station <- Sys.glob(file.path(tmp, "marsannay-sylvostation-*"))
stopifnot(length(dossier_station) == 1, file.exists(file.path(dossier_station, "gradients.tif")))
milieu <- terra::rast(file.path(dossier_station, "gradients.tif"))
chm <- terra::rast(file.path(entrees, "chm.tif"))
aoi <- sf::st_read(file.path(entrees, "aoi.gpkg"), "aoi", quiet = TRUE)
foret <- sf::st_read(file.path(entrees, "forest_mask.gpkg"), quiet = TRUE)
# Grille de sylvigenese (regle de grid_template() : emprise du masque de foret arrondie a 25 m).
grille <- grille_depuis_emprise(sf::st_bbox(foret), 25)
stopifnot(terra::ncol(grille) == 201, terra::nrow(grille) == 178)
t0 <- proc.time()[["elapsed"]]
r <- hauteur_potentielle_aoi(chm, grille, milieu, foret, aoi)
e <- ecrire_variables_hpot(r, grille, sortie)
t <- r$table
cat("duree (s) :", round(proc.time()[["elapsed"]] - t0), "\n")
cat("cellules de foret :", sum(t$en_foret), " sans h_pot :", nrow(e$sans_plafond), "\n")
cat("cellules de l'AOI :", sum(t$en_aoi), " sans h_pot :", sum(t$en_aoi & is.na(t$h_pot)), "\n")
cat("adultes d'apprentissage :", r$n_adultes, " RMSE CV (m) :", r$rmse_cv, " k :", unlist(r$modele$facteur), "\n")
print(summary(t$h_pot[t$en_foret]))
print(table(e$sans_plafond$motif))
saveRDS(r[c("n_adultes", "rmse_cv")], file.path(sortie, "bilan.rds"))

# Fiche de validation et archive.
fmt <- function(x, n = 1) format(round(x, n), decimal.mark = ",", nsmall = n)
foret_n <- sum(t$en_foret)
# Distance au bord du masque de foret et surface couverte.
bord <- sf::st_boundary(sf::st_union(foret))
pts <- sf::st_as_sf(t[, c("x", "y")], coords = c("x", "y"), crs = 2154)
dist_bord <- as.numeric(sf::st_distance(pts, bord))
sp <- t$en_foret & is.na(t$h_pot)
d_sans <- dist_bord[sp]
d_avec <- dist_bord[t$en_foret & !is.na(t$h_pot)]
ha_hpot <- sum(t$en_aoi & !is.na(t$h_pot)) * 25^2 / 1e4
fiche <- c(
  "# Fiche de validation : plafond de hauteur h_pot, Marsannay-la-Côte (INSEE 21390)",
  "",
  "**Statut : PROTOTYPE, NON VALIDÉ** (ADR 0009, méthode A). Aucun critère d'erreur n'est fixé pour la SER C20 : la RMSE est donnée, sans seuil à tenir. `h_pot` est un attribut, pas une mesure.",
  "",
  sprintf("- **RMSE** (validation croisée par blocs contigus, 5 plis) : %s m, sur les %d adultes fermés d'apprentissage ; `h_pot_sd` = k × RMSE = %s m (constant). Enveloppe haute k = %s (quantile 0,9 du rapport hauteur observée / prédite hors sac).",
          fmt(r$rmse_cv[1], 2), r$n_adultes, fmt(unique(t$h_pot_sd[!is.na(t$h_pot_sd)])[1], 2), fmt(unlist(r$modele$facteur)[1], 3)),
  "- **Ce sur quoi le modèle a appris** : la hauteur dominante (moyenne des 10 plus hautes cellules de 1 m de chaque cellule de 25 m, MHC LiDAR HD de sylvigenese `chm.tif`) des cellules de forêt (`forest_mask.gpkg`) au couvert ≥ 0,7 et à la hauteur ≥ 15 m (adultes fermés), en fonction du **milieu de la carte de station** de sylvostation (mission 195/201, méthode C) : trois gradients, `trophic`, `hydric`, `bioclim` (`gradients.tif`, 20 m), lus au centre de chaque cellule de 25 m sans interpolation. Forêt aléatoire ranger, un seul modèle (pas de famille d'essences).",
  "- **Circularité** : les adultes sont repérés par le seul LiDAR, sans âge ni indice de fertilité ; `h_pot` suit donc la hauteur déjà mesurée des peuplements adultes et sous-estime les stations où il n'y en a pas. Confrontation aux indices de fertilité IFN et aux courbes de station : non faite.",
  "- **Les gradients de la station sont eux-mêmes non validés** (accord de la clé 0,432 contre un seuil de 0,7 : non atteint, LISEZMOI de l'archive de station) : `h_pot` hérite de cette fragilité (l'indépendance des gradients et du MHC n'est pas vérifiée ici).",
  "",
  "## Couverture de l'emprise `aoi`",
  "",
  sprintf("- **Part de l'`aoi` couverte : %s %%** (%s ha de plafond sur 2 376,2 ha ; cellules de 25 m de la grille, aire de cellule 0,0625 ha). La grille s'arrête à x = %s m, à l'ouest de la bordure est de l'`aoi` (x ≤ 852 000 m), et la carte de station ne donne aucun milieu hors forêt.",
          fmt(100 * ha_hpot / 2376.2), fmt(ha_hpot), format(terra::xmax(grille), big.mark = " ")),
  sprintf("- **Part de la forêt couverte : %s %%** : %d cellules de forêt sur %d ont un `h_pot` ; %d n'en ont pas, laissées sans donnée, jamais comblées.",
          fmt(100 * (foret_n - nrow(e$sans_plafond)) / foret_n, 2), foret_n - nrow(e$sans_plafond), foret_n, nrow(e$sans_plafond)),
  sprintf("- Grille de 25 m, 201 × 178 cellules, **calculée** comme `grid_template()` de sylvigenese : emprise de `forest_mask.gpkg` arrondie au multiple de 25 m (coin nord-ouest x = %s, y = %s) ; %d cellules de forêt (centre dans le masque).",
          format(terra::xmin(grille), big.mark = " "), format(terra::ymax(grille), big.mark = " "), foret_n),
  sprintf("- **Où : en lisière.** Distance du centre de ces cellules au bord du masque de forêt : médiane %s m, maximum %s m (pour les cellules de forêt qui ont un plafond : médiane %s m). **Pourquoi** : le pixel de station de 20 m sous le centre de la cellule est masqué par la carte de station (elle ne couvre que 27 168 pixels de 20 m, 1 086,7 ha) ; motif au CSV `cellules_foret_sans_plafond.csv` (x, y, motif). Ces cellules restent vides : la façon de les traiter est une question posée à Pascal.",
          fmt(stats::median(d_sans)), fmt(max(d_sans)), fmt(stats::median(d_avec))),
  sprintf("- **Hors forêt avec plafond** : %d cellules hors du masque de forêt ont pourtant un `h_pot` (le pixel de station de 20 m y est renseigné, en bord de masque) ; %d cellules de l'`aoi` hors forêt n'en ont pas (aucun milieu, aucune valeur inventée). Un arbre isolé (haie, parc, jardin) hors du masque n'a donc en général pas de plafond.",
          sum(!t$en_foret & !is.na(t$h_pot)), sum(t$en_aoi & !t$en_foret & is.na(t$h_pot))),
  sprintf("- `hp_incertaine` (incertitude relative ≥ 0,2) : %s %% des cellules avec plafond.", fmt(100 * mean(t$hp_incertaine[!is.na(t$h_pot)]))),
  sprintf("- `h_pot` en forêt : de %s à %s m, médiane %s m.", fmt(min(t$h_pot, na.rm = TRUE)), fmt(max(t$h_pot, na.rm = TRUE)), fmt(stats::median(t$h_pot[t$en_foret], na.rm = TRUE))),
  "",
  "## Fichier `variables.tif`",
  "",
  "Bandes : `h_pot` (m), `h_pot_sd` (m), `hp_incertaine` (0/1). EPSG:2154, 25 m, 201 × 178, vide = -9999 (NA).",
  "Sources en lecture seule : `aoi.gpkg`, `forest_mask.gpkg`, `chm.tif` de sylvigenese ; `gradients.tif` de l'archive de station. Script : `inst/scripts/marsannay_hpot.R` (typopeuplement, mission 197). Aucun téléchargement."
)
writeLines(fiche, file.path(sortie, "fiche_validation.md"), useBytes = FALSE)
