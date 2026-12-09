# Mission 212 : script du plafond h_pot de Couchey sur la grille de 20 m de la station.

script <- function() {
  f <- system.file("scripts", "couchey_hpot.R", package = "typopeuplement")
  if (!nzchar(f)) f <- testthat::test_path("..", "..", "inst", "scripts", "couchey_hpot.R")
  f
}

test_that("le script de Couchey est de l'R valide et n'ecrit que dans le dossier de sortie", {
  f <- script()
  skip_if_not(file.exists(f))
  expect_silent(parse(f))
  src <- readLines(f, warn = FALSE)
  expect_false(any(grepl("sylvigenese", src[grepl("writeRaster|writeLines|write\\.csv|saveRDS", src)])))
  expect_true(any(grepl("grille_depuis_station", src)))
})

test_that("la carte de station de Couchey est sur une grille de 20 m, origine multiple de 20 m", {
  f <- path.expand("~/dev/sylvigenese/data/couchey/inputs/station_gradients.tif")
  skip_if_not(file.exists(f))
  g <- grille_depuis_station(terra::rast(f))
  expect_equal(terra::res(g), c(20, 20))
  expect_equal(terra::xmin(g) %% 20, 0)
})
