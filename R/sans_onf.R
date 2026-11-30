# Chaîne sans rasters de l'ONF (mission 019) : la hauteur et le couvert viennent du LiDAR HD
# de l'IGN, le relief du RGE ALTI ([telecharger_mnt_ign()]). Les couches de l'ONF
# ([couches_onf()]) sont absentes : chacune est dite dans la fiche et dans la couche de
# confiance. Rien ici ne remplace G, les parts de résineux ou de gros bois : sans elles, les
# conditions de la clé qui les citent sont neutralisées (voir [executer_chaine_fournie()]).

#' Grille de 26,6 m sur une AOI
#'
#' Grille de pixels carrés en Lambert-93 qui couvre le rectangle englobant de l'AOI
#' (ADR 0005). Là où les rasters de l'ONF existent, la grille doit être la leur
#' ([lire_parametres_lidar()]) ; ailleurs l'origine n'est pas encore fixée par l'ADR : ici
#' le point (0, 0) de Lambert-93, **provisoire**, donc des pixels aux multiples de 26,6 m.
#'
#' @param aoi `sf` ou `sfc` (Lambert-93 après transformation).
#' @param resolution Côté du pixel, en m. **Provisoire** : 26,6 (ADR 0005).
#' @param origine Coin de la grille `c(x, y)`, en m. **Provisoire** : `c(0, 0)`.
#' @return Gabarit : liste `xmin`, `xmax`, `ymin`, `ymax`, `resolution` (deux valeurs),
#'   `crs`, comme l'attribut `gabarit` de [lire_parametres_lidar()].
#' @export
grille_aoi <- function(aoi, resolution = 26.6, origine = c(0, 0)) {
  if (!inherits(aoi, c("sf", "sfc"))) arreter("aoi doit \u00eatre un objet sf ou sfc")
  if (!is.numeric(resolution) || length(resolution) != 1 || !is.finite(resolution) || resolution <= 0) {
    arreter("resolution doit \u00eatre strictement positive (m)")
  }
  b <- sf::st_bbox(sf::st_transform(sf::st_geometry(aoi), 2154))
  x0 <- origine[1] + floor((b[["xmin"]] - origine[1]) / resolution) * resolution
  y0 <- origine[2] + floor((b[["ymin"]] - origine[2]) / resolution) * resolution
  x1 <- origine[1] + ceiling((b[["xmax"]] - origine[1]) / resolution) * resolution
  y1 <- origine[2] + ceiling((b[["ymax"]] - origine[2]) / resolution) * resolution
  list(xmin = x0, xmax = x1, ymin = y0, ymax = y1, resolution = rep(resolution, 2),
       crs = terra::crs("EPSG:2154"))
}

#' Comptes de premiers retours par pixel et par classe de hauteur
#'
#' Pour une dalle de nuage de points **déjà normalisée** (hauteur au-dessus du sol), compte
#' les premiers retours des classes gardées par pixel et par classe de `pas_m` de hauteur.
#' Les comptes de plusieurs dalles s'additionnent exactement ([metriques_hauteur()]) : un
#' pixel coupé par la limite de deux dalles reçoit les comptes des deux.
#'
#' @param points data.frame : `cellule` (numéro de pixel), `Z` (hauteur, m),
#'   `ReturnNumber`, `Classification`.
#' @param pas_m Largeur d'une classe de hauteur, en m. **Provisoire** : 0,5.
#' @param hmax_m Hauteur au-delà de laquelle les retours sont ramenés dans la dernière
#'   classe, en m. **Provisoire** : 60.
#' @param classes Classes de points gardées. **Provisoire** : 1 à 5 (sol compris : un
#'   pixel nu reste un pixel).
#' @return data.frame : `cellule`, `classe` (indice de la classe de hauteur, 0 pour
#'   `[0, pas_m[`), `n`.
#' @export
comptes_hauteurs <- function(points, pas_m = 0.5, hmax_m = 60, classes = 1:5) {
  verifier_colonnes(points, c("cellule", "Z", "ReturnNumber", "Classification"), "les points")
  garde <- points$ReturnNumber == 1 & points$Classification %in% classes &
    !is.na(points$cellule) & !is.na(points$Z)
  if (!any(garde)) return(data.frame(cellule = integer(0), classe = integer(0), n = integer(0)))
  z <- pmin(pmax(as.numeric(points$Z[garde]), 0), hmax_m - 1e-9)
  t <- table(cellule = as.integer(points$cellule[garde]), classe = as.integer(floor(z / pas_m)))
  d <- as.data.frame(t, stringsAsFactors = FALSE)
  d <- d[d$Freq > 0, , drop = FALSE]
  out <- data.frame(cellule = as.integer(d$cellule), classe = as.integer(d$classe), n = as.integer(d$Freq))
  rownames(out) <- NULL
  out
}

#' Hauteur dominante et couvert par pixel, depuis les comptes de hauteurs
#'
#' Additionne les comptes de [comptes_hauteurs()] (plusieurs dalles) et rend, par pixel :
#' - `h_dom` : hauteur du quantile `quantile` des premiers retours, en m (milieu de la
#'   classe où le quantile tombe) ;
#' - `couvert` : part des premiers retours à `seuil_couvert_m` ou plus de hauteur (0 à 1) ;
#' - `n_premiers` : nombre de premiers retours.
#'
#' Ces deux variables sont **provisoires** et **ne sont pas** celles de l'ONF : `h_dom`
#' n'est pas la hauteur dominante au sens de l'inventaire (arbres les plus hauts à
#' l'hectare, que 707 m² ne permettent pas), `couvert` n'est pas son taux de couvert. Un
#' pixel sous `min_retours` premiers retours reste vide.
#'
#' @param comptes data.frame de [comptes_hauteurs()] (ou plusieurs, liés par `rbind`).
#' @param pas_m Largeur d'une classe de hauteur, celle de [comptes_hauteurs()].
#' @param quantile Quantile de `h_dom`. **Provisoire** : 0,95.
#' @param seuil_couvert_m Hauteur à partir de laquelle un retour compte comme couvert, en
#'   m. **Provisoire** : 2.
#' @param min_retours Minimum de premiers retours par pixel. **Provisoire** : 20.
#' @return data.frame : `cellule`, `h_dom`, `couvert`, `n_premiers`.
#' @export
metriques_hauteur <- function(comptes, pas_m = 0.5, quantile = 0.95, seuil_couvert_m = 2,
                              min_retours = 20) {
  verifier_colonnes(comptes, c("cellule", "classe", "n"), "les comptes")
  if (nrow(comptes) == 0) {
    return(data.frame(cellule = integer(0), h_dom = numeric(0), couvert = numeric(0),
                      n_premiers = integer(0)))
  }
  somme <- stats::aggregate(n ~ cellule + classe, data = comptes, FUN = sum)
  somme <- somme[order(somme$cellule, somme$classe), , drop = FALSE]
  seuil_classe <- ceiling(seuil_couvert_m / pas_m)
  par_cellule <- split(somme, somme$cellule)
  lignes <- lapply(par_cellule, function(d) {
    n <- sum(d$n)
    if (n < min_retours) return(c(h = NA_real_, c = NA_real_, n = n))
    cum <- cumsum(d$n) / n
    k <- which(cum >= quantile)[1]
    c(h = (d$classe[k] + 0.5) * pas_m, c = sum(d$n[d$classe >= seuil_classe]) / n, n = n)
  })
  m <- do.call(rbind, lignes)
  out <- data.frame(cellule = as.integer(names(par_cellule)), h_dom = m[, "h"],
                    couvert = m[, "c"], n_premiers = as.integer(m[, "n"]))
  rownames(out) <- NULL
  out
}

#' Comptes de hauteurs d'une dalle LiDAR HD
#'
#' Lit une dalle (LAS, LAZ ou COPC), la normalise avec lasR (triangulation des points de
#' sol, classe 2) et rend les comptes de [comptes_hauteurs()] sur les pixels de `gabarit`.
#' Une dalle à la fois, sans tampon (comme [couvert_strates_dalle()]) ; lasR est en
#' Suggests et il faut GDAL.
#'
#' @param fichier Chemin d'une dalle.
#' @param gabarit Grille des pixels ([grille_aoi()]).
#' @param ncores Cœurs donnés à lasR ; `NULL` : réglage de lasR.
#' @inheritParams comptes_hauteurs
#' @return data.frame de [comptes_hauteurs()].
#' @export
hauteurs_dalle <- function(fichier, gabarit, pas_m = 0.5, hmax_m = 60, classes = 1:5,
                           ncores = NULL) {
  if (!requireNamespace("lasR", quietly = TRUE)) {
    arreter(paste0("lasR n'est pas install\u00e9 : le nuage de points ne peut pas \u00eatre lu ",
                   "(installation depuis r-universe, voir le README)"))
  }
  if (length(fichier) != 1) arreter("une seule dalle \u00e0 la fois (fichier de longueur 1)")
  if (!file.exists(fichier)) arreter(sprintf("dalle introuvable : %s", fichier))
  grille <- grille_strates(gabarit)
  sol <- lasR::triangulate(filter = lasR::keep_ground())
  normalise <- lasR::transform_with(sol, "-")
  rappel <- lasR::callback(function(d) {
    pts <- data.frame(cellule = cellules_xy(grille, d$X, d$Y), Z = d$Z,
                      ReturnNumber = d$ReturnNumber, Classification = d$Classification)
    comptes_hauteurs(pts, pas_m, hmax_m, classes)
  }, expose = "xyzrc", no_las_update = TRUE)
  args <- list(sol + normalise + rappel, on = fichier, progress = FALSE)
  if (!is.null(ncores)) args$ncores <- ncores
  res <- do.call(lasR::exec, args)
  if (!is.data.frame(res)) {
    morceaux <- Filter(is.data.frame, if (is.list(res)) res else list())
    if (length(morceaux) == 0) arreter("lasR n'a rendu aucun compte pour cette dalle")
    res <- do.call(rbind, morceaux)
  }
  res
}

#' Couches de l'ONF absentes, et ce qui les remplace
#'
#' @param couches Table de branchement ([couches_onf()]).
#' @return data.frame : `fichier`, `variable`, `remplacement` (texte ; `NA` : rien ne la
#'   remplace, la variable est absente de la chaîne).
#' @export
couches_onf_absentes <- function(couches = couches_onf()) {
  rempl <- c(h_dom = paste0("h_dom du LiDAR HD de l'IGN (quantile des premiers retours, ",
                            "provisoire, non calibr\u00e9)"),
             couvert = "couvert du LiDAR HD de l'IGN (part des premiers retours hauts, provisoire)")
  data.frame(fichier = couches$fichier, variable = couches$variable,
             remplacement = unname(rempl[couches$variable]), stringsAsFactors = FALSE)
}

#' Variables de la chaîne sans les rasters de l'ONF
#'
#' Met en forme, comme [lire_parametres_lidar()], les pixels de l'AOI avec `h_dom` et
#' `couvert` tirés du LiDAR HD ([metriques_hauteur()]), sans aucune couche de l'ONF. Les
#' variables de l'ONF (`G`, `part_resineux`, `part_gb`, `famille`, `typo_etage`, `N`)
#' n'existent pas : la chaîne les neutralise. Les pixels de l'AOI sans mesure (sous le
#' minimum de retours) sont écartés. **Pas de masque forestier** ici : tout pixel mesuré est
#' gardé, forêt ou non (la BD Forêt n'est pas branchée).
#'
#' @param metriques data.frame de [metriques_hauteur()] (`cellule`, `h_dom`, `couvert`).
#' @param gabarit Grille des pixels ([grille_aoi()]).
#' @param aoi `NULL` ou `sf` : seuls les pixels dont le centre tombe dedans sont gardés.
#' @param couches Table de branchement des couches de l'ONF qui n'ont pas été trouvées.
#' @return data.frame comme [lire_parametres_lidar()] (`i`, `j`, `x`, `y`, `h_dom`,
#'   `couvert`, `non_precomptable`, `part_pb_absente`), avec les attributs `gabarit`,
#'   `couches` (table vide : aucun jeu de producteur) et `couches_absentes`
#'   ([couches_onf_absentes()]).
#' @export
variables_sans_onf <- function(metriques, gabarit, aoi = NULL, couches = couches_onf()) {
  verifier_colonnes(metriques, c("cellule", "h_dom", "couvert"), "les m\u00e9triques")
  g <- grille_strates(gabarit)
  m <- metriques[!is.na(metriques$h_dom) & !is.na(metriques$couvert), , drop = FALSE]
  if (nrow(m) == 0) arreter("aucun pixel mesur\u00e9 dans l'emprise")
  lig <- (m$cellule - 1L) %/% g$ncol
  col <- (m$cellule - 1L) %% g$ncol
  out <- data.frame(i = as.integer(col), j = as.integer(g$nrow - 1L - lig),
                    x = g$xmin + (col + 0.5) * g$res[1], y = g$ymax - (lig + 0.5) * g$res[2],
                    h_dom = as.numeric(m$h_dom), couvert = as.numeric(m$couvert))
  if (!is.null(aoi)) out <- out[pixels_dans_aoi(out, aoi), , drop = FALSE]
  if (nrow(out) == 0) arreter("aucun pixel mesur\u00e9 dans l'AOI")
  out <- out[order(out$j, out$i), , drop = FALSE]
  rownames(out) <- NULL
  out$non_precomptable <- FALSE
  out$part_pb_absente <- TRUE
  attr(out, "gabarit") <- list(xmin = g$xmin, xmax = g$xmin + g$ncol * g$res[1],
                               ymin = g$ymax - g$nrow * g$res[2], ymax = g$ymax,
                               resolution = g$res, crs = gabarit$crs %||% terra::crs("EPSG:2154"))
  attr(out, "couches") <- couches[0, , drop = FALSE]
  attr(out, "couches_absentes") <- couches_onf_absentes(couches)
  out
}

#' Titre d'un rapport ou d'une carte sans typologie locale
#'
#' Quand la clé n'est pas celle de la SER, le titre le dit : « non calibré pour la SER
#' <code> ». Le code doit être dans le référentiel ([greco_de_ser()]).
#'
#' @param titre Titre de l'AOI.
#' @param ser Code de la SER.
#' @param calibre `TRUE` : le titre est rendu tel quel.
#' @return Une chaîne.
#' @export
titre_non_calibre <- function(titre, ser, calibre = FALSE) {
  if (isTRUE(calibre)) return(titre)
  greco_de_ser(ser)
  sprintf("%s \u2014 non calibr\u00e9 pour la SER %s", titre, ser)
}

URL_LIDAR_HD <- "https://data.geopf.fr/wfs/ows"
COUCHE_LIDAR_HD <- "IGNF_LIDAR-HD_METADONNEE:metadata"

#' Dalles LiDAR HD de l'IGN sur une AOI
#'
#' Interroge l'index des dalles (Géoplateforme, WFS, couche
#' `IGNF_LIDAR-HD_METADONNEE:metadata`) sur le rectangle de l'AOI, garde celles dont
#' l'intérieur coupe son contour ([dalles_sur_aoi()]). Chaque dalle porte l'adresse de son
#' modèle numérique de hauteur de canopée (`url_mnh`, 0,5 m, Lambert-93) et de son nuage
#' de points (`url_npl`). Aucun téléchargement ici.
#'
#' @param aoi `sf` ou `sfc`.
#' @param lire Voir [contour_commune()].
#' @return `sf` des dalles : `url_mnh`, `url_npl`, `coordonnees_nw` et leur emprise.
#' @export
dalles_lidar_hd <- function(aoi, lire = lire_wfs_sf) {
  if (!inherits(aoi, c("sf", "sfc"))) arreter("aoi doit \u00eatre un objet sf ou sfc")
  zone <- sf::st_union(sf::st_make_valid(sf::st_transform(sf::st_geometry(aoi), 2154)))
  b <- sf::st_bbox(zone)
  d <- lire(URL_LIDAR_HD, COUCHE_LIDAR_HD, cql_filter = NULL,
            bbox = c(b[["xmin"]], b[["ymin"]], b[["xmax"]], b[["ymax"]]))
  verifier_colonnes(d, "url_mnh", "l'index des dalles LiDAR HD")
  if (isTRUE(attr(d, "tronque"))) arreter("index des dalles LiDAR HD tronqu\u00e9 par le plafond du service WFS : des dalles manqueraient")
  d <- d[!is.na(d$url_mnh), , drop = FALSE]
  d <- dalles_sur_aoi(d, zone)
  rownames(d) <- NULL
  d
}

#' Télécharger les MNH LiDAR HD d'une liste de dalles
#'
#' Télécharge `url_mnh` de chaque dalle (GeoTIFF flottant, 0,5 m, environ 16 Mo) dans
#' `dossier` ; les fichiers déjà présents ne sont pas retéléchargés. Un hôte qui refuse
#' arrête la fonction.
#'
#' @param dalles `sf` de [dalles_lidar_hd()].
#' @param dossier Dossier de téléchargement, **hors du dépôt**.
#' @param champ Colonne d'adresses à télécharger : `"url_mnh"` (défaut), `"url_mnt"` (modèle
#'   de terrain 0,5 m) ou `"url_npl"` (nuage de points COPC, environ 100 Mo la dalle).
#' @return Chemins des fichiers, avec l'attribut `octets` (volume total) et `hotes`.
#' @export
telecharger_mnh_lidar_hd <- function(dalles, dossier, champ = "url_mnh") {
  verifier_colonnes(dalles, champ, "les dalles")
  dalles$url_mnh <- dalles[[champ]]
  dir.create(dossier, recursive = TRUE, showWarnings = FALSE)
  nom <- sub("\\?.*$", "", basename(dalles$url_mnh))
  chemins <- file.path(dossier, nom)
  for (k in seq_along(chemins)) {
    if (file.exists(chemins[k]) && file.size(chemins[k]) > 0) next
    tmp <- paste0(chemins[k], ".part")
    ok <- tryCatch(utils::download.file(dalles$url_mnh[k], tmp, mode = "wb", quiet = TRUE),
                   error = function(e) conditionMessage(e))
    if (!identical(ok, 0L)) {
      unlink(tmp)
      arreter(sprintf("t\u00e9l\u00e9chargement du MNH refus\u00e9 (%s) : %s", dalles$url_mnh[k],
                      if (is.character(ok)) ok else paste("code", ok)))
    }
    file.rename(tmp, chemins[k])
  }
  attr(chemins, "octets") <- sum(file.size(chemins))
  attr(chemins, "hotes") <- unique(sub("^https?://([^/]+)/.*$", "\\1", dalles$url_mnh))
  chemins
}

#' Comptes de hauteurs d'un MNH
#'
#' Alternative à [hauteurs_dalle()] quand on part du modèle numérique de hauteur de
#' canopée (MNH) de l'IGN, produit de son LiDAR HD, plutôt que du nuage : chaque cellule
#' du MNH compte comme un retour, à sa hauteur, dans le pixel de `gabarit` qui contient
#' son centre. Les cellules vides ou négatives sont ignorées ou ramenées à 0. Le résultat
#' a la forme de [comptes_hauteurs()], donc [metriques_hauteur()] s'applique.
#'
#' **Ce n'est pas la même mesure que [hauteurs_dalle()]** : le MNH est une surface
#' (hauteur du sommet), pas des premiers retours ; le couvert qui en sort est la part de la
#' surface à `seuil_couvert_m` ou plus. Le rapport le dit.
#'
#' @param fichier Chemin d'un MNH (GeoTIFF).
#' @param gabarit Grille des pixels ([grille_aoi()]).
#' @inheritParams comptes_hauteurs
#' @return data.frame de [comptes_hauteurs()].
#' @export
hauteurs_mnh <- function(fichier, gabarit, pas_m = 0.5, hmax_m = 60) {
  if (!file.exists(fichier)) arreter(sprintf("MNH introuvable : %s", fichier))
  r <- terra::rast(fichier)
  grille <- grille_strates(gabarit)
  v <- terra::values(r, mat = FALSE)
  ok <- which(!is.na(v) & v > -50 & v < 500)
  if (length(ok) == 0) return(comptes_hauteurs(data.frame(cellule = integer(0), Z = numeric(0),
                                                        ReturnNumber = integer(0),
                                                        Classification = integer(0))))
  xy <- terra::xyFromCell(r, ok)
  pts <- data.frame(cellule = cellules_xy(grille, xy[, 1], xy[, 2]), Z = v[ok],
                    ReturnNumber = 1L, Classification = 1L)
  comptes_hauteurs(pts, pas_m, hmax_m)
}
