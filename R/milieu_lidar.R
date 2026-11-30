# Milieu de la hauteur potentielle sur une commune, depuis le MNT du LiDAR HD (mission 019).

#' MNT du LiDAR HD d'une liste de dalles
#'
#' Rassemble les modèles numériques de terrain de l'IGN (0,5 m, issus de la classe sol du LiDAR HD,
#' `url_mnt` de [dalles_lidar_hd()]) en un seul raster, agrégé à `facteur` fois 0,5 m (moyenne) pour
#' rester léger. Les valeurs hors service (-99 999 ou moins) sont vides. Les dalles déjà
#' téléchargées (cache de [carte_commune()]) ne sont pas retéléchargées.
#'
#' @param dalles `sf` de [dalles_lidar_hd()].
#' @param dossier Dossier de téléchargement (hors du dépôt).
#' @param facteur Facteur d'agrégation. **Provisoire** : 8 (pas de 4 m ; [calculer_relief()] ramène
#'   ensuite le MNT sur la grille de 26,6 m).
#' @param telecharger `function(dalle, dossier, champ)` rendant le chemin du fichier.
#' @return `SpatRaster` d'une couche `altitude`, en Lambert-93.
#' @export
mnt_lidar_hd <- function(dalles, dossier, facteur = 8L,
                         telecharger = function(d, dossier, champ) telecharger_mnh_lidar_hd(d, dossier, champ = champ)) {
  morceaux <- lapply(seq_len(nrow(dalles)), function(k) {
    f <- telecharger(dalles[k, , drop = FALSE], dossier, "url_mnt")
    r <- terra::rast(f)
    # L'emprise de la requête est dans l'adresse (BBOX=xmin,ymin,xmax,ymax) : on la reprend par sûreté.
    bb <- regmatches(dalles$url_mnt[k], regexpr("BBOX=[-0-9.,]+", dalles$url_mnt[k]))
    if (length(bb) == 1) {
      v <- as.numeric(strsplit(sub("BBOX=", "", bb), ",")[[1]])
      terra::ext(r) <- terra::ext(v[1], v[3], v[2], v[4])
    }
    terra::crs(r) <- "EPSG:2154"
    r <- terra::classify(r[[1]], cbind(-Inf, -99998, NA))
    terra::aggregate(r, fact = facteur, fun = "mean", na.rm = TRUE)
  })
  mnt <- if (length(morceaux) == 1) morceaux[[1]] else do.call(terra::merge, morceaux)
  names(mnt) <- "altitude"
  mnt
}
