# AOI par commune (mission 019) : le contour d'une commune vient d'Admin Express (IGN), la
# SER se déduit du contour par la couche des SER de l'INRAE. Aucune valeur n'est inventée :
# le code INSEE est cherché dans la source, la SER doit être dans le référentiel.

URL_ADMIN_EXPRESS <- "https://data.geopf.fr/wfs/ows"
COUCHE_ADMIN_EXPRESS <- "ADMINEXPRESS-COG-CARTO.LATEST:commune"
URL_SER_INRAE <- "https://geodata.inrae.fr/geoserver/inrae/ows"
COUCHE_SER_INRAE <- "inrae:ser_l93"

# Lecture d'une requête WFS GetFeature en GeoJSON, rendue en `sf` en Lambert-93. C'est le
# seul accès réseau de ce fichier ; les tests le remplacent par un lecteur local (`lire`).
lire_wfs_sf <- function(url, couche, cql_filter = NULL, bbox = NULL) {
  requete <- c(service = "WFS", version = "2.0.0", request = "GetFeature", typeNames = couche,
               outputFormat = "application/json")
  if (!is.null(cql_filter)) requete[["cql_filter"]] <- cql_filter
  if (!is.null(bbox)) {
    requete[["bbox"]] <- paste0(paste(format(bbox, scientific = FALSE, trim = TRUE), collapse = ","),
                                ",urn:ogc:def:crs:EPSG::2154")
  }
  if (is.null(bbox) && is.null(cql_filter)) arreter("requête WFS sans filtre : refusée")
  if (!is.null(cql_filter)) requete[["srsName"]] <- "EPSG:2154"
  q <- paste(names(requete), vapply(requete, utils::URLencode, "", reserved = TRUE), sep = "=",
             collapse = "&")
  tmp <- tempfile(fileext = ".json")
  on.exit(unlink(tmp), add = TRUE)
  ok <- tryCatch(utils::download.file(paste0(url, "?", q), tmp, mode = "wb", quiet = TRUE),
                 error = function(e) conditionMessage(e))
  if (!identical(ok, 0L)) {
    arreter(sprintf("requête WFS refusée (%s, couche %s) : %s", url, couche,
                    if (is.character(ok)) ok else paste("code", ok)))
  }
  x <- sf::st_read(tmp, quiet = TRUE)
  if (is.na(sf::st_crs(x))) sf::st_crs(x) <- 2154
  sf::st_transform(x, 2154)
}

#' Contour d'une commune, depuis son code INSEE
#'
#' Interroge Admin Express (IGN, Géoplateforme, WFS `data.geopf.fr`, couche
#' `ADMINEXPRESS-COG-CARTO.LATEST:commune`, filtre sur `code_insee`) et rend le contour en
#' Lambert-93. Le code INSEE n'est jamais deviné : cinq caractères, présents dans la
#' source, sinon erreur. Les communes de Corse ont un code `2A…` ou `2B…`.
#'
#' @param code_insee Code INSEE à cinq caractères (chaîne ; `"21200"` pour Couchey).
#' @param lire Fonction `function(url, couche, cql_filter, bbox)` qui rend un `sf` ;
#'   par défaut la requête WFS (réseau). Les tests y mettent un lecteur local.
#' @return `sf` d'une ligne : `code_insee`, `nom`, `departement`, `superficie_ha`
#'   (calculée sur le contour), `source`.
#' @examples
#' \dontrun{
#' contour_commune("21200")
#' }
#' @export
contour_commune <- function(code_insee, lire = lire_wfs_sf) {
  if (!is.character(code_insee) || length(code_insee) != 1 ||
      !grepl("^([0-9]{2}|2[AB])[0-9]{3}$", code_insee)) {
    arreter(sprintf("code INSEE invalide (cinq caractères, en chaîne) : %s",
                    paste(format(code_insee), collapse = ", ")))
  }
  x <- lire(URL_ADMIN_EXPRESS, COUCHE_ADMIN_EXPRESS,
            cql_filter = sprintf("code_insee='%s'", code_insee), bbox = NULL)
  if (nrow(x) == 0) arreter(sprintf("code INSEE absent d'Admin Express : %s", code_insee))
  if (!all(c("code_insee", "nom_officiel") %in% names(x))) {
    arreter("réponse Admin Express sans `code_insee` ni `nom_officiel`")
  }
  x <- x[x$code_insee == code_insee, , drop = FALSE]
  if (nrow(x) == 0) arreter(sprintf("code INSEE absent d'Admin Express : %s", code_insee))
  geom <- sf::st_union(sf::st_make_valid(sf::st_geometry(x)))
  out <- sf::st_sf(code_insee = code_insee, nom = as.character(x$nom_officiel[1]),
                   departement = as.character(x$code_insee_du_departement[1] %||% NA_character_),
                   superficie_ha = as.numeric(sf::st_area(geom)) / 1e4,
                   source = paste0("IGN, Admin Express COG carto, WFS ", URL_ADMIN_EXPRESS,
                                   ", couche ", COUCHE_ADMIN_EXPRESS),
                   geometry = geom)
  out
}

#' SER d'une AOI, déduite de son contour
#'
#' Croise le contour avec la couche des sylvoécorégions de l'INRAE (GeoData, couche
#' `inrae:ser_l93`, attributs `codeser` et `NomSER`) et rend la part de chaque SER dans
#' l'AOI. Un code qui n'est pas dans le référentiel (`docs/referentiels/ser.md`) est une
#' **erreur**, pas une valeur manquante ([greco_de_ser()]). La SER retenue est la plus
#' étendue ; les autres sont rendues, pour que la carte les dise.
#'
#' @param aoi `sf` ou `sfc` (une AOI).
#' @param lire Voir [contour_commune()].
#' @return data.frame, une ligne par SER, de la plus étendue à la moins étendue :
#'   `code_ser`, `nom_ser`, `code_greco`, `ha`, `part` (0 à 1). Attribut `source`.
#' @export
ser_de_aoi <- function(aoi, lire = lire_wfs_sf) {
  if (!inherits(aoi, c("sf", "sfc"))) arreter("aoi doit être un objet sf ou sfc")
  zone <- sf::st_union(sf::st_make_valid(sf::st_transform(sf::st_geometry(aoi), 2154)))
  b <- sf::st_bbox(zone)
  ser <- lire(URL_SER_INRAE, COUCHE_SER_INRAE, cql_filter = NULL,
              bbox = c(b[["xmin"]], b[["ymin"]], b[["xmax"]], b[["ymax"]]))
  verifier_colonnes(ser, c("codeser", "NomSER"), "la couche des SER")
  ser <- ser[!is.na(ser$codeser) & ser$codeser != "-1", , drop = FALSE]
  ser <- sf::st_make_valid(sf::st_transform(ser, 2154))
  morceaux <- suppressWarnings(sf::st_intersection(ser, sf::st_sf(geometry = zone)))
  if (nrow(morceaux) == 0) arreter("AOI hors de toute SER")
  morceaux$ha <- as.numeric(sf::st_area(morceaux)) / 1e4
  tab <- stats::aggregate(ha ~ codeser, data = sf::st_drop_geometry(morceaux), FUN = sum)
  tab$nom_ser <- as.character(ser$NomSER[match(tab$codeser, ser$codeser)])
  tab <- tab[order(-tab$ha), , drop = FALSE]
  # Un code hors référentiel arrête ici (greco_de_ser refuse).
  greco <- greco_de_ser(tab$codeser)
  out <- data.frame(code_ser = tab$codeser, nom_ser = tab$nom_ser,
                    code_greco = unname(greco), ha = tab$ha, part = tab$ha / sum(tab$ha),
                    stringsAsFactors = FALSE)
  rownames(out) <- NULL
  attr(out, "source") <- paste0("INRAE, GeoData, WFS ", URL_SER_INRAE, ", couche ",
                                COUCHE_SER_INRAE, " (fiche 67044273-ec7e-4487-afe7-fa5dda5fa2bd)")
  out
}

#' AOI centrée sur une commune
#'
#' Contour de la commune ([contour_commune()]) élargi d'un tampon, et SER déduite
#' ([ser_de_aoi()]). C'est l'entrée de la chaîne pour une commune : `aoi_commune("21200",
#' 500)`.
#'
#' @param code_insee Code INSEE (chaîne de cinq caractères).
#' @param tampon_m Tampon autour du contour, en m (0 : le contour seul). **Provisoire** : 0.
#' @param lire Voir [contour_commune()].
#' @return `sf` d'une ligne : `code_insee`, `nom`, `tampon_m`, `ser` (la plus étendue),
#'   `nom_ser`, `part_ser`, `autres_ser` (texte, vide s'il n'y en a pas), `ha`,
#'   `source_contour`, `source_ser`. Attribut `parts_ser` : le tableau de [ser_de_aoi()].
#' @export
aoi_commune <- function(code_insee, tampon_m = 0, lire = lire_wfs_sf) {
  if (!is.numeric(tampon_m) || length(tampon_m) != 1 || !is.finite(tampon_m) || tampon_m < 0) {
    arreter("tampon_m doit être un nombre positif ou nul (m)")
  }
  commune <- contour_commune(code_insee, lire)
  geom <- sf::st_geometry(commune)
  if (tampon_m > 0) geom <- sf::st_buffer(geom, tampon_m)
  parts <- ser_de_aoi(geom, lire)
  autres <- parts[-1, , drop = FALSE]
  out <- sf::st_sf(
    code_insee = commune$code_insee, nom = commune$nom, tampon_m = tampon_m,
    ser = parts$code_ser[1], nom_ser = parts$nom_ser[1], part_ser = parts$part[1],
    autres_ser = if (nrow(autres) == 0) "" else paste(sprintf("%s (%s %%)", autres$code_ser,
                   format(round(100 * autres$part, 1), decimal.mark = ",")), collapse = ", "),
    ha = as.numeric(sf::st_area(geom)) / 1e4,
    source_contour = commune$source, source_ser = attr(parts, "source"),
    geometry = geom)
  attr(out, "parts_ser") <- parts
  out
}
