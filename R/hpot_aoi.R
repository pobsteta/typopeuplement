# Plafond de hauteur h_pot sur toute l'emprise d'une AOI donnee par sylvigenese (mission 197) :
# structure tiree du MHC (CHM) de la zone, milieu tire de la carte de station de sylvostation.

#' Grille de l'AOI : coin haut-gauche, pas, nombre de colonnes et de lignes
#'
#' @param xmin,ymax Coin haut-gauche (m, Lambert-93).
#' @param res Pas (m).
#' @param ncol,nrow Dimensions.
#' @return `SpatRaster` vide, EPSG:2154.
#' @keywords internal
grille_hpot <- function(xmin, ymax, res = 25, ncol, nrow) {
  terra::rast(xmin = xmin, xmax = xmin + ncol * res, ymin = ymax - nrow * res, ymax = ymax,
              resolution = res, crs = "EPSG:2154")
}

#' Grille alignee sur la regle de sylvigenese (`grid_template()`)
#'
#' Emprise arrondie vers l'exterieur au multiple de `res` en x et en y (Lambert-93), avec la
#' meme petite marge contre les erreurs d'arrondi que `grid_template()` de sylvigenese
#' (`R/prepare_grid.R`). Calculee, jamais ecrite en dur.
#'
#' @param bbox `c(xmin, ymin, xmax, ymax)` (m), par exemple l'emprise du masque de foret.
#' @param res Pas (m).
#' @return `SpatRaster` vide, EPSG:2154.
#' @export
grille_depuis_emprise <- function(bbox, res = 25) {
  bbox <- as.numeric(bbox)
  eps <- 1e-6
  xmin <- floor((bbox[1] + eps) / res) * res
  ymin <- floor((bbox[2] + eps) / res) * res
  xmax <- ceiling((bbox[3] - eps) / res) * res
  ymax <- ceiling((bbox[4] - eps) / res) * res
  terra::rast(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax, resolution = res, crs = "EPSG:2154")
}

#' Grille lue sur la carte de station (mission 209)
#'
#' Reprend a l'identique l'origine, le pas et l'emprise d'un raster de la station (par exemple
#' `gradients.tif`, 20 m, aligne sur Sentinel-2, ADR 0007 de sylvostation). Rien n'est ecrit en dur.
#' Arret net si le CRS n'est pas EPSG:2154 ou si l'origine n'est pas un multiple du pas.
#'
#' @param milieu `SpatRaster` de la station.
#' @return `SpatRaster` vide, meme geometrie que `milieu`, une couche.
#' @export
grille_depuis_station <- function(milieu) {
  if (terra::crs(milieu, describe = TRUE)$code != "2154") stop("la carte de station doit etre en EPSG:2154")
  res <- terra::res(milieu)
  if (abs(res[1] - res[2]) > 1e-9) stop("pas de station non carre")
  e <- terra::ext(milieu)
  if (abs(e$xmin / res[1] - round(e$xmin / res[1])) > 1e-6 || abs(e$ymax / res[1] - round(e$ymax / res[1])) > 1e-6)
    stop("l'origine de la station n'est pas un multiple du pas (regle de l'ADR 0007 de sylvostation)")
  terra::rast(terra::rast(milieu, nlyrs = 1), vals = NA)
}

#' Structure d'un MHC sur une grille : hauteur de reference et couvert
#'
#' Meme regle que [structure_ifn_pixels()] : hauteur de reference = moyenne des `n_arbres`
#' plus hautes cellules de 1 m (celles qui atteignent `ratio` fois la plus haute), couvert =
#' part des cellules de 1 m de hauteur >= `bas_m`. Le MHC (0,5 m) est ramene a 1 m par le
#' maximum. Une cellule de la grille sans aucune valeur de MHC reste `NA` (jamais un couvert
#' de 0 invente).
#'
#' @param chm `SpatRaster` du MHC (m). S'il n'est pas aligne sur la grille, il est ramene a 1 m
#'   puis a la grille de 1 m par plus proche voisin (decalage de 0,5 m au plus) ; hors du MHC, `NA`.
#' @param grille `SpatRaster` modele (voir `grille_hpot()`), pas multiple de 1 m.
#' @param n_arbres,ratio,bas_m Regles de [structure_ifn_pixels()].
#' @return data.frame, une ligne par cellule de la grille (ordre de `terra::values`) :
#'   `x`, `y`, `h_dom`, `couvert`.
#' @export
structure_chm_grille <- function(chm, grille, n_arbres = 10L, ratio = 2 / 3, bas_m = 2) {
  f <- max(1L, round(1 / terra::res(chm)[1]))
  if (f > 1L) chm <- terra::aggregate(chm, fact = f, fun = "max", na.rm = TRUE)
  e <- terra::ext(grille)
  un_m <- terra::rast(xmin = e$xmin, xmax = e$xmax, ymin = e$ymin, ymax = e$ymax, resolution = 1, crs = "EPSG:2154")
  chm <- terra::resample(chm, un_m, method = "near")
  pas <- as.integer(round(terra::res(grille)[1]))
  nr <- terra::nrow(grille)
  nc <- terra::ncol(grille)
  # terra range par ligne : la colonne varie le plus vite. Indices : [sous-colonne, j, sous-ligne, i].
  a <- array(terra::values(chm, mat = FALSE), dim = c(pas, nc, pas, nr))
  cel <- matrix(NA_real_, nrow = nr * nc, ncol = 2)
  for (i in seq_len(nr)) for (j in seq_len(nc)) {
    z <- as.vector(a[, j, , i])
    z <- z[!is.na(z)]
    if (length(z) == 0) next
    top <- sort(z, decreasing = TRUE)[seq_len(min(n_arbres, length(z)))]
    top <- top[top >= ratio * top[1]]
    cel[(i - 1) * nc + j, ] <- c(mean(top), mean(z >= bas_m))
  }
  xy <- terra::xyFromCell(grille, seq_len(terra::ncell(grille)))
  data.frame(x = xy[, 1], y = xy[, 2], h_dom = cel[, 1], couvert = cel[, 2])
}

#' Plafond de hauteur `h_pot` sur toute l'emprise
#'
#' Apprend la hauteur dominante des adultes fermes de la foret (couvert >= 0,7, hauteur >= 15 m
#' par defaut, [ajuster_hauteur_potentielle()]) en fonction du **milieu de la carte de
#' station** (couches de `milieu`, lues au centre de chaque cellule, sans interpolation), puis
#' predit `h_pot` sur **toutes** les cellules de l'emprise dont le milieu est connu, forestieres
#' ou non. Une cellule sans milieu reste `NA` : aucune valeur n'est inventee ni comblee.
#'
#' @param chm,grille Voir [structure_chm_grille()].
#' @param milieu `SpatRaster` des variables de milieu (Lambert-93).
#' @param foret,aoi `sf` : masque de foret (apprentissage et comptage) et emprise a couvrir.
#' @param ... Passe a [ajuster_hauteur_potentielle()].
#' @return Liste : `table` (une ligne par cellule : `x`, `y`, `h_dom`, `couvert`, milieu,
#'   `en_foret`, `en_aoi`, `h_pot`, `h_pot_sd`, `hp_incertaine`, `motif` : raison d'un `h_pot`
#'   vide), `modele`, `n_adultes`, `rmse_cv`.
#' @export
hauteur_potentielle_aoi <- function(chm, grille, milieu, foret, aoi, ...) {
  st <- structure_chm_grille(chm, grille)
  v <- terra::extract(milieu, cbind(st$x, st$y), method = "simple")
  tab <- cbind(st, as.data.frame(v)[, names(milieu), drop = FALSE])
  pts <- sf::st_as_sf(data.frame(x = st$x, y = st$y), coords = c("x", "y"), crs = 2154)
  dans <- function(poly) {
    u <- sf::st_union(sf::st_transform(poly, 2154))
    lengths(sf::st_intersects(pts, u)) > 0
  }
  tab$en_foret <- dans(foret)
  tab$en_aoi <- dans(aoi)
  appr <- tab[tab$en_foret, , drop = FALSE]
  modele <- ajuster_hauteur_potentielle(appr, names(milieu), famille = "famille_absente", ...)
  complet <- stats::complete.cases(tab[, names(milieu), drop = FALSE])
  tab$h_pot <- NA_real_
  tab$h_pot_sd <- NA_real_
  tab$hp_incertaine <- NA
  p <- predire_hauteur_potentielle(modele, tab[complet, , drop = FALSE])
  tab$h_pot[complet] <- p$h_pot
  tab$h_pot_sd[complet] <- p$h_pot_sd
  tab$hp_incertaine[complet] <- p$hp_incertaine
  tab$motif <- ifelse(!is.na(tab$h_pot), NA_character_,
                      ifelse(!complet, "milieu absent de la carte de station", "hors modele"))
  ok_appr <- stats::complete.cases(appr[, names(milieu), drop = FALSE])
  list(table = tab, modele = modele, n_adultes = sum(peuplements_adultes(modele, appr) & ok_appr),
       rmse_cv = unlist(modele$rmse_cv))
}

#' Ecrire `variables.tif` (bande `h_pot`) et la liste des cellules de foret sans plafond
#'
#' @param res Resultat de [hauteur_potentielle_aoi()].
#' @param grille Grille modele.
#' @param dossier Dossier de sortie.
#' @return Liste : `chemin`, `sans_plafond` (cellules de foret sans `h_pot`, avec motif).
#' @export
ecrire_variables_hpot <- function(res, grille, dossier) {
  dir.create(dossier, recursive = TRUE, showWarnings = FALSE)
  t <- res$table
  r <- terra::rast(grille, nlyrs = 3)
  terra::values(r) <- cbind(t$h_pot, t$h_pot_sd, as.numeric(t$hp_incertaine))
  names(r) <- c("h_pot", "h_pot_sd", "hp_incertaine")
  chemin <- file.path(dossier, "variables.tif")
  terra::writeRaster(r, chemin, overwrite = TRUE, datatype = "FLT4S", NAflag = -9999)
  sans <- t[t$en_foret & is.na(t$h_pot), c("x", "y", "motif"), drop = FALSE]
  utils::write.csv(sans, file.path(dossier, "cellules_foret_sans_plafond.csv"), row.names = FALSE)
  list(chemin = chemin, sans_plafond = sans)
}
