# Construit les tables de correspondance des essences vers TAXREF (mission 021).
#
# Usage (depuis la racine du dépôt) :
#   LC_ALL=C.UTF-8 Rscript inst/scripts/essences-taxref.R <TAXREF_v18_2025.zip> <SpeciesCode.csv du PSDRF>
#
# Entrées (hors dépôt, lues seulement) :
# - TAXREF v18 (MNHN/PatriNat), https://assets.patrinat.fr/files/referentiel/TAXREF_v18_2025.zip
#   (60 582 042 octets, MD5 f3b4b9d7d656c2ac57a00c03fc74b805), fichier TAXREFv18.txt ;
# - SpeciesCode.csv de l'archive PSDRF_C1_2023 (Zenodo doi:10.5281/zenodo.11064978, CC BY 4.0),
#   en ISO-8859-1 ;
# - inst/extdata/hd_fortin2019/especes.csv (bibliothèque lerfobforesttools, LGPL-3.0) ;
# - BD Forêt V2 : postes du descriptif de contenu (IGN, janvier 2016), recopiés ci-dessous avec
#   leur page.
#
# Sorties (inst/extdata/essences/) : taxref_v18_essences.csv, bdforet_v2_taxref_v18.csv,
# psdrf_taxref_v18.csv, fortin2019_taxref_v18.csv. Rien n'est inventé : un nom est rattaché à TAXREF par
# égalité de LB_NOM ; toute correction de la source (orthographe, notation) est écrite une à une
# ci-dessous et marquée « provisoire » dans la colonne `remarque`.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2) stop("usage : essences-taxref.R <TAXREF_v18_2025.zip> <SpeciesCode.csv>")
zip_taxref <- args[1]; fichier_psdrf <- args[2]
pkgload::load_all(".", quiet = TRUE)
sortie <- file.path("inst", "extdata", "essences")
dir.create(sortie, showWarnings = FALSE, recursive = TRUE)

# ---- TAXREF : règne végétal, colonnes utiles ------------------------------------------------
md5 <- unname(tools::md5sum(zip_taxref))
if (md5 != "f3b4b9d7d656c2ac57a00c03fc74b805") stop("archive TAXREF inattendue (MD5 ", md5, ")")
con <- unz(zip_taxref, "TAXREFv18.txt", encoding = "UTF-8")
tx <- utils::read.delim(con, quote = "\"", colClasses = "character", encoding = "UTF-8", na.strings = "")
tx <- tx[tx$REGNE == "Plantae", c("CD_NOM", "CD_REF", "RANG", "LB_NOM", "LB_AUTEUR", "ORDRE", "NOM_VERN")]
cat("TAXREF v18, Plantae :", nrow(tx), "lignes\n")

ORDRES_CONIFERES <- c("Pinales", "Cupressales", "Araucariales")  # gymnospermes conifères (ORDRE de TAXREF)
groupe_ordre <- function(o) ifelse(is.na(o), NA_character_, ifelse(o %in% ORDRES_CONIFERES, "resineux", "feuillus"))
ligne_ref <- function(cd_ref) tx[match(cd_ref, tx$CD_NOM), ]

# Rattache un LB_NOM exact. Plusieurs lignes de même LB_NOM (homonymes, noms mal appliqués) : on
# garde le nom valide (CD_NOM = CD_REF) ; à défaut un CD_REF unique ; sinon ambigu (pas de cd_ref).
rattacher_lb <- function(q) {
  m <- tx[!is.na(tx$LB_NOM) & tx$LB_NOM == q, ]
  if (nrow(m) == 0) return(NULL)
  v <- m[m$CD_NOM == m$CD_REF, ]
  if (nrow(v) == 1) return(v)
  if (length(unique(m$CD_REF)) == 1) return(m[1, ])
  structure(m, ambigu = TRUE)
}

# Corrections de la source, une à une (aucune n'est automatique) : orthographe ou notation de la
# table PSDRF. Chacune rend un rattachement PROVISOIRE, à vérifier par le relecteur.
CORRECTIONS <- c(
  "Ailantus altissima" = "Ailanthus altissima",              # orthographe du genre
  "Coryllus avellana" = "Corylus avellana",                  # orthographe du genre
  "Robinia pseudacacia" = "Robinia pseudoacacia",            # orthographe de l'épithète
  "Quercus tauza" = "Quercus toza",                          # épithète du chêne tauzin (synonyme de Q. pyrenaica dans TAXREF)
  "Quercus rosacea" = "Quercus x rosacea",                   # signe d'hybride omis (Q. petraea x Q. robur)
  "Populus ×canescens" = "Populus x canescens",         # signe d'hybride : TAXREF écrit « x »
  "Pinus nigra ssp salzmanni" = "Pinus nigra subsp. salzmannii",  # notation et orthographe
  "Pinus nigra ssp laricio" = "Pinus nigra subsp. laricio",  # notation
  "Pinus nigra ssp nigra" = "Pinus nigra subsp. nigra",      # notation
  "Salix cinerea ssp. oleifolia" = "Salix cinerea subsp. oleifolia")  # notation

# Rattachement d'un nom latin de source : list(cd_nom, cd_ref, nom_latin, groupe, rang, remarque, provisoire).
rattacher <- function(nom) {
  vide <- list(cd_ref = NA_character_, nom_latin = NA_character_, groupe = NA_character_,
               remarque = NA_character_, provisoire = FALSE, cd_nom = NA_character_)
  if (is.na(nom)) return(vide)
  q <- nom; notes <- character(0); prov <- FALSE
  if (nom %in% names(CORRECTIONS)) {
    q <- CORRECTIONS[[nom]]; prov <- TRUE
    notes <- c(notes, sprintf("provisoire : nom de la source corrigé en « %s » avant rattachement, à vérifier", q))
  }
  genre <- sub("^([A-Z][a-z]+) (sp|sp\\.|spp\\.)$", "\\1", q)
  if (!identical(genre, q)) { q <- genre; notes <- c(notes, "rang genre (taxon de la source au genre)") }
  m <- rattacher_lb(q)
  if (is.null(m)) return(modifyList(vide, list(remarque = sprintf("à vérifier : « %s » absent de TAXREF v18, pas de cd_ref", q), provisoire = TRUE)))
  if (isTRUE(attr(m, "ambigu"))) {
    return(modifyList(vide, list(remarque = sprintf("à vérifier : « %s » ambigu dans TAXREF v18 (CD_REF %s), pas de cd_ref", q, paste(unique(m$CD_REF), collapse = ", ")), provisoire = TRUE)))
  }
  if (!is.na(m$LB_AUTEUR) && grepl("sensu|auct\\.", m$LB_AUTEUR)) stop("nom mal appliqué retenu pour ", q)
  r <- ligne_ref(m$CD_REF)
  if (m$CD_NOM != m$CD_REF) notes <- c(notes, sprintf("synonyme TAXREF (CD_NOM %s) du nom de référence", m$CD_NOM))
  list(cd_ref = m$CD_REF, nom_latin = r$LB_NOM, groupe = groupe_ordre(r$ORDRE),
       remarque = if (length(notes)) paste(notes, collapse = " ; ") else NA_character_,
       provisoire = prov, cd_nom = m$CD_NOM)
}

empiler <- function(lignes) do.call(rbind, lapply(lignes, function(l) as.data.frame(l, stringsAsFactors = FALSE)))
colonnes <- c("code_source", "libelle_source", "cd_ref", "nom_latin", "groupe", "source", "remarque")

# ---- Fortin et al. 2019 (lerfob) : 44 essences ------------------------------------------------
fo <- utils::read.csv(file.path("inst", "extdata", "hd_fortin2019", "especes.csv"), stringsAsFactors = FALSE, encoding = "UTF-8")
SRC_FORTIN <- "Fortin et al. (2019), Ann. For. Sci. 76:1 ; lerfobforesttools commit 1875a4a (inst/extdata/hd_fortin2019/especes.csv)"
t_fo <- empiler(lapply(seq_len(nrow(fo)), function(k) {
  r <- rattacher(fo$espece[k])
  attendu <- c(feuillu = "feuillus", conifere = "resineux")[[fo$groupe[k]]]
  if (!identical(r$groupe, attendu)) stop("groupe incohérent pour ", fo$espece[k])
  rem <- r$remarque[!is.na(r$remarque)]
  if (fo$nom_java[k] == "PIN_NOIR_D_AUTRICHE") rem <- paste(c(rem, "le code de la biblioth\u00e8que dit pin noir d'Autriche (subsp. nigra), son nom latin est l'esp\u00e8ce : rattach\u00e9 au rang esp\u00e8ce, comme la source"), collapse = " ; ")
  if (fo$nom_java[k] == "PEUPLIER_CULTIVE") rem <- paste(c(rem, "peupliers cultivés de la bibliothèque : genre Populus, pas une espèce"), collapse = " ; ")
  list(code_source = fo$nom_java[k], libelle_source = fo$espece[k], cd_ref = r$cd_ref, nom_latin = r$nom_latin,
       groupe = r$groupe, source = SRC_FORTIN, remarque = if (length(rem)) rem else NA_character_,
       .cd_nom = r$cd_nom)
}))

# ---- PSDRF : SpeciesCode.csv, plus les codes de Trees.csv absents de la table -----------------
octets <- readBin(fichier_psdrf, "raw", file.size(fichier_psdrf))
lignes <- strsplit(iconv(rawToChar(octets), "latin1", "UTF-8"), "\r?\n")[[1]]
lignes <- lignes[nzchar(trimws(lignes))]
sc <- utils::read.csv(text = lignes, stringsAsFactors = FALSE, encoding = "UTF-8")
stopifnot(nrow(sc) == 128L)
SRC_PSDRF <- "PSDRF_C1_2023, SpeciesCode.csv (Cateau et al. 2024 ; Zenodo doi:10.5281/zenodo.11064978, CC BY 4.0)"
# Codes sans nom latin, absents ou en double : traités un par un ; groupe lu dans l'abréviation
# française, PROVISOIRE (aucune table du jeu ne le dit) ; aucun cd_ref attribué.
NOTICE_P8 <- "notice PSDRF du 22/02/2012, p. 8 (§ 4.6 : « si l’identification semble impossible, noter R.D ou F.D ou IND »)"
MANUELS <- list(
  "F.D" = list(groupe = "feuillus", rem = paste0("provisoire : sans nom latin dans la table ; code d'essence non identifiée de la ", NOTICE_P8, " ; lu « feuillu divers » (abréviation), groupe seulement, pas de cd_ref")),
  "R.D" = list(groupe = "resineux", rem = paste0("provisoire : sans nom latin dans la table ; code d'essence non identifiée de la ", NOTICE_P8, " ; lu « résineux divers » (abréviation), groupe seulement, pas de cd_ref")),
  "FRU" = list(groupe = "feuillus", rem = "provisoire : sans nom latin dans la table ; lu « fruitier » (abréviation), plusieurs genres possibles, groupe seulement, pas de cd_ref"),
  "SAP" = list(groupe = "resineux", rem = "provisoire : sans nom latin dans la table ; lu « sapin » (abréviation) ; si c'est bien le sapin, TAXREF v18 donne NOM_VERN « Sapin » au genre Abies (CD_REF 188665) : proposition à vérifier, pas de cd_ref"),
  "IND" = list(groupe = NA_character_, rem = paste0("sans nom latin dans la table ; code d'essence non identifiée de la ", NOTICE_P8, " : ni groupe ni cd_ref")),
  "COR" = list(groupe = "feuillus", rem = "provisoire : code en double dans la table (Sorbus domestica, puis Cornus sp) : pas de cd_ref ; les deux sont des feuillus, le groupe n'en dépend pas"),
  "CORM" = list(groupe = "feuillus", rem = "provisoire : absent de SpeciesCode.csv (présent dans Trees.csv) ; lu « cormier » (abréviation) ; TAXREF v18 donne NOM_VERN « Cormier » à Cormus domestica (CD_REF 92488) : proposition à vérifier, pas de cd_ref"),
  "Het" = list(groupe = "feuillus", rem = "provisoire : absent de SpeciesCode.csv (présent dans Trees.csv) ; lu comme le code HET en minuscules (Fagus sylvatica, CD_REF 97947) : proposition à vérifier, pas de cd_ref"))
codes <- unique(sc$Species)
t_ps <- empiler(c(lapply(codes, function(cd) {
  noms <- sc$SpName[sc$Species == cd]
  # Libellé absent de la table (NA) : un vrai NA, pas la chaîne « NA ».
  lib <- if (all(is.na(noms))) NA_character_ else paste(noms[!is.na(noms)], collapse = " | ")
  if (cd %in% names(MANUELS)) {
    mm <- MANUELS[[cd]]
    return(list(code_source = cd, libelle_source = lib, cd_ref = NA_character_, nom_latin = NA_character_,
                groupe = mm$groupe, source = SRC_PSDRF, remarque = mm$rem, .cd_nom = NA_character_))
  }
  r <- rattacher(noms)
  list(code_source = cd, libelle_source = lib, cd_ref = r$cd_ref, nom_latin = r$nom_latin, groupe = r$groupe,
       source = SRC_PSDRF, remarque = r$remarque, .cd_nom = r$cd_nom)
}), lapply(c("CORM", "Het"), function(cd) {
  list(code_source = cd, libelle_source = NA_character_, cd_ref = NA_character_, nom_latin = NA_character_,
       groupe = MANUELS[[cd]]$groupe, source = "PSDRF_C1_2023, Trees.csv (code absent de SpeciesCode.csv)",
       remarque = MANUELS[[cd]]$rem, .cd_nom = NA_character_)
})))
# Contrôle : le groupe tiré de TAXREF (ORDRE) est celui du classement botanique de la mission 020.
avec_nom <- !is.na(t_ps$nom_latin)
ancien <- groupe_essence_psdrf(sc$SpName[match(t_ps$code_source[avec_nom], sc$Species)])
if (!identical(ancien, t_ps$groupe[avec_nom])) stop("groupe TAXREF différent du classement de la mission 020")

# ---- BD Forêt V2 : postes CODE_TFV du descriptif de contenu (IGN, janvier 2016) ----------------
# code, TFV (p. 9-12), ESSENCE (p. 14-16), groupe d'après TFV_G11 (p. 15-16 ; peupleraie : feuillus,
# « essences feuillues (y compris peuplier) », p. 10), nom latin d'un taxon unique (sinon NA).
# Le rattachement d'un nom vernaculaire est contrôlé : le vernaculaire du descriptif doit figurer
# dans NOM_VERN de la ligne TAXREF retenue.
P <- "IGN, BD Forêt V2, descriptif de contenu, édition de janvier 2016 (pages à revérifier : PDF de l'IGN inaccessible le 2026-11-30)"
bdf <- list(
  c("FF0", "Forêt fermée sans couvert arboré", "NR", NA, NA, "p. 9 et 15"),
  c("FF1-00", "Forêt fermée de feuillus purs en îlots", "Feuillus", "feuillus", NA, "p. 9 et 15"),
  c("FF1G01-01", "Forêt fermée de chênes décidus purs", "Chênes décidus", "feuillus", NA, "p. 9 et 15"),
  c("FF1G06-06", "Forêt fermée de chênes sempervirents purs", "Chênes sempervirents", "feuillus", NA, "p. 9 et 15"),
  c("FF1-09-09", "Forêt fermée de hêtre pur", "Hêtre", "feuillus", "Fagus sylvatica", "p. 10 et 15"),
  c("FF1-10-10", "Forêt fermée de châtaignier pur", "Châtaignier", "feuillus", "Castanea sativa", "p. 10 et 15"),
  c("FF1-14-14", "Forêt fermée de robinier pur", "Robinier", "feuillus", "Robinia pseudoacacia", "p. 10 et 15"),
  c("FF1-49-49", "Forêt fermée d’un autre feuillu pur", "Feuillus", "feuillus", NA, "p. 10 et 15"),
  c("FF1-00-00", "Forêt fermée à mélange de feuillus", "Feuillus", "feuillus", NA, "p. 10 et 15"),
  c("FF2-00", "Forêt fermée de conifères purs en îlots", "Conifères", "resineux", NA, "p. 10 et 15"),
  c("FF2-51-51", "Forêt fermée de pin maritime pur", "Pin maritime", "resineux", "Pinus pinaster", "p. 10 et 15"),
  c("FF2-52-52", "Forêt fermée de pin sylvestre pur", "Pin sylvestre", "resineux", "Pinus sylvestris", "p. 10 et 15"),
  c("FF2G53-53", "Forêt fermée de pin laricio ou pin noir pur", "Pin laricio, pin noir", "resineux", NA, "p. 10 et 15"),
  c("FF2-57-57", "Forêt fermée de pin d’Alep pur", "Pin d'Alep", "resineux", "Pinus halepensis", "p. 10 et 15"),
  c("FF2G58-58", "Forêt fermée de pin à crochets ou pin cembro pur", "Pin à crochets, pin cembro", "resineux", NA, "p. 10 et 15"),
  c("FF2-81-81", "Forêt fermée d’un autre pin pur", "Pin autre", "resineux", NA, "p. 11 et 15"),
  c("FF2-80-80", "Forêt fermée à mélange de pins purs", "Pins mélangés", "resineux", NA, "p. 11 et 15"),
  c("FF2G61-61", "Forêt fermée de sapin ou épicéa", "Sapin, épicéa", "resineux", NA, "p. 11 et 15"),
  c("FF2-63-63", "Forêt fermée de mélèze pur", "Mélèze", "resineux", "Larix", "p. 11 et 15"),
  c("FF2-64-64", "Forêt fermée de douglas pur", "Douglas", "resineux", "Pseudotsuga menziesii", "p. 11 et 15"),
  c("FF2-90-90", "Forêt fermée à mélange d’autres conifères", "Conifères", "resineux", NA, "p. 11 et 15"),
  c("FF2-91-91", "Forêt fermée d’un autre conifère pur autre que pin", "Conifères", "resineux", NA, "p. 11 et 15"),
  c("FF2-00-00", "Forêt fermée à mélange de conifères", "Conifères", "resineux", NA, "p. 11 et 15"),
  c("FF31", "Forêt fermée à mélange de feuillus prépondérants et conifères", "Mixte", "mixte", NA, "p. 11 et 16"),
  c("FF32", "Forêt fermée à mélange de conifères prépondérants et feuillus", "Mixte", "mixte", NA, "p. 12 et 16"),
  c("FO0", "Forêt ouverte sans couvert arboré", "NR", NA, NA, "p. 12 et 16"),
  c("FO1", "Forêt ouverte de feuillus purs", "Feuillus", "feuillus", NA, "p. 12 et 16"),
  c("FO2", "Forêt ouverte de conifères purs", "Conifères", "resineux", NA, "p. 12 et 16"),
  c("FO3", "Forêt ouverte à mélange de feuillus et conifères", "Mixte", "mixte", NA, "p. 12 et 16"),
  c("FP", "Peupleraie", "Peuplier", "feuillus", "Populus", "p. 12 et 16"),
  c("LA4", "Lande", "NC", NA, NA, "p. 12 et 16"),
  c("LA6", "Formation herbacée", "NC", NA, NA, "p. 12 et 16"))
VERN <- c("FF1-09-09" = "Hêtre", "FF1-10-10" = "Châtaignier", "FF1-14-14" = "Robinier",
          "FF2-51-51" = "Pin maritime", "FF2-52-52" = "Pin sylvestre",
          "FF2-57-57" = "Pin d'Alep", "FF2-63-63" = "Mélèze", "FF2-64-64" = "Douglas", "FP" = "Peuplier")
REM_BDF <- c(
  "FF1G01-01" = "regroupement de plusieurs espèces (chênes pédonculé, pubescent, sessile, rouge…, p. 9) : pas de cd_ref",
  "FF1G06-06" = "regroupement (chêne liège, chêne vert…, p. 9) : pas de cd_ref",
  "FF1-49-49" = "une essence feuillée non recherchée (frêne, érables, bouleau…, p. 10) : pas de cd_ref",
  "FF1-00-00" = "mélange : groupe seulement, pas de cd_ref",
  "FF1-00" = "îlots, essence non recherchée (p. 9) : groupe seulement, pas de cd_ref",
  "FF2-00" = "îlots, essence non recherchée (p. 10) : groupe seulement, pas de cd_ref",
  "FF2G53-53" = "regroupement de peuplements purs ou mélangés de pin laricio et de pin noir (p. 10 ; sous-espèces laricio 138841 et nigra 138843 de Pinus nigra dans TAXREF v18) : groupe seulement, pas de cd_ref ; essence du modèle par substitution (generique-ifn.json)",
  "FF2G58-58" = "deux espèces (Pinus uncinata, Pinus cembra, p. 10) : pas de cd_ref",
  "FF2-81-81" = "un pin non recherché (p. 11) : pas de cd_ref",
  "FF2-80-80" = "mélange : groupe seulement, pas de cd_ref",
  "FF2G61-61" = "deux genres (Abies, Picea, p. 11) : pas de cd_ref",
  "FF2-63-63" = "rang genre : tous les mélèzes (p. 11 ; d'Europe, du Japon, hybride)",
  "FF2-90-90" = "mélange : groupe seulement, pas de cd_ref",
  "FF2-91-91" = "un conifère non recherché (cèdre, tsuga, séquoia…, p. 11) : pas de cd_ref",
  "FF2-00-00" = "mélange : groupe seulement, pas de cd_ref",
  "FF31" = "mélange feuillus et conifères : groupe « mixte », pas de cd_ref",
  "FF32" = "mélange conifères et feuillus : groupe « mixte », pas de cd_ref",
  "FO1" = "forêt ouverte, essence non recherchée (p. 12) : groupe seulement",
  "FO2" = "forêt ouverte, essence non recherchée (p. 12) : groupe seulement",
  "FO3" = "forêt ouverte mélangée : groupe « mixte », pas de cd_ref",
  "FP" = "rang genre : peupliers cultivés (p. 12) ; groupe feuillus (« y compris peuplier », p. 10)",
  "FF0" = "sans couvert arboré : ni groupe ni cd_ref", "FO0" = "sans couvert arboré : ni groupe ni cd_ref",
  "LA4" = "hors forêt : ni groupe ni cd_ref", "LA6" = "hors forêt : ni groupe ni cd_ref")
# Statut forêt de chaque poste (mission 022) : le masque forêt se lit par code, plus par le libellé
# TFV_G11. Un statut sans source est « à vérifier » (valeur gardée : celle de la chaîne avant 022).
FORET_BDF <- function(code, page, tfv) {
  if (grepl("^F[FO]", code)) {
    return(list(TRUE, sprintf("%s, %s : poste « %s » de la nomenclature TFV", P, page, tfv)))
  }
  switch(code,
    FP = list(TRUE, paste0("décision de Pascal du 2026-11-30 (mission 022) : peupleraie en forêt, composition feuillus, ",
                           "drapeau peupleraie ; statut forêt du poste dans le descriptif non relu (PDF inaccessible)")),
    LA4 = list(FALSE, paste0("à vérifier : hors forêt dans la chaîne avant la mission 022 (libellé hors « Forêt fermée » ",
                             "et « Forêt ouverte ») ; la définition IGN adoptée de la FAO exclurait les landes (ADR 0011, ",
                             "sans page citée) ; descriptif BD Forêt V2 non relu (PDF inaccessible le 2026-11-30)")),
    LA6 = list(FALSE, paste0("à vérifier : hors forêt dans la chaîne avant la mission 022 (libellé hors « Forêt fermée » ",
                             "et « Forêt ouverte ») ; aucune définition lue ; descriptif BD Forêt V2 non relu (PDF ",
                             "inaccessible le 2026-11-30)")),
    stop("BD Forêt : statut forêt non tranché pour ", code))
}
t_bdf <- empiler(lapply(bdf, function(b) {
  code <- b[1]; nom <- b[5]; fo <- FORET_BDF(code, b[6], b[2])
  r <- if (is.na(nom)) NULL else rattacher(nom)
  if (!is.null(r)) {
    if (is.na(r$cd_ref) || r$provisoire) stop("BD Forêt : rattachement non exact pour ", code)
    if (!identical(r$groupe, b[4])) stop("BD Forêt : groupe TAXREF différent de TFV_G11 pour ", code)
    nv <- ligne_ref(r$cd_ref)$NOM_VERN
    if (is.na(nv) || !grepl(VERN[[code]], nv, fixed = TRUE)) stop("BD Forêt : vernaculaire absent de NOM_VERN pour ", code)
  }
  rem <- c(REM_BDF[code][!is.na(REM_BDF[code])],
           if (!is.null(r)) sprintf("NOM_VERN TAXREF v18 de %s : « %s »", r$nom_latin, VERN[[code]]))
  list(code_source = code, libelle_source = sprintf("%s (ESSENCE : %s)", b[2], b[3]),
       cd_ref = if (is.null(r)) NA_character_ else r$cd_ref, nom_latin = if (is.null(r)) NA_character_ else r$nom_latin,
       groupe = b[4], source = paste0(P, ", ", b[6]),
       remarque = if (length(rem)) paste(unname(rem), collapse = " ; ") else NA_character_,
       foret = if (fo[[1]]) "TRUE" else "FALSE", source_foret = fo[[2]],
       .cd_nom = if (is.null(r)) NA_character_ else r$cd_nom)
}))
stopifnot(nrow(t_bdf) == 32L)

# ---- Extrait TAXREF : CD_NOM retenus et leurs CD_REF -------------------------------------------
cd <- unique(stats::na.omit(c(t_fo$.cd_nom, t_ps$.cd_nom, t_bdf$.cd_nom, t_fo$cd_ref, t_ps$cd_ref, t_bdf$cd_ref)))
ext <- tx[tx$CD_NOM %in% cd, c("CD_NOM", "CD_REF", "LB_NOM", "RANG", "ORDRE")]
ext <- ext[order(as.integer(ext$CD_NOM)), ]
ecrire_csv_utf8(ext, file.path(sortie, "taxref_v18_essences.csv"))
for (x in list(list(t_bdf, "bdforet_v2_taxref_v18.csv"), list(t_ps, "psdrf_taxref_v18.csv"), list(t_fo, "fortin2019_taxref_v18.csv"))) {
  # BD Forêt : deux colonnes de plus, le statut forêt du poste et sa source (mission 022).
  ecrire_csv_utf8(x[[1]][, intersect(c(colonnes, "foret", "source_foret"), names(x[[1]]))], file.path(sortie, x[[2]]))
  prov <- sum(grepl("^(provisoire|à vérifier)", x[[1]]$remarque) | grepl("; provisoire", x[[1]]$remarque))
  cat(sprintf("%s : %d lignes, %d avec cd_ref, %d provisoires ou à vérifier\n", x[[2]], nrow(x[[1]]), sum(!is.na(x[[1]]$cd_ref)), prov))
}
cat("taxref_v18_essences.csv :", nrow(ext), "lignes\n")
