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
  for (f in c("type_peuplement.tif", "type_peuplement_srgs.tif", "confiance.tif", "confiance_srgs.tif",
              "correspondance_types_srgs.csv"))
    expect_true(file.exists(file.path(dossier, f)), info = f)
  expect_equal(nrow(res$srgs$carte), nrow(res$gsm$carte))
  # Pixel sans type SRGS : drapeau hors_cle, pas de type, jamais de repli.
  c <- res$srgs$carte
  expect_true(all(is.na(c$type[c$hors_cle %in% TRUE])))
  expect_true(all(c$type[!is.na(c$type)] %in% c("FRE", "FIR", "TNU", "MFT", "TAS", "PEU", "ACC", "LAN")))
  # Memes pixels, meme grille pour les deux cartes.
  a <- terra::rast(file.path(dossier, "type_peuplement.tif"))
  b <- terra::rast(file.path(dossier, "type_peuplement_srgs.tif"))
  expect_true(terra::compareGeom(a, b, stopOnError = FALSE))
  expect_true("hors_cle" %in% names(terra::rast(file.path(dossier, "confiance_srgs.tif"))))
  # Le rapport lit la legende SRGS en premier.
  expect_equal(legendes_livrables(dossier)$id[1], "srgs")
  expect_true(file.exists(file.path(dossier, "fiche_validation_srgs.md")))
})

test_that("typer_srgs_gsm : des pixels hors cle SRGS (type GSM C) n'ont pas de type", {
  x <- extrait_vercors_018()
  # Strate 1 quasi vide : le GSM range les pixels boises en C, que la cle SRGS ne decrit pas.
  s <- data.frame(x = x$v$x, y = x$v$y, c1_hpot = 0.02, c2_hpot = 0.1, c3_hpot = 0.1, c4_hpot = 0.1)
  dossier <- file.path(tempdir(), "carte_srgs_hors_cle")
  unlink(dossier, recursive = TRUE)
  res <- typer_srgs_gsm(x$v, "H10", milieu = x$milieu, strates = s, sortie = dossier)
  c <- res$srgs$carte
  hc <- c$hors_cle %in% TRUE
  expect_gt(sum(hc), 0)                       # au moins un pixel hors cle
  expect_true(all(is.na(c$type[hc])))         # jamais de repli sur FRE
  expect_true(all(res$gsm$carte$type[hc] %in% c("C", "R", "L", "CH")))
  # Le raster porte le meme trou, et la confiance le drapeau.
  b <- terra::values(terra::rast(file.path(dossier, "type_peuplement_srgs.tif"))[["type"]])
  expect_gte(sum(is.na(b)), sum(hc))
  conf <- terra::values(terra::rast(file.path(dossier, "confiance_srgs.tif"))[["hors_cle"]])
  expect_equal(sum(conf == 1, na.rm = TRUE), sum(hc))
  # La fiche SRGS dit la limite du lissage.
  fiche <- paste(readLines(file.path(dossier, "fiche_validation_srgs.md"), encoding = "UTF-8"), collapse = "\n")
  expect_match(fiche, "règle de Pascal, 2026-12-06", fixed = TRUE)
  expect_match(fiche, "échappent au lissage", fixed = TRUE)
  expect_false(grepl("Limite du lissage", fiche, fixed = TRUE))
})

test_that("lisser_probabilites : un pixel fige garde ses probabilites et compte pour ses voisins", {
  g <- expand.grid(i = 0:4, j = 0:4)
  p <- data.frame(FRE = rep(1, 25), TNU = 0)
  centre <- which(g$i == 2 & g$j == 2)
  p[centre, ] <- c(0, 1)
  fige <- seq_len(25) == centre
  s0 <- lisser_probabilites(p, g$i, g$j, 3)                  # sans figer : le centre devient FRE
  expect_gt(s0$FRE[centre], 0.5)
  s1 <- lisser_probabilites(p, g$i, g$j, 3, figes = fige)
  expect_equal(unlist(s1[centre, ]), c(FRE = 0, TNU = 1))     # fige : probabilites de la cle dure
  voisin <- which(g$i == 1 & g$j == 1)
  expect_equal(s1[voisin, ], s0[voisin, ])                    # voisins lisses comme avant
})

test_that("pixels_tnu : TNU seulement s'il est le type de la cle dure, hors cle exclu", {
  p <- data.frame(FRE = c(1, 0, 0.5, 0), TNU = c(0, 1, 0.5, 0))
  expect_equal(pixels_tnu(p), c(FALSE, TRUE, TRUE, FALSE))
  expect_equal(pixels_tnu(p, hors_cle = c(FALSE, TRUE, FALSE, FALSE)), c(FALSE, FALSE, TRUE, FALSE))
  expect_false(any(pixels_tnu(data.frame(A = 1, B = 0))))
})

test_that("carte SRGS : un pixel de couvert < 0,1 au milieu de pixels FRE sort TNU, un FRE isole reste lisse", {
  x <- extrait_vercors_018()
  s <- data.frame(x = x$v$x, y = x$v$y, c1_hpot = 0.6, c2_hpot = 0.1, c3_hpot = 0.1, c4_hpot = 0.1)
  base <- typer_srgs_gsm(x$v, "H10", milieu = x$milieu, strates = s)$srgs$carte
  # Pixel FRE dont les 8 voisins sont FRE : on abaisse son seul couvert.
  cle <- paste(base$i, base$j)
  type_de <- function(i, j) base$type[match(paste(i, j), cle)]
  entoure <- vapply(seq_len(nrow(base)), function(k) {
    voisins <- type_de(base$i[k] + rep(-1:1, 3), base$j[k] + rep(-1:1, each = 3))
    all(voisins %in% "FRE")
  }, logical(1))
  expect_true(any(entoure))
  k <- which(entoure)[1]
  v <- x$v
  m <- which(v$i == base$i[k] & v$j == base$j[k])
  v$couvert[m] <- 0.05
  res <- typer_srgs_gsm(v, "H10", milieu = x$milieu, strates = s)$srgs$carte
  r <- which(res$i == base$i[k] & res$j == base$j[k])
  expect_equal(res$type[r], "TNU")                # au milieu de FRE : reste TNU
  expect_equal(res$p_TNU[r], 1)                   # confiance de la cle dure
  expect_false(res$hors_cle[r] %in% TRUE)
  # Un FRE isole au milieu de TNU est, lui, lisse (devient TNU).
  v2 <- x$v
  v2$couvert <- 0.05
  v2$couvert[m] <- base$couvert[k]
  iso <- typer_srgs_gsm(v2, "H10", milieu = x$milieu, strates = s)$srgs$carte
  r2 <- which(iso$i == base$i[k] & iso$j == base$j[k])
  expect_equal(iso$type[r2], "TNU")
  expect_lt(iso$p_FRE[r2], 0.5)
})

test_that("fiche_validation : les placettes hors cle (type observe NA) sortent de la matrice", {
  p <- matrix(c(0.9, 0.1, 0.2, 0.8, 0.6, 0.4, 0.5, 0.5), ncol = 2, byrow = TRUE,
              dimnames = list(NULL, c("A", "B")))
  obs <- c("A", "B", NA, NA)
  f <- fiche_validation(obs, p, grappe = c("g1", "g1", "g2", "g2"), ser = "T")
  expect_equal(f$n_hors_cle, 2L)
  expect_equal(sum(f$placette$matrice), 2)
  expect_equal(f$placette$n, 2)
  expect_equal(sum(f$grappe$matrice), 1)
  md <- paste(fiche_en_markdown(f), collapse = "\n")
  expect_match(md, "Placettes hors clé : 2", fixed = TRUE)
  expect_match(md, "sortent de la matrice de confusion", fixed = TRUE)
})
