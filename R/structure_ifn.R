# Structure verticale et composition à la manière de l'IFN, par pixel (mission 019, ADR 0018).
#
# Sources : IGN, « Résultats d'inventaire forestier, méthodologie 2023 » : structure
# forestière p. 28, couvert p. 10 et 28, composition p. 32 (docs/referentiels/ifn-structure-composition.md).
# Le nuage de points LiDAR HD est réduit à des cellules de 1 m (hauteur maximale et présence
# de retours par classe de 1 m de hauteur), puis les pixels de 26,6 m sont calculés à partir
# des cellules : un pixel coupé par la limite de deux dalles reçoit les cellules des deux.

CLASSES_PAR_MASQUE <- 31L  # classes de 1 m par entier : lo = 0 à 30 m, hi = 31 à 61 m

#' Cellules de 1 m d'une dalle de nuage de points
#'
#' Lit une dalle LiDAR HD (LAZ, COPC) avec lidR, garde les retours de classes 1, 3, 4 et 5,
#' les normalise avec le modèle de terrain `mnt` (0,5 m, IGN, même dalle) et rend, pour
#' chaque cellule de 1 m qui porte un retour d'au moins `bas_m` de hauteur : la hauteur
#' maximale et deux masques de bits (`lo`, `hi`) des classes de 1 m de hauteur où il y a
#' au moins un retour (classe `k` = hauteur de `k` à `k + 1` m ; 0 à 30 dans `lo`, 31 à 61
#' dans `hi`, au-delà ramenés à 61). Tous les retours comptent. Les masques ne servent pas
#' à [structure_ifn_pixels()] (qui lit le couvert libre, vu du dessus, avec `zmax`) ; ils
#' sont gardés pour un calcul du sous-étage sous le houppier, non retenu (ADR 0018).
#'
#' @param fichier Chemin de la dalle.
#' @param mnt Chemin du modèle de terrain (GeoTIFF) ou `SpatRaster`.
#' @param bas_m Hauteur minimale d'un retour retenu. **Source** : strate basse « à partir de
#'   2 mètres » (méthodologie IFN 2023, p. 28).
#' @param classes Classes de points gardées. **Provisoire** : 1, 3, 4, 5.
#' @param bandes Nombre de bandes en x où la dalle est lue (mémoire). **Provisoire** : 6.
#' @return data.frame : `cx`, `cy` (coin sud-ouest de la cellule, m, Lambert-93, entiers),
#'   `zmax`, `lo`, `hi`. Attribut `n_points`.
#' @export
cellules_dalle_lidar <- function(fichier, mnt, bas_m = 2, classes = c(1L, 3L, 4L, 5L), bandes = 6L) {
  if (!requireNamespace("lidR", quietly = TRUE)) {
    arreter("lidR n'est pas installé : le nuage de points ne peut pas être lu")
  }
  if (!file.exists(fichier)) arreter(sprintf("dalle introuvable : %s", fichier))
  if (is.character(mnt)) mnt <- terra::rast(mnt)
  filtre <- paste("-keep_class", paste(classes, collapse = " "))
  # La dalle est lue par bandes de largeur entière en x (cellules de 1 m disjointes d'une
  # bande à l'autre) pour borner la mémoire : une dalle dépasse 30 millions de points.
  ent <- lidR::readLASheader(fichier)
  x0 <- floor(ent@PHB[["Min X"]]); x1 <- floor(ent@PHB[["Max X"]]) + 1
  bornes <- unique(round(seq(x0, x1, length.out = bandes + 1)))
  morceaux <- list(); n <- 0L
  for (b in seq_len(length(bornes) - 1)) {
    f <- sprintf("%s -keep_xy %s %s %s %s", filtre, bornes[b], -1e9, bornes[b + 1], 1e10)
    las <- suppressWarnings(lidR::readLAS(fichier, select = "xyzc", filter = f))
    if (lidR::is.empty(las)) next
    n <- n + lidR::npoints(las)
    las <- suppressWarnings(lidR::normalize_height(las, mnt, na.rm = TRUE))
    d <- data.frame(cx = floor(las$X), cy = floor(las$Y), Z = las$Z)
    rm(las)
    morceaux[[length(morceaux) + 1]] <- cellules_depuis_hauteurs(d, bas_m, nrow(d))
    rm(d)
  }
  if (length(morceaux) == 0) return(cellules_depuis_hauteurs(data.frame(cx = integer(0), cy = integer(0), Z = numeric(0)), bas_m, 0L))
  out <- do.call(rbind, morceaux)
  attr(out, "n_points") <- n
  out
}

# Cellules de 1 m depuis des points normalisés (cx, cy, Z) : testable sans nuage.
cellules_depuis_hauteurs <- function(d, bas_m = 2, n_points = nrow(d)) {
  d <- d[!is.na(d$Z) & d$Z >= bas_m, , drop = FALSE]
  if (nrow(d) == 0) {
    out <- data.frame(cx = integer(0), cy = integer(0), zmax = numeric(0), lo = integer(0),
                      hi = integer(0))
    attr(out, "n_points") <- n_points
    return(out)
  }
  k <- pmin(as.integer(floor(d$Z)), 61L)
  cx0 <- min(d$cx); cy0 <- min(d$cy)
  larg <- max(d$cy) - cy0 + 1
  cle <- (as.numeric(d$cx) - cx0) * larg + (as.numeric(d$cy) - cy0)
  # Hauteur maximale par cellule : tri par (cellule, hauteur), dernier de chaque cellule.
  ord <- order(cle, d$Z)
  dern <- !duplicated(cle[ord], fromLast = TRUE)
  cel <- cle[ord][dern]
  zmax <- d$Z[ord][dern]
  # Classes occupées : paires (cellule, classe) distinctes, puis somme des bits (= OU).
  pk <- unique(cle * 64 + k)
  p_cel <- floor(pk / 64); p_k <- pk - p_cel * 64
  est_lo <- p_k < CLASSES_PAR_MASQUE
  bit <- ifelse(est_lo, 2^p_k, 2^(p_k - CLASSES_PAR_MASQUE))
  lo <- rowsum(ifelse(est_lo, bit, 0), p_cel, reorder = TRUE)
  hi <- rowsum(ifelse(est_lo, 0, bit), p_cel, reorder = TRUE)
  m <- match(as.character(cel), rownames(lo))
  out <- data.frame(cx = as.integer(cx0 + cel %/% larg), cy = as.integer(cy0 + cel %% larg),
                    zmax = as.numeric(zmax), lo = as.integer(lo[m, 1]), hi = as.integer(hi[m, 1]))
  rownames(out) <- NULL
  attr(out, "n_points") <- n_points
  out
}

#' Structure verticale à la manière de l'IFN, par pixel
#'
#' Calcule, pour chaque pixel de `gabarit` qui porte des cellules ([cellules_dalle_lidar()]) :
#' - `h_ref` : hauteur de référence, moyenne des `n_arbres` plus hautes cellules de 1 m, en
#'   écartant celles de moins de 2/3 de la plus haute (IFN, p. 28 : « moyenne des 10 plus
#'   hauts arbres en excluant les arbres de hauteur inférieure aux 2/3 de l'arbre le plus
#'   haut ») ; **approchée** : une cellule de 1 m n'est pas un arbre ;
#' - `couvert_absolu` : part de la surface du pixel dont la hauteur maximale atteint `bas_m`
#'   (0 à 1 ; **approchée** : la surface vue du dessus, arbustes compris) ;
#' - `couvert_haute` : part de la surface dont le sommet vu du dessus dépasse les 2/3 de
#'   `h_ref` (strate haute) ; `couvert_basse` : part dont le sommet est entre `bas_m` et les
#'   2/3 de `h_ref` (strate basse, sous-étage). Les deux sont du couvert **libre** (IFN,
#'   p. 32 : houppiers qui accèdent à la lumière) : un sous-étage caché sous un houppier plus
#'   haut n'est pas compté, et les branches basses d'un grand arbre ne le sont pas non plus ;
#' - `sous_etage_rel` : `couvert_basse / (couvert_haute + couvert_basse)`, couvert relatif du
#'   sous-étage (IFN, p. 28 : seuil de 25 %).
#'
#' @param cellules data.frame de [cellules_dalle_lidar()] (plusieurs dalles liées par
#'   `rbind`).
#' @param gabarit Grille des pixels ([grille_aoi()]).
#' @param n_arbres Nombre de plus hauts « arbres ». **Source** : 10 (IFN, p. 28).
#' @param ratio Rapport des hauteurs : strate haute et exclusion des bas. **Source** : 2/3
#'   (IFN, p. 28).
#' @param bas_m Début de la strate basse, en m. **Source** : 2 (IFN, p. 28).
#' @return data.frame, une ligne par pixel touché : `cellule`, `h_ref`, `couvert_absolu`,
#'   `couvert_haute`, `couvert_basse`, `sous_etage_rel`.
#' @export
structure_ifn_pixels <- function(cellules, gabarit, n_arbres = 10L, ratio = 2 / 3, bas_m = 2) {
  verifier_colonnes(cellules, c("cx", "cy", "zmax", "lo", "hi"), "les cellules")
  g <- grille_strates(gabarit)
  cellules <- cellules[!duplicated(cellules[, c("cx", "cy")]), , drop = FALSE]
  pix <- cellules_xy(g, cellules$cx + 0.5, cellules$cy + 0.5)
  surface <- g$res[1] * g$res[2]  # nombre de cellules de 1 m dans un pixel
  par_pixel <- split(seq_len(nrow(cellules)), pix)
  lignes <- lapply(par_pixel, function(ix) {
    z <- cellules$zmax[ix]
    ord <- order(z, decreasing = TRUE)
    top <- z[ord][seq_len(min(n_arbres, length(z)))]
    top <- top[top >= ratio * top[1]]
    h <- mean(top)
    seuil <- ratio * h
    haute <- sum(z > seuil)
    # Couvert libre (IFN, p. 32 : surface projetée des houppiers qui accèdent à la lumière) :
    # une cellule est de la strate haute si son sommet dépasse les 2/3 de h_ref, de la strate
    # basse si son sommet est entre bas_m et les 2/3 ; le sous-étage masqué par un houppier
    # plus haut n'est pas compté.
    basse <- sum(z >= bas_m & z <= seuil)
    c(h, sum(z >= bas_m) / surface, haute / surface, basse / surface)
  })
  m <- do.call(rbind, lignes)
  if (is.null(m)) return(data.frame(cellule = integer(0), h_ref = numeric(0), couvert_absolu = numeric(0),
                                    couvert_haute = numeric(0), couvert_basse = numeric(0),
                                    sous_etage_rel = numeric(0)))
  out <- data.frame(cellule = as.integer(names(par_pixel)), h_ref = m[, 1], couvert_absolu = pmin(m[, 2], 1),
                    couvert_haute = pmin(m[, 3], 1), couvert_basse = pmin(m[, 4], 1))
  tot <- out$couvert_haute + out$couvert_basse
  out$sous_etage_rel <- ifelse(tot > 0, out$couvert_basse / tot, NA_real_)
  rownames(out) <- NULL
  out
}

URL_BDFORET <- "https://data.geopf.fr/wfs/ows"
COUCHE_BDFORET_V2 <- "LANDCOVER.FORESTINVENTORY.V2:formation_vegetale"

#' BD Forêt V2 de l'IGN sur une AOI
#'
#' Formations végétales (WFS Géoplateforme, couche `LANDCOVER.FORESTINVENTORY.V2:formation_vegetale`,
#' attribut `tfv_g11`) sur le rectangle de l'AOI.
#'
#' @param aoi `sf` ou `sfc`.
#' @param lire Voir [contour_commune()].
#' @return `sf` en Lambert-93 avec `code_tfv`, `tfv`, `tfv_g11`, `essence`.
#' @export
lire_bdforet <- function(aoi, lire = lire_wfs_sf) {
  if (!inherits(aoi, c("sf", "sfc"))) arreter("aoi doit être un objet sf ou sfc")
  b <- sf::st_bbox(sf::st_transform(sf::st_geometry(aoi), 2154))
  x <- lire(URL_BDFORET, COUCHE_BDFORET_V2, cql_filter = NULL,
            bbox = c(b[["xmin"]], b[["ymin"]], b[["xmax"]], b[["ymax"]]))
  verifier_colonnes(x, c("tfv_g11"), "la BD Forêt V2")
  x
}

#' Masque forêt et composition d'après la BD Forêt V2
#'
#' Pour chaque point (centre de pixel), la formation végétale qui le contient :
#' - `foret` : vrai pour les postes « Forêt fermée … », « Forêt ouverte … » du `tfv_g11` ;
#'   faux ailleurs (peupleraie, lande, formation herbacée, hors BD Forêt) ;
#' - `composition` : `"feuillu"`, `"conifere"` ou `"mixte"` d'après le poste (les trois
#'   classes à 75 % de l'IFN, p. 32 : la BD Forêt V2 définit ses postes par les mêmes taux
#'   de couvert libre relatif) ; `NA` pour « sans couvert arboré » ;
#' - `ouverte_bdforet` : vrai pour « Forêt ouverte … ».
#'
#' @param x,y Coordonnées des points (m, Lambert-93).
#' @param bdforet `sf` de [lire_bdforet()].
#' @return data.frame : `foret`, `composition`, `ouverte_bdforet`, `tfv_g11`.
#' @export
classer_bdforet <- function(x, y, bdforet) {
  pts <- sf::st_as_sf(data.frame(x = x, y = y), coords = c("x", "y"), crs = 2154)
  bdf <- sf::st_transform(bdforet, 2154)
  idx <- vapply(sf::st_intersects(pts, bdf), function(i) if (length(i) == 0) NA_integer_ else i[1], 1L)
  g11 <- as.character(bdf$tfv_g11)[idx]
  est_foret <- !is.na(g11) & grepl("^For.t (ferm|ouverte)", g11)
  compo <- ifelse(!est_foret, NA_character_,
           ifelse(grepl("feuillus", g11), "feuillu",
           ifelse(grepl("conif", g11), "conifere",
           ifelse(grepl("mixte", g11), "mixte", NA_character_))))
  data.frame(foret = est_foret, composition = compo,
             ouverte_bdforet = !is.na(g11) & grepl("^For.t ouverte", g11), tfv_g11 = g11,
             stringsAsFactors = FALSE)
}

#' Variables de la chaîne : structure IFN, masque forêt de la BD Forêt
#'
#' Assemble les pixels de [structure_ifn_pixels()] au format de [variables_sans_onf()] :
#' `h_dom` porte `h_ref`, `couvert` porte `couvert_absolu`, plus `sous_etage_rel`. Les pixels
#' hors forêt d'après la BD Forêt ([classer_bdforet()]) sont marqués `non_precomptable`
#' (aucun type) ; la composition est rendue dans la colonne `composition`.
#'
#' @param structure data.frame de [structure_ifn_pixels()].
#' @param gabarit Grille ([grille_aoi()]).
#' @param bdforet `sf` de [lire_bdforet()].
#' @param aoi `NULL` ou `sf` : seuls les pixels dont le centre tombe dedans sont gardés.
#' @return data.frame comme [variables_sans_onf()], plus `couvert_absolu`, `sous_etage_rel`,
#'   `composition`, `tfv_g11`. Les couches absentes de l'ONF sont dites, avec la hauteur et
#'   le couvert remplacés par le nuage de points.
#' @export
variables_structure_ifn <- function(structure, gabarit, bdforet, aoi = NULL) {
  verifier_colonnes(structure, c("cellule", "h_ref", "couvert_absolu", "sous_etage_rel"), "la structure")
  # Un pixel sans aucune cellule de 2 m ou plus n'est pas dans `structure` : c'est un pixel
  # sans couvert (0), pas un pixel manquant. On le rétablit sur toute la grille de l'AOI.
  if (!is.null(aoi)) {
    g0 <- grille_strates(gabarit)
    tous <- seq_len(g0$ncol * g0$nrow)
    lig <- (tous - 1L) %/% g0$ncol; col <- (tous - 1L) %% g0$ncol
    dedans <- pixels_dans_aoi(data.frame(x = g0$xmin + (col + 0.5) * g0$res[1],
                                         y = g0$ymax - (lig + 0.5) * g0$res[2]), aoi)
    manquants <- setdiff(tous[dedans], structure$cellule)
    if (length(manquants) > 0) {
      structure <- rbind(structure[, c("cellule", "h_ref", "couvert_absolu", "sous_etage_rel")],
                         data.frame(cellule = manquants, h_ref = NA_real_, couvert_absolu = 0,
                                    sous_etage_rel = NA_real_))
    }
  }
  base <- variables_sans_onf(data.frame(cellule = structure$cellule, h_dom = ifelse(is.na(structure$h_ref), 0, structure$h_ref),
                                        couvert = structure$couvert_absolu), gabarit, aoi)
  g <- grille_strates(gabarit)
  cel <- cellules_xy(g, base$x, base$y)
  k <- match(cel, structure$cellule)
  base$h_dom <- structure$h_ref[k]
  base$couvert_absolu <- structure$couvert_absolu[k]
  base$sous_etage_rel <- structure$sous_etage_rel[k]
  cl <- classer_bdforet(base$x, base$y, bdforet)
  base$composition <- cl$composition
  base$tfv_g11 <- cl$tfv_g11
  base$non_precomptable <- !cl$foret
  ab <- attr(base, "couches_absentes")
  ab$remplacement[ab$variable == "h_dom"] <- paste0("h_ref du nuage de points LiDAR HD (moyenne des 10 plus hautes ",
                                                  "cellules de 1 m, approche de la hauteur de référence IFN)")
  ab$remplacement[ab$variable == "couvert"] <- "couvert_absolu du nuage de points LiDAR HD (part des cellules de 1 m ≥ 2 m)"
  attr(base, "couches_absentes") <- ab
  base
}
