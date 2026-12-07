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
  expect_lt(sqrt(mean((t$h_pot - t$h_dom)[!absent])^2), 3)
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
