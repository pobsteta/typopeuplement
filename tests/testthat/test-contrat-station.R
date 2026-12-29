# Contrat station-gradients-v1 d'un livrable et noms des cartes de types (mission 381).

# Arguments d'essai : valeurs fictives d'un jeu synthétique, sans valeur de terrain.
livrable_contrat <- function(env = parent.frame()) {
  d <- withr_dossier(env)
  r <- terra::rast(nrows = 3, ncols = 4, xmin = 845980, xmax = 846060, ymin = 6690960,
                   ymax = 6691020, crs = "EPSG:2154", nlyrs = 3)
  terra::values(r) <- matrix(c(rep(25, 12), rep(3, 12), rep(0, 12)), 12)
  names(r) <- c("h_pot", "h_pot_sd", "hp_incertaine")
  terra::writeRaster(r, file.path(d, "variables.tif"))
  writeLines("masque d'essai", file.path(d, "masque.txt"))
  list(dossier = d, ser = "C20", masque = file.path(d, "masque.txt"), part_extrapolee = 0.25,
       version = "2026.12.8", commit = "0123abc", date_calcul = "2026-12-09T10:00:00Z")
}
withr_dossier <- function(env) {
  d <- tempfile("contrat"); dir.create(d)
  do.call(on.exit, list(substitute(unlink(d, recursive = TRUE), list(d = d)), add = TRUE), envir = env)
  d
}
ecrire <- function(a) do.call(ajouter_contrat_station, a)

test_that("contrat : aller-retour, accord_cle null avec raison, toutes les bandes avant_traitement non", {
  a <- livrable_contrat()
  avant <- tools::md5sum(file.path(a$dossier, "variables.tif"))
  chemin <- ecrire(a)
  x <- jsonlite::read_json(chemin)
  # aucun accent perdu, quelle que soit la locale
  expect_false(any(grepl("<U+", readLines(chemin), fixed = TRUE)))
  expect_identical(basename(chemin), "station-gradients.json")
  expect_true("accord_cle" %in% names(x$validation))
  expect_null(x$validation$accord_cle)
  expect_match(x$validation$accord_cle_raison, "\\S")
  expect_identical(x$validation$statut, "non_valide")
  expect_equal(x$validation$part_extrapolee, 0.25)
  expect_identical(vapply(x$bandes, `[[`, "", "nom"), c("h_pot", "h_pot_sd", "hp_incertaine"))
  expect_true(all(vapply(x$bandes, `[[`, "", "avant_traitement") == "non"))
  expect_equal(x$grille, list(crs = "EPSG:2154", resolution_m = 20, nb_colonnes = 4, nb_lignes = 3,
                              xmin = 845980, ymax = 6691020))
  expect_identical(x$masque$empreinte, unname(tools::sha256sum(a$masque)))
  # le raster n'est pas recalculé
  expect_identical(tools::md5sum(file.path(a$dossier, "variables.tif")), avant)
})

test_that("contrat : chaque champ inconnu arr\u00eate et est nomm\u00e9, rien n'est \u00e9crit", {
  champs <- c(ser = "ser", masque = "masque.empreinte", part_extrapolee = "part_extrapolee",
              version = "producteur.version", commit = "producteur.commit", date_calcul = "date_calcul")
  for (arg in names(champs)) {
    a <- livrable_contrat()
    a[[arg]] <- NULL
    expect_error(ecrire(a), champs[[arg]], fixed = TRUE, info = arg)
    expect_false(file.exists(file.path(a$dossier, "station-gradients.json")), info = arg)
  }
})

test_that("contrat : valeurs mal form\u00e9es et bande inconnue refus\u00e9es", {
  a <- livrable_contrat()
  for (m in list(list(ser = "C20 ; C51"), list(part_extrapolee = 1.2), list(part_extrapolee = NA_real_),
                 list(commit = "inconnu"), list(masque = tempfile()), list(date_calcul = "2026-12-09"))) {
    expect_error(ecrire(utils::modifyList(a, m)), "Contrat non")
  }
  r <- terra::rast(file.path(a$dossier, "variables.tif")) * 1
  names(r)[1] <- "mystere"
  terra::writeRaster(r, file.path(a$dossier, "variables.tif"), overwrite = TRUE)
  expect_error(ecrire(a), "mystere")
})

test_that("contrat : valid\u00e9 par nemeton", {
  skip_if_not_installed("nemeton")
  skip_if_not(exists("valider_station_gradients", asNamespace("nemeton")))
  a <- livrable_contrat()
  chemin <- ecrire(a)
  expect_s3_class(nemeton::valider_station_gradients(chemin), "station_gradients")
  # contre-épreuve : le validateur refuse un contrat amputé
  x <- jsonlite::read_json(chemin)
  x$ser <- NULL
  jsonlite::write_json(x, chemin, auto_unbox = TRUE, null = "null")
  expect_error(nemeton::valider_station_gradients(chemin), "ser")
})

test_that("contrat : champs obligatoires de la copie du sch\u00e9ma pr\u00e9sents", {
  s <- jsonlite::read_json(test_path("fixtures", "station-gradients-v1.schema.json"))
  a <- livrable_contrat()
  x <- jsonlite::read_json(ecrire(a))
  attendus <- function(noeud, objet) {
    expect_true(all(unlist(noeud$required) %in% names(objet)))
  }
  attendus(s, x)
  for (k in c("masque", "grille", "producteur", "validation")) attendus(s$properties[[k]], x[[k]])
  attendus(s$`$defs`$emprise, x$emprise)
  for (b in x$bandes) attendus(s$`$defs`$bande, b)
  expect_match(x$ser, s$properties$ser$pattern)
  expect_match(x$masque$empreinte, s$properties$masque$properties$empreinte$pattern)
})

test_that("noms : la l\u00e9gende lit type_peuplement*.tif, sans repli sur types*.tif", {
  d <- withr_dossier(environment())
  file.create(file.path(d, c("types.tif", "types_srgs.tif")))
  expect_identical(nrow(legendes_livrables(d)), 0L)
  file.create(file.path(d, c("type_peuplement.tif", "type_peuplement_srgs.tif")))
  l <- legendes_livrables(d)
  expect_identical(l$id, c("srgs", "types"))
})

test_that("contrat : sans tools::sha256sum (R < 4.5.0), arret qui dit la version, rien d'ecrit", {
  a <- livrable_contrat()
  testthat::local_mocked_bindings(fonction_sha256 = function() NULL)
  expect_error(ecrire(a), "R 4.5.0", fixed = TRUE)
  expect_false(file.exists(file.path(a$dossier, "station-gradients.json")))
})

test_that("contrat : la copie du schema est celle du nemeton installe", {
  skip_if_not_installed("nemeton")
  installe <- system.file("schemas", "station-gradients-v1.schema.json", package = "nemeton")
  skip_if(!nzchar(installe), "nemeton installe trop ancien : pas de schema station-gradients-v1")
  expect_identical(jsonlite::read_json(test_path("fixtures", "station-gradients-v1.schema.json")),
                   jsonlite::read_json(installe))
})
