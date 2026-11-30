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
#' @param milieu `TRUE` (défaut) : relief de la commune ([mnt_lidar_hd()], [calculer_relief()],
#'   [milieu_pixels()]) donné à la chaîne, qui renseigne la hauteur potentielle `h_pot` (attribut, prototype
#'   ADR 0009, non validé ; ne change pas le type). `FALSE` : `h_pot` vide, `hp_incertaine` partout.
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
                          lire_cellules = cellules_dalle_lidar, milieu = TRUE) {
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
            "Aucune validation : pas de placette.")
  v <- variables_structure_ifn(st, g, bdf, aoi = aoi, dalles = dalles, conf = conf, marge_seuil = marge_seuil,
                               part_lidar = part, declarations = decl)
  # Classe de diamètre indicative de l'arbre dominant : couche à part, ne change pas le type.
  cd <- classe_diametre_indicative(v, conf)
  attr(v, "declarations") <- c(attr(v, "declarations"), attr(cd, "declarations"))
  mil <- NULL
  if (isTRUE(milieu)) {
    mnt <- mnt_lidar_hd(dalles, file.path(donnees, "mnt"), telecharger = telecharger)
    rel <- calculer_relief(mnt, attr(v, "gabarit"))
    mil <- milieu_pixels(rel, v)
    attr(mil, "variables_milieu") <- conf$variables_milieu
    attr(mil, "source") <- paste0("relief seul (", paste(conf$variables_milieu, collapse = ", "),
                                  ") calcul\u00e9 sur le MNT du LiDAR HD de l'IGN (classe sol, 0,5 m agr\u00e9g\u00e9 \u00e0 4 m) ; ni climat ni sol")
    hp <- conf$hauteur_potentielle
    sans_type <- (v$hors_foret %in% TRUE) | (v$sans_lidar %in% TRUE) | (v$sans_structure %in% TRUE)
    n_adultes <- sum(!sans_type & v$couvert >= hp$couvert_min & v$h_dom >= hp$hauteur_min_m, na.rm = TRUE)
    attr(v, "declarations") <- c(attr(v, "declarations"), declarations_hauteur_potentielle(n_adultes, sum(!sans_type), hp))
  }
  res <- executer_chaine_fournie(v, conf, milieu = mil)
  # Contrôle de cohérence : « forêt ouverte » de la BD Forêt contre les types *-FO du LiDAR.
  ct <- controle_foret_ouverte(res$carte)
  res$fiche_validation$controle <- ct
  res$fiche_validation$declarations <- c(res$fiche_validation$declarations, sprintf(
    paste0("Contr\u00f4le de coh\u00e9rence (pas une validation) : le poste For\u00eat ouverte de la BD For\u00eat V2 croise les types ",
           "en for\u00eat ouverte du LiDAR sur %d pixels de for\u00eat typ\u00e9s, accord %s, \u00e0 comparer \u00e0 la base triviale %s (tout dans la classe majoritaire de la BD For\u00eat : l'accord n'est utile que s'il la d\u00e9passe)."),
    ct$n, fmt_pourcent(ct$accord), fmt_pourcent(ct$base_triviale)))
  livrables <- file.path(sortie, "livrables")
  ecrire_livrables(res, livrables, taille_pixel = 26.6)
  surf_classes <- ecrire_classe_diametre(cd, res, livrables)
  if (isTRUE(milieu)) ecrire_hauteur_potentielle(res, livrables)
  c <- res$carte
  cat_pixel <- ifelse(!is.na(c$type), c$type, ifelse(c$hors_foret, "hors_foret",
                ifelse(c$sans_lidar, "sans_lidar", ifelse(c$sans_structure, "sans_structure", "sans_type"))))
  tab <- effectifs_tries(cat_pixel)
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
                           titre_aoi = sprintf("%s (%s), type g\u00e9n\u00e9rique national (structure IFN)", aoi$nom, aoi$code_insee),
                           etiquette_types = NULL, configuration = configuration, ser = aoi$ser, calibre = FALSE)
  }
  list(aoi = aoi, resultat = res, livrables = livrables, rapport = html, surfaces = surfaces,
       surfaces_classes = surf_classes, classes_diametre = cd,
       temps = proc.time()[["elapsed"]] - t0)
}

# Phrases de la fiche pour la hauteur potentielle : prototype, circularité, critère, contrôle nemeton.
declarations_hauteur_potentielle <- function(n_adultes, n_foret, hp) {
  c(paste0("Hauteur potentielle : PROTOTYPE, NON VALID\u00c9E (ADR 0009, m\u00e9thode A) ; simple attribut du type g\u00e9n\u00e9rique (ADR 0008), ",
           "elle ne change pas le type ; la cl\u00e9 ne la cite pas."),
    sprintf(paste0("Adultes ferm\u00e9s d'apprentissage (couvert \u2265 %s, hauteur \u2265 %s m, pixels de for\u00eat) : %d sur %d pixels de for\u00eat. ",
                   "Risque de circularit\u00e9 (ADR 0009, point 3) : les adultes sont rep\u00e9r\u00e9s par le seul LiDAR, aucun crit\u00e8re ext\u00e9rieur (\u00e2ge, indice de fertilit\u00e9) ",
                   "n'est disponible ; la hauteur potentielle apprise sur eux suit la hauteur d\u00e9j\u00e0 mesur\u00e9e et sous-estime les stations o\u00f9 il n'y a pas d'adulte."),
            format(hp$couvert_min, decimal.mark = ","), format(hp$hauteur_min_m, decimal.mark = ","), n_adultes, n_foret),
    paste0("Crit\u00e8re d'erreur de l'ADR 0009 : crit\u00e8re non fix\u00e9 pour C20 ; la RMSE de la validation crois\u00e9e par blocs est donn\u00e9e, sans seuil ",
           "\u00e0 tenir ; la hauteur potentielle n'est donc pas livr\u00e9e comme telle."),
    paste0("Confrontation aux indices de fertilit\u00e9 de l'IFN (Bontemps et Bouriaud, ADR 0009, point 2) : non faite ; ",
           "aucun crit\u00e8re ext\u00e9rieur au LiDAR ne contr\u00f4le cette hauteur potentielle."),
    paste0("MNT du relief : LiDAR HD de l'IGN, MNT 0,5 m (classe sol), agr\u00e9g\u00e9 \u00e0 4 m ; service WMS-Raster https://data.geopf.fr/wms-r, couche ",
           "IGNF_LIDAR-HD_MNT_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93 (adresse url_mnt de l'index IGNF_LIDAR-HD_METADONNEE:metadata, WFS data.geopf.fr) ; ",
           "licence : Licence Ouverte 2.0 (Etalab) d'apr\u00e8s des pages tierces, non confirm\u00e9e sur la page officielle de l'IGN."),
    paste0("Contr\u00f4le par les courbes de station de nemeton (ecart_courbes_station) : non calcul\u00e9, faute d'\u00e2ge et d'essence par pixel ",
           "(et Pascal a r\u00e9pondu \u00ab non \u00bb \u00e0 nemeton en contr\u00f4le crois\u00e9, 2026-11-23)."))
}

#' Écrire la couche de hauteur potentielle (prototype)
#'
#' Écrit `hauteur_potentielle.tif` (couches `h_pot`, `h_pot_sd`, `rapport_h`, `hp_incertaine`, titre
#' « hauteur potentielle, prototype ADR 0009, non validée ») et `hauteur_potentielle.csv` (résumé :
#' RMSE de la validation croisée par blocs, quantiles de `h_pot`, part de pixels incertains).
#'
#' @param resultat `typo_resultat` d'une chaîne avec `milieu`.
#' @param dossier Dossier des livrables.
#' @return Le résumé, invisible.
#' @export
ecrire_hauteur_potentielle <- function(resultat, dossier) {
  c <- resultat$carte
  xy <- cbind(as.numeric(c$x), as.numeric(c$y))
  r <- raster_couches(xy, data.frame(h_pot = c$h_pot, h_pot_sd = c$h_pot_sd, rapport_h = c$rapport_h,
                                     hp_incertaine = as.numeric(c$hp_incertaine)), 26.6, "EPSG:2154", resultat$gabarit)
  terra::metags(r) <- c(TITRE = "hauteur potentielle, prototype ADR 0009, non valid\u00e9e",
                        STATUT = "prototype, non valid\u00e9 ; attribut, ne change pas le type")
  terra::writeRaster(r, file.path(dossier, "hauteur_potentielle.tif"), overwrite = TRUE)
  foret <- !is.na(c$h_dom) & !(c$hors_foret %in% TRUE) & !(c$sans_lidar %in% TRUE) & !(c$sans_structure %in% TRUE)
  q <- stats::quantile(c$h_pot[foret], c(0, 0.05, 0.25, 0.5, 0.75, 0.95, 1), na.rm = TRUE)
  rm <- unlist(resultat$rmse_hauteur_potentielle)
  res <- data.frame(mesure = c("rmse_cv_m", paste0("h_pot_q", c(0, 5, 25, 50, 75, 95, 100)), "part_h_pot_vide", "part_hp_incertaine", "pixels_foret"),
                    valeur = c(if (length(rm)) mean(rm) else NA_real_, unname(q), mean(is.na(c$h_pot[foret])),
                               mean(c$hp_incertaine[foret] %in% TRUE), sum(foret)))
  ecrire_csv_utf8(res, file.path(dossier, "hauteur_potentielle.csv"))
  invisible(res)
}
