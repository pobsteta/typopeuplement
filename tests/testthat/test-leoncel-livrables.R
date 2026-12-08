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
