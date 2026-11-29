# Carte d'une commune de bout en bout (mission 019) : contour, SER, dalles LiDAR HD, structure
# IFN, BD Forêt V2, clé générique nationale, livrables, rapport.

# Part de chaque pixel de la grille qui tombe dans l'emprise des dalles (0 à 1), nommée par
# numéro de pixel.
part_lidar_pixels <- function(gabarit, dalles) {
  g <- grille_strates(gabarit)
  r <- terra::rast(xmin = g$xmin, xmax = g$xmin + g$ncol * g$res[1], ymin = g$ymax - g$nrow * g$res[2],
                   ymax = g$ymax, resolution = g$res, crs = "EPSG:2154")
  zone <- terra::vect(sf::st_union(sf::st_transform(sf::st_geometry(dalles), 2154)))
  f <- terra::rasterize(zone, r, cover = TRUE, background = 0)
  stats::setNames(as.numeric(terra::values(f)), seq_len(terra::ncell(r)))
}

#' Carte du type de peuplement d'une commune, de bout en bout
#'
#' Refait la carte d'une commune depuis son code INSEE : contour Admin Express ([aoi_commune()]),
#' SER déduite, dalles LiDAR HD ([dalles_lidar_hd()]), nuage de points lu par lidR
#' ([cellules_dalle_lidar()]), structure IFN par pixel ([structure_ifn_pixels()]), BD Forêt V2
#' ([lire_bdforet()]), clé générique nationale (`generique-ifn.json`, **non calibrée**),
#' livrables ([ecrire_livrables()]) et rapport Quarto. Les téléchargements vont dans
#' `<sortie>/donnees` (hors dépôt, plusieurs Go) ; les cellules de chaque dalle y sont gardées,
#' une reprise ne les recalcule pas.
#'
#' @param code_insee Code INSEE de la commune (chaîne de cinq caractères).
#' @param sortie Dossier de sortie : `livrables/`, `rapport/`, `donnees/`.
#' @param tampon_m Tampon autour de la commune, en m. **Provisoire** : 0.
#' @param configuration Fichier de la clé ; par défaut celui du paquet.
#' @param rapport `TRUE` : rend le rapport Quarto (il faut quarto).
#' @param max_dalles `NULL` ou nombre de dalles gardées, pour un essai (les autres pixels
#'   sont alors `sans_lidar`).
#' @param lire Voir [contour_commune()].
#' @return Liste : `aoi`, `resultat`, `livrables`, `rapport` (chemin ou `NULL`), `surfaces`
#'   (data.frame : `categorie`, `ha`, `pixels`), `temps` (secondes).
#' @export
carte_commune <- function(code_insee, sortie, tampon_m = 0, configuration = NULL, rapport = TRUE,
                          max_dalles = NULL, lire = lire_wfs_sf) {
  t0 <- proc.time()[["elapsed"]]
  if (is.null(configuration)) {
    configuration <- system.file("extdata", "config", "generique-ifn.json", package = "typopeuplement")
  }
  donnees <- file.path(sortie, "donnees"); dir.create(file.path(donnees, "cellules"), recursive = TRUE, showWarnings = FALSE)
  aoi <- aoi_commune(code_insee, tampon_m, lire)
  g <- grille_aoi(aoi)
  dalles <- dalles_lidar_hd(aoi, lire)
  if (!is.null(max_dalles)) dalles <- dalles[seq_len(min(max_dalles, nrow(dalles))), , drop = FALSE]
  cellules <- list()
  for (k in seq_len(nrow(dalles))) {
    d1 <- dalles[k, , drop = FALSE]
    nom <- sub("_PTS_.*", "", basename(sub("\\?.*", "", d1$url_npl)))
    rds <- file.path(donnees, "cellules", paste0(nom, ".rds"))
    if (!file.exists(rds)) {
      mnt <- telecharger_mnh_lidar_hd(d1, file.path(donnees, "mnt"), champ = "url_mnt")
      npl <- telecharger_mnh_lidar_hd(d1, file.path(donnees, "npl"), champ = "url_npl")
      saveRDS(cellules_dalle_lidar(npl, mnt), rds)
      unlink(npl)  # le nuage pèse 100 à 300 Mo : seules les cellules sont gardées
    }
    cellules[[k]] <- readRDS(rds)
  }
  cel <- do.call(rbind, cellules)
  part <- part_lidar_pixels(g, dalles)
  st <- structure_ifn_pixels(cel, g, part_lidar = part)
  bdf <- lire_bdforet(aoi, lire)
  conf <- lire_configuration(configuration, aoi$ser)
  decl <- c(sprintf("AOI : commune de %s (INSEE %s), contour Admin Express de l'IGN, tampon de %s m ; %d dalles LiDAR HD.",
                    aoi$nom, aoi$code_insee, format(tampon_m), nrow(dalles)),
            phrase_parts_ser(aoi),
            sprintf("Sources : %s ; %s.", aoi$source_contour, aoi$source_ser),
            "Aucune validation : pas de placette ; contrôle de cohérence seulement.")
  v <- variables_structure_ifn(st, g, bdf, aoi = aoi, dalles = dalles, conf = conf, declarations = decl)
  res <- executer_chaine_fournie(v, conf)
  livrables <- file.path(sortie, "livrables")
  ecrire_livrables(res, livrables, taille_pixel = 26.6)
  c <- res$carte
  cat_pixel <- ifelse(!is.na(c$type), c$type, ifelse(c$hors_foret, "hors_foret",
                ifelse(c$sans_lidar, "sans_lidar", ifelse(c$sans_structure, "sans_structure", "sans_type"))))
  tab <- table(cat_pixel)
  surfaces <- data.frame(categorie = names(tab), pixels = as.integer(tab),
                         ha = as.numeric(tab) * 26.6^2 / 1e4, stringsAsFactors = FALSE)
  ecrire_csv_utf8(surfaces, file.path(livrables, "surface_par_type.csv"))
  html <- NULL
  if (isTRUE(rapport)) {
    html <- rendre_rapport(livrables, sortie = file.path(sortie, "rapport"),
                           titre_aoi = sprintf("%s (%s), type générique national (structure IFN)", aoi$nom, aoi$code_insee),
                           etiquette_types = NULL, configuration = configuration, ser = aoi$ser, calibre = FALSE)
  }
  list(aoi = aoi, resultat = res, livrables = livrables, rapport = html, surfaces = surfaces,
       temps = proc.time()[["elapsed"]] - t0)
}
