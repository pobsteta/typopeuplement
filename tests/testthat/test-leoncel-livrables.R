# Mission 208 : fonctions de choix des trois pixels et de comptage du script leoncel_livrables.R.
charger_leoncel <- function() {
  e <- new.env()
  sys.source(normalizePath(testthat::test_path("..", "..", "inst", "scripts", "leoncel_livrables.R")), envir = e)
  e
}

test_that("role_pixel : un rôle par pixel, jamais le premier type par défaut", {
  e <- charger_leoncel()
  d <- data.frame(type = c("FRE", "FRE", NA, NA), entre_deux = c(FALSE, TRUE, NA, NA),
                  type_second = c("FIR", "FIR", NA, NA), hors_cle = c(NA, NA, TRUE, NA))
  expect_equal(e$role_pixel(d, "FRE franc"), c(TRUE, FALSE, FALSE, FALSE))
  expect_equal(e$role_pixel(d, "entre FRE et FIR"), c(FALSE, TRUE, FALSE, FALSE))
  expect_equal(e$role_pixel(d, "hors cle"), c(FALSE, FALSE, TRUE, FALSE))  # non précomptable : pas hors clé
  expect_error(e$role_pixel(d, "autre"))
})

test_that("centre_pixel : centre de la cellule de 26,6 m de la grille donnée", {
  e <- charger_leoncel()
  xmin <- 872385; ymax <- 6431020
  c1 <- e$centre_pixel(874248.9, 6424551.7, xmin, ymax)
  expect_equal(((c1[1] - xmin) / 26.6) %% 1, 0.5, tolerance = 1e-9)
  expect_equal(((ymax - c1[2]) / 26.6) %% 1, 0.5, tolerance = 1e-9)
  expect_lte(abs(c1[1] - 874248.9), 13.3 + 1e-9)
  expect_lte(abs(c1[2] - 6424551.7), 13.3 + 1e-9)
})

test_that("repartition_ha : hectares du pixel de 26,6 m, sans type compté à part", {
  e <- charger_leoncel()
  r <- e$repartition_ha(c("FRE", "FRE", NA))
  expect_equal(r$pixels[r$type == "FRE"], 2L)
  expect_equal(r$ha[r$type == "sans type"], round(26.6^2 / 1e4, 1))
  expect_equal(sum(r$pixels), 3L)
})

carte_simulee <- function() {
  data.frame(x = c(0, 26.6, 53.2, 79.8, 500), y = 0,
             type = c("FRE", "FRE", "FIR", "FRE", "FRE"),
             type_second = c("FIR", "FIR", "FRE", "FIR", "FIR"),
             proba_second = c(0.1, 0.4, 0.3, 0.4, 0.45),
             entre_deux = c(FALSE, FALSE, FALSE, FALSE, TRUE),
             hors_cle = NA)
}

test_that("choisir_pixel : le pixel provisoire du bon rôle est gardé, recalé", {
  e <- charger_leoncel(); s <- carte_simulee()
  ch <- e$choisir_pixel(s, "FRE franc", rep(TRUE, 5), c(3, 2), c(0, 0))
  expect_true(ch$ok_ici); expect_false(ch$repli)
  expect_equal(ch$choisi$x, 0)
})

test_that("choisir_pixel : mauvais rôle sur place, voisin le plus proche du bon rôle dans la zone", {
  e <- charger_leoncel(); s <- carte_simulee()
  dans <- c(FALSE, TRUE, TRUE, TRUE, FALSE)
  ch <- e$choisir_pixel(s, "FRE franc", dans, c(50, 0), c(53.2, 0))  # le provisoire (53,2) est FIR
  expect_false(ch$ok_ici)
  expect_equal(ch$choisi$x, 26.6)   # FRE franc le plus proche de (50 ; 0) : 26,6 (23,4 m) avant 79,8 (29,8 m)
  expect_false(ch$repli)
})

test_that("choisir_pixel : un pixel du bon rôle près du bord du polygone passe avant le repli (2026-12-08)", {
  e <- charger_leoncel(); s <- carte_simulee()
  dans <- c(TRUE, TRUE, TRUE, TRUE, FALSE)       # zone stricte : l'entre_deux (x = 500) est hors zone...
  dans_poly <- rep(TRUE, 5)                       # ...mais dans le polygone, près de son bord
  ch <- e$choisir_pixel(s, "entre FRE et FIR", dans, c(0, 0), c(0, 0), dans_poly)
  expect_equal(ch$etage, "polygone"); expect_false(ch$repli)
  expect_equal(ch$choisi$x, 500)
  # Sans le polygone entier (comportement d'avant la correction) : repli.
  av <- e$choisir_pixel(s, "entre FRE et FIR", dans, c(0, 0), c(0, 0))
  expect_equal(av$etage, "repli"); expect_true(av$repli)
})

test_that("choisir_pixel : aucun entre_deux dans le polygone, repli sur le second type le plus fort", {
  e <- charger_leoncel(); s <- carte_simulee(); s$entre_deux[5] <- FALSE
  dans <- c(TRUE, TRUE, TRUE, TRUE, FALSE)
  ch <- e$choisir_pixel(s, "entre FRE et FIR", dans, c(0, 0), c(0, 0), rep(TRUE, 5))
  expect_equal(ch$etage, "repli")
  expect_equal(ch$choisi$proba_second, 0.4)
  expect_equal(ch$choisi$x, 26.6)           # 0,4 à égalité (26,6 et 79,8) : le plus proche du provisoire
  vide <- e$choisir_pixel(s, "entre FRE et FIR", rep(FALSE, 5), c(0, 0), c(1000, 1000))
  expect_null(vide$choisi); expect_false(vide$repli)  # rien dans la zone : rien d'inventé
})

test_that("pixel_repli : le second type le plus fort de la zone, NULL si aucun pixel FRE/FIR", {
  e <- charger_leoncel(); s <- carte_simulee()
  expect_equal(e$pixel_repli(s, rep(TRUE, 5), c(0, 0))$x, 500)   # 0,45 est le plus fort
  expect_null(e$pixel_repli(s, rep(FALSE, 5), c(0, 0)))
})
