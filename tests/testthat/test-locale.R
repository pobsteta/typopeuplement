# Sorties indépendantes de la locale (mission 023) : ces tests passent sous LC_ALL=C.UTF-8 comme
# sous LC_ALL=C (tâche de CI dédiée). Chaînes non ASCII écrites en \uXXXX : une constante
# accentuée littérale serait retraduite à la lecture du fichier sous LC_ALL=C.

test_that("locale : un CSV ecrit puis relu garde ses accents, octet pour octet", {
  f <- tempfile(fileext = ".csv")
  df <- data.frame(code = c("FÉ", "a"), libelle = c("Forêt fermée", "—"), n = c(1.5, NA),
                   stringsAsFactors = FALSE)
  ecrire_csv_utf8(df, f)
  octets <- readBin(f, "raw", file.size(f))
  expect_identical(octets, charToRaw(enc2utf8(paste0("\"code\",\"libelle\",\"n\"\n\"FÉ\",\"Forêt fermée\",1.5\n",
                                                     "\"a\",\"—\",NA\n"))))
  lu <- lire_csv_utf8(f)
  expect_identical(enc2utf8(lu$libelle), c("Forêt fermée", "—"))
  expect_identical(enc2utf8(lu$code), c("FÉ", "a"))
})

test_that("locale : tris et effectifs par octets, quelle que soit la collation", {
  x <- c("b", "B", "a", "É", "A", NA)
  expect_identical(trier(x[!is.na(x)]), c("A", "B", "a", "b", "É"))
  expect_identical(levels(facteur(x)), c("A", "B", "a", "b", "É"))
  e <- effectifs_tries(c("sans_lidar", "R-GB", "hors_foret", "R-GB"))
  expect_identical(names(e), c("R-GB", "hors_foret", "sans_lidar"))
  expect_identical(as.integer(e), c(2L, 1L, 1L))
})

test_that("locale : une etiquette de raster relue est declaree UTF-8", {
  r <- terra::rast(nrows = 2, ncols = 2, vals = 1:4)
  f <- tempfile(fileext = ".tif")
  terra::metags(r) <- c(TITRE = "non calibré pour la SER C20")
  terra::writeRaster(r, f)
  expect_identical(enc2utf8(lire_metag(terra::rast(f), "TITRE")), "non calibré pour la SER C20")
})

test_that("locale : le sous-processus de rendu recoit une locale UTF-8 si la session n'en a pas", {
  vu <- avec_locale_utf8(Sys.getenv("LC_ALL"))
  if (isTRUE(l10n_info()[["UTF-8"]])) {
    expect_identical(vu, Sys.getenv("LC_ALL"))
  } else {
    expect_match(vu, "UTF-?8", ignore.case = TRUE)
  }
  avant <- Sys.getenv("LC_ALL")
  avec_locale_utf8(NULL)
  expect_identical(Sys.getenv("LC_ALL"), avant)
})
