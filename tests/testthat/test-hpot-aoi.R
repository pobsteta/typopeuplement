# Mission 197 : h_pot sur toute l'emprise, a partir d'un MHC et d'une carte de station.

fabriquer_zone <- function() {
  grille <- typopeuplement:::grille_hpot(xmin = 1000, ymax = 5000, res = 25, ncol = 12, nrow = 10)
  # Milieu a 20 m (pas celui de la grille) : un gradient croissant vers l'est ; le coin nord-est manque.
  g <- terra::rast(xmin = 1000, xmax = 1300, ymin = 4750, ymax = 5000, resolution = 20, crs = "EPSG:2154")
  xy <- terra::xyFromCell(g, seq_len(terra::ncell(g)))
  terra::values(g) <- (xy[, 1] - 1000) / 300
  names(g) <- "trophic"
  g[xy[, 1] > 1260 & xy[, 2] > 4950] <- NA
  # MHC a 0,5 m : couvert plein, hauteur = 20 + 10 x gradient (le milieu explique la hauteur).
  chm <- terra::rast(xmin = 1000, xmax = 1300, ymin = 4750, ymax = 5000, resolution = 0.5, crs = "EPSG:2154")
  cxy <- terra::xyFromCell(chm, seq_len(terra::ncell(chm)))
  terra::values(chm) <- 20 + 10 * (cxy[, 1] - 1000) / 300
  poly <- function(x0, x1, y0, y1) sf::st_sf(geometry = sf::st_sfc(sf::st_polygon(list(
    cbind(c(x0, x1, x1, x0, x0), c(y0, y0, y1, y1, y0)))), crs = 2154))
  list(grille = grille, milieu = g, chm = chm, foret = poly(1000, 1300, 4750, 5000), aoi = poly(1000, 1300, 4750, 5000))
}

test_that("la structure du MHC suit la regle de h_ref et le couvert", {
  z <- fabriquer_zone()
  st <- structure_chm_grille(z$chm, z$grille)
  expect_equal(nrow(st), 120)
  expect_true(all(st$couvert == 1))
  # Hauteur de reference = moyenne des plus hautes cellules de la cellule de 25 m : entre 20 et 30 m, croissante.
  expect_true(all(st$h_dom >= 20 & st$h_dom <= 30))
  expect_gt(st$h_dom[12], st$h_dom[1])
})

test_that("une cellule sans MHC reste sans valeur, pas un couvert de 0", {
  z <- fabriquer_zone()
  z$chm[z$chm > 0] <- NA
  st <- structure_chm_grille(z$chm, z$grille)
  expect_true(all(is.na(st$h_dom)))
  expect_true(all(is.na(st$couvert)))
})

test_that("h_pot est predit sur toute l'emprise, et le milieu absent reste vide, avec son motif", {
  z <- fabriquer_zone()
  r <- hauteur_potentielle_aoi(z$chm, z$grille, z$milieu, z$foret, z$aoi)
  t <- r$table
  expect_gt(r$n_adultes, 20)
  absent <- is.na(t$trophic)
  expect_true(any(absent))
  expect_true(all(is.na(t$h_pot[absent])))
  expect_true(all(t$motif[absent] == "milieu absent de la carte de station"))
  expect_false(anyNA(t$h_pot[!absent]))
  # Le plafond retrouve la hauteur donnee par le milieu, a quelques metres pres.
  expect_lt(sqrt(mean((t$h_pot - t$h_dom)[!absent]^2)), 3)
  expect_true(all(t$h_pot[!absent] >= 19))
})

test_that("variables.tif porte la bande h_pot, et les cellules de foret sans plafond sont listees", {
  z <- fabriquer_zone()
  r <- hauteur_potentielle_aoi(z$chm, z$grille, z$milieu, z$foret, z$aoi)
  d <- tempfile("hpot")
  e <- ecrire_variables_hpot(r, z$grille, d)
  v <- terra::rast(e$chemin)
  expect_true("h_pot" %in% names(v))
  expect_equal(terra::ncell(v), 120)
  expect_equal(sum(is.na(terra::values(v[["h_pot"]]))), sum(is.na(r$table$h_pot)))
  expect_equal(nrow(e$sans_plafond), sum(r$table$en_foret & is.na(r$table$h_pot)))
  expect_true(file.exists(file.path(d, "cellules_foret_sans_plafond.csv")))
})

test_that("la grille suit la regle de grid_template() : emprise arrondie vers l'exterieur au multiple de 25 m", {
  # Emprise du masque de foret de Marsannay (sylvigenese) : coin nord-ouest attendu 845 975 / 6 690 925, 201 x 178.
  g <- grille_depuis_emprise(c(845999.8, 6686492, 850999.8, 6690901), 25)
  expect_equal(c(terra::xmin(g), terra::ymax(g)), c(845975, 6690925))
  expect_equal(c(terra::ncol(g), terra::nrow(g)), c(201, 178))
  # Marge contre l'arrondi : une emprise deja sur un multiple n'ouvre pas de maille.
  g2 <- grille_depuis_emprise(c(700000.0000001, 6600000, 700100, 6600050.0000001), 25)
  expect_equal(c(terra::xmin(g2), terra::xmax(g2), terra::ymax(g2)), c(700000, 700100, 6600050))
})

test_that("foret plus petite que l'aoi : apprentissage limite a la foret, prediction hors foret", {
  z <- fabriquer_zone()
  poly <- function(x0, x1, y0, y1) sf::st_sf(geometry = sf::st_sfc(sf::st_polygon(list(
    cbind(c(x0, x1, x1, x0, x0), c(y0, y0, y1, y1, y0)))), crs = 2154))
  petite <- poly(1000, 1150, 4750, 5000)  # moitie ouest
  z$chm[terra::xFromCell(z$chm, seq_len(terra::ncell(z$chm))) > 1150] <- 1  # hors foret : jeunes (pas adultes)
  r <- hauteur_potentielle_aoi(z$chm, z$grille, z$milieu, petite, z$aoi)
  t <- r$table
  expect_lt(sum(t$en_foret), sum(t$en_aoi))
  # Seuls les adultes de la foret ont appris : moins que si toute l'aoi servait (la moitie est a 1 m).
  expect_equal(r$n_adultes, sum(t$en_foret & t$h_dom >= 15 & t$couvert >= 0.7 & !is.na(t$trophic)))
  # Hors foret, la ou le milieu existe, h_pot est predit.
  hors <- !t$en_foret & !is.na(t$trophic)
  expect_true(any(hors))
  expect_false(anyNA(t$h_pot[hors]))
})

test_that("grille_depuis_station reprend la geometrie de la station et refuse une origine non alignee (mission 209)", {
  m <- terra::rast(xmin = 845980, xmax = 846100, ymin = 6686000, ymax = 6686100, resolution = 20, crs = "EPSG:2154", nlyrs = 3)
  g <- grille_depuis_station(m)
  expect_equal(as.vector(terra::ext(g)), as.vector(terra::ext(m)))
  expect_equal(terra::res(g), c(20, 20))
  expect_equal(terra::nlyr(g), 1)
  expect_equal(terra::xyFromCell(g, 1:terra::ncell(g)), terra::xyFromCell(m, 1:terra::ncell(m)))
  decale <- terra::rast(xmin = 845985, xmax = 846105, ymin = 6686000, ymax = 6686100, resolution = 20, crs = "EPSG:2154")
  expect_error(grille_depuis_station(decale), "multiple du pas")
  autre <- terra::rast(xmin = 0, xmax = 100, ymin = 0, ymax = 100, resolution = 20, crs = "EPSG:4326")
  expect_error(grille_depuis_station(autre), "2154")
})

test_that("la chaine h_pot tourne sur la grille de 20 m de la station, la grille de 25 m reste possible (mission 209)", {
  z <- fabriquer_zone()
  # Station alignee sur des multiples de 20 m (la fixture de base ne l'est pas : 4 750 n'en est pas un).
  mil <- terra::rast(xmin = 1000, xmax = 1300, ymin = 4760, ymax = 5000, resolution = 20, crs = "EPSG:2154")
  xy <- terra::xyFromCell(mil, seq_len(terra::ncell(mil)))
  terra::values(mil) <- (xy[, 1] - 1000) / 300
  names(mil) <- "trophic"
  mil[xy[, 1] > 1260 & xy[, 2] > 4950] <- NA
  g <- grille_depuis_station(mil)
  r <- hauteur_potentielle_aoi(z$chm, g, mil, z$foret, z$aoi)
  expect_equal(nrow(r$table), terra::ncell(mil))
  # Cellules alignees : le milieu manque exactement la ou la station manque, rien n'est invente.
  expect_equal(is.na(r$table$trophic), is.na(terra::values(mil[["trophic"]], mat = FALSE)))
  expect_equal(is.na(r$table$h_pot), is.na(r$table$trophic))
  # La voie de la mission 197 (25 m) n'est pas cassee.
  r25 <- hauteur_potentielle_aoi(z$chm, z$grille, z$milieu, z$foret, z$aoi)
  expect_equal(nrow(r25$table), 120)
})
