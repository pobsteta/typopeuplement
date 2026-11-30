# Mission 020 : placettes PSDRF, surface terrière par classe, parts PB/BM/GB, métriques du MNH,
# filtres et validation croisée par blocs. Placettes construites à la main.

# Une tige du plan PSDRF : poids du cercle de 10 m sous 30 cm, angle fixe k % au-dessus.
tige <- function(site, pl, D, grp = "feuillus", taillis = "f", k = 3) {
  R <- max(if (D < 30) 10 else 0, D / k)
  nha <- 1e4 / (pi * R^2)
  data.frame(NumSite = site, NumPlot = as.character(pl), Diam1 = D, Dist = 1, Nha = nha,
             Gha = nha * pi * (D / 200)^2, groupe = grp, Coppice = taillis, stringsAsFactors = FALSE)
}

bornes_pascal <- list(feuillus = list(pb_min = 17.5, bm_min = 27.5, gb_min = 47.5),
                      resineux = list(pb_min = 17.5, bm_min = 27.5, gb_min = 42.5))

test_that("groupes : conif\u00e8res en r\u00e9sineux (if et gen\u00e9vrier compris), le reste en feuillus", {
  expect_equal(groupe_essence_psdrf(c("Pinus nigra", "Quercus petraea", "Taxus baccata",
                                      "Juniperus communis", "Abies alba", "Fagus sylvatica", NA)),
               c("resineux", "feuillus", "resineux", "resineux", "resineux", "feuillus", NA))
})

test_that("poids : cercle de 10 m sous 30 cm (31,83 tiges/ha), angle fixe de 3 % au-dessus", {
  a <- rbind(tige(1, 1, 20), tige(1, 1, 30), tige(1, 1, 60))
  expect_equal(a$Nha[1], 1e4 / (pi * 100), tolerance = 1e-9)        # 31,83
  # Arbre de 60 cm à 3 % : compté jusqu'à 20 m, facteur de surface terrière 2,25 m²/ha.
  expect_equal(a$Nha[3], 1e4 / (pi * 20^2), tolerance = 1e-9)
  expect_equal(a$Gha[2:3], c(2.25, 2.25), tolerance = 1e-9)
  v <- verifier_poids_psdrf(a)
  expect_true(all(v$poids_conforme))
  expect_equal(v$k, rep(3, 3))
  expect_equal(v$angle_fixe, c(FALSE, FALSE, TRUE))  # à 30 cm et 3 %, cercle et angle coïncident (10 m)
  # Angle de 2 % (sites 1 et 79 du jeu) : un arbre de 21 cm est compté jusqu'à 10,5 m, pas 10 m.
  # C'est la règle du jeu, R = max(10, D/2), et non celle du § 4.4 de la notice (cercle de 10 m
  # sous 30 cm) : la vérification suit le jeu.
  b <- rbind(tige(2, 1, 21, k = 2), tige(2, 1, 40, k = 2), tige(2, 1, 18, k = 2))
  expect_equal(b$Nha[1], 1e4 / (pi * 10.5^2), tolerance = 1e-9)
  vb <- verifier_poids_psdrf(b)
  expect_true(all(vb$poids_conforme))
  expect_equal(vb$k, rep(2, 3))
  # Un poids faux est vu.
  b$Nha[3] <- 20
  expect_false(verifier_poids_psdrf(b)$poids_conforme[3])
})

test_that("surface terri\u00e8re : conversion \u00e0 l'hectare, classes de 5 cm, groupes et taillis", {
  # Placette A : 3 chênes de 20 cm (cercle de 10 m), un chêne de 60 cm (angle fixe), un pin de
  # 45 cm (angle fixe), un rejet de 10 cm. Placette B : aucune tige.
  a <- rbind(tige(1, "A", 20), tige(1, "A", 20), tige(1, "A", 20), tige(1, "A", 60),
             tige(1, "A", 45, "resineux"), tige(1, "A", 10, taillis = "t"))
  g <- surface_terriere_psdrf(a, placettes = data.frame(NumSite = 1, NumPlot = c("A", "B")))
  g20 <- 3 * (1e4 / (pi * 100)) * pi * 0.1^2        # 3 × 31,83 × 0,0314 = 3 m²/ha
  expect_equal(g20, 3, tolerance = 1e-9)
  expect_equal(g$g_feu_20, c(3, 0), tolerance = 1e-9)
  expect_equal(g$g_feu_60, c(2.25, 0), tolerance = 1e-9)  # un arbre à angle fixe vaut le facteur
  expect_equal(g$g_res_45, c(2.25, 0), tolerance = 1e-9)
  g10 <- 1e4 / (pi * 100) * pi * 0.05^2              # 0,25 m²/ha
  expect_equal(g$g_feu_10, c(g10, 0), tolerance = 1e-9)
  expect_equal(g$g_total, c(3 + 2.25 + 2.25 + g10, 0), tolerance = 1e-9)
  expect_equal(g$g_resineux[1], 2.25, tolerance = 1e-9)
  expect_equal(g$part_taillis, c(g10 / g$g_total[1], NA))
  expect_equal(g$n_tiges, c(6L, 0L))
  # Bornes de classes : 7,5 inclus en classe 10, 12,5 en classe 15, 17,5 en classe 20.
  b <- rbind(tige(1, "C", 7.5), tige(1, "C", 12.49), tige(1, "C", 12.5), tige(1, "C", 17.5))
  gb <- surface_terriere_psdrf(b)
  expect_gt(gb$g_feu_10, 0); expect_gt(gb$g_feu_15, 0); expect_gt(gb$g_feu_20, 0)
  expect_equal(gb$g_feu_10, sum(b$Gha[1:2]), tolerance = 1e-9)
  # Sous 7,5 cm : ignoré ; au-delà de la dernière classe : rangé dans la dernière.
  gc <- surface_terriere_psdrf(rbind(tige(1, "D", 5), tige(1, "D", 120)))
  expect_equal(gc$g_total, 2.25, tolerance = 1e-9)
  expect_equal(gc$g_feu_80, 2.25, tolerance = 1e-9)
  # Une tige sans groupe (essence indéterminée) est écartée et comptée.
  i <- tige(1, "E", 20); i$groupe <- NA
  ge <- surface_terriere_psdrf(rbind(tige(1, "E", 20), i))
  expect_equal(ge$g_total, 1, tolerance = 1e-9)
  expect_equal(attr(ge, "n_sans_groupe"), 1L)
  expect_equal(attr(ge, "g_sans_groupe"), 1, tolerance = 1e-9)
})

test_that("parts PB/BM/GB aux bornes de Pascal, r\u00e9sineux GB d\u00e8s 42,5 cm", {
  a <- rbind(tige(1, "A", 20), tige(1, "A", 20), tige(1, "A", 20), tige(1, "A", 60),
             tige(1, "A", 45, "resineux"), tige(1, "A", 10))
  g <- surface_terriere_psdrf(a)
  p <- parts_pbbmgb(g, bornes_pascal)
  # PB : 3 (chênes de 20) ; BM : 0 ; GB : 2,25 (chêne de 60) + 2,25 (pin de 45, GB en résineux).
  expect_equal(c(p$g_pb, p$g_bm, p$g_gb), c(3, 0, 4.5), tolerance = 1e-9)
  expect_equal(p$g_capital, 7.5, tolerance = 1e-9)        # le rejet de 10 cm n'est pas du capital
  expect_equal(p$part_pb + p$part_bm + p$part_gb, 1)
  # Un feuillu de 45 cm est un BM.
  q <- parts_pbbmgb(surface_terriere_psdrf(tige(1, "B", 45)), bornes_pascal)
  expect_equal(c(q$part_pb, q$part_bm, q$part_gb), c(0, 1, 0))
  # Capital nul : parts NA ; bornes hors des limites de classes : erreur.
  expect_true(is.na(parts_pbbmgb(surface_terriere_psdrf(tige(1, "C", 10)), bornes_pascal)$part_pb))
  mauvaises <- bornes_pascal; mauvaises$feuillus$bm_min <- 30
  expect_erreur(parts_pbbmgb(g, mauvaises), "limites de classes")
})

test_that("m\u00e9triques du MNH : disque de 15 m, moyenne sur l'incertitude du centre, bord sans LiDAR", {
  # MNH de 0,5 m sur 100 × 100 m : 20 m à l'est de x = 50, 0 m à l'ouest.
  r <- terra::rast(nrows = 200, ncols = 200, xmin = 0, xmax = 100, ymin = 0, ymax = 100, crs = "EPSG:2154")
  xy <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
  terra::values(r) <- ifelse(xy[, 1] >= 50, 20, 0)
  m0 <- metriques_mnh_disque(r, 50, 50, decalage_m = 0)
  expect_equal(m0$couvert_2, 0.5, tolerance = 0.02)
  expect_equal(m0$h_max, 20)
  expect_equal(m0$part_vue, 1)
  # Loin de la limite : couvert plein, même avec les décalages.
  m1 <- metriques_mnh_disque(r, 75, 50)
  expect_equal(m1$couvert_20, 1); expect_equal(m1$h_moy, 20)
  # Avec décalages de 5 m, symétrique : la moyenne reste 0,5 sur la limite.
  m2 <- metriques_mnh_disque(r, 50, 50)
  expect_equal(m2$couvert_2, 0.5, tolerance = 0.02)
  # Un disque qui sort du MNH n'est pas calculé.
  expect_true(is.na(metriques_mnh_disque(r, 10, 50)$h_moy))
  # Orientation nord-sud : 20 m au nord de y = 50, 0 m au sud.
  rn <- r; terra::values(rn) <- ifelse(xy[, 2] >= 50, 20, 0)
  expect_equal(metriques_mnh_disque(rn, 50, 75)$couvert_20, 1)
  expect_equal(metriques_mnh_disque(rn, 50, 25)$couvert_2, 0)
  # Des cellules sans valeur (pas de LiDAR) au-delà de 20 % : NA.
  terra::values(r)[xy[, 2] > 50] <- NA
  expect_true(is.na(metriques_mnh_disque(r, 75, 50, decalage_m = 0)$h_moy))
})

test_that("saison du vol : hors feuilles, en feuilles, mixte", {
  expect_equal(saison_vol(c("2023-03-17", "2022-07-06", "2021-07-21", NA),
                          c("2023-03-17", "2022-07-06", "2022-07-13", NA)),
               c("hors_feuilles", "en_feuilles", "mixte", NA))
})

test_that("filtres : zone, \u00e9cart au vol, MNH, coupe suspect\u00e9e ; comptes dans l'ordre", {
  p <- data.frame(ser = c("C20", "C20", "C20", "C51", "C20", "D11"),
                  annee_releve = c(2015, 2005, 2015, 2015, 2015, 2015),
                  lidar_debut = c("2023-03-01", "2023-03-01", "2023-03-01", "2023-03-01", NA, "2023-03-01"),
                  g_total = c(25, 25, 25, 25, 25, 25), couvert_5_centre = c(0.9, 0.9, 0.1, 0.9, 0.9, 0.9),
                  mnh_ok = TRUE)
  f <- filtrer_placettes_psdrf(p, "C20", ecart_max_ans = 10)
  expect_equal(f$placettes$ecart_ans, c(8, 18, 8, 8, NA, 8))
  expect_equal(f$comptes$filtre, c("zone", "vol_date", "ecart", "mnh", "sans_coupe"))
  expect_equal(f$comptes$ser, c(4, 3, 2, 2, 1))
  expect_equal(f$comptes$greco, c(5, 4, 3, 3, 2))
  expect_equal(f$placettes$garde_ser, c(TRUE, FALSE, FALSE, FALSE, FALSE, FALSE))
  expect_equal(filtrer_placettes_psdrf(p, "C20", ecart_max_ans = 20)$comptes$ser[5], 2)
})

test_that("blocs spatiaux : un site entier dans un bloc ; validation crois\u00e9e et erreurs", {
  x <- c(1000, 1100, 19900, 20100, 50000); y <- rep(1000, 5)
  b <- blocs_spatiaux(x, y, groupe = c("s1", "s1", "s2", "s2", "s3"), cote_m = 20000)
  expect_equal(b[1], b[2]); expect_equal(b[3], b[4])   # s2 coupe la maille : son centroïde décide
  expect_length(unique(b), 3)
  expect_equal(erreurs_continues(c(1, 2, 3), c(2, 3, 4))[c("rmse", "biais")], c(rmse = 1, biais = 1))
  expect_equal(unname(erreurs_continues(c(1, 2, 3), c(2, 2, 2))["r2"]), 0)
  set.seed(1)
  d <- data.frame(a = runif(60), z = runif(60))
  d$y <- 10 * d$a + stats::rnorm(60, sd = 0.2)
  cv <- validation_croisee_blocs(d, c("a", "z"), "y", blocs = rep(1:6, each = 10), nombre_arbres = 50)
  e <- erreurs_continues(d$y, cv$predit$y); e0 <- erreurs_continues(d$y, cv$nul$y)
  expect_lt(e[["rmse"]], e0[["rmse"]])
  expect_true(all(!is.na(cv$predit$y)))
})

test_that("lire_psdrf : table des essences en ISO-8859-1 lue en entier, quelle que soit la locale", {
  d <- withr::local_tempdir()
  # Table avec accents (latin1), un code sans nom latin, un code en double.
  ess <- c('"Species","SpName"', '"CHE","Quercus petraea"', '"ALF","Sorbus latifolia (alisier de Fontainebleau, \u00e9)"',
           '"F.D",NA', '"COR","Sorbus domestica"', '"COR","Cornus sp"', '"PIN","Pinus nigra (\u00e9\u00e8)"')
  writeBin(iconv(paste0(paste(ess, collapse = "\n"), "\n"), "UTF-8", "latin1", toRaw = TRUE)[[1]],
           file.path(d, "SpeciesCode.csv"))
  writeLines(c("NumSite,NumPlot,Species,Diam1,Diam2,Dist,Coppice,Nha,Gha",
               "1,1,CHE,20,NA,5,f,31.83,1", "1,1,PIN,40,40,5,f,17.9,2.25", "1,1,F.D,10,NA,5,t,31.83,0.25",
               "1,1,CORM,12,NA,5,f,31.83,0.36", "1,1,IND,15,NA,5,f,31.83,0.56", "1,1,COR,9,NA,5,f,31.83,0.2"),
             file.path(d, "Trees.csv"))
  writeLines(c("NumSite,NumPlot,YearMeasure", "1,1,2015"), file.path(d, "Plots.csv"))
  lire <- function() lire_psdrf(d)
  ps <- lire()
  expect_equal(nrow(ps$essences), 6L)
  expect_true(grepl("\u00e9", ps$essences$SpName[ps$essences$Species == "ALF"]))
  expect_equal(ps$arbres$groupe, c("feuillus", "resineux", "feuillus", "feuillus", NA, "feuillus"))
  # Par le code et la table TAXREF du paquet, pas par le nom de SpeciesCode.csv.
  expect_equal(ps$arbres$cd_ref[1:2], c("197006", "196293"))  # CHE Quercus sp, PIN Pinus sp (genres)
  expect_true(is.na(ps$arbres$cd_ref[6]))                      # COR en double : pas de cd_ref, groupe feuillus
  # Locale non UTF-8 : même résultat (la lecture ne dépend pas de la locale).
  ancien <- Sys.getlocale("LC_CTYPE")
  ok <- suppressWarnings(Sys.setlocale("LC_CTYPE", "C"))
  if (nzchar(ok)) {
    on.exit(Sys.setlocale("LC_CTYPE", ancien), add = TRUE)
    psc <- lire()
    expect_equal(nrow(psc$essences), 6L)
    expect_equal(psc$arbres$groupe, ps$arbres$groupe)
  }
  # Un code absent de la table de correspondance est signalé avec ses effectifs, sans groupe.
  cat("1,1,XYZ,20,NA,5,f,31.83,1\n1,1,XYZ,21,NA,5,f,31.83,1\n", file = file.path(d, "Trees.csv"), append = TRUE)
  expect_warning(ps2 <- lire_psdrf(d), "XYZ \\(2\\)")
  expect_true(all(is.na(ps2$arbres$groupe[ps2$arbres$Species == "XYZ"])))
  # Un fichier absent arrête la lecture.
  unlink(file.path(d, "Plots.csv"))
  expect_erreur(lire_psdrf(d), "fichiers PSDRF absents")
})

test_that("m\u00e9triques d'un ensemble de cellules : valeurs, hauteurs n\u00e9gatives, vide", {
  m <- metriques_mnh_placette(c(-1, 0, 4, 10, 20), quantiles = 0.5, seuils_couvert_m = c(2, 10))
  expect_equal(names(m), c("h_moy", "h_sd", "h_q50", "h_max", "couvert_2", "couvert_10"))
  expect_equal(m[["h_moy"]], 34 / 5)          # -1 ramené à 0
  expect_equal(m[["h_q50"]], 4)
  expect_equal(m[["h_max"]], 20)
  expect_equal(m[["couvert_2"]], 3 / 5)
  expect_equal(m[["couvert_10"]], 2 / 5)
  expect_equal(m[["h_sd"]], stats::sd(c(0, 0, 4, 10, 20)))
  expect_equal(metriques_mnh_placette(5)[["h_sd"]], 0)
  vide <- metriques_mnh_placette(numeric(0))
  expect_true(all(is.na(vide)))
  expect_equal(names(vide), names(metriques_mnh_placette(1)))
})
