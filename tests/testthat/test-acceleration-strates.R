# Mission 211 : accélération de la chaîne sur une grande emprise. Le couvert des strates,
# qui ne dépend pas de la clé, est calculé une seule fois pour les cartes SRGS et GSM ; les
# dalles se traitent en parallèle, avec un nombre de processus réglable et des résultats
# identiques. Aucun test existant n'est modifié.

chemin_config_srgs_211 <- function() {
  normalizePath(testthat::test_path("..", "..", "inst", "extdata", "config", "srgs-aura.json"))
}

extrait_211 <- function() {
  v <- lire_parametres_lidar(testthat::test_path("fixtures", "vercors"))
  rel <- calculer_relief(testthat::test_path("fixtures", "vercors", "milieu", "mnt.tif"),
                         attr(v, "gabarit"))
  list(v = v, milieu = milieu_pixels(rel, v))
}

# Fausse lecture d'une dalle (sans lasR) : des points synthétiques dans les pixels du jeu,
# les lignes paires pour « a.laz », les impaires pour « b.laz » ; compte les appels dans `espion`.
faux_couvert_dalle <- function(espion) {
  function(fichier, gabarit, references, plancher_m = 1, classes = 1:5, ncores = NULL,
           houppiers = NULL, sommets = NULL) {
    espion$appels <- c(espion$appels, basename(fichier))
    r <- as.data.frame(references)
    r <- r[seq_len(nrow(r)) %% 2 == (if (basename(fichier) == "a.laz") 0 else 1), , drop = FALSE]
    grille <- grille_strates(gabarit)
    r$cellule <- cellules_xy(grille, r$x, r$y)
    r <- r[!is.na(r$cellule), , drop = FALSE]
    pts <- data.frame(
      cellule = rep(r$cellule, each = 12),
      Z = unlist(lapply(seq_len(nrow(r)), function(k) c(rep(18 - k %% 5, 6), rep(10, 3), 3, 3, 0))),
      ReturnNumber = 1L, Classification = 5L)
    nom <- setdiff(names(r), c("x", "y", "cellule"))[1]
    rr <- data.frame(cellule = r$cellule)
    rr[[nom]] <- ifelse(is.na(r[[nom]]), 20, r[[nom]])
    cpt <- comptes_strates(pts, rr)
    cpt$x <- r$x[match(cpt$cellule, r$cellule)]
    cpt$y <- r$y[match(cpt$cellule, r$cellule)]
    cpt
  }
}

test_that("nombre de processus : par défaut min(4, coeurs - 1), plafond provisoire nommé", {
  expect_identical(PLAFOND_PROCESSUS_PROVISOIRE, 4L)
  expect_identical(nb_processus_defaut(8), 4L)
  expect_identical(nb_processus_defaut(5), 4L)
  expect_identical(nb_processus_defaut(3), 2L)
  expect_identical(nb_processus_defaut(2), 1L)
  expect_identical(nb_processus_defaut(1), 1L)
  expect_identical(nb_processus_defaut(NA), 1L)
  expect_erreur(verifier_nb_processus(0), "entier")
  expect_erreur(verifier_nb_processus(1.5), "entier")
  expect_erreur(verifier_nb_processus(NA), "entier")
  expect_identical(verifier_nb_processus(2), 2L)
})

test_that("lapply_processus : même résultat, même ordre, erreur remontée", {
  f <- function(i) i^2 + 0.5
  expect_identical(lapply_processus(1:7, f, 1), lapply_processus(1:7, f, 3))
  expect_identical(lapply_processus(1:7, f, 3), lapply(1:7, f))
  expect_length(lapply_processus(list(), f, 2), 0)
  skip_on_os("windows")
  expect_erreur(lapply_processus(1:3, function(i) if (i == 2) stop("boum") else i, 2), "boum")
})

test_that("couverts_depuis_dalles : 1 ou 2 processus donnent les mêmes couverts, dans le même ordre", {
  x <- extrait_211()
  gab <- attr(x$v, "gabarit")
  refs <- data.frame(x = x$v$x, y = x$v$y, hpot = 20)
  espion <- new.env()
  testthat::local_mocked_bindings(couvert_strates_dalle = faux_couvert_dalle(espion))
  seq1 <- couverts_depuis_dalles(c("a.laz", "b.laz"), gab, refs, nb_processus = 1)
  par2 <- couverts_depuis_dalles(c("a.laz", "b.laz"), gab, refs, nb_processus = 2)
  expect_identical(seq1, par2)
  expect_gt(nrow(seq1), 0)
})

test_that("typer_srgs_gsm : séquentiel et parallèle (2 processus) donnent les mêmes cartes et confiances", {
  x <- extrait_211()
  espion <- new.env()
  testthat::local_mocked_bindings(couvert_strates_dalle = faux_couvert_dalle(espion))
  lancer <- function(nb) typer_srgs_gsm(x$v, "H10", milieu = x$milieu,
                                        strates = c("a.laz", "b.laz"),
                                        methode_strates = "tranches", nb_processus = nb)
  s1 <- lancer(1)
  s2 <- lancer(2)
  for (k in c("srgs", "gsm")) {
    expect_identical(s1[[k]]$carte, s2[[k]]$carte)
    expect_identical(s1[[k]]$fiche_validation$declarations, s2[[k]]$fiche_validation$declarations)
  }
  # Les couverts sont bien venus des dalles (pas de strates vides).
  expect_true(any(!is.na(s1$gsm$carte$c1_hpot)))
  expect_false(is.null(s1$srgs$carte$type))
  # nb_processus invalide : arrêt net.
  expect_erreur(lancer(0), "entier")
})

test_that("typer_srgs_gsm : le couvert des strates n'est calculé qu'une fois pour les deux cartes", {
  x <- extrait_211()
  espion <- new.env()
  testthat::local_mocked_bindings(couvert_strates_dalle = faux_couvert_dalle(espion))
  res <- typer_srgs_gsm(x$v, "H10", milieu = x$milieu, strates = c("a.laz", "b.laz"),
                        methode_strates = "tranches", nb_processus = 1)
  # Deux dalles, deux cartes : 2 lectures de dalle et non 4.
  expect_identical(sort(espion$appels), c("a.laz", "b.laz"))
  expect_equal(nrow(res$srgs$carte), nrow(res$gsm$carte))
  # Sans partage (cache absent), chaque appel recalcule : la preuve que l'espion compte bien.
  espion$appels <- NULL
  typer_peuplements(NULL, ser = "H10", configuration = chemin_config_srgs_211(), variables = x$v,
                    milieu = x$milieu, strates = c("a.laz", "b.laz"), methode_strates = "tranches",
                    nb_processus = 1)
  typer_peuplements(NULL, ser = "H10", configuration = chemin_config_srgs_211(), variables = x$v,
                    milieu = x$milieu, strates = c("a.laz", "b.laz"), methode_strates = "tranches",
                    nb_processus = 1)
  expect_length(espion$appels, 4)
})

test_that("cache des strates : une entrée différente recalcule, jamais de résultat périmé", {
  x <- extrait_211()
  espion <- new.env()
  testthat::local_mocked_bindings(couvert_strates_dalle = faux_couvert_dalle(espion))
  conf <- lire_configuration(chemin_config_srgs_211(), "H10")
  cache <- new.env(parent = emptyenv())
  a <- executer_chaine_fournie(x$v, conf, x$milieu, strates = c("a.laz", "b.laz"),
                               methode_strates = "tranches", nb_processus = 1, cache_strates = cache)
  n1 <- length(espion$appels)
  b <- executer_chaine_fournie(x$v, conf, x$milieu, strates = c("a.laz", "b.laz"),
                               methode_strates = "tranches", nb_processus = 1, cache_strates = cache)
  expect_length(espion$appels, n1)             # mêmes entrées : rien recalculé
  expect_identical(a$carte, b$carte)
  # Autre hauteur de référence : recalculé.
  executer_chaine_fournie(x$v, conf, x$milieu, strates = c("a.laz", "b.laz"),
                          methode_strates = "tranches", reference_strates = "hpot_k",
                          nb_processus = 1, cache_strates = cache)
  expect_gt(length(espion$appels), n1)
})
