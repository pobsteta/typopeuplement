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
#' @param bas_m,classes_lidar Début de la strate basse et classes de points gardées
#'   ([cellules_dalle_lidar()]) ; ils indexent le cache des cellules.
#' @param marge_seuil Marge de `pres_du_seuil` ([variables_structure_ifn()]).
#' @param telecharger,lire_cellules Fonctions injectables (essais sans réseau ni nuage) :
#'   `function(dalle, dossier, champ)` rend le chemin du fichier ; `function(npl, mnt, bas_m,
#'   classes)` rend les cellules.
#' @return Liste : `aoi`, `resultat`, `livrables`, `rapport` (chemin ou `NULL`), `surfaces`
#'   (data.frame : `categorie`, `libelle`, `pixels`, `ha`), `surfaces_classes` et `classes_diametre`
#'   (classe de diamètre indicative, [classe_diametre_indicative()]), `temps` (secondes).
#' @export
carte_commune <- function(code_insee, sortie, tampon_m = 0, configuration = NULL, rapport = TRUE,
                          max_dalles = NULL, lire = lire_wfs_sf, bas_m = 2,
                          classes_lidar = c(2L, 3L, 4L, 5L), marge_seuil = 0.02,
                          telecharger = function(d, dossier, champ) telecharger_mnh_lidar_hd(d, dossier, champ = champ),
                          lire_cellules = cellules_dalle_lidar) {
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
    # Le cache est indexé par la dalle, les classes gardées et le début de la strate basse :
    # un autre réglage ne relit pas des cellules calculées avec celui-ci.
    rds <- file.path(donnees, "cellules", sprintf("%s_c%s_b%s.rds", nom,
                                                  paste(classes_lidar, collapse = ""), format(bas_m)))
    if (!file.exists(rds)) {
      mnt <- telecharger(d1, file.path(donnees, "mnt"), "url_mnt")
      npl <- telecharger(d1, file.path(donnees, "npl"), "url_npl")
      saveRDS(lire_cellules(npl, mnt, bas_m = bas_m, classes = classes_lidar), rds)
      unlink(npl)  # le nuage pèse 100 à 300 Mo : seules les cellules sont gardées
    }
    cellules[[k]] <- readRDS(rds)
  }
  cel <- do.call(rbind, cellules)
  part <- part_lidar_pixels(g, dalles)
  st <- structure_ifn_pixels(cel, g, bas_m = bas_m, part_lidar = part)
  bdf <- lire_bdforet(aoi, lire)
  conf <- lire_configuration(configuration, aoi$ser)
  decl <- c(sprintf("AOI : commune de %s (INSEE %s), contour Admin Express de l'IGN, tampon de %s m ; %d dalles LiDAR HD.",
                    aoi$nom, aoi$code_insee, format(tampon_m), nrow(dalles)),
            phrase_parts_ser(aoi),
            sprintf("Sources : %s ; %s.", aoi$source_contour, aoi$source_ser),
            "Aucune validation : pas de placette ; contrôle de cohérence seulement.")
  v <- variables_structure_ifn(st, g, bdf, aoi = aoi, dalles = dalles, conf = conf, marge_seuil = marge_seuil,
                               part_lidar = part, declarations = decl)
  # Classe de diamètre indicative de l'arbre dominant : couche à part, ne change pas le type.
  cd <- classe_diametre_indicative(v, conf)
  attr(v, "declarations") <- c(attr(v, "declarations"), attr(cd, "declarations"))
  res <- executer_chaine_fournie(v, conf)
  # Contrôle de cohérence : « forêt ouverte » de la BD Forêt contre les types *-FO du LiDAR.
  ct <- controle_foret_ouverte(res$carte)
  res$fiche_validation$controle <- ct
  res$fiche_validation$declarations <- c(res$fiche_validation$declarations, sprintf(
    paste0("Contr\u00f4le de coh\u00e9rence (pas une validation) : le poste For\u00eat ouverte de la BD For\u00eat V2 croise les types ",
           "en for\u00eat ouverte du LiDAR sur %d pixels de for\u00eat typ\u00e9s, accord %s."),
    ct$n, fmt_pourcent(ct$accord)))
  livrables <- file.path(sortie, "livrables")
  ecrire_livrables(res, livrables, taille_pixel = 26.6)
  surf_classes <- ecrire_classe_diametre(cd, res, livrables)
  c <- res$carte
  cat_pixel <- ifelse(!is.na(c$type), c$type, ifelse(c$hors_foret, "hors_foret",
                ifelse(c$sans_lidar, "sans_lidar", ifelse(c$sans_structure, "sans_structure", "sans_type"))))
  tab <- table(cat_pixel)
  corr <- correspondance_types(res$cle)
  libelles <- c(stats::setNames(corr$libelle, corr$code),
                hors_foret = "Hors for\u00eat (BD For\u00eat V2)", sans_lidar = "Sans LiDAR",
                sans_structure = "Sans structure (couvert < 10 %)", sans_type = "Sans type")
  surfaces <- data.frame(categorie = names(tab), libelle = unname(libelles[names(tab)]),
                         pixels = as.integer(tab), ha = as.numeric(tab) * 26.6^2 / 1e4,
                         stringsAsFactors = FALSE)
  ecrire_csv_utf8(surfaces, file.path(livrables, "surface_par_type.csv"))
  html <- NULL
  if (isTRUE(rapport)) {
    html <- rendre_rapport(livrables, sortie = file.path(sortie, "rapport"),
                           titre_aoi = sprintf("%s (%s), type générique national (structure IFN)", aoi$nom, aoi$code_insee),
                           etiquette_types = NULL, configuration = configuration, ser = aoi$ser, calibre = FALSE)
  }
  list(aoi = aoi, resultat = res, livrables = livrables, rapport = html, surfaces = surfaces,
       surfaces_classes = surf_classes, classes_diametre = cd,
       temps = proc.time()[["elapsed"]] - t0)
}
