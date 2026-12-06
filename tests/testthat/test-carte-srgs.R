# Mission 018 : branchement de la cle SRGS dans la chaine et cartes SRGS + GSM de l'AOI pilote.
# Extrait de test : fixtures du Vercors (helpers de test-dev-strates-chaine.R).

extrait_vercors_018 <- function() {
  v <- lire_parametres_lidar(testthat::test_path("fixtures", "vercors"))
  rel <- calculer_relief(testthat::test_path("fixtures", "vercors", "milieu", "mnt.tif"),
                         attr(v, "gabarit"))
  list(v = v, milieu = milieu_pixels(rel, v))
}

test_that("types_observes : une ligne hors cle recoit NA, jamais le premier type (018)", {
  chemin <- normalizePath(testthat::test_path("..", "..", "inst", "extdata", "config", "srgs-aura.json"))
  conf <- lire_configuration(chemin, "H10")
  hc <- data.frame(couvert = 0.5, hpot = 3, G = 20, N = 600, c1_hpot = 0.5, c2_hpot = 0, c3_hpot = 0)
  expect_true(is.na(types_observes(conf$cle, hc)))
})

test_that("typer_srgs_gsm : les deux cartes et la confiance couvrent l'extrait", {
  x <- extrait_vercors_018()
  s <- data.frame(x = x$v$x, y = x$v$y, c1_hpot = 0.6, c2_hpot = 0.1, c3_hpot = 0.1, c4_hpot = 0.1)
  dossier <- file.path(tempdir(), "carte_srgs_gsm")
  unlink(dossier, recursive = TRUE)
  res <- typer_srgs_gsm(x$v, "H10", milieu = x$milieu, strates = s, sortie = dossier)
  for (f in c("types.tif", "types_srgs.tif", "confiance.tif", "confiance_srgs.tif",
              "correspondance_types_srgs.csv"))
    expect_true(file.exists(file.path(dossier, f)), info = f)
  expect_equal(nrow(res$srgs$carte), nrow(res$gsm$carte))
  # Pixel sans type SRGS : drapeau hors_cle, pas de type, jamais de repli.
  c <- res$srgs$carte
  expect_true(all(is.na(c$type[c$hors_cle %in% TRUE])))
  expect_true(all(c$type[!is.na(c$type)] %in% c("FRE", "FIR", "TNU", "MFT", "TAS", "PEU", "ACC", "LAN")))
  # Memes pixels, meme grille pour les deux cartes.
  a <- terra::rast(file.path(dossier, "types.tif"))
  b <- terra::rast(file.path(dossier, "types_srgs.tif"))
  expect_true(terra::compareGeom(a, b, stopOnError = FALSE))
  expect_true("hors_cle" %in% names(terra::rast(file.path(dossier, "confiance_srgs.tif"))))
  # Le rapport lit la legende SRGS en premier.
  expect_equal(legendes_livrables(dossier)$id[1], "srgs")
})
