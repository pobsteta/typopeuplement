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

test_that("titre \u00ab non calibre pour la SER \u00bb : dit, avec un code du referentiel", {
  expect_identical(titre_non_calibre("Couchey", "C20"), "Couchey \u2014 non calibr\u00e9 pour la SER C20")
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
  expect_equal(s$foret_ouverte$couvert_absolu_min, 0.1)
  expect_equal(s$foret_ouverte$couvert_absolu_max, 0.4)
  expect_setequal(unlist(s$foret_ouverte$pages), c(10, 28))
  expect_match(c1$licence, "non commerciales")
  expect_equal(sum(!prod), 3L)
  # Aucun seuil de capital : 3 compositions x 3 structures, plus 3 types de structure seule
  # (composition non classee) ; trois variables seulement.
  expect_setequal(codes_cle(c1$cle), c(paste0(rep(c("FEU", "CON", "MIX", "NC"), each = 3), c("-FO", "-SANS", "-AVEC"))))
  expect_setequal(variables_cle(c1$cle), c("composition_code", "couvert_absolu", "sous_etage_rel"))
  expect_true(all(vapply(c1$cle$types, function(t) nzchar(t$source), logical(1))))
  # Valable pour toute SER du referentiel, pas pour un code inconnu.
  expect_silent(lire_configuration(chemin_generique(), "H10"))
  expect_erreur(lire_configuration(chemin_generique(), "Z99"), "inconnue")
})

test_that("cle generique IFN : les 9 types croisent composition et structure, la composition non classee garde la structure", {
  c1 <- lire_configuration(chemin_generique(), "C20")
  couv <- c(0.2, 0.4, 0.9, 0.9)
  sous <- c(0.5, 0.1, 0.1, 0.25)
  v <- data.frame(composition_code = rep(c(1, 2, 3, 0), each = 4), couvert_absolu = rep(couv, 4),
                  sous_etage_rel = rep(sous, 4))
  p <- appartenances_types(c1$cle, v)
  type <- names(p)[apply(as.matrix(p), 1, which.max)]
  # 40 % : forêt fermée (p. 10) ; 25 % : avec sous-étage ; couvert 0,2 : forêt ouverte.
  struct <- rep(c("FO", "SANS", "SANS", "AVEC"), 4)
  pref <- rep(c("FEU", "CON", "MIX", "NC"), each = 4)
  expect_identical(type, paste0(pref, "-", struct))
  expect_false(any(attr(p, "hors_cle")))
  # Sous 10 % de couvert : aucun type ne convient.
  expect_true(attr(appartenances_types(c1$cle, data.frame(composition_code = 1, couvert_absolu = 0.05, sous_etage_rel = 0.5)), "hors_cle"))
})

test_that("cellules et structure IFN : hauteur de reference, strates, sous-etage libre (cas factices)", {
  # Pixel de 26,6 m dans une grille a l'origine : cellules de 1 m.
  g <- list(xmin = 0, xmax = 26.6, ymin = 0, ymax = 26.6, resolution = c(26.6, 26.6), crs = terra::crs("EPSG:2154"))
  pts <- rbind(
    data.frame(cx = 0:9, cy = 0L, Z = 30), data.frame(cx = 0:9, cy = 1L, Z = 30),
    # Retours a 8 m sous le houppier : le sous-etage cache n'est pas du couvert libre.
    data.frame(cx = 0:9, cy = 0L, Z = 8), data.frame(cx = 0:9, cy = 1L, Z = 8),
    # Cellules dont le sommet est a 8 m (vues du dessus) : sous-etage libre.
    data.frame(cx = 0:9, cy = 5L, Z = 8))
  cel <- cellules_depuis_hauteurs(pts)
  expect_equal(nrow(cel), 30L)
  expect_equal(max(cel$zmax), 30)
  s <- structure_ifn_pixels(cel, g)
  # 20 cellules a 30 m : h_ref = 30 ; 2/3 -> 20 m.
  expect_equal(s$h_ref, 30)
  expect_equal(s$couvert_haute, 20 / 26.6^2)
  expect_equal(s$couvert_basse, 10 / 26.6^2)
  expect_equal(s$couvert_absolu, 30 / 26.6^2)
  expect_equal(s$sous_etage_rel, 10 / 30)
  # Hauteur de reference : les cellules de moins de 2/3 du plus haut sont ecartees.
  s2 <- structure_ifn_pixels(cellules_depuis_hauteurs(data.frame(cx = 0:2, cy = 0L, Z = c(30, 25, 10))), g)
  expect_equal(s2$h_ref, mean(c(30, 25)))
  # Retour sous 2 m : ignore.
  expect_equal(nrow(cellules_depuis_hauteurs(data.frame(cx = 0L, cy = 0L, Z = 1.5))), 0L)
  # Seuil du sous-etage : 25 % de couvert relatif, sur un pixel factice 3 cellules hautes, 1 basse.
  s3 <- structure_ifn_pixels(cellules_depuis_hauteurs(data.frame(cx = 0:3, cy = 0L, Z = c(30, 30, 30, 8))), g)
  expect_equal(s3$sous_etage_rel, 0.25)
})

test_that("composition et masque forestier d'apres la BD Foret V2, par code (mission 022)", {
  carre <- function(x0) sf::st_polygon(list(rbind(c(x0, 0), c(x0 + 100, 0), c(x0 + 100, 100), c(x0, 100), c(x0, 0))))
  # Libelles volontairement faux ou vides : seul le code compte.
  noms <- c("Lande", "For\u00eat ferm\u00e9e feuillus", NA, "x", "Peupleraie", "For\u00eat ferm\u00e9e sans couvert arbor\u00e9", "y", "z")
  codes <- c("FF1-00-00", "FF2-00-00", "FF31", "FO1", "FP", "FF0", "LA4", "LA6")
  bdf <- sf::st_sf(tfv_g11 = noms, code_tfv = codes, geometry = sf::st_sfc(lapply(100 * (0:7), carre), crs = 2154))
  cl <- expect_no_warning(classer_bdforet(x = 100 * (0:8) + 50, y = rep(50, 9), bdf))
  expect_identical(cl$code_tfv, c(codes, NA))
  expect_identical(cl$composition, c("feuillu", "conifere", "mixte", "feuillu", "feuillu", NA, NA, NA, NA))
  expect_identical(cl$foret, c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE))
  expect_identical(cl$ouverte_bdforet, c(FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE))
  expect_identical(cl$peupleraie, c(FALSE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE))
  expect_identical(cl$tfv_g11, c(noms, NA))
  # Code inconnu : avertissement qui le nomme, points hors foret sans composition.
  bdf$code_tfv[2] <- "ZZ9"
  expect_warning(cl1 <- classer_bdforet(x = 150, y = 50, bdf), "ZZ9 \\(1\\)")
  expect_false(cl1$foret)
  expect_true(is.na(cl1$composition))
  # Formation sans code : avertissement, hors foret.
  bdf$code_tfv[2] <- NA
  expect_warning(cl2 <- classer_bdforet(x = 150, y = 50, bdf), "1 points dans une formation sans code")
  expect_false(cl2$foret)
  # Sans colonne code_tfv : erreur, pas de repli sur le libelle.
  bdf$code_tfv <- NULL
  expect_error(classer_bdforet(x = 50, y = 50, bdf), "pas de colonne code_tfv")
})

test_that("table BD Foret V2 : statut foret de chaque poste, avec sa source (mission 022)", {
  t <- table_essences("bdforet_v2")
  expect_true(all(t$foret %in% c("TRUE", "FALSE")))
  expect_true(all(nzchar(t$source_foret)))
  fo <- stats::setNames(t$foret == "TRUE", t$code_source)
  expect_true(all(fo[grepl("^F[FO]", names(fo))]))
  expect_true(fo[["FP"]])
  expect_false(fo[["LA4"]]); expect_false(fo[["LA6"]])
  # Peupleraie, landes et formations herbacees : decisions de Pascal du 2026-11-30.
  expect_match(t$source_foret[t$code_source == "FP"], "Pascal du 2026-11-30")
  expect_true(all(grepl("^d\u00e9cision de Pascal du 2026-11-30 ; d\u00e9finition IFN", t$source_foret[t$code_source %in% c("LA4", "LA6")])))
  expect_false(any(grepl("\u00e0 v\u00e9rifier", t$source_foret)))
  expect_identical(t$groupe[t$code_source == "FP"], "feuillus")
  expect_identical(t$code_source[t$ouverte == "TRUE"], c("FO0", "FO1", "FO2", "FO3"))
  expect_match(t$source_foret[t$code_source == "FP"], "page du descriptif BD For\u00eat V2 encore \u00e0 citer")
})

test_that("table BD Foret V2 : groupe ou statut hors des valeurs attendues = erreur (mission 022)", {
  bdf <- sf::st_sf(tfv_g11 = "x", code_tfv = "FF1-00-00",
                   geometry = sf::st_sfc(sf::st_polygon(list(rbind(c(0, 0), c(100, 0), c(100, 100), c(0, 100), c(0, 0)))), crs = 2154))
  t <- table_essences("bdforet_v2")
  t1 <- t; t1$groupe[t1$code_source == "FF1-00-00"] <- "feuillu"
  expect_erreur(classer_bdforet(50, 50, bdf, t1), "groupe inattendu \\(feuillu\\)")
  t2 <- t; t2$foret[1] <- "oui"
  expect_erreur(classer_bdforet(50, 50, bdf, t2), "colonne foret")
  t3 <- t; t3$ouverte[1] <- NA
  expect_erreur(classer_bdforet(50, 50, bdf, t3), "colonne ouverte")
})


grille_test <- function() list(xmin = 0, xmax = 26.6 * 4, ymin = 0, ymax = 26.6 * 4, resolution = c(26.6, 26.6),
                               crs = terra::crs("EPSG:2154"))

# Quatre pixels factices en ligne (cellules 1 à 4 de la ligne du haut), deux groupes de forêt.
structure_test <- function() {
  data.frame(cellule = 1:4, h_ref = 20, couvert_absolu = c(0.05, 0.2, 0.9, 0.9),
             sous_etage_rel = c(NA, 0.5, 0.1, 0.6))
}

test_that("variables IFN : hors foret, sans lidar, sans structure et pres du seuil ont leur drapeau", {
  g <- grille_test()
  zone <- sf::st_as_sfc(sf::st_bbox(c(xmin = 0, xmax = 26.6 * 3, ymin = 26.6 * 3, ymax = 26.6 * 4), crs = sf::st_crs(2154)))
  aoi <- sf::st_as_sfc(sf::st_bbox(c(xmin = 0, xmax = 26.6 * 4, ymin = 26.6 * 3, ymax = 26.6 * 4), crs = sf::st_crs(2154)))
  # BD Foret sur les pixels 1 a 3 seulement : le 4e est hors foret.
  bdf <- sf::st_sf(tfv_g11 = "For\u00eat ferm\u00e9e feuillus", code_tfv = "FF1-00-00", geometry = zone)
  # Lidar sur les trois premiers pixels : le 4e n'a pas de couvert 0, il n'a pas de LiDAR.
  dalles <- sf::st_sf(url_mnh = "x", geometry = zone)
  st <- structure_test()[1:2, ]
  v <- variables_structure_ifn(st, g, bdf, aoi = aoi, dalles = dalles)
  expect_equal(nrow(v), 4L)
  v <- v[order(v$x), ]
  # Pixel 3 : dans le LiDAR et la foret, sans cellule de 2 m : couvert 0, sans structure.
  expect_equal(v$couvert_absolu[3], 0)
  expect_true(v$sans_structure[3]); expect_false(v$sans_lidar[3])
  # Pixel 4 : ni LiDAR ni foret.
  expect_true(v$sans_lidar[4]); expect_true(v$hors_foret[4])
  expect_true(is.na(v$couvert_absolu[4]))
  # Pixel 1 : couvert 0,05, sans structure ; pixel 2 : foret ouverte, pas de drapeau.
  expect_true(v$sans_structure[1]); expect_false(v$sans_structure[2])
  # hors_foret n'est pas non_precomptable.
  expect_false(any(v$non_precomptable))
  # Sans dalles : tout pixel absent de la structure est sans LiDAR (voie prudente).
  v0 <- variables_structure_ifn(st, g, bdf, aoi = aoi)
  expect_equal(sum(v0$sans_lidar), 2L)
  # Pres du seuil : couvert a 1 point de 40 %, ou sous-etage a 1 point de 25 %.
  st2 <- data.frame(cellule = 1:3, h_ref = 20, couvert_absolu = c(0.41, 0.9, 0.9), sous_etage_rel = c(0.1, 0.26, 0.5))
  v2 <- variables_structure_ifn(st2, g, bdf, aoi = aoi, dalles = dalles)
  expect_equal(v2$pres_du_seuil[order(v2$x)][1:3], c(TRUE, TRUE, FALSE))
  # Pas de pres_du_seuil hors foret (meme a 41 % de couvert).
  bdf_hors <- sf::st_sf(tfv_g11 = "Formation herbac\u00e9e", code_tfv = "LA6", geometry = zone)
  expect_false(any(variables_structure_ifn(st2, g, bdf_hors, aoi = aoi, dalles = dalles)$pres_du_seuil))
  # Couverture partielle : moins de la moitie du pixel vue.
  vp <- variables_structure_ifn(st2, g, bdf, aoi = aoi, dalles = dalles, part_lidar = stats::setNames(c(0.3, 1, 1), 1:3))
  expect_equal(sum(vp$couverture_partielle), 1L)
  expect_equal(attr(vp, "description_chaine"), "structure IFN par LiDAR et BD For\u00eat, sans ONF ni placettes")
})

test_that("carte generique : composition et drapeaux dans les livrables, fiche juste", {
  g <- grille_test()
  zone <- sf::st_as_sfc(sf::st_bbox(c(xmin = 0, xmax = 26.6 * 3, ymin = 26.6 * 3, ymax = 26.6 * 4), crs = sf::st_crs(2154)))
  aoi <- sf::st_as_sfc(sf::st_bbox(c(xmin = 0, xmax = 26.6 * 4, ymin = 26.6 * 3, ymax = 26.6 * 4), crs = sf::st_crs(2154)))
  bdf <- sf::st_sf(tfv_g11 = "For\u00eat ferm\u00e9e mixte", code_tfv = "FF31", geometry = zone)
  dalles <- sf::st_sf(url_mnh = "x", geometry = zone)
  v <- variables_structure_ifn(structure_test()[2:3, ], g, bdf, aoi = aoi, dalles = dalles,
                               declarations = "AOI factice.")
  conf <- lire_configuration(chemin_generique(), "C20")
  res <- executer_chaine_fournie(v, conf)
  c <- res$carte
  # Colonnes de structure et de composition presentes (B1) : le test echoue si elles manquent.
  expect_true(all(c("composition", "couvert_absolu", "sous_etage_rel", "hors_foret", "sans_lidar") %in% names(c)))
  expect_identical(c$composition[!is.na(c$composition)][1], "mixte")
  expect_true(all(grepl("^MIX-", c$type[!is.na(c$type)])))
  expect_true(any(c$hors_foret)); expect_true(any(c$sans_lidar))
  expect_false(any(c$non_precomptable))
  # Hors foret et sans LiDAR : pas de type ; les pixels de foret en ont un.
  expect_true(all(is.na(c$type[c$hors_foret | c$sans_lidar | c$sans_structure])))
  expect_true(all(!is.na(c$type[!(c$hors_foret | c$sans_lidar | c$sans_structure)])))
  decl <- res$fiche_validation$declarations
  expect_false(any(grepl("Pas de masque forestier", decl)))
  expect_true(any(grepl("\u00a9 IGN 2023", decl)))
  expect_true(any(grepl("licence non v\u00e9rifi\u00e9e", decl)))
  expect_true(any(grepl("AOI factice", decl)))
  expect_true(any(grepl("souplesse est nulle", decl)))
  dossier <- file.path(tempdir(), "generique_livrables")
  ecrire_livrables(res, dossier, taille_pixel = 26.6)
  expect_true(file.exists(file.path(dossier, "composition.tif")))
  expect_true(file.exists(file.path(dossier, "correspondance_composition.csv")))
  var <- terra::rast(file.path(dossier, "variables.tif"))
  expect_true(all(c("couvert_absolu", "sous_etage_rel") %in% names(var)))
  conf_tif <- terra::rast(file.path(dossier, "confiance.tif"))
  expect_true(all(c("hors_foret", "sans_lidar", "pres_du_seuil") %in% names(conf_tif)))
  expect_false("non_precomptable" %in% names(conf_tif) && max(terra::values(conf_tif[["non_precomptable"]]), na.rm = TRUE) > 0)
  expect_match(readLines(file.path(dossier, "carte_types.csv"), n = 1), "composition_code")
  # Appartenance (C12) et metadonnees : la couche porte son vrai nom, le TIF dit « non calibre ».
  tif <- terra::rast(file.path(dossier, "type_peuplement.tif"))
  expect_true("appartenance" %in% names(tif)); expect_false("proba" %in% names(tif))
  expect_match(lire_metag(tif, "CALIBRATION"), "non calibr\u00e9 pour la SER C20")
  expect_true("proba" %in% names(utils::read.csv(file.path(dossier, "carte_types.csv"), nrows = 1)))
  # Messages sans objet pour la cle generique : absents de la fiche.
  expect_false(any(grepl("Couche ONF absente|part_pb absente|Hauteur potentielle", decl)))
  expect_true(any(grepl("Aucune couche de l'ONF", decl)))
  expect_false(any(c("hp_incertaine", "non_precomptable", "gb_interim", "part_pb_absente") %in% resume_drapeaux(dossier)$couche))
  expect_false(any(c("non_precomptable", "gb_interim", "part_pb_absente") %in% names(terra::rast(file.path(dossier, "confiance.tif")))))
  expect_true(all(c("hors_foret", "sans_lidar", "sans_structure", "pres_du_seuil") %in% etiquettes_drapeaux()$couche))
  expect_match(etiquettes_drapeaux()$drapeau[etiquettes_drapeaux()$couche == "hors_foret"], "BD For\u00eat V2")
})

test_that("peupleraie : en foret, composition feuillu, typee, drapeau dans confiance.tif et la fiche (mission 022)", {
  g <- grille_test()
  zone <- sf::st_as_sfc(sf::st_bbox(c(xmin = 0, xmax = 26.6 * 3, ymin = 26.6 * 3, ymax = 26.6 * 4), crs = sf::st_crs(2154)))
  aoi <- sf::st_as_sfc(sf::st_bbox(c(xmin = 0, xmax = 26.6 * 4, ymin = 26.6 * 3, ymax = 26.6 * 4), crs = sf::st_crs(2154)))
  bdf <- sf::st_sf(tfv_g11 = "Peupleraie", code_tfv = "FP", geometry = zone)
  dalles <- sf::st_sf(url_mnh = "x", geometry = zone)
  v <- variables_structure_ifn(structure_test()[2:3, ], g, bdf, aoi = aoi, dalles = dalles)
  v <- v[order(v$x), ]
  expect_identical(v$peupleraie, c(TRUE, TRUE, TRUE, FALSE))
  expect_identical(v$hors_foret, c(FALSE, FALSE, FALSE, TRUE))
  expect_identical(v$composition[1:3], rep("feuillu", 3))
  expect_true(any(grepl("Peupleraies \\(poste FP.*75,0 %", attr(v, "declarations"))))
  res <- executer_chaine_fournie(v, lire_configuration(chemin_generique(), "C20"))
  c <- res$carte
  expect_true(all(grepl("^FEU-", c$type[c$peupleraie & !c$sans_structure])))
  expect_true(any(!is.na(c$type[c$peupleraie])))
  dossier <- file.path(tempdir(), "peupleraie_livrables")
  ecrire_livrables(res, dossier, taille_pixel = 26.6)
  conf_tif <- terra::rast(file.path(dossier, "confiance.tif"))
  expect_true("peupleraie" %in% names(conf_tif))
  expect_equal(sum(terra::values(conf_tif[["peupleraie"]]) %in% 1), 3)
  expect_true("peupleraie" %in% resume_drapeaux(dossier)$couche)
})

test_that("H10 et Leoncel : pas de couche ajoutee a confiance.tif sans les drapeaux de la chaine IFN", {
  res <- resultat_chaine()
  dossier <- file.path(tempdir(), "h10_inchange")
  ecrire_livrables(res, dossier)
  noms <- names(terra::rast(file.path(dossier, "confiance.tif")))
  expect_false(any(c("sans_onf", "hors_foret", "sans_lidar", "sans_structure", "pres_du_seuil") %in% noms))
  expect_false(file.exists(file.path(dossier, "composition.tif")))
})

test_that("cellules : un doublon entre dalles garde le maximum et l'union des classes", {
  a <- data.frame(cx = 5L, cy = 5L, zmax = 10, lo = 4L, hi = 0L)
  b <- data.frame(cx = 5L, cy = 5L, zmax = 20, lo = 1L, hi = 2L)
  f <- fusionner_cellules(rbind(a, b, data.frame(cx = 6L, cy = 5L, zmax = 3, lo = 8L, hi = 0L)))
  expect_equal(nrow(f), 2L)
  m <- f[f$cx == 5, ]
  expect_equal(m$zmax, 20); expect_equal(m$lo, 5L); expect_equal(m$hi, 2L)
})

test_that("couvert rapporte a la part vue du pixel", {
  g <- grille_test()
  cel <- cellules_depuis_hauteurs(data.frame(cx = 0:9, cy = 0L, Z = 20))
  tout <- structure_ifn_pixels(cel, g)
  moitie <- structure_ifn_pixels(cel, g, part_lidar = stats::setNames(0.5, tout$cellule))
  expect_equal(moitie$couvert_absolu, 2 * tout$couvert_absolu)
})

test_that("cellules_dalle_lidar : classes 2 a 5 seulement, une ligne non classee ne change pas h_ref", {
  skip_if_not_installed("lidR")
  set.seed(1)
  n <- 4000
  stand <- data.frame(X = runif(n, 0, 25), Y = runif(n, 0, 25), Z = runif(n, 2, 8), Classification = 5L)
  sol <- data.frame(X = runif(500, 0, 25), Y = runif(500, 0, 25), Z = 0, Classification = 2L)
  ligne <- data.frame(X = seq(0, 25, length.out = 200), Y = 12, Z = 25, Classification = 1L)
  mnt <- terra::rast(xmin = -5, xmax = 30, ymin = -5, ymax = 30, resolution = 1, crs = "EPSG:2154")
  terra::values(mnt) <- 0
  ecrire <- function(d) {
    d$X <- round(d$X, 2); d$Y <- round(d$Y, 2); d$Z <- round(d$Z, 2)
    d$ReturnNumber <- 1L; d$NumberOfReturns <- 1L
    las <- lidR::LAS(d, header = lidR::LASheader(d), crs = sf::st_crs(2154), check = FALSE)
    f <- tempfile(fileext = ".laz"); suppressWarnings(lidR::writeLAS(las, f)); f
  }
  sans <- cellules_dalle_lidar(ecrire(rbind(stand, sol)), mnt, bandes = 2L)
  avec <- cellules_dalle_lidar(ecrire(rbind(stand, sol, ligne)), mnt, bandes = 2L)
  expect_lte(max(avec$zmax), 8.01)
  expect_equal(max(avec$zmax), max(sans$zmax))
  g <- list(xmin = 0, xmax = 26.6, ymin = 0, ymax = 26.6, resolution = c(26.6, 26.6), crs = terra::crs("EPSG:2154"))
  expect_equal(structure_ifn_pixels(avec, g)$h_ref, structure_ifn_pixels(sans, g)$h_ref)
  expect_gt(nrow(sans), 100L)
})

test_that("reseau : un refus de lire_wfs_sf est dit, une BD Foret tronquee est refusee, un lecteur injecte passe", {
  expect_erreur(lire_wfs_sf("http://127.0.0.1:9/wfs", "couche", cql_filter = "a=1"), "refus")
  expect_erreur(lire_wfs_sf("http://127.0.0.1:9/wfs", "couche"), "sans filtre")
  a <- aoi_commune("21200", 0, lecteur_local)
  bdf <- sf::st_sf(tfv_g11 = "For\u00eat ferm\u00e9e feuillus", code_tfv = "FF1-00-00", geometry = sf::st_geometry(a))
  ok <- lire_bdforet(a, function(url, couche, cql_filter = NULL, bbox = NULL) bdf)
  expect_equal(nrow(ok), 1L)
  tronque <- bdf; attr(tronque, "tronque") <- TRUE
  expect_erreur(lire_bdforet(a, function(url, couche, cql_filter = NULL, bbox = NULL) tronque), "tronqu")
  expect_erreur(lire_bdforet(a, function(url, couche, cql_filter = NULL, bbox = NULL) sf::st_sf(autre = 1, geometry = sf::st_geometry(a))),
                "tfv_g11")
})

test_that("SER : le code -1 est dit hors SER, les parts sont dans une phrase", {
  hors <- function(url, couche, cql_filter = NULL, bbox = NULL) {
    x <- lecteur_local(url, couche, cql_filter, bbox)
    if (grepl("ser_l93", couche)) x$codeser[x$codeser == "C51"] <- "-1"
    x
  }
  a <- aoi_commune("21200", 0, hors)
  expect_gt(attr(attr(a, "parts_ser"), "hors_ser_part"), 0.05)
  expect_match(phrase_parts_ser(a), "hors SER")
  b <- aoi_commune("21200", 0, lecteur_local)
  expect_match(phrase_parts_ser(b), "C20 [0-9,]+ %, C51 [0-9,]+ %")
})

test_that("rapport non calibre : ser explicite, etiquette generique, jamais GSM H10", {
  expect_erreur(rendre_rapport(tempdir(), calibre = FALSE), "ser")
  expect_erreur(cibles_rapport(aoi = tempdir(), calibre = FALSE), "ser")
  cibles <- cibles_rapport(aoi = tempdir(), calibre = FALSE, ser = "C20")
  expect_false(grepl("GSM", paste(deparse(cibles[[3]]$command$expr), collapse = " ")))
  expect_match(paste(deparse(cibles[[3]]$command$expr), collapse = " "), "structure IFN")
})

lecteur_complet <- function(url, couche, cql_filter = NULL, bbox = NULL) {
  if (grepl("metadata", couche)) {
    b <- sf::st_bbox(lecteur_local(url, "ADMINEXPRESS"))
    carre <- sf::st_as_sfc(sf::st_bbox(c(xmin = b[["xmin"]] - 100, xmax = b[["xmax"]] + 100,
                                         ymin = b[["ymin"]] - 100, ymax = b[["ymax"]] + 100), crs = sf::st_crs(2154)))
    return(sf::st_sf(url_mnh = "https://exemple.invalide/a_MNH.tif", url_mnt = "https://exemple.invalide/a_MNT.tif",
                     url_npl = "https://exemple.invalide/LHD_FXX_0001_0001_PTS_x.copc.laz", geometry = carre))
  }
  if (grepl("FORESTINVENTORY", couche)) {
    return(sf::st_sf(tfv_g11 = "For\u00eat ferm\u00e9e feuillus", code_tfv = "FF1-00-00", geometry = sf::st_geometry(lecteur_local(url, "ADMINEXPRESS"))))
  }
  lecteur_local(url, couche, cql_filter, bbox)
}


# Telechargement factice : un MNT synthetique (pente reguliere) pour url_mnt, un fichier texte sinon.
tel_dem <- function(d, dossier, champ) {
  f <- file.path(tempdir(), paste0("faux_", champ, if (champ == "url_mnt") ".tif" else ""))
  if (champ == "url_mnt") {
    b <- sf::st_bbox(d)
    r <- terra::rast(xmin = b[["xmin"]], xmax = b[["xmax"]], ymin = b[["ymin"]], ymax = b[["ymax"]], resolution = 20, crs = "EPSG:2154")
    xy <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
    terra::values(r) <- 300 + 0.05 * (xy[, 1] - b[["xmin"]]) + 0.03 * (xy[, 2] - b[["ymin"]]) + 15 * sin(xy[, 1] / 300)
    terra::writeRaster(r, f, overwrite = TRUE)
  } else writeLines("x", f)
  f
}

test_that("carte_commune() de bout en bout avec des lecteurs injectes, cache indexe par les reglages", {
  sortie <- file.path(tempdir(), "carte_commune_test")
  unlink(sortie, recursive = TRUE)
  b <- sf::st_bbox(lecteur_local("x", "ADMINEXPRESS"))
  appels <- 0L
  cellules <- function(npl, mnt, bas_m = 2, classes = c(2L, 3L, 4L, 5L)) {
    appels <<- appels + 1L
    # Un massif de 20 m partout dans la commune, avec un sous-etage de 8 m sur une moitie.
    cx <- seq(floor(b[["xmin"]]), ceiling(b[["xmax"]]), by = 1); cy <- seq(floor(b[["ymin"]]), ceiling(b[["ymax"]]), by = 3)
    g <- expand.grid(cx = as.integer(cx), cy = as.integer(cy))
    g$zmax <- ifelse(g$cx %% 4 == 0, 8, 20)
    g$lo <- 1L; g$hi <- 0L
    g
  }
  tel <- tel_dem
  r <- carte_commune("21200", sortie, rapport = FALSE, lire = lecteur_complet, telecharger = tel, lire_cellules = cellules)
  expect_equal(appels, 1L)
  expect_true(all(file.exists(file.path(r$livrables, c("type_peuplement.tif", "confiance.tif", "variables.tif", "composition.tif", "fiche_validation.md")))))
  expect_equal(sum(r$surfaces$ha), sum(r$surfaces$pixels) * 26.6^2 / 1e4)
  expect_true(any(grepl("^FEU-", r$surfaces$categorie)))
  expect_true(file.exists(file.path(r$livrables, "classe_diametre.tif")))
  expect_true(file.exists(file.path(r$livrables, "surface_classe_diametre.csv")))
  expect_true(any(grepl("INDICATIVE, non valid", readLines(file.path(r$livrables, "fiche_validation.md"), encoding = "UTF-8"))))
  expect_equal(nrow(r$classes_diametre), nrow(r$resultat$carte))
  expect_true(all(c("categorie", "libelle", "pixels", "ha") %in% names(r$surfaces)))
  fiche <- readLines(file.path(r$livrables, "fiche_validation.md"), encoding = "UTF-8")
  expect_true(any(grepl("SER de l'AOI : C20 .* %, C51", fiche)))
  expect_true(any(grepl("non calibr\u00e9 pour cette SER", fiche)))
  expect_false(any(grepl("Niveau : producteur", fiche)))
  expect_false(any(grepl("contr\u00f4le de coh\u00e9rence seulement", fiche)))
  expect_true(any(grepl("Accord", fiche)))
  expect_true(any(grepl("base triviale", fiche)))
  # Meme reglages : le cache sert ; autre debut de strate basse : recalcul.
  carte_commune("21200", sortie, rapport = FALSE, lire = lecteur_complet, telecharger = tel, lire_cellules = cellules)
  expect_equal(appels, 1L)
  carte_commune("21200", sortie, rapport = FALSE, lire = lecteur_complet, telecharger = tel, lire_cellules = cellules, bas_m = 3)
  expect_equal(appels, 2L)
  expect_length(list.files(file.path(sortie, "donnees", "cellules")), 2L)
})

test_that("part_lidar_pixels : part du pixel dans l'emprise des dalles", {
  g <- list(xmin = 0, xmax = 26.6 * 2, ymin = 0, ymax = 26.6, resolution = c(26.6, 26.6), crs = terra::crs("EPSG:2154"))
  d <- sf::st_sf(url_mnh = "x", geometry = sf::st_as_sfc(sf::st_bbox(c(xmin = 0, xmax = 26.6 + 13.3, ymin = 0, ymax = 26.6), crs = sf::st_crs(2154))))
  p <- part_lidar_pixels(g, d)
  expect_equal(unname(p), c(1, 0.5), tolerance = 1e-6)
  expect_equal(names(p), c("1", "2"))
})

test_that("rapport non calibre : titre, fiche et phrases vraies pour la chaine IFN (quarto)", {
  skip_if_not_installed("quarto")
  skip_if(is.null(quarto::quarto_path()), "quarto absent")
  sortie <- file.path(tempdir(), "carte_commune_rapport")
  unlink(sortie, recursive = TRUE)
  b <- sf::st_bbox(lecteur_local("x", "ADMINEXPRESS"))
  cellules <- function(npl, mnt, bas_m = 2, classes = c(2L, 3L, 4L, 5L)) {
    g <- expand.grid(cx = as.integer(seq(floor(b[["xmin"]]), ceiling(b[["xmax"]]), by = 2)), cy = as.integer(seq(floor(b[["ymin"]]), ceiling(b[["ymax"]]), by = 4)))
    g$zmax <- 20; g$lo <- 1L; g$hi <- 0L; g
  }
  tel <- tel_dem
  r <- carte_commune("21200", sortie, rapport = TRUE, lire = lecteur_complet, telecharger = tel, lire_cellules = cellules)
  html <- paste(readLines(r$rapport, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  expect_match(html, "<title>[^<]*non calibr\u00e9 pour la SER C20")
  for (faux in c("H0 du jeu ONF", "placettes de calibration", "viennent du producteur", "Niveau : producteur", "variables mod\u00e9lis\u00e9es", "diam\u00e8tre, couvert, hauteur", "GSM (H10)", "Couche ONF absente", "part_pb absente", "types qui en d\u00e9pendent", "Hauteur potentielle incertaine sur"))
    expect_false(grepl(faux, html, fixed = TRUE), info = faux)
  expect_match(html, "hauteur de r\u00e9f\u00e9rence", ignore.case = TRUE)
  expect_match(html, "structure IFN")
  expect_match(html, "Classe de diam\u00e8tre indicative")
  expect_match(html, "indicatif, non valid\u00e9", ignore.case = TRUE)
  expect_false(grepl("[0-9]\\.[0-9]+ %", gsub("<[^>]+>", "", html)))
})

test_that("borne de 10 % : le minimum de *-FO est inclus, juste en dessous aucun type", {
  c1 <- lire_configuration(chemin_generique(), "C20")
  v <- data.frame(composition_code = 1, couvert_absolu = c(0.1, 0.0999), sous_etage_rel = 0.3)
  p <- appartenances_types(c1$cle, v)
  expect_identical(names(p)[which.max(unlist(p[1, ]))], "FEU-FO")
  expect_equal(attr(p, "hors_cle"), c(FALSE, TRUE))
})

test_that("controle de coherence : for\u00eat ouverte de la BD Foret contre les types *-FO du LiDAR", {
  carte <- data.frame(type = c("FEU-FO", "FEU-FO", "FEU-SANS", "MIX-AVEC", NA, "CON-FO"),
                      ouverte_bdforet = c(TRUE, FALSE, FALSE, FALSE, TRUE, TRUE))
  ct <- controle_foret_ouverte(carte)
  expect_equal(ct$n, 5L)
  expect_equal(ct$base_triviale, 3 / 5)  # 3 ferm\u00e9es de la BD For\u00eat sur 5
  expect_equal(ct$accord, 4 / 5)  # accords : FEU-FO/ouverte, FEU-SANS/fermee, MIX-AVEC/fermee, CON-FO/ouverte ; desaccord : FEU-FO/fermee
})

test_that("hauteur potentielle : milieu fourni, h_pot renseignee sur la foret, types inchanges, prototype dit", {
  b <- sf::st_bbox(lecteur_local("x", "ADMINEXPRESS"))
  cx0 <- floor((b[["xmin"]] + b[["xmax"]]) / 2); cy0 <- floor((b[["ymin"]] + b[["ymax"]]) / 2)
  cellules <- function(npl, mnt, bas_m = 2, classes = c(2L, 3L, 4L, 5L)) {
    # Fenetre pleine de 800 m x 800 m, hauteur croissant doucement vers l'est : des adultes fermes.
    g <- expand.grid(cx = as.integer(cx0 + 0:799), cy = as.integer(cy0 + 0:799))
    g$zmax <- 17 + 8 * (g$cx - cx0) / 800
    g$lo <- 1L; g$hi <- 0L; g
  }
  s1 <- file.path(tempdir(), "hp_avec"); s0 <- file.path(tempdir(), "hp_sans")
  unlink(c(s1, s0), recursive = TRUE)
  avec <- carte_commune("21200", s1, rapport = FALSE, lire = lecteur_complet, telecharger = tel_dem, lire_cellules = cellules)
  sans <- carte_commune("21200", s0, rapport = FALSE, lire = lecteur_complet, telecharger = tel_dem, lire_cellules = cellules, milieu = FALSE)
  ca <- avec$resultat$carte; cs <- sans$resultat$carte
  foret <- !is.na(ca$type)
  expect_gt(sum(foret), 200)
  expect_true(all(!is.na(ca$h_pot[foret & !is.na(ca$h_dom)])))
  expect_true(all(is.na(cs$h_pot)))
  expect_true(all(cs$hp_incertaine))
  expect_false(all(ca$hp_incertaine[foret]))
  # Pas d'extrapolation hors foret : h_pot, h_pot_sd et hp_incertaine sont vides sur les pixels sans type.
  expect_true(all(is.na(ca$h_pot[!foret])) && all(is.na(ca$h_pot_sd[!foret])) && all(is.na(ca$hp_incertaine[!foret])))
  hpv <- terra::rast(file.path(avec$livrables, "hauteur_potentielle.tif"))
  expect_equal(terra::global(hpv[["h_pot"]], "notNA")[[1]], sum(foret & !is.na(ca$h_pot)))
  # h_pot est un attribut : les types ne changent pas, ni les surfaces.
  expect_identical(ca$type, cs$type)
  expect_equal(avec$surfaces$ha, sans$surfaces$ha)
  # Sorties : variables.tif et carte_types.csv portent h_pot ; couche titree « prototype ».
  v <- terra::rast(file.path(avec$livrables, "variables.tif"))
  expect_true(all(c("h_pot", "h_pot_sd", "rapport_h") %in% names(v)))
  expect_gt(terra::global(v[["h_pot"]], "notNA")[[1]], 200)
  expect_true(all(c("h_pot", "h_pot_sd", "rapport_h") %in% names(utils::read.csv(file.path(avec$livrables, "carte_types.csv"), nrows = 2))))
  hp <- terra::rast(file.path(avec$livrables, "hauteur_potentielle.tif"))
  expect_match(lire_metag(hp, "TITRE"), "prototype ADR 0009, non valid\u00e9e")
  expect_true(file.exists(file.path(avec$livrables, "hauteur_potentielle.csv")))
  expect_false(file.exists(file.path(sans$livrables, "hauteur_potentielle.tif")))
  fiche <- readLines(file.path(avec$livrables, "fiche_validation.md"), encoding = "UTF-8")
  for (m in c("PROTOTYPE, NON VALID", "circularit", "crit\u00e8re non fix\u00e9 pour C20", "ecart_courbes_station", "RMSE de validation crois\u00e9e",
              "Bontemps et Bouriaud", "non faite", "IGNF_LIDAR-HD_MNT_ELEVATION", "Licence Ouverte 2.0", "base triviale"))
    expect_true(any(grepl(m, fiche)), info = m)
})

test_that("lire_metag lit les etiquettes des deux formes de terra (vecteur nomme, data.frame) et du fichier", {
  r <- terra::rast(nrows = 2, ncols = 2, vals = 1:4)
  terra::metags(r) <- c(TITRE = "un titre", AUTRE = "x")
  f <- tempfile(fileext = ".tif"); terra::writeRaster(r, f)
  # Relu depuis le fichier, pas depuis l'objet en memoire.
  expect_identical(lire_metag(terra::rast(f), "TITRE"), "un titre")
  expect_true(is.na(lire_metag(terra::rast(f), "ABSENT")))
  # Les formes que terra peut rendre : on simule le data.frame des versions recentes.
  m <- local({
    terra_metags <- function(r) data.frame(layer = 0L, name = c("TITRE", "AUTRE"), value = c("un titre", "x"))
    testthat::with_mocked_bindings(lire_metag(r, "AUTRE"), metags = terra_metags, .package = "terra")
  })
  expect_identical(m, "x")
})
