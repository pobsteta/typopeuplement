#' Livrer le plafond h_pot d'une zone sur la grille de sa carte de station
#'
#' Meme modele que [hauteur_potentielle_aoi()] (mission 209) : la grille est lue sur
#' `station_gradients.tif`, jamais ecrite en dur. Les entrees (dossier `inputs` de sylvigenese)
#' sont lues seulement ; tout s'ecrit dans `sortie` : `variables.tif`, `fiche_validation.md`,
#' `cellules_foret_sans_plafond.csv`, `bilan.rds`.
#'
#' La foret est celle du masque `forest_mask.gpkg` (centre de cellule dans le masque), qui est
#' celui que sylvigenese utilise. Les cellules du masque sans `h_pot` (milieu absent de la carte
#' de station) sont listees (x, y du centre, ligne, colonne, motif) et jamais comblees.
#'
#' @param entrees Dossier des entrees : `chm.tif`, `aoi.gpkg`, `forest_mask.gpkg`,
#'   `station_gradients.tif`, `station_type.tif` (facultatif), `ser.gpkg` (facultatif).
#' @param sortie Dossier de sortie (cree).
#' @param zone Nom de la zone, pour la fiche.
#' @param provenance Texte de provenance de la carte de station, pour la fiche.
#' @param ... Passe a [hauteur_potentielle_aoi()].
#' @return Liste : `table`, `sans_plafond` (data.frame du CSV), `chiffres` (decomptes), `fiche`.
#' @export
livrer_hpot_station <- function(entrees, sortie, zone = "la zone", provenance = "non renseignee", ...) {
  f_grad <- file.path(entrees, "station_gradients.tif")
  stopifnot(file.exists(f_grad))
  dir.create(sortie, recursive = TRUE, showWarnings = FALSE)
  milieu <- terra::rast(f_grad)
  chm <- terra::rast(file.path(entrees, "chm.tif"))
  aoi <- sf::st_read(file.path(entrees, "aoi.gpkg"), "aoi", quiet = TRUE)
  foret <- sf::st_read(file.path(entrees, "forest_mask.gpkg"), quiet = TRUE)
  grille <- grille_depuis_station(milieu)
  pas <- terra::res(grille)[1]
  ser <- NULL
  if (file.exists(file.path(entrees, "ser.gpkg"))) {
    s <- sf::st_drop_geometry(sf::st_read(file.path(entrees, "ser.gpkg"), quiet = TRUE))
    ser <- paste(sprintf("%s %s", s$ser_code, s$ser_name), collapse = " ; ")
  }
  r <- hauteur_potentielle_aoi(chm, grille, milieu, foret, aoi, ...)
  e <- ecrire_variables_hpot(r, grille, sortie)
  t <- r$table
  nc <- terra::ncol(grille)
  idx <- seq_len(nrow(t))
  t$ligne <- (idx - 1L) %/% nc + 1L
  t$colonne <- (idx - 1L) %% nc + 1L
  a_type <- NA_integer_
  f_types <- file.path(entrees, "station_type.tif")
  if (file.exists(f_types)) {
    vt <- terra::extract(terra::rast(f_types)[[1]], cbind(t$x, t$y), method = "simple")[[1]]
    a_type <- sum(!is.na(vt))
  }
  sp <- t$en_foret & is.na(t$h_pot)
  sans <- t[sp, c("x", "y", "ligne", "colonne", "motif"), drop = FALSE]
  sans$motif <- ifelse(sans$motif == "milieu absent de la carte de station", "hors carte de station", sans$motif)
  utils::write.csv(sans, file.path(sortie, "cellules_foret_sans_plafond.csv"), row.names = FALSE)
  saveRDS(r[c("n_adultes", "rmse_cv")], file.path(sortie, "bilan.rds"))

  aire_ha <- pas^2 / 1e4
  bord <- sf::st_boundary(sf::st_union(sf::st_transform(foret, 2154)))
  pts <- sf::st_as_sf(t[sp, c("x", "y")], coords = c("x", "y"), crs = 2154)
  d_sans <- if (nrow(sans)) as.numeric(sf::st_distance(pts, bord)) else NA_real_
  ch <- list(
    foret_masque = sum(t$en_foret), foret_sans_plafond = nrow(sans),
    hpot_hors_masque = sum(!t$en_foret & !is.na(t$h_pot)),
    cellules_station = a_type,
    aoi_cellules = sum(t$en_aoi), aoi_sans_plafond = sum(t$en_aoi & is.na(t$h_pot)),
    ha_aoi_avec_plafond = sum(t$en_aoi & !is.na(t$h_pot)) * aire_ha, ha_aoi = sum(t$en_aoi) * aire_ha)
  fmt <- function(x, n = 1) format(round(x, n), decimal.mark = ",", nsmall = n)
  fiche <- unlist(c(
    sprintf("# Fiche de validation : plafond de hauteur h_pot, %s, grille de %d m", zone, pas),
    "",
    sprintf("**Statut : PROTOTYPE, NON VALIDÉ** (ADR 0009, méthode A). Aucun critère d'erreur n'est fixé%s : la RMSE est donnée, sans seuil à tenir. `h_pot` est un attribut, pas une mesure.",
            if (!is.null(ser)) sprintf(" pour les SER de la zone (%s)", ser) else ""),
    "",
    sprintf("- **RMSE** (validation croisée par blocs contigus, 5 plis) : %s m, sur les %d adultes fermés d'apprentissage ; `h_pot_sd` = k × RMSE = %s m (constant). Enveloppe haute k = %s.",
            fmt(r$rmse_cv[1], 2), r$n_adultes, fmt(unique(t$h_pot_sd[!is.na(t$h_pot_sd)])[1], 2), fmt(unlist(r$modele$facteur)[1], 3)),
    sprintf("- **Ce sur quoi le modèle a appris** : la hauteur dominante (10 plus hautes cellules de 1 m de chaque cellule de %d m, MHC `chm.tif`) des cellules du masque de forêt au couvert ≥ 0,7 et à la hauteur ≥ 15 m, en fonction des trois gradients de la carte de station (`trophic`, `hydric`, `bioclim`). Forêt aléatoire ranger, un seul modèle. Modèle de la mission 209 (Marsannay), seule l'emprise change.", pas),
    "- **Circularité** : les adultes sont repérés par le seul LiDAR, sans âge ni indice de fertilité ; `h_pot` suit donc la hauteur déjà mesurée des peuplements adultes. Confrontation aux indices de fertilité IFN : non faite.",
    sprintf("- **Provenance de la carte de station** : %s", provenance),
    "",
    "## Grille",
    "",
    sprintf("- %d × %d cellules de %d m, EPSG:2154, **lue** sur `station_gradients.tif` (origine sur des multiples de 20 m, ADR 0007 de sylvostation) : coin nord-ouest x = %s, y = %s. Le milieu est lu au centre de la cellule, sans interpolation.",
            nc, terra::nrow(grille), pas, format(terra::xmin(grille), big.mark = " "), format(terra::ymax(grille), big.mark = " ")),
    "",
    "## Couverture, mesurée avec le masque de forêt de sylvigenese (`forest_mask.gpkg`, centre de cellule dans le masque)",
    "",
    sprintf("- **Cellules du masque de forêt** : %d ; **%d n'ont pas de `h_pot`** (motif « hors carte de station » : aucun milieu dans `station_gradients.tif`), laissées vides, jamais comblées. Distance médiane de ces cellules au bord du masque : %s m, maximum %s m. Liste : `cellules_foret_sans_plafond.csv`.",
            ch$foret_masque, ch$foret_sans_plafond, fmt(stats::median(d_sans)), fmt(max(d_sans))),
    sprintf("- **Cellules avec un `h_pot` hors du masque** : %d.", ch$hpot_hors_masque),
    if (!is.na(a_type)) sprintf("- Cellules typées dans `station_type.tif` (autre définition de la forêt, celle de la mission 209) : %d. Le choix de la définition de la forêt n'est pas tranché ici.", a_type),
    sprintf("- **Part de l'`aoi` couverte** : %s %% (%s ha de plafond sur %s ha de cellules de l'aoi).",
            fmt(100 * ch$ha_aoi_avec_plafond / ch$ha_aoi), fmt(ch$ha_aoi_avec_plafond), fmt(ch$ha_aoi)),
    sprintf("- `hp_incertaine` (incertitude relative ≥ 0,2) : %s %% des cellules avec plafond.", fmt(100 * mean(t$hp_incertaine[!is.na(t$h_pot)]))),
    sprintf("- `h_pot` : de %s à %s m, médiane %s m (cellules du masque).", fmt(min(t$h_pot, na.rm = TRUE)), fmt(max(t$h_pot, na.rm = TRUE)), fmt(stats::median(t$h_pot[t$en_foret], na.rm = TRUE))),
    "",
    "## Fichiers",
    "",
    sprintf("`variables.tif` : bandes `h_pot` (m), `h_pot_sd` (m), `hp_incertaine` (0/1), EPSG:2154, %d m, %d × %d, vide = -9999.", pas, nc, terra::nrow(grille)),
    "`cellules_foret_sans_plafond.csv` : cellules du masque sans plafond (x, y du centre, ligne, colonne, motif).",
    "Sources en lecture seule (sylvigenese) : `aoi.gpkg`, `forest_mask.gpkg`, `chm.tif`, `station_gradients.tif`, `station_type.tif`, `ser.gpkg`. Script : `inst/scripts/couchey_hpot.R` (typopeuplement, mission 212). Aucun téléchargement."
  ))
  writeLines(fiche, file.path(sortie, "fiche_validation.md"), useBytes = FALSE)
  list(table = t, sans_plafond = sans, chiffres = ch, fiche = fiche, resultat = r, e = e)
}
