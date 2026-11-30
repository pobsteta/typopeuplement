# Correspondances d'essences par code TAXREF (mission 021).
#
# Toutes les correspondances d'essences passent par un code : le code de la source (CODE_TFV de la
# BD Forêt V2, code d'essence du PSDRF, code de la bibliothèque de Fortin et al. 2019), son
# `cd_ref` TAXREF (version figée : celle de sylvostation, v18), puis le groupe (feuillus,
# résineux). Les libellés français ne servent qu'à l'affichage. Tables et sources :
# inst/extdata/essences/ (LISEZ-MOI.md), construites par inst/scripts/essences-taxref.R.

# Version de TAXREF des tables du paquet (la même que sylvostation, config.yml : taxref_version "18").
VERSION_TAXREF <- "18"

# Lit un CSV en octets puis le convertit en UTF-8 depuis `encodage`, sans dépendre de la locale
# (sous LC_ALL=C, `fileEncoding` arrête la lecture au premier caractère accentué et perd des lignes
# sans le dire). Le nombre de lignes lues est contrôlé.
lire_csv_octets <- function(fichier, encodage = "UTF-8", ...) {
  octets <- readBin(fichier, "raw", file.size(fichier))
  texte <- iconv(rawToChar(octets), from = encodage, to = "UTF-8")
  if (is.na(texte)) arreter(sprintf("%s : octets invalides pour l'encodage %s", basename(fichier), encodage))
  texte <- sub("^\ufeff", "", texte)
  lignes <- strsplit(texte, "\r?\n")[[1]]
  lignes <- lignes[nzchar(trimws(lignes))]
  out <- utils::read.csv(text = enc2utf8(lignes), stringsAsFactors = FALSE, encoding = "UTF-8", ...)
  if (nrow(out) != length(lignes) - 1L) {
    arreter(sprintf("lecture incompl\u00e8te de %s : %d lignes lues sur %d", basename(fichier), nrow(out), length(lignes) - 1L))
  }
  for (k in seq_along(out)) if (is.character(out[[k]])) Encoding(out[[k]]) <- "UTF-8"
  out
}

#' Table de correspondance des essences vers TAXREF
#'
#' Lit une table de `inst/extdata/essences/` : une ligne par code de la source, colonnes
#' `code_source`, `libelle_source`, `cd_ref` (TAXREF, texte), `nom_latin` (nom de référence
#' TAXREF), `groupe` (`"feuillus"`, `"resineux"`, `"mixte"` pour un mélange de la BD Forêt, ou
#' `NA`), `source`, `remarque`. Un code sans correspondance sûre n'a pas de `cd_ref` ; un
#' rattachement provisoire le dit dans `remarque` (« provisoire », « à vérifier »). La lecture ne
#' dépend ni de la locale ni de l'encodage de la session.
#'
#' @param source `"bdforet_v2"` (postes CODE_TFV du descriptif de contenu, IGN 2016), `"psdrf"`
#'   (codes de `SpeciesCode.csv` du PSDRF, et `CORM`, `Het` de `Trees.csv`) ou `"fortin2019"`
#'   (44 essences de la relation hauteur-diamètre, codes de la bibliothèque `lerfobforesttools`).
#' @param version Version de TAXREF ; seule la v18 a des tables.
#' @return data.frame (toutes les colonnes en texte).
#' @export
table_essences <- function(source = c("bdforet_v2", "psdrf", "fortin2019"), version = VERSION_TAXREF) {
  source <- match.arg(source)
  f <- system.file("extdata", "essences", sprintf("%s_taxref_v%s.csv", source, version), package = "typopeuplement")
  if (!nzchar(f)) arreter(sprintf("pas de table d'essences %s pour TAXREF v%s", source, version))
  t <- lire_csv_octets(f, colClasses = "character")
  verifier_colonnes(t, c("code_source", "libelle_source", "cd_ref", "nom_latin", "groupe", "source", "remarque"),
                    sprintf("la table d'essences %s", source))
  if (anyDuplicated(t$code_source)) arreter(sprintf("table d'essences %s : code en double", source))
  t
}

#' Extrait de TAXREF des essences
#'
#' Les lignes de TAXREF v18 (MNHN/PatriNat) utiles aux tables de [table_essences()] : colonnes
#' `CD_NOM`, `CD_REF`, `LB_NOM`, `RANG`, `ORDRE` (l'ordre donne le groupe : conifères = Pinales,
#' Cupressales, Araucariales).
#'
#' @inheritParams table_essences
#' @return data.frame (texte).
#' @export
taxref_essences <- function(version = VERSION_TAXREF) {
  f <- system.file("extdata", "essences", sprintf("taxref_v%s_essences.csv", version), package = "typopeuplement")
  if (!nzchar(f)) arreter(sprintf("pas d'extrait TAXREF v%s", version))
  lire_csv_octets(f, colClasses = "character")
}

# Effectifs nommés, pour les messages : « FF2-63-63 (12), ZZZ (1) ».
effectifs_codes <- function(x) {
  tab <- effectifs_tries(x)
  list(table = tab, texte = paste(sprintf("%s (%d)", names(tab), as.integer(tab)), collapse = ", "))
}
