# Mission 019 : AOI par commune, SER deduite, chaine sans rasters de l'ONF, titre « non calibre ».
# Les tests ne touchent pas au reseau : un lecteur local rejoue deux extraits reels, simplifies
# (fixtures/couchey_admin_express.geojson : Admin Express, commune 21200 ; fixtures/ser_couchey.geojson :
# couche inrae:ser_l93 decoupee autour de la commune). Aucune valeur n'est celle d'un calcul reel.

lecteur_local <- function(url, couche, cql_filter = NULL, bbox = NULL) {
  if (grepl("ADMINEXPRESS", couche)) {
    x <- sf::st_read(testthat::test_path("fixtures", "couchey_admin_express.geojson"), quiet = TRUE)
    if (!is.null(cql_filter)) {
      code <- sub("^code_insee='(.*)'$", "\\1", cql_filter)
      x <- x[x$code_insee == code, , drop = FALSE]
    }
    return(sf::st_transform(x, 2154))
  }
  sf::st_transform(sf::st_read(testthat::test_path("fixtures", "ser_couchey.geojson"), quiet = TRUE), 2154)
}

test_that("contour d'une commune : le code INSEE est cherche dans la source, jamais devine", {
  c1 <- contour_commune("21200", lecteur_local)
  expect_identical(c1$nom, "Couchey")
  expect_identical(c1$code_insee, "21200")
  expect_equal(sf::st_crs(c1)$epsg, 2154L)
  expect_gt(c1$superficie_ha, 1200)
  expect_lt(c1$superficie_ha, 1300)
  expect_match(c1$source, "Admin Express")
  expect_erreur(contour_commune("21201", lecteur_local), "absent d'Admin Express")
  expect_erreur(contour_commune("2120", lecteur_local), "invalide")
  expect_erreur(contour_commune(21200, lecteur_local), "invalide")
})

test_that("SER deduite du contour : la plus etendue, les autres dites, code du referentiel", {
  a <- aoi_commune("21200", lire = lecteur_local)
  expect_identical(a$ser, "C20")
  expect_identical(a$nom_ser, "Plateaux calcaires du Nord-Est")
  expect_gt(a$part_ser, 0.8)
  expect_lt(a$part_ser, 0.95)
  expect_match(a$autres_ser, "C51")
  parts <- attr(a, "parts_ser")
  expect_equal(sum(parts$part), 1, tolerance = 1e-9)
  expect_identical(unname(greco_de_ser(a$ser)), "C")
  expect_identical(parts$code_greco, c("C", "C"))
})

test_that("un code SER hors du referentiel est une erreur, pas une valeur manquante", {
  faux <- function(url, couche, cql_filter = NULL, bbox = NULL) {
    x <- lecteur_local(url, couche, cql_filter, bbox)
    if (grepl("ser_l93", couche)) x$codeser[x$codeser == "C20"] <- "Z99"
    x
  }
  expect_erreur(aoi_commune("21200", lire = faux), "hors du r.f.rentiel")
})

test_that("le tampon agrandit l'AOI et refuse une valeur negative", {
  a0 <- aoi_commune("21200", 0, lecteur_local)
  a5 <- aoi_commune("21200", 500, lecteur_local)
  expect_gt(a5$ha, a0$ha)
  expect_erreur(aoi_commune("21200", -1, lecteur_local), "tampon_m")
})

test_that("grille de 26,6 m : couvre l'AOI, alignee sur l'origine", {
  a <- aoi_commune("21200", 0, lecteur_local)
  g <- grille_aoi(a)
  b <- sf::st_bbox(a)
  expect_lte(g$xmin, b[["xmin"]]); expect_gte(g$xmax, b[["xmax"]])
  expect_lte(g$ymin, b[["ymin"]]); expect_gte(g$ymax, b[["ymax"]])
  expect_equal(g$xmin %% 26.6, 0, tolerance = 1e-6)
  expect_equal((g$xmax - g$xmin) / 26.6, round((g$xmax - g$xmin) / 26.6), tolerance = 1e-9)
  expect_equal(g$resolution, c(26.6, 26.6))
})

test_that("metriques de hauteur : h95 et couvert depuis les comptes, additifs entre dalles", {
  # Cellule 1 : 100 retours a 10,25 m (classe 20). Cellule 2 : 50 au sol, 50 a 20,25 m.
  # Cellule 3 : trop peu de retours.
  pts <- data.frame(cellule = c(rep(1L, 100), rep(2L, 100), rep(3L, 5)),
                    Z = c(rep(10.3, 100), rep(0.1, 50), rep(20.3, 50), rep(5, 5)),
                    ReturnNumber = 1L, Classification = 1L)
  cmp <- comptes_hauteurs(pts)
  m <- metriques_hauteur(cmp)
  expect_equal(m$h_dom[m$cellule == 1], 10.25)
  expect_equal(m$couvert[m$cellule == 1], 1)
  expect_equal(m$h_dom[m$cellule == 2], 20.25)
  expect_equal(m$couvert[m$cellule == 2], 0.5)
  expect_true(is.na(m$h_dom[m$cellule == 3]))
  # Deux dalles qui se partagent la cellule 1 : meme resultat que d'un seul bloc.
  moitie <- list(comptes_hauteurs(pts[1:50, ]), comptes_hauteurs(pts[51:100, ]))
  m2 <- metriques_hauteur(rbind(moitie[[1]], moitie[[2]]), min_retours = 20)
  expect_equal(m2$h_dom, 10.25)
  # Seuls les premiers retours des classes gardees comptent.
  autres <- pts[1:100, ]; autres$ReturnNumber <- 2L
  expect_equal(nrow(comptes_hauteurs(autres)), 0L)
})

pixels_lidar_synthetiques <- function() {
  a <- aoi_commune("21200", 0, lecteur_local)
  g <- grille_aoi(a)
  n <- terra::ncell(terra::rast(xmin = g$xmin, xmax = g$xmax, ymin = g$ymin, ymax = g$ymax,
                                resolution = 26.6, crs = "EPSG:2154"))
  set.seed(1)
  cel <- sort(sample(n, 400))
  list(aoi = a, gabarit = g,
       metriques = data.frame(cellule = cel, h_dom = runif(400, 8, 28), couvert = runif(400, 0.3, 1),
                              n_premiers = 100L))
}

test_that("variables sans ONF : i, j, x, y justes, couches de l'ONF dites absentes", {
  p <- pixels_lidar_synthetiques()
  v <- variables_sans_onf(p$metriques, p$gabarit)
  expect_setequal(c("i", "j", "x", "y", "h_dom", "couvert", "non_precomptable", "part_pb_absente"), names(v))
  expect_false("G" %in% names(v))
  # Un point connu : le centre du pixel tombe dans la cellule de depart.
  g <- grille_strates(p$gabarit)
  k <- 17L
  cel <- p$metriques$cellule[k]
  ligne <- v[v$h_dom == p$metriques$h_dom[k], ]
  expect_equal(cellules_xy(g, ligne$x, ligne$y), cel)
  expect_equal(attr(v, "gabarit")$resolution, c(26.6, 26.6))
  ab <- attr(v, "couches_absentes")
  expect_setequal(ab$fichier, couches_onf()$fichier)
  expect_true(is.na(ab$remplacement[ab$variable == "G"]))
  expect_false(is.na(ab$remplacement[ab$variable == "h_dom"]))
  expect_equal(nrow(attr(v, "couches")), 0L)
})

test_that("chaine sans ONF : tourne, dit chaque couche absente, leve le drapeau sans_onf", {
  p <- pixels_lidar_synthetiques()
  v <- variables_sans_onf(p$metriques, p$gabarit, aoi = p$aoi)
  conf <- lire_configuration(chemin_config_exemple(), SER_EXEMPLE)
  res <- executer_chaine_fournie(v, conf)
  expect_s3_class(res, "typo_resultat")
  expect_true(all(res$carte$sans_onf))
  decl <- res$fiche_validation$declarations
  for (f in couches_onf()$fichier) expect_true(any(grepl(f, decl, fixed = TRUE)), info = f)
  expect_true(any(grepl("remplac", decl) & grepl("H0_lidar.tif", decl, fixed = TRUE)))
  expect_true(any(grepl("Pas de masque forestier", decl)))
  expect_true(any(grepl("neutralis", decl)))
  # Livrables : le drapeau est dans la couche de confiance.
  dossier <- file.path(tempdir(), "sans_onf_livrables")
  ecrire_livrables(res, dossier)
  conf_tif <- terra::rast(file.path(dossier, "confiance.tif"))
  expect_true("sans_onf" %in% names(conf_tif))
  expect_equal(max(terra::values(conf_tif[["sans_onf"]]), na.rm = TRUE), 1)
  expect_true("sans_onf" %in% etiquettes_drapeaux()$couche)
})

test_that("chaine sans ONF : une cle vide arrete la chaine (pas de carte sans typologie)", {
  p <- pixels_lidar_synthetiques()
  v <- variables_sans_onf(p$metriques, p$gabarit)
  conf <- lire_configuration(chemin_config_exemple(), SER_EXEMPLE)
  conf$cle$types <- list()
  expect_erreur(executer_chaine_fournie(v, conf), "cl. de types vide")
})

test_that("titre « non calibre pour la SER » : dit, avec un code du referentiel", {
  expect_identical(titre_non_calibre("Couchey", "C20"), "Couchey — non calibré pour la SER C20")
  expect_identical(titre_non_calibre("Couchey", "C20", calibre = TRUE), "Couchey")
  expect_erreur(titre_non_calibre("Couchey", "Z99"), "hors du r.f.rentiel")
})

test_that("dalles LiDAR HD : seules celles qui coupent le contour sont gardees", {
  carre <- function(x0, y0) sf::st_polygon(list(rbind(c(x0, y0), c(x0 + 1000, y0), c(x0 + 1000, y0 + 1000),
                                                       c(x0, y0 + 1000), c(x0, y0))))
  a <- aoi_commune("21200", 0, lecteur_local)
  b <- sf::st_bbox(a)
  dedans <- carre(floor(b[["xmin"]] / 1000) * 1000 + 2000, floor(b[["ymin"]] / 1000) * 1000 + 2000)
  loin <- carre(b[["xmin"]] - 50000, b[["ymin"]] - 50000)
  idx <- sf::st_sf(url_mnh = c("https://exemple.invalide/dedans.tif", "https://exemple.invalide/loin.tif"),
                   url_npl = NA_character_, geometry = sf::st_sfc(dedans, loin, crs = 2154))
  lire <- function(url, couche, cql_filter = NULL, bbox = NULL) idx
  # Le rectangle de la commune contient la premiere dalle ; son contour la coupe-t-il ?
  d <- dalles_lidar_hd(a, lire)
  expect_false("https://exemple.invalide/loin.tif" %in% d$url_mnh)
  expect_lte(nrow(d), 1L)
})

test_that("MNH : une cellule compte dans le pixel qui contient son centre", {
  g <- list(xmin = 26.6 * 100, xmax = 26.6 * 102, ymin = 26.6 * 200, ymax = 26.6 * 202,
            resolution = c(26.6, 26.6), crs = terra::crs("EPSG:2154"))
  # MNH de 0,5 m : 25 m de haut dans le pixel du coin nord-ouest (colonne 0, ligne 0), 1 m ailleurs.
  r <- terra::rast(xmin = g$xmin, xmax = g$xmax, ymin = g$ymin, ymax = g$ymax, resolution = 0.5,
                   crs = "EPSG:2154")
  terra::values(r) <- 1
  xy <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
  terra::values(r)[xy[, 1] < g$xmin + 26.6 & xy[, 2] > g$ymax - 26.6] <- 25
  f <- tempfile(fileext = ".tif")
  terra::writeRaster(r, f)
  cmp <- hauteurs_mnh(f, g)
  expect_equal(sum(cmp$n), terra::ncell(r))
  # Le pixel 1 (nord-ouest) recoit sa part de cellules a 25 m, et ses voisins n'en recoivent pas.
  m <- metriques_hauteur(cmp, min_retours = 1)
  expect_equal(max(m$h_dom), 25.25)
  expect_equal(m$cellule[which.max(m$h_dom)], 1L)
  expect_erreur(hauteurs_mnh(tempfile(fileext = ".tif"), g), "introuvable")
})

# --- Clé générique nationale (structure IFN), mission 019 reprise ---

chemin_generique <- function() {
  racine <- normalizePath(testthat::test_path("..", ".."))
  f <- file.path(racine, "inst", "extdata", "config", "generique-ifn.json")
  if (!file.exists(f)) f <- system.file("extdata", "config", "generique-ifn.json", package = "typopeuplement")
  f
}

test_that("cle generique IFN : seuils et pages de la methodologie 2023", {
  c1 <- lire_configuration(chemin_generique(), "C20")
  s <- c1$structure_ifn
  expect_equal(s$hauteur_reference$nombre_plus_hauts_arbres, 10)
  expect_equal(s$hauteur_reference$rapport_exclusion, 2 / 3)
  expect_equal(s$hauteur_reference$page, 28)
  expect_equal(s$strate_haute$rapport_hauteur_reference, 2 / 3)
  expect_equal(s$strate_basse$hauteur_min_m, 2)
  expect_equal(s$sous_etage$couvert_relatif, 0.25)
  expect_equal(s$sous_etage$page, 28)
  expect_equal(s$foret_fermee$couvert_absolu_min, 0.4)
  expect_setequal(unlist(s$foret_fermee$pages), c(10, 28))
  expect_equal(c1$composition$part_min, 0.75)
  expect_equal(c1$composition$page, 32)
  # Les trois modalites sans seuil chiffre ne sont pas produites ; les deux autres le sont.
  prod <- vapply(s$modalites, function(m) isTRUE(m$produite), logical(1))
  expect_equal(sum(prod), 2L)
  expect_equal(sum(!prod), 3L)
  # Aucun type hors IFN, aucun seuil de capital : trois types, deux variables seulement.
  expect_setequal(codes_cle(c1$cle), c("FO", "SV-SANS", "SV-AVEC"))
  expect_setequal(variables_cle(c1$cle), c("couvert_absolu", "sous_etage_rel"))
  # Valable pour toute SER du referentiel, pas pour un code inconnu.
  expect_silent(lire_configuration(chemin_generique(), "H10"))
  expect_erreur(lire_configuration(chemin_generique(), "Z99"), "inconnue")
})

test_that("cle generique IFN : forets ouverte, sans sous-etage, avec sous-etage (cas factices)", {
  c1 <- lire_configuration(chemin_generique(), "C20")
  v <- data.frame(couvert_absolu = c(0.2, 0.4, 0.9, 0.9, 0.9), sous_etage_rel = c(0.9, 0.1, 0.1, 0.25, 0.6))
  p <- appartenances_types(c1$cle, v)
  type <- names(p)[apply(as.matrix(p), 1, which.max)]
  # 40 % : forêt fermée (p. 10 : « au moins égal à 40 % ») ; 25 % : avec sous-étage (limite incluse).
  expect_identical(type, c("FO", "SV-SANS", "SV-SANS", "SV-AVEC", "SV-AVEC"))
})

test_that("cellules et structure IFN : hauteur de reference, strates, sous-etage (cas factices)", {
  # Pixel de 26,6 m dans une grille a l'origine : cellules de 1 m, x de 0 a 25.
  g <- list(xmin = 0, xmax = 26.6, ymin = 0, ymax = 26.6, resolution = c(26.6, 26.6), crs = terra::crs("EPSG:2154"))
  # 100 cellules a 30 m, 100 cellules a 10 m (sous-etage), 20 cellules a 18 m (> 2/3 de 25 = 16,7 ? non, voir H).
  pts <- rbind(
    data.frame(cx = 0:9, cy = 0L, Z = 30), data.frame(cx = 0:9, cy = 1L, Z = 30),
    # Sous-etage sous le houppier : meme cellules, retours a 8 m.
    data.frame(cx = 0:9, cy = 0L, Z = 8), data.frame(cx = 0:9, cy = 1L, Z = 8),
    # Cellules a 8 m seul (sous-etage sans houppier).
    data.frame(cx = 0:9, cy = 5L, Z = 8))
  cel <- cellules_depuis_hauteurs(pts)
  expect_equal(nrow(cel), 30L)
  expect_equal(max(cel$zmax), 30)
  s <- structure_ifn_pixels(cel, g)
  # 20 cellules a 30 m : les 10 plus hauts font 30 m, h_ref = 30 ; 2/3 -> 20 m.
  expect_equal(s$h_ref, 30)
  expect_equal(s$couvert_haute, 20 / 26.6^2)
  # Sous-etage : classes 2 a 19 m ; les 20 cellules sous houppier + 10 cellules a 8 m : 30 cellules.
  expect_equal(s$couvert_basse, 30 / 26.6^2)
  expect_equal(s$couvert_absolu, 30 / 26.6^2)
  expect_equal(s$sous_etage_rel, 30 / 50)
  # Hauteur de reference : les cellules de moins de 2/3 du plus haut sont ecartees.
  pts2 <- rbind(data.frame(cx = 0:2, cy = 0L, Z = c(30, 25, 10)))
  s2 <- structure_ifn_pixels(cellules_depuis_hauteurs(pts2), g)
  expect_equal(s2$h_ref, mean(c(30, 25)))  # 10 m < 20 m : écarté
  # Retour sous 2 m : ignore.
  expect_equal(nrow(cellules_depuis_hauteurs(data.frame(cx = 0L, cy = 0L, Z = 1.5))), 0L)
})

test_that("composition et masque forestier d'apres la BD Foret V2", {
  carre <- function(x0) sf::st_polygon(list(rbind(c(x0, 0), c(x0 + 100, 0), c(x0 + 100, 100), c(x0, 100), c(x0, 0))))
  noms <- c("Forêt fermée feuillus", "Forêt fermée conifères", "Forêt fermée mixte",
            "Forêt ouverte feuillus", "Peupleraie", "Forêt fermée sans couvert arboré")
  bdf <- sf::st_sf(tfv_g11 = noms, geometry = sf::st_sfc(lapply(100 * (0:5), carre), crs = 2154))
  cl <- classer_bdforet(x = 100 * (0:6) + 50, y = rep(50, 7), bdf)
  expect_identical(cl$composition, c("feuillu", "conifere", "mixte", "feuillu", NA, NA, NA))
  expect_identical(cl$foret, c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, FALSE))
  expect_identical(cl$ouverte_bdforet, c(FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE))
})

test_that("carte generique : hors foret sans type, foret ouverte FO, titre non calibre", {
  p <- pixels_lidar_synthetiques()
  g <- grille_strates(p$gabarit)
  # Trois groupes de pixels : couvert faible, fermé sans sous-étage, fermé avec sous-étage.
  n <- 90
  cel <- p$metriques$cellule[seq_len(n)]
  st <- data.frame(cellule = cel, h_ref = 20, couvert_absolu = rep(c(0.2, 0.9, 0.9), each = 30),
                   sous_etage_rel = rep(c(0.5, 0.1, 0.6), each = 30))
  xy <- cbind(g$xmin + ((cel - 1) %% g$ncol + 0.5) * g$res[1], g$ymax - ((cel - 1) %/% g$ncol + 0.5) * g$res[2])
  # BD Forêt : un polygone qui couvre la moitié des pixels (les 45 premiers), le reste hors forêt.
  zone <- sf::st_as_sfc(sf::st_bbox(c(xmin = min(xy[1:45, 1]) - 1, xmax = max(xy[1:45, 1]) + 1,
                                      ymin = min(xy[1:45, 2]) - 1, ymax = max(xy[1:45, 2]) + 1), crs = sf::st_crs(2154)))
  bdf <- sf::st_sf(tfv_g11 = "Forêt fermée feuillus", geometry = zone)
  v <- variables_structure_ifn(st, p$gabarit, bdf)
  expect_true(all(c("couvert_absolu", "sous_etage_rel", "composition") %in% names(v)))
  conf <- lire_configuration(chemin_generique(), "C20")
  res <- executer_chaine_fournie(v, conf)
  tout <- res$carte
  # Un pixel hors BD Foret n'a pas de type ; un pixel en foret en a un.
  expect_true(all(is.na(tout$type[tout$non_precomptable])))
  expect_true(all(!is.na(tout$type[!tout$non_precomptable])))
  expect_true(any(tout$non_precomptable))
  expect_true(all(tout$type[!tout$non_precomptable & tout$couvert_absolu <= 0.4] == "FO"))
  expect_true(all(tout$sans_onf))
  expect_match(titre_non_calibre("Type générique national (structure IFN)", "C20"),
               "non calibré pour la SER C20")
})
