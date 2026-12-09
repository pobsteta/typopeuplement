# Mission 212 : plafond h_pot livre sur la grille de la carte de station (zone synthetique).

fabriquer_entrees <- function(racine) {
  entrees <- file.path(racine, "inputs"); dir.create(entrees)
  poly <- function(x0, x1, y0, y1) sf::st_sf(id = 1, geometry = sf::st_sfc(sf::st_polygon(list(
    cbind(c(x0, x1, x1, x0, x0), c(y0, y0, y1, y1, y0)))), crs = 2154))
  # Station a 20 m, un peu plus large que le masque (x <= 1300). Cellules sans milieu : un coin dans le masque, un coin hors du masque.
  g <- terra::rast(xmin = 1000, xmax = 1340, ymin = 4760, ymax = 5000, resolution = 20, crs = "EPSG:2154")
  xy <- terra::xyFromCell(g, seq_len(terra::ncell(g)))
  terra::values(g) <- (xy[, 1] - 1000) / 300
  names(g) <- "trophic"
  g[xy[, 1] > 1260 & xy[, 1] < 1300 & xy[, 2] > 4940] <- NA  # dans le masque
  g[xy[, 1] > 1320 & xy[, 2] > 4940] <- NA  # hors du masque (x > 1300) : ne doit pas etre listee
  terra::writeRaster(g, file.path(entrees, "station_gradients.tif"))
  chm <- terra::rast(xmin = 1000, xmax = 1340, ymin = 4760, ymax = 5000, resolution = 0.5, crs = "EPSG:2154")
  cxy <- terra::xyFromCell(chm, seq_len(terra::ncell(chm)))
  terra::values(chm) <- 20 + 10 * (cxy[, 1] - 1000) / 300
  terra::writeRaster(chm, file.path(entrees, "chm.tif"))
  sf::st_write(poly(1000, 1300, 4760, 5000), file.path(entrees, "forest_mask.gpkg"), quiet = TRUE)
  sf::st_write(poly(1000, 1300, 4760, 5000), file.path(entrees, "aoi.gpkg"), layer = "aoi", quiet = TRUE)
  entrees
}

test_that("la livraison suit la grille de la station, liste les cellules du masque sans plafond et n'ecrit que dans la sortie", {
  racine <- withr::local_tempdir()
  entrees <- fabriquer_entrees(racine)
  avant <- list.files(racine, recursive = TRUE)
  avant_info <- file.info(file.path(racine, avant))$mtime
  sortie <- file.path(racine, "sortie")
  res <- suppressMessages(suppressWarnings(livrer_hpot_station(entrees, sortie, zone = "Zoneessai", provenance = "essai")))

  # Rien hors de la sortie : les entrees sont intactes, tout le nouveau est sous sortie/.
  apres <- list.files(racine, recursive = TRUE)
  expect_equal(avant, apres[!startsWith(apres, "sortie/")])
  expect_equal(file.info(file.path(racine, avant))$mtime, avant_info)
  expect_setequal(list.files(sortie), c("variables.tif", "fiche_validation.md", "cellules_foret_sans_plafond.csv", "bilan.rds"))

  # Grille de sortie = grille de la station (20 m, meme emprise), pas 25 m.
  st <- terra::rast(file.path(entrees, "station_gradients.tif"))
  v <- terra::rast(file.path(sortie, "variables.tif"))
  expect_equal(terra::res(v), c(20, 20))
  expect_equal(as.vector(terra::ext(v)), as.vector(terra::ext(st)))
  expect_equal(dim(v)[1:2], dim(st)[1:2])
  expect_equal(names(v), c("h_pot", "h_pot_sd", "hp_incertaine"))
  expect_true(any(grepl("grille de 20 m", res$fiche)))

  # Le CSV liste exactement les cellules du masque sans h_pot : le coin sans milieu.
  csv <- utils::read.csv(file.path(sortie, "cellules_foret_sans_plafond.csv"))
  sans_milieu <- is.na(terra::values(st)[, 1])
  xs <- terra::xyFromCell(st, seq_len(terra::ncell(st)))[, 1]
  expect_gt(sum(sans_milieu & xs > 1300), 0)  # il existe des cellules sans milieu hors du masque
  attendu <- which(sans_milieu & xs < 1300)
  expect_gt(length(attendu), 0)
  expect_equal(nrow(csv), length(attendu))
  expect_named(csv, c("x", "y", "ligne", "colonne", "motif"))
  expect_true(all(csv$motif == "hors carte de station"))
  expect_equal(terra::cellFromRowCol(st, csv$ligne, csv$colonne), attendu)
  expect_equal(unname(terra::xyFromCell(st, attendu)[, 1]), csv$x)
  expect_true(all(is.na(terra::extract(v[[1]], cbind(csv$x, csv$y))[[1]])))
  # Les chiffres de la fiche sont ceux du masque, pas un « 0 ».
  expect_equal(res$chiffres$foret_sans_plafond, length(attendu))
  expect_true(any(grepl(sprintf("%d n'ont pas de `h_pot`", length(attendu)), res$fiche, fixed = TRUE)))
})
