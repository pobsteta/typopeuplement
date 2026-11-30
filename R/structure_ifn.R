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
#' Lit une dalle LiDAR HD (LAZ, COPC) avec lidR, garde les retours de classes 2 (sol) et 3, 4, 5
#' (végétation) ; la classe 1 (non classé : lignes électriques, bruit, objets) est exclue, comme les bâtiments, l'eau et les ponts,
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
#' @param classes Classes de points gardées : 2 (sol), 3, 4, 5 (végétation) ; la 1 (non classé) est exclue (ADR 0018).
#' @param bandes Nombre de bandes en x où la dalle est lue (mémoire). **Provisoire** : 6.
#' @return data.frame : `cx`, `cy` (coin sud-ouest de la cellule, m, Lambert-93, entiers),
#'   `zmax`, `lo`, `hi`. Attribut `n_points`.
#' @export
cellules_dalle_lidar <- function(fichier, mnt, bas_m = 2, classes = c(2L, 3L, 4L, 5L), bandes = 6L) {
  if (!requireNamespace("lidR", quietly = TRUE)) {
    arreter("lidR n'est pas install\u00e9 : le nuage de points ne peut pas \u00eatre lu")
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
#' - `couvert_absolu` : part de la surface vue du pixel dont la hauteur maximale atteint
#'   `bas_m` (0 à 1 ; **approchée** : la surface vue du dessus, arbustes compris) ;
#' - `couvert_haute` : part de la surface dont le sommet vu du dessus dépasse les 2/3 de
#'   `h_ref` (strate haute) ; `couvert_basse` : part dont le sommet est entre `bas_m` et les
#'   2/3 de `h_ref` (strate basse, sous-étage). Les deux sont du couvert **libre** (IFN,
#'   p. 32 : houppiers qui accèdent à la lumière) : un sous-étage caché sous un houppier plus
#'   haut n'est pas compté, et les branches basses d'un grand arbre ne le sont pas non plus ;
#' - `sous_etage_rel` : `couvert_basse / (couvert_haute + couvert_basse)`, couvert relatif du
#'   sous-étage (IFN, p. 28 : seuil de 25 %).
#'
#' Une cellule vue par deux dalles est gardée une fois, à la plus grande hauteur et avec
#' l'union de ses classes occupées. Les couverts sont rapportés au nombre de cellules de 1 m
#' réellement vues dans le pixel (`part_lidar`).
#'
#' @param cellules data.frame de [cellules_dalle_lidar()] (plusieurs dalles liées par
#'   `rbind`).
#' @param gabarit Grille des pixels ([grille_aoi()]).
#' @param n_arbres Nombre de plus hauts « arbres ». **Source** : 10 (IFN, p. 28).
#' @param ratio Rapport des hauteurs : strate haute et exclusion des bas. **Source** : 2/3
#'   (IFN, p. 28).
#' @param bas_m Début de la strate basse, en m. **Source** : 2 (IFN, p. 28).
#' @param part_lidar Vecteur nommé (noms : numéros de pixel) de la part de chaque pixel
#'   couverte par le LiDAR (0 à 1) ; `NULL` : 1 partout. Un pixel absent du vecteur compte 1.
#' @return data.frame, une ligne par pixel touché : `cellule`, `h_ref`, `couvert_absolu`,
#'   `couvert_haute`, `couvert_basse`, `sous_etage_rel`.
#' @export
structure_ifn_pixels <- function(cellules, gabarit, n_arbres = 10L, ratio = 2 / 3, bas_m = 2,
                                 part_lidar = NULL) {
  verifier_colonnes(cellules, c("cx", "cy", "zmax", "lo", "hi"), "les cellules")
  g <- grille_strates(gabarit)
  cellules <- fusionner_cellules(cellules)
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
    # Couvert libre (IFN, p. 32 : surface projetée des houppiers qui accèdent à la lumière) :
    # une cellule est de la strate haute si son sommet dépasse les 2/3 de h_ref, de la strate
    # basse si son sommet est entre bas_m et les 2/3 ; le sous-étage masqué par un houppier
    # plus haut n'est pas compté.
    c(h, sum(z >= bas_m), sum(z > seuil), sum(z >= bas_m & z <= seuil))
  })
  m <- do.call(rbind, lignes)
  vide <- data.frame(cellule = integer(0), h_ref = numeric(0), couvert_absolu = numeric(0),
                     couvert_haute = numeric(0), couvert_basse = numeric(0),
                     sous_etage_rel = numeric(0))
  if (is.null(m)) return(vide)
  cel <- as.integer(names(par_pixel))
  vues <- surface * ifelse(is.na(part_lidar[as.character(cel)]), 1, part_lidar[as.character(cel)])
  if (is.null(part_lidar)) vues <- rep(surface, length(cel))
  out <- data.frame(cellule = cel, h_ref = m[, 1], couvert_absolu = pmin(m[, 2] / vues, 1),
                    couvert_haute = pmin(m[, 3] / vues, 1), couvert_basse = pmin(m[, 4] / vues, 1))
  tot <- out$couvert_haute + out$couvert_basse
  out$sous_etage_rel <- ifelse(tot > 0, out$couvert_basse / tot, NA_real_)
  rownames(out) <- NULL
  out
}

# Une cellule de 1 m vue par deux dalles : maximum de zmax, union (OU) des classes occupées.
fusionner_cellules <- function(cellules) {
  cle <- paste(cellules$cx, cellules$cy)
  dup <- cle %in% cle[duplicated(cle)]
  if (!any(dup)) return(cellules)
  uniques <- cellules[!dup, , drop = FALSE]
  d <- cellules[dup, , drop = FALSE]
  g <- split(seq_len(nrow(d)), cle[dup])
  fus <- do.call(rbind, lapply(g, function(ix) {
    data.frame(cx = d$cx[ix[1]], cy = d$cy[ix[1]], zmax = max(d$zmax[ix]),
               lo = Reduce(bitwOr, as.integer(d$lo[ix])), hi = Reduce(bitwOr, as.integer(d$hi[ix])))
  }))
  rownames(fus) <- NULL
  rbind(uniques[, c("cx", "cy", "zmax", "lo", "hi")], fus)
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
  if (!inherits(aoi, c("sf", "sfc"))) arreter("aoi doit \u00eatre un objet sf ou sfc")
  b <- sf::st_bbox(sf::st_transform(sf::st_geometry(aoi), 2154))
  x <- lire(URL_BDFORET, COUCHE_BDFORET_V2, cql_filter = NULL,
            bbox = c(b[["xmin"]], b[["ymin"]], b[["xmax"]], b[["ymax"]]))
  verifier_colonnes(x, c("code_tfv", "tfv_g11"), "la BD For\u00eat V2")
  if (isTRUE(attr(x, "tronque"))) {
    arreter(sprintf(paste0("BD For\u00eat V2 tronqu\u00e9e par le plafond du service WFS (%d objets lus, ",
                           "plus attendus) : la carte serait fausse"), nrow(x)))
  }
  x
}

#' Masque forêt et composition d'après la BD Forêt V2
#'
#' Pour chaque point (centre de pixel), la formation végétale qui le contient. Tout se lit
#' **par le code du poste** (`code_tfv`) dans la table de [table_essences()] (`"bdforet_v2"`),
#' jamais par un libellé (mission 022) :
#' - `foret` : colonne `foret` de la table (forêt fermée, forêt ouverte et peupleraie ; landes et
#'   formations herbacées hors forêt, décision de Pascal du 2026-11-30, voir `source_foret`) ; faux hors BD
#'   Forêt et pour un code inconnu ;
#' - `composition` : `"feuillu"`, `"conifere"` ou `"mixte"` d'après la colonne `groupe` de la table
#'   (les trois classes à 75 % de l'IFN, p. 32 : la BD Forêt V2 définit ses postes par les mêmes
#'   taux de couvert libre relatif) ; `NA` hors forêt et pour « sans couvert arboré » ;
#' - `ouverte_bdforet` : colonne `ouverte` de la table (postes « Forêt ouverte … ») ;
#' - `peupleraie` : vrai pour le poste `FP`. La peupleraie est de la forêt, composition feuillus
#'   (décision de Pascal du 2026-11-30).
#'
#' Un code absent de la table produit un avertissement qui le nomme ; ses points sont hors forêt.
#' Un `groupe` hors de `feuillus`, `resineux`, `mixte` (ou vide), ou une colonne `foret` ou
#' `ouverte` hors de `TRUE`/`FALSE`, est une erreur.
#'
#' @param x,y Coordonnées des points (m, Lambert-93).
#' @param bdforet `sf` de [lire_bdforet()], avec la colonne `code_tfv` (sinon : erreur).
#' @param table Table des postes ([table_essences()] `"bdforet_v2"`).
#' @return data.frame : `foret`, `composition`, `ouverte_bdforet`, `peupleraie`, `tfv_g11` et
#'   `essence` (libellés, affichage seulement), `code_tfv` (code du poste).
#' @export
classer_bdforet <- function(x, y, bdforet, table = table_essences("bdforet_v2")) {
  if (!"code_tfv" %in% names(bdforet)) {
    arreter("la BD For\u00eat n'a pas de colonne code_tfv : le masque for\u00eat et la composition se lisent par code")
  }
  verifier_colonnes(table, c("code_source", "groupe", "foret", "ouverte"), "la table des postes de la BD For\u00eat V2")
  # Valeurs attendues de la table : toute autre valeur est une erreur, pas une classe muette.
  mauvais_groupe <- setdiff(stats::na.omit(table$groupe), c("feuillus", "resineux", "mixte"))
  if (length(mauvais_groupe) > 0) {
    arreter(sprintf("table des postes de la BD For\u00eat V2 : groupe inattendu (%s), attendu feuillus, resineux, mixte ou vide",
                    paste(mauvais_groupe, collapse = ", ")))
  }
  for (col in c("foret", "ouverte")) {
    mauvais <- setdiff(as.character(table[[col]]), c("TRUE", "FALSE"))
    if (length(mauvais) > 0) {
      arreter(sprintf("table des postes de la BD For\u00eat V2 : colonne %s hors de TRUE/FALSE (%s)", col,
                      paste(mauvais, collapse = ", ")))
    }
  }
  pts <- sf::st_as_sf(data.frame(x = x, y = y), coords = c("x", "y"), crs = 2154)
  bdf <- sf::st_transform(bdforet, 2154)
  idx <- vapply(sf::st_intersects(pts, bdf), function(i) if (length(i) == 0) NA_integer_ else i[1], 1L)
  colonne <- function(n) if (n %in% names(bdf)) as.character(bdf[[n]])[idx] else rep(NA_character_, length(idx))
  code <- colonne("code_tfv")
  k <- match(code, table$code_source)
  # Un code hors de la table n'est ni forêt ni hors forêt par défaut silencieux : il est nommé.
  inconnu <- !is.na(code) & is.na(k)
  if (any(inconnu)) {
    warning(sprintf(paste0("classer_bdforet : code(s) de poste absent(s) de la table de la BD For\u00eat V2, ",
                           "points class\u00e9s hors for\u00eat et sans composition : %s"),
                    effectifs_codes(code[inconnu])$texte), call. = FALSE)
  }
  sans_code <- !is.na(idx) & is.na(code)
  if (any(sans_code)) {
    warning(sprintf(paste0("classer_bdforet : %d points dans une formation sans code de poste, ",
                           "class\u00e9s hors for\u00eat"), sum(sans_code)), call. = FALSE)
  }
  est_foret <- !is.na(k) & as.character(table$foret[k]) %in% "TRUE"
  compo <- unname(c(feuillus = "feuillu", resineux = "conifere", mixte = "mixte")[table$groupe[k]])
  compo[!est_foret] <- NA_character_
  data.frame(foret = est_foret, composition = compo,
             ouverte_bdforet = est_foret & as.character(table$ouverte[k]) %in% "TRUE",
             peupleraie = est_foret & code %in% "FP", tfv_g11 = colonne("tfv_g11"),
             essence = colonne("essence"), code_tfv = code, stringsAsFactors = FALSE)
}

#' Variables de la chaîne : structure IFN, masque forêt de la BD Forêt
#'
#' Assemble les pixels de [structure_ifn_pixels()] au format de [variables_sans_onf()] :
#' `h_dom` porte `h_ref`, `couvert` porte `couvert_absolu`, plus `sous_etage_rel`. Quatre
#' drapeaux, chacun sa couche de confiance, et aucun ne passe par `non_precomptable` :
#' - `hors_foret` : le centre du pixel n'est pas dans une forêt de la BD Forêt V2
#'   ([classer_bdforet()]) ; pas de type ;
#' - `sans_lidar` : aucune surface du pixel n'est couverte par les dalles LiDAR HD
#'   (`dalles`) ; pas de type, et ce n'est **pas** un couvert de 0 ;
#' - `sans_structure` : en forêt, couvert absolu sous le seuil de la forêt ouverte (10 %,
#'   IFN p. 10 et 28 : terrain momentanément déboisé ou couvert < 10 %) ; pas de type ;
#' - `couverture_partielle` : moins de la moitié du pixel est vue par le LiDAR ; le couvert est
#'   rapporté à la part vue ;
#' - `peupleraie` : le pixel est dans une peupleraie de la BD Forêt V2 (poste `FP`) ; il est en
#'   forêt, composition feuillus, et typé comme les autres ;
#' - `pres_du_seuil` (pixels de forêt typables seulement) : couvert absolu à moins de `marge_seuil` d'un seuil de la clé (10 %,
#'   40 %), ou couvert relatif du sous-étage à moins de `marge_seuil` de 25 %. Ce n'est pas
#'   une marge de la clé (sa souplesse est nulle, `entre_deux` ne se lève jamais) : elle
#'   signale les pixels dont le type tient à un point de pourcentage près.
#'
#' La composition est rendue dans la colonne `composition`. Les `declarations` (licences,
#' parts de SER...) vont dans la fiche.
#'
#' @param structure data.frame de [structure_ifn_pixels()].
#' @param gabarit Grille ([grille_aoi()]).
#' @param bdforet `sf` de [lire_bdforet()].
#' @param aoi `NULL` ou `sf` : seuls les pixels dont le centre tombe dedans sont gardés, et
#'   un pixel de l'AOI sans cellule de 2 m ou plus, mais couvert par `dalles`, vaut couvert 0.
#' @param dalles `sf` des dalles LiDAR HD ([dalles_lidar_hd()]) : leur emprise dit où le nuage
#'   existe. `NULL` : tout pixel absent de `structure` est `sans_lidar` (voie prudente).
#' @param conf Configuration effective ([lire_configuration()] de `generique-ifn.json`) ;
#'   `NULL` : les seuils du fichier du paquet, SER `C20`.
#' @param marge_seuil Largeur de la marque `pres_du_seuil`. **Provisoire** : 0,02 (deux points).
#' @param part_lidar Part de chaque pixel vue par le LiDAR ([structure_ifn_pixels()]) : sous 0,5, le
#'   pixel porte `couverture_partielle`.
#' @param declarations Phrases ajoutées à la fiche.
#' @return data.frame comme [variables_sans_onf()], plus `couvert_absolu`, `sous_etage_rel`,
#'   `composition`, `composition_code` (1 feuillu, 2 conifère, 3 mixte, 0 non classée), `tfv_g11`,
#'   `essence` (libellé), `code_tfv` (code du poste de la BD Forêt V2),
#'   `hors_foret`, `sans_lidar`, `sans_structure`, `pres_du_seuil`, `couverture_partielle`, `peupleraie`.
#' @export
variables_structure_ifn <- function(structure, gabarit, bdforet, aoi = NULL, dalles = NULL,
                                    conf = NULL, marge_seuil = 0.02, part_lidar = NULL,
                                    declarations = character(0)) {
  verifier_colonnes(structure, c("cellule", "h_ref", "couvert_absolu", "sous_etage_rel"), "la structure")
  if (is.null(conf)) {
    conf <- lire_configuration(system.file("extdata", "config", "generique-ifn.json",
                                           package = "typopeuplement"), "C20")
  }
  seuil_ouverte <- conf$structure_ifn$foret_ouverte$couvert_absolu_min
  seuil_fermee <- conf$structure_ifn$foret_fermee$couvert_absolu_min
  seuil_sous <- conf$structure_ifn$sous_etage$couvert_relatif
  g <- grille_strates(gabarit)
  # Tous les pixels de l'AOI : un pixel sans cellule de 2 m ou plus est un pixel sans couvert
  # s'il est dans l'emprise du LiDAR, sinon un pixel sans LiDAR.
  tous <- seq_len(g$ncol * g$nrow)
  lig <- (tous - 1L) %/% g$ncol; col <- (tous - 1L) %% g$ncol
  centres <- data.frame(x = g$xmin + (col + 0.5) * g$res[1], y = g$ymax - (lig + 0.5) * g$res[2])
  garde <- if (is.null(aoi)) rep(TRUE, length(tous)) else pixels_dans_aoi(centres, aoi)
  tous <- tous[garde]
  vu <- if (is.null(dalles)) tous %in% structure$cellule else lidar_couvre(centres[garde, , drop = FALSE], dalles)
  manquants <- setdiff(tous[vu], structure$cellule)
  st <- structure[, c("cellule", "h_ref", "couvert_absolu", "sous_etage_rel")]
  if (length(manquants) > 0) {
    st <- rbind(st, data.frame(cellule = manquants, h_ref = NA_real_, couvert_absolu = 0,
                               sous_etage_rel = NA_real_))
  }
  base <- data.frame(cellule = tous)
  k <- match(tous, st$cellule)
  out <- data.frame(i = as.integer(col[garde]), j = as.integer(g$nrow - 1L - lig[garde]),
                    x = centres$x[garde], y = centres$y[garde],
                    h_dom = st$h_ref[k], couvert = st$couvert_absolu[k],
                    couvert_absolu = st$couvert_absolu[k], sous_etage_rel = st$sous_etage_rel[k])
  out$sans_lidar <- is.na(k)
  cl <- classer_bdforet(out$x, out$y, bdforet)
  out$composition <- cl$composition
  # Code de la composition pour la clé (IFN p. 32) : 1 feuillu, 2 conifère, 3 mixte, 0 non classée ; vide hors forêt.
  out$composition_code <- ifelse(!cl$foret, NA_real_, c(feuillu = 1, conifere = 2, mixte = 3)[cl$composition])
  out$composition_code[cl$foret & is.na(out$composition_code)] <- 0
  out$tfv_g11 <- cl$tfv_g11
  out$essence <- cl$essence
  out$code_tfv <- cl$code_tfv
  out$ouverte_bdforet <- cl$ouverte_bdforet
  out$hors_foret <- !cl$foret
  # Peupleraie (poste FP) : en forêt, composition feuillus, signalée (décision de Pascal du 2026-11-30).
  out$peupleraie <- cl$peupleraie
  out$sans_structure <- cl$foret & !out$sans_lidar & out$couvert_absolu < seuil_ouverte
  out$typable_ifn <- cl$foret & !out$sans_lidar & !out$sans_structure
  ca <- out$couvert_absolu; se <- out$sous_etage_rel
  out$pres_du_seuil <- out$typable_ifn & (
    (!is.na(ca) & (abs(ca - seuil_ouverte) <= marge_seuil | abs(ca - seuil_fermee) <= marge_seuil)) |
    (!is.na(se) & abs(se - seuil_sous) <= marge_seuil))
  # Pixel vu à moins de la moitié par le LiDAR : le couvert reste rapporté à la part vue.
  pv <- if (is.null(part_lidar)) rep(1, length(tous)) else {
    v <- part_lidar[as.character(tous)]; ifelse(is.na(v), 1, v)
  }
  out$couverture_partielle <- !out$sans_lidar & pv < 0.5
  out$typable_ifn <- NULL
  out <- out[order(out$j, out$i), , drop = FALSE]
  rownames(out) <- NULL
  out$non_precomptable <- FALSE
  out$part_pb_absente <- TRUE
  ab <- couches_onf_absentes(couches_onf())
  ab$remplacement[ab$variable == "h_dom"] <- paste0("h_ref du nuage de points LiDAR HD (moyenne des 10 plus hautes ",
                                                  "cellules de 1 m, approche de la hauteur de r\u00e9f\u00e9rence IFN)")
  ab$remplacement[ab$variable == "couvert"] <- "couvert_absolu du nuage de points LiDAR HD (part des cellules de 1 m \u2265 2 m)"
  attr(out, "gabarit") <- list(xmin = g$xmin, xmax = g$xmin + g$ncol * g$res[1],
                               ymin = g$ymax - g$nrow * g$res[2], ymax = g$ymax,
                               resolution = g$res, crs = gabarit$crs %||% terra::crs("EPSG:2154"))
  attr(out, "couches") <- couches_onf()[0, , drop = FALSE]
  attr(out, "couches_absentes") <- ab
  attr(out, "declarations") <- c(declarations_structure_ifn(out, conf, marge_seuil), declarations)
  attr(out, "description_chaine") <- "structure IFN par LiDAR et BD For\u00eat, sans ONF ni placettes"
  out
}

# Vrai pour les centres de pixels qui tombent dans l'emprise d'une dalle LiDAR HD.
lidar_couvre <- function(centres, dalles) {
  pts <- sf::st_as_sf(centres, coords = c("x", "y"), crs = 2154)
  zone <- sf::st_union(sf::st_transform(sf::st_geometry(dalles), 2154))
  lengths(sf::st_intersects(pts, zone)) > 0
}

# Phrases de la fiche pour la chaîne à structure IFN : seuils, masque, licences.
declarations_structure_ifn <- function(v, conf, marge_seuil = 0.02) {
  n <- nrow(v)
  pc <- function(x) fmt_pourcent(mean(x))
  c(sprintf(paste0("Cl\u00e9 g\u00e9n\u00e9rique nationale (structure IFN), non calibr\u00e9e ; seuils de ",
                   "la m\u00e9thodologie IFN 2023, \u00a9 IGN 2023, reproduction autoris\u00e9e \u00e0 des fins non commerciales ",
                   "(p. 2 du document) : sous-\u00e9tage %s %% (p. 28), for\u00eat ferm\u00e9e %s %% et for\u00eat ouverte \u00e0 partir de %s %% ",
                   "(p. 10), composition %s %% (p. 32). Le type croise la composition et la structure (9 types, 3 de plus pour une composition non class\u00e9e)."),
            100 * conf$structure_ifn$sous_etage$couvert_relatif,
            100 * conf$structure_ifn$foret_fermee$couvert_absolu_min,
            100 * conf$structure_ifn$foret_ouverte$couvert_absolu_min,
            100 * conf$composition$part_min),
    paste0("LiDAR HD de l'IGN (nuage de points class\u00e9 COPC et MNT 0,5 m, service WMS-Raster https://data.geopf.fr/wms-r, couche ",
           "IGNF_LIDAR-HD_MNT_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93, adresses de l'index IGNF_LIDAR-HD_METADONNEE:metadata) : Licence Ouverte 2.0 (Etalab) d'apr\u00e8s ",
           "des pages tierces (data.gouv.fr, cabinet d'avocats), non confirm\u00e9e sur la page officielle de l'IGN ; zones ZICAD exclues."),
    paste0("Masque for\u00eat et composition : BD For\u00eat V2 de l'IGN (WFS data.geopf.fr), licence non v\u00e9rifi\u00e9e ; ",
           "unit\u00e9 de 50 ares et date de mise \u00e0 jour propres \u00e0 la BD For\u00eat, \u00e0 une autre date que le LiDAR. ",
           "Lus par le code du poste (code_tfv) dans la table inst/extdata/essences/bdforet_v2_taxref_v18.csv (colonnes foret, groupe et ouverte), ",
           "jamais par le libell\u00e9 ; landes (LA4) et formations herbac\u00e9es (LA6) hors for\u00eat (d\u00e9cision de Pascal du 2026-11-30 ; d\u00e9finition IFN, couvert arbor\u00e9 \u2265 10 %)."),
    sprintf(paste0("Peupleraies (poste FP de la BD For\u00eat V2) : %s des pixels de l'AOI, en for\u00eat, composition feuillu, ",
                   "typ\u00e9es comme le reste (d\u00e9cision de Pascal du 2026-11-30 ; drapeau peupleraie)."), pc(v$peupleraie %in% TRUE)),
    sprintf("Hors for\u00eat (BD For\u00eat V2) : %s des pixels de l'AOI, sans type (drapeau hors_foret).", pc(v$hors_foret)),
    sprintf("Sans LiDAR : %s des pixels de l'AOI, sans type et sans couvert (drapeau sans_lidar).", pc(v$sans_lidar)),
    sprintf("Sans structure (for\u00eat, couvert absolu < %s %%, IFN p. 10 ; p. 28 : pas de structure) : %s des pixels de l'AOI, sans type (drapeau sans_structure).",
            100 * conf$structure_ifn$foret_ouverte$couvert_absolu_min, pc(v$sans_structure)),
    sprintf(paste0("Aucune marge de la cl\u00e9 : la souplesse est nulle, `entre_deux` ne se l\u00e8ve jamais ; les pixels de for\u00eat \u00e0 moins de ",
                   "%s points d'un seuil sont signal\u00e9s (drapeau pres_du_seuil) : %s des pixels de l'AOI."),
            format(100 * marge_seuil, decimal.mark = ","), pc(v$pres_du_seuil)),
    sprintf("Couverture LiDAR partielle (moins de la moiti\u00e9 du pixel vue, couvert rapport\u00e9 \u00e0 la part vue) : %s des pixels de l'AOI.", pc(v$couverture_partielle)),
    paste0("Composition : feuillu, conif\u00e8re ou mixte d'apr\u00e8s le poste de la BD For\u00eat V2, rendue dans composition.tif ; ",
           "les pixels sans composition (for\u00eat sans couvert arbor\u00e9) n'ont pas de classe."))
}

#' Contrôle de cohérence : « forêt ouverte » de la BD Forêt contre les types en forêt ouverte du LiDAR
#'
#' Croise, sur les pixels de forêt typés, le poste « Forêt ouverte » de la BD Forêt V2
#' (`ouverte_bdforet`) avec les types `*-FO` du LiDAR (couvert absolu de 10 % à 40 %). Les deux
#' sources sont indépendantes (photo-interprétation de la BD Forêt, nuage de points) mais ne
#' décrivent pas la même date ni la même unité (50 ares contre 707 m²) : c'est un **contrôle de
#' cohérence, pas une validation**. Rend la table de contingence, l'accord (part des pixels où
#' les deux disent la même chose) et le V de Cramér.
#'
#' @param carte `carte` d'un résultat de [executer_chaine_fournie()] (colonnes `type`,
#'   `ouverte_bdforet`).
#' @return Liste comme [controle_coherence()], plus `accord` (0 à 1) et `n`.
#' @export
controle_foret_ouverte <- function(carte) {
  verifier_colonnes(carte, c("type", "ouverte_bdforet"), "la carte")
  ok <- !is.na(carte$type)
  lidar <- ifelse(grepl("-FO$", carte$type), "ouverte (LiDAR)", "ferm\u00e9e (LiDAR)")
  bdf <- ifelse(carte$ouverte_bdforet %in% TRUE, "ouverte (BD For\u00eat)", "ferm\u00e9e (BD For\u00eat)")
  ct <- controle_coherence(ifelse(ok, lidar, NA), bdf, "BD For\u00eat V2, poste For\u00eat ouverte")
  t <- unclass(ct$tableau)
  case <- function(l, c) if (l %in% rownames(t) && c %in% colnames(t)) t[l, c] else 0
  # Base triviale : l'accord qu'aurait une carte qui dirait « tout fermé » (ou « tout ouvert »).
  ct$base_triviale <- if (ct$n > 0) max(colSums(t)) / ct$n else NA_real_
  ct$accord <- if (ct$n > 0) {
    (case("ouverte (LiDAR)", "ouverte (BD For\u00eat)") + case("ferm\u00e9e (LiDAR)", "ferm\u00e9e (BD For\u00eat)")) / ct$n
  } else NA_real_
  ct
}
