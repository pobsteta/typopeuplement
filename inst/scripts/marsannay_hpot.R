# Plafond de hauteur h_pot de Marsannay-la-Cote sur l'emprise `aoi` (couverture reelle dite dans la fiche) de sylvigenese (mission 197).
# Usage : Rscript inst/scripts/marsannay_hpot.R <archive_station.zip> <dossier_sylvigenese_inputs> <dossier_de_sortie> [pas_m = 20]
# Pas 20 (mission 209) : grille lue sur gradients.tif de la station. Pas 25 (mission 197) : grille de grid_template().
# Lecture seule sur les entrees ; rien n'est ecrit dans sylvigenese. Aucun telechargement.
args <- commandArgs(trailingOnly = TRUE)
zip_station <- args[1]; entrees <- args[2]; sortie <- args[3]
pas <- if (length(args) >= 4) as.numeric(args[4]) else 20
dir.create(sortie, recursive = TRUE, showWarnings = FALSE)
pkgload::load_all(".", quiet = TRUE)
tmp <- tempfile("station"); utils::unzip(zip_station, exdir = tmp)
dossier_station <- Sys.glob(file.path(tmp, "marsannay-sylvostation-*"))
stopifnot(length(dossier_station) == 1, file.exists(file.path(dossier_station, "gradients.tif")))
milieu <- terra::rast(file.path(dossier_station, "gradients.tif"))
chm <- terra::rast(file.path(entrees, "chm.tif"))
aoi <- sf::st_read(file.path(entrees, "aoi.gpkg"), "aoi", quiet = TRUE)
foret <- sf::st_read(file.path(entrees, "forest_mask.gpkg"), quiet = TRUE)
# Pas 25 : regle de grid_template() (emprise du masque arrondie a 25 m). Pas 20 : grille de la station.
if (pas == 25) {
  grille <- grille_depuis_emprise(sf::st_bbox(foret), 25)
  stopifnot(terra::ncol(grille) == 201, terra::nrow(grille) == 178)
} else {
  grille <- grille_depuis_station(milieu)
  stopifnot(terra::res(grille)[1] == pas)
}
t0 <- proc.time()[["elapsed"]]
r <- hauteur_potentielle_aoi(chm, grille, milieu, foret, aoi)
e <- ecrire_variables_hpot(r, grille, sortie)

t <- r$table
cat("duree (s) :", round(proc.time()[["elapsed"]] - t0), "\n")
cat("cellules de foret :", sum(t$en_foret), " sans h_pot :", nrow(e$sans_plafond), "\n")
# Cellules de foret de la station : celles qui ont un type dans types.tif (a defaut, le masque de foret).
f_types <- file.path(dossier_station, "types.tif")
if (file.exists(f_types)) {
  ty <- terra::rast(f_types)[[1]]
  vt <- terra::extract(ty, cbind(t$x, t$y), method = "simple")[[1]]
  t$a_type <- !is.na(vt)
  base_foret <- "type dans `types.tif` de la station"
} else {
  t$a_type <- t$en_foret
  base_foret <- "masque de forêt (types.tif absent)"
}
sans_type <- t[t$a_type & is.na(t$h_pot), c("x", "y", "motif"), drop = FALSE]
utils::write.csv(sans_type, file.path(sortie, "cellules_foret_sans_plafond.csv"), row.names = FALSE)
cat("cellules avec type (station) :", sum(t$a_type), " sans h_pot :", nrow(sans_type), "\n")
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
ha_hpot <- sum(t$en_aoi & !is.na(t$h_pot)) * pas^2 / 1e4
aire_ha <- pas^2 / 1e4
fiche <- c(
  sprintf("# Fiche de validation : plafond de hauteur h_pot, Marsannay-la-Côte (INSEE 21390), grille de %d m", pas),
  "",
  "**Statut : PROTOTYPE, NON VALIDÉ** (ADR 0009, méthode A). Aucun critère d'erreur n'est fixé pour la SER C20 : la RMSE est donnée, sans seuil à tenir. `h_pot` est un attribut, pas une mesure.",
  "",
  sprintf("- **RMSE** (validation croisée par blocs contigus, 5 plis) : %s m, sur les %d adultes fermés d'apprentissage ; `h_pot_sd` = k × RMSE = %s m (constant). Enveloppe haute k = %s (quantile 0,9 du rapport hauteur observée / prédite hors sac).",
          fmt(r$rmse_cv[1], 2), r$n_adultes, fmt(unique(t$h_pot_sd[!is.na(t$h_pot_sd)])[1], 2), fmt(unlist(r$modele$facteur)[1], 3)),
  "- **Comparaison avec la grille de 25 m (mission 197, archive du 2026-12-08)** : RMSE 3,24 m sur 6 538 adultes, k = 1,154. Le modèle est le même ; seule la cellule change (la hauteur dominante et le couvert se calculent sur 400 m² au lieu de 625 m²), donc aussi l'effectif et les adultes retenus.",
  sprintf("- **Ce sur quoi le modèle a appris** : la hauteur dominante (moyenne des 10 plus hautes cellules de 1 m de chaque cellule de %d m, MHC LiDAR HD de sylvigenese `chm.tif`) des cellules de forêt (`forest_mask.gpkg`) au couvert ≥ 0,7 et à la hauteur ≥ 15 m (adultes fermés), en fonction du **milieu de la carte de station** de sylvostation (mission 195/201, méthode C) : trois gradients, `trophic`, `hydric`, `bioclim` (`gradients.tif`, 20 m). Forêt aléatoire ranger, un seul modèle (pas de famille d'essences).", pas),
  "- **Circularité** : les adultes sont repérés par le seul LiDAR, sans âge ni indice de fertilité ; `h_pot` suit donc la hauteur déjà mesurée des peuplements adultes et sous-estime les stations où il n'y en a pas. Confrontation aux indices de fertilité IFN et aux courbes de station : non faite.",
  "- **Les gradients de la station sont eux-mêmes non validés** (accord de la clé 0,432 contre un seuil de 0,7 : non atteint, LISEZMOI de l'archive de station) : `h_pot` hérite de cette fragilité.",
  "",
  "## Grille",
  "",
  sprintf("- %d × %d cellules de %d m, EPSG:2154, **lue** sur `gradients.tif` de l'archive de station (origine sur des multiples de 20 m, ADR 0007 de sylvostation), jamais écrite en dur : coin nord-ouest x = %s, y = %s. Le milieu est lu au centre de la cellule, sans interpolation.",
          terra::ncol(grille), terra::nrow(grille), pas, format(terra::xmin(grille), big.mark = " "), format(terra::ymax(grille), big.mark = " ")),
  "",
  "## Couverture",
  "",
  sprintf("- **Cellules de forêt de la station** (%s) : %d ; **%d n'ont pas de `h_pot`**, laissées vides, jamais comblées.",
          base_foret, sum(t$a_type), nrow(sans_type)),
  if (nrow(sans_type) > 0) sprintf("- Motifs des cellules sans plafond : %s.", paste(sprintf("%s (%d)", names(table(sans_type$motif)), as.integer(table(sans_type$motif))), collapse = " ; ")) else "- Aucune cellule de forêt de la station sans plafond : sur la grille de la station, il n'y a plus de décalage de lisière (25 m : 180 cellules de forêt sans plafond sur 17 346).",
  sprintf("- Avec le masque de forêt de sylvigenese (`forest_mask.gpkg`, centre de cellule dans le masque) : %d cellules, dont %d sans `h_pot` (distance médiane de ces cellules au bord du masque : %s m, maximum %s m).",
          foret_n, nrow(e$sans_plafond), fmt(stats::median(d_sans)), fmt(max(d_sans))),
  sprintf("- **Part de l'`aoi` couverte : %s %%** (%s ha de plafond sur 2 376,2 ha). La carte de station ne donne aucun milieu hors de son masque : une cellule sans milieu reste vide, aucune valeur inventée.",
          fmt(100 * ha_hpot / 2376.2), fmt(ha_hpot)),
  sprintf("- **Hors masque de forêt avec plafond** : %d cellules ; cellules de l'`aoi` hors forêt sans plafond : %d.",
          sum(!t$en_foret & !is.na(t$h_pot)), sum(t$en_aoi & !t$en_foret & is.na(t$h_pot))),
  sprintf("- `hp_incertaine` (incertitude relative ≥ 0,2) : %s %% des cellules avec plafond.", fmt(100 * mean(t$hp_incertaine[!is.na(t$h_pot)]))),
  sprintf("- `h_pot` en forêt : de %s à %s m, médiane %s m.", fmt(min(t$h_pot, na.rm = TRUE)), fmt(max(t$h_pot, na.rm = TRUE)), fmt(stats::median(t$h_pot[t$en_foret], na.rm = TRUE))),
  "",
  "## Fichier `variables.tif`",
  "",
  sprintf("Bandes : `h_pot` (m), `h_pot_sd` (m), `hp_incertaine` (0/1). EPSG:2154, %d m, %d × %d, vide = -9999 (NA).", pas, terra::ncol(grille), terra::nrow(grille)),
  "`cellules_foret_sans_plafond.csv` : cellules de forêt de la station sans plafond (x, y, motif).",
  "Sources en lecture seule : `aoi.gpkg`, `forest_mask.gpkg`, `chm.tif` de sylvigenese ; `gradients.tif` et `types.tif` de l'archive de station. Script : `inst/scripts/marsannay_hpot.R` (typopeuplement, mission 209). Aucun téléchargement."
)
fiche <- unlist(fiche)
writeLines(fiche, file.path(sortie, "fiche_validation.md"), useBytes = FALSE)
