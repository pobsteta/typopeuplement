# Mission 019 : classe de diametre indicative de l'arbre dominant (relation de Fortin et al., 2019).

chemin_generique2 <- function() {
  racine <- normalizePath(testthat::test_path("..", ".."))
  f <- file.path(racine, "inst", "extdata", "config", "generique-ifn.json")
  if (!file.exists(f)) f <- system.file("extdata", "config", "generique-ifn.json", package = "typopeuplement")
  f
}

# Covariables de l'exemple du rapport de l'acquereur (§ 2.6) : G = 25, pente 0, pas de coupe, T = 15, P = 500, IS = 1.
cov_rapport <- list(G_autres = 25, pente = 0, indice_social = 1, coupe = 0, temperature = 15, precipitations = 500)

test_that("coefficients : lecture des fichiers de la bibliotheque, 44 essences, effets et variances", {
  co <- coefficients_hd()
  expect_length(co, 44L)
  q <- co[["Quercus petraea"]]
  expect_equal(q$i, 30)
  expect_equal(q$groupe, "feuillu")
  expect_equal(length(q$effets), length(q$beta))
  expect_equal(q$beta[q$effets == "logdhp"], -11.96504133, tolerance = 1e-8)
  expect_equal(q$beta[q$effets == "logdhp2"], 1.955481802, tolerance = 1e-8)
  expect_equal(q$sigma2_placette, 0.66045988503986, tolerance = 1e-10)
  expect_equal(q$sigma2_residu, 4.02764886821233, tolerance = 1e-10)
  f <- co[["Fagus sylvatica"]]
  expect_equal(f$beta[f$effets == "logdhp*meanPrec"], 0.0008883617047, tolerance = 1e-10)
  expect_equal(co[["Pinus sylvestris"]]$groupe, "conifere")
})

test_that("ordre de grandeur : chene sessile D = 27,5 cm donne H d'environ 20 m (valeurs du rapport)", {
  co <- coefficients_hd()
  expect_equal(hauteur_hd(27.5, "Quercus petraea", cov_rapport, co), 20.3, tolerance = 0.01)
  expect_equal(hauteur_hd(c(17.5, 47.5, 67.5), "Quercus petraea", cov_rapport, co), c(15.4, 27.2, 32.3), tolerance = 0.01)
  expect_equal(hauteur_hd(27.5, "Fagus sylvatica", cov_rapport, co), 21.5, tolerance = 0.01)
  expect_equal(hauteur_hd(27.5, "Pinus sylvestris", cov_rapport, co), 17.3, tolerance = 0.01)
  expect_erreur(hauteur_hd(10, "Quercus inconnu", cov_rapport, co), "absente")
})

test_that("inversion : aller-retour D -> H -> D, et hors domaine", {
  co <- coefficients_hd()
  for (e in c("Quercus petraea", "Fagus sylvatica", "Pinus sylvestris", "Pinus nigra")) {
    d <- c(10, 17.5, 27.5, 47.5, 80, 120)
    r <- diametre_hd(hauteur_hd(d, e, cov_rapport, co), e, cov_rapport, co)
    expect_equal(r$d, d, tolerance = 1e-6, info = e)
    expect_true(all(is.na(r$hors_domaine)), info = e)
  }
  expect_equal(diametre_hd(20, "Quercus petraea", cov_rapport, co)$d, 26.9, tolerance = 0.01)  # rapport § 2.6, IS = 1
  expect_equal(diametre_hd(30, "Quercus petraea", cov_rapport, co)$d, 57.9, tolerance = 0.01)
  bas <- diametre_hd(1, "Quercus petraea", cov_rapport, co); haut <- diametre_hd(80, "Quercus petraea", cov_rapport, co)
  expect_identical(c(bas$hors_domaine, haut$hors_domaine), c("bas", "haut"))
  expect_equal(c(bas$d, haut$d), c(7.5, 150))
  expect_true(is.na(diametre_hd(NA_real_, "Quercus petraea", cov_rapport, co)$d))
})

test_that("bornes des classes : feuillus 17,5 / 27,5 / 47,5, resineux GB des 42,5, cas limites", {
  b <- jsonlite::fromJSON(chemin_generique2(), simplifyVector = FALSE)$national$diametre_indicatif$bornes_cm
  expect_equal(classe_diametre(c(17.4, 17.5, 27.4, 27.5, 47.4, 47.5, 150), "feuillus", b), c(0, 1, 1, 2, 2, 3, 3))
  expect_equal(classe_diametre(c(17.4, 17.5, 27.4, 27.5, 42.4, 42.5, 47.5), "resineux", b), c(0, 1, 1, 2, 2, 3, 3))
  expect_equal(classe_diametre(c(30, 45), c("feuillus", "resineux"), b), c(2, 3))
  expect_true(is.na(classe_diametre(NA_real_, "feuillus", b)))
  expect_erreur(classe_diametre(30, "autre", b), "bornes")
})

test_that("climat : le point le plus proche est lu dans le fichier, jamais suppose", {
  cl <- climat_hd(5.1, 47.3)
  expect_lt(cl$distance_km, 15)
  expect_true(cl$temperature > 8 && cl$temperature < 14)
  expect_true(cl$precipitations > 300 && cl$precipitations < 900)
  expect_erreur(climat_hd(-1.5, 43.3), "aucun point climatique")
})

test_that("essence de substitution : par code de la BD Foret et cd_ref, sinon essence par defaut de la composition", {
  di <- jsonlite::fromJSON(chemin_generique2(), simplifyVector = FALSE)$national$diametre_indicatif
  # Hetre et pin laricio/noir : cd_ref de la table ; chenes decidus et feuillus : substitution par code ;
  # LA6 (formation herbacee) : code connu sans essence du modele, signale ; NA : defaut sans avertissement.
  expect_warning(e <- essence_hd(c("FF1-09-09", "FF1G01-01", "FF2G53-53", "LA6", NA, "FF1-49-49"),
                                 c("feuillu", "feuillu", "conifere", "feuillu", "conifere", NA), di), "LA6 \\(1\\)")
  expect_identical(as.vector(e), c("Fagus sylvatica", "Quercus petraea", "Pinus nigra", "Quercus petraea", "Pinus sylvestris", NA))
})

test_that("essence_hd : un code inconnu est signale avec ses effectifs, jamais remplace en silence", {
  di <- jsonlite::fromJSON(chemin_generique2(), simplifyVector = FALSE)$national$diametre_indicatif
  e <- expect_no_warning(essence_hd(c("FF1-09-09", "FF2-52-52", "FF31", "FO2", NA), c("feuillu", "conifere", "mixte", "conifere", "feuillu"), di))
  expect_identical(as.vector(e), c("Fagus sylvatica", "Pinus sylvestris", "Quercus petraea", "Pinus sylvestris", "Quercus petraea"))
  # Code absent de la table de la BD Foret : avertissement nomme, avec ses effectifs.
  expect_warning(e2 <- essence_hd(c("ZZ9", "ZZ9", "FF1-09-09"), "feuillu", di), "absents de la table.*ZZ9 \\(2\\)")
  expect_identical(as.vector(e2), c("Quercus petraea", "Quercus petraea", "Fagus sylvatica"))
  expect_equal(as.integer(attr(e2, "inconnus")[["ZZ9"]]), 2L)
  # Code connu dont le taxon n'a pas d'essence utilisable (meleze : genre Larix ; douglas : pas de covariables).
  expect_warning(e3 <- essence_hd(c("FF2-63-63", "FF2-64-64", "FF2-64-64"), "conifere", di), "FF2-63-63 \\(1\\), FF2-64-64 \\(2\\)")
  expect_identical(as.vector(e3), rep("Pinus sylvestris", 3))
  # Un libelle n'est pas un code : il est signale, pas reconnu.
  # (Le message passe par la locale de la session : on lit l'attribut, en UTF-8 quelle que soit la locale.)
  expect_warning(e4 <- essence_hd("H\u00eatre", "feuillu", di), "absents de la table")
  expect_identical(names(attr(e4, "inconnus")), "H\u00eatre")
})

test_that("essence_hd : meme resultat sous une locale non UTF-8", {
  di <- jsonlite::fromJSON(chemin_generique2(), simplifyVector = FALSE)$national$diametre_indicatif
  codes <- c("FF1-09-09", "FF1G01-01", "FF2G53-53", "FF2-80-80", "FO3", "FF2-52-52")
  compo <- c("feuillu", "feuillu", "conifere", "conifere", "mixte", "conifere")
  ref <- essence_hd(codes, compo, di)
  ancien <- Sys.getlocale("LC_CTYPE")
  ok <- suppressWarnings(Sys.setlocale("LC_CTYPE", "C"))
  skip_if_not(nzchar(ok), "locale C indisponible")
  on.exit(Sys.setlocale("LC_CTYPE", ancien), add = TRUE)
  expect_identical(essence_hd(codes, compo, di, table_essences("bdforet_v2"), table_essences("fortin2019")), ref)
})

test_that("diametre_hd : une courbe non croissante est refusee, pas inversee en silence", {
  co <- list(truc = list(i = 1L, groupe = "feuillu", effets = c("logdhp"), beta = c(-1), sigma2_placette = 1, sigma2_residu = 1))
  expect_erreur(diametre_hd(10, "truc", cov_rapport, co), "non croissante")
  # Une courbe croissante passe.
  co$truc$beta <- 5
  expect_false(is.na(diametre_hd(10, "truc", cov_rapport, co)$d))
})

test_that("classe indicative : probabilite, hors foret exclu, libelle indicatif, rien n'est ecrit dans type_peuplement.tif", {
  conf <- lire_configuration(chemin_generique2(), "C20")
  v <- data.frame(x = c(850000, 850030, 850060, 850090, 850120), y = 6686000, composition = c("feuillu", "feuillu", "conifere", "feuillu", "feuillu"),
                  code_tfv = c("FF1G01-01", "FF1G01-01", "FF2-52-52", "FF1G01-01", "FF1G01-01"),
                  h_dom = c(12, 20, 24, 30, 20), hors_foret = c(FALSE, FALSE, FALSE, FALSE, TRUE),
                  sans_lidar = FALSE, sans_structure = FALSE)
  cd <- classe_diametre_indicative(v, conf)
  expect_true(is.na(cd$classe[5]))  # hors forêt
  expect_true(cd$classe[1] <= cd$classe[2] && cd$classe[2] <= cd$classe[4])
  expect_true(all(cd$appartenance_classe[1:4] > 0 & cd$appartenance_classe[1:4] <= 1))
  expect_true(all(cd$d_est[1:4] >= 7.5))
  # Un pixel exactement a la hauteur de la borne a une probabilite de rester dans sa classe d'environ 0,5.
  co <- coefficients_hd(); cl <- attr(cd, "climat")
  cv <- list(G_autres = 25.7, pente = 14, indice_social = 1.3, coupe = 0, temperature = cl$temperature, precipitations = cl$precipitations)
  v1 <- v[1, ]; v1$h_dom <- hauteur_hd(27.5, "Quercus petraea", cv, co) + 1e-6; v1$hors_foret <- FALSE
  p1 <- classe_diametre_indicative(v1, conf)
  expect_equal(p1$classe, 2L)
  expect_lt(abs(p1$appartenance_classe - 0.5), 0.2)
  # Declarations : indicatif, non valide, hypotheses, source de la relation, licence.
  decl <- paste(attr(cd, "declarations"), collapse = " ")
  for (m in c("INDICATIVE, non valid\u00e9e", "arbres dominants seuls", "Fortin et al.", "LGPL-3.0", "ch\u00eane sessile", "Climat lu dans le fichier", "BM/GB est tr\u00e8s incertaine"))
    expect_true(grepl(m, decl, fixed = TRUE), info = m)
  # Ecriture : couches classe et probabilite, surfaces, titre « indicatif ».
  carte <- data.frame(x = v$x, y = v$y)
  g <- list(xmin = 849990, xmax = 849990 + 26.6 * 6, ymin = 6685990, ymax = 6685990 + 26.6, resolution = c(26.6, 26.6), crs = terra::crs("EPSG:2154"))
  res <- list(carte = carte, gabarit = g)
  d <- file.path(tempdir(), "diam_ind"); dir.create(d, showWarnings = FALSE)
  surf <- ecrire_classe_diametre(cd, res, d)
  r <- terra::rast(file.path(d, "classe_diametre.tif"))
  expect_equal(names(r), c("classe", "appartenance_classe"))
  expect_match(lire_metag(r, "TITRE"), "indicative, non valid\u00e9e")
  expect_equal(sum(surf$pixels), 4)
  expect_equal(surf$ha, surf$pixels * 26.6^2 / 1e4)
  expect_false(file.exists(file.path(d, "type_peuplement.tif")))
})

test_that("classe indicative : les peupleraies (FP) sont exclues et comptees dans la fiche, codes signales (mission 022)", {
  conf <- lire_configuration(chemin_generique2(), "C20")
  v <- data.frame(x = 850000 + 30 * (0:4), y = 6686000, composition = "feuillu",
                  code_tfv = c("FP", "FP", "FF1G01-01", "ZZ9", "FF1-09-09"),
                  h_dom = 20, hors_foret = FALSE, sans_lidar = FALSE, sans_structure = FALSE,
                  peupleraie = c(TRUE, TRUE, FALSE, FALSE, FALSE))
  # Le code inconnu ZZ9 est signale ; FP n'arrive plus jusqu'a essence_hd (pas d'avertissement sur FP).
  expect_warning(cd <- classe_diametre_indicative(v, conf), "ZZ9 \\(1\\)")
  expect_true(all(is.na(cd$classe[1:2])))
  expect_true(all(is.na(cd$essence_hd[1:2])))
  expect_false(any(is.na(cd$classe[3:5])))
  expect_equal(attr(cd, "n_peupleraie"), 2L)
  expect_equal(as.integer(attr(cd, "inconnus")[["ZZ9"]]), 1L)
  expect_length(attr(cd, "sans_essence_modele"), 0L)
  decl <- attr(cd, "declarations")
  expect_true(any(grepl("Peupleraies \\(poste FP.*: 2 pixels exclus.*Populus", decl)))
  expect_true(any(grepl("absents de la table.*: ZZ9 \\(1\\)\\.", decl)))
  expect_true(any(grepl("sans essence du mod\u00e8le utilisable.*: aucun\\.", decl)))
  # Sans colonne peupleraie, le code FP suffit.
  v$peupleraie <- NULL
  cd2 <- suppressWarnings(classe_diametre_indicative(v, conf))
  expect_equal(attr(cd2, "n_peupleraie"), 2L)
})
