# Mission 021 : correspondances d'essences par code TAXREF (v18), jamais par libellé.

chemin_generique_ess <- function() {
  racine <- normalizePath(testthat::test_path("..", ".."))
  f <- file.path(racine, "inst", "extdata", "config", "generique-ifn.json")
  if (!file.exists(f)) f <- system.file("extdata", "config", "generique-ifn.json", package = "typopeuplement")
  f
}

ordre_groupe <- function(o) ifelse(o %in% c("Pinales", "Cupressales", "Araucariales"), "resineux", "feuillus")

test_that("tables : une ligne par code, colonnes attendues, cd_ref et noms tires de l'extrait TAXREF v18", {
  tx <- taxref_essences()
  expect_equal(names(tx), c("CD_NOM", "CD_REF", "LB_NOM", "RANG", "ORDRE"))
  expect_false(anyDuplicated(tx$CD_NOM) > 0)
  # Chaque CD_REF de l'extrait y a sa propre ligne (nom de reference).
  expect_true(all(tx$CD_REF %in% tx$CD_NOM))
  attendu <- c(bdforet_v2 = 32L, psdrf = 129L, fortin2019 = 44L)
  for (s in names(attendu)) {
    t <- table_essences(s)
    expect_equal(nrow(t), attendu[[s]], info = s)
    # La BD Foret porte en plus le statut foret de chaque poste et sa source (mission 022).
    expect_equal(names(t), c("code_source", "libelle_source", "cd_ref", "nom_latin", "groupe", "source", "remarque",
                             if (s == "bdforet_v2") c("foret", "source_foret", "ouverte")))
    expect_true(all(t$groupe %in% c("feuillus", "resineux", "mixte", NA)), info = s)
    avec <- !is.na(t$cd_ref)
    expect_true(all(t$cd_ref[avec] %in% tx$CD_NOM), info = s)
    r <- tx[match(t$cd_ref[avec], tx$CD_NOM), ]
    expect_identical(t$nom_latin[avec], r$LB_NOM, info = s)
    expect_identical(t$groupe[avec], ordre_groupe(r$ORDRE), info = s)
    expect_true(all(is.na(t$nom_latin[!avec])), info = s)
    expect_true(all(!is.na(t$source)), info = s)
  }
})

test_that("BD Foret V2 : 32 postes du descriptif, melanges et regroupements sans cd_ref", {
  t <- table_essences("bdforet_v2")
  cd <- stats::setNames(t$cd_ref, t$code_source)
  expect_equal(unname(cd[c("FF1-09-09", "FF2-52-52", "FF2-63-63")]), c("97947", "113703", "923853"))
  expect_equal(sum(!is.na(cd)), 9L)
  # Regroupement pin laricio ou pin noir : groupe seulement (relecture de la mission 021).
  sans <- c("FF2G53-53", "FF1G01-01", "FF1G06-06", "FF1-49-49", "FF1-00-00", "FF2-80-80", "FF2G58-58", "FF2G61-61",
            "FF31", "FF32", "FO1", "FO2", "FO3", "FF0", "LA6")
  expect_true(all(is.na(cd[sans])))
  g <- stats::setNames(t$groupe, t$code_source)
  expect_equal(unname(g[c("FF31", "FF32", "FO3", "FF2-00-00", "FF1-00-00")]), c("mixte", "mixte", "mixte", "resineux", "feuillus"))
  expect_true(all(is.na(g[c("FF0", "FO0", "LA4", "LA6")])))
})

test_that("PSDRF : codes sans nom latin, absents ou en double traites un par un, provisoires, sans cd_ref", {
  t <- table_essences("psdrf")
  speciaux <- c("F.D", "R.D", "FRU", "SAP", "IND", "COR", "CORM", "Het")
  s <- t[match(speciaux, t$code_source), ]
  expect_true(all(is.na(s$cd_ref)))
  expect_equal(s$groupe, c("feuillus", "resineux", "feuillus", "resineux", NA, "feuillus", "feuillus", "feuillus"))
  expect_true(all(grepl("^provisoire", s$remarque[s$code_source != "IND"])))
  # Libellé absent : un vrai NA ; codes non identifiés cités dans la notice PSDRF, p. 8.
  expect_true(all(is.na(s$libelle_source[s$code_source %in% c("F.D", "R.D", "FRU", "SAP", "IND", "CORM", "Het")])))
  expect_true(all(grepl("notice PSDRF du 22/02/2012, p. 8", s$remarque[s$code_source %in% c("F.D", "R.D", "IND")], fixed = TRUE)))
  expect_false(any(grepl("^NA ; ", c(t$remarque, table_essences("fortin2019")$remarque))))
  # Noms de la source corriges avant rattachement : provisoires, un par un.
  corr <- t[grepl("^provisoire : nom de la source corrig", t$remarque), ]
  expect_setequal(corr$code_source, c("AIL", "CHX", "CHZ", "NOI", "PEX", "P.Z", "P.L", "P.O", "ROB", "SAC"))
  expect_false(any(is.na(corr$cd_ref)))
  # 17 rattachements provisoires (10 noms corriges, 7 codes sans nom latin, absents ou en double).
  expect_equal(sum(grepl("^provisoire", t$remarque)), 17L)
  # Le groupe TAXREF (ordre) est celui du classement botanique de la mission 020.
  avec <- !is.na(t$cd_ref) & !grepl("^provisoire", t$remarque)
  expect_identical(groupe_essence_psdrf(t$libelle_source[avec]), t$groupe[avec])
})

test_that("Fortin et al. 2019 : les 44 essences de la relation ont un cd_ref, groupe coherent", {
  t <- table_essences("fortin2019")
  co <- coefficients_hd()
  expect_setequal(t$libelle_source, names(co))
  expect_false(any(is.na(t$cd_ref)))
  g <- vapply(t$libelle_source, function(e) co[[e]]$groupe, "")
  expect_identical(unname(c(feuillu = "feuillus", conifere = "resineux")[g]), t$groupe)
})

test_that("configuration : version TAXREF figee, substitutions par code connues et utilisables", {
  conf <- lire_configuration(chemin_generique_ess(), "C20")
  expect_identical(conf$essences$taxref_version, "18")
  di <- conf$diametre_indicatif
  sub <- di$essences_substitution; sub <- sub[names(sub) != "note"]
  bdf <- table_essences("bdforet_v2", conf$essences$taxref_version)
  fo <- table_essences("fortin2019", conf$essences$taxref_version)
  expect_true(all(names(sub) %in% bdf$code_source))
  pc <- di$essence_par_composition; pc <- pc[names(pc) != "note"]
  ess <- fo$libelle_source[match(c(unlist(sub), unlist(pc)), fo$cd_ref)]
  expect_true(all(ess %in% names(di$covariables$par_essence)))
  expect_error(table_essences("psdrf", "13"), "TAXREF v13")
})

test_that("tables : lecture identique sous une locale non UTF-8", {
  ref <- lapply(c("bdforet_v2", "psdrf", "fortin2019"), table_essences)
  expect_true(any(grepl("\u00e9", ref[[1]]$libelle_source)))
  ancien <- Sys.getlocale("LC_CTYPE")
  ok <- suppressWarnings(Sys.setlocale("LC_CTYPE", "C"))
  skip_if_not(nzchar(ok), "locale C indisponible")
  on.exit(Sys.setlocale("LC_CTYPE", ancien), add = TRUE)
  expect_identical(lapply(c("bdforet_v2", "psdrf", "fortin2019"), table_essences), ref)
})
