# Point d'entrée, livrables et démonstration (cli.py du prototype).

#' Typer les peuplements d'une emprise
#'
#' Point d'entrée de la chaîne : produit la carte du type de peuplement d'une emprise
#' (AOI), sa couche de confiance et la fiche de validation de la SER.
#'
#' Deux modes tournent aujourd'hui :
#' - **pixels préparés** : `aoi` est un data.frame de pixels (les colonnes décrites dans
#'   [executer_chaine()]), avec `placettes` et `ser` donnés ; les variables sont prédites
#'   par des modèles calibrés sur les placettes, et validées sur elles ;
#' - **variables fournies** (mission 006) : `variables` est un data.frame de pixels dont
#'   les variables viennent d'un producteur, par exemple les paramètres forestiers LiDAR
#'   de l'ONF lus par [lire_parametres_lidar()]. Pas d'ajustement dendrométrique, pas de
#'   placettes, donc pas de validation (voir [executer_chaine_fournie()]). `aoi` peut
#'   alors être `NULL` (toutes les lignes de `variables`) ou un objet `sf` (seuls les
#'   pixels dont le centre `x`, `y` tombe dedans sont gardés).
#'
#' Pixels préparés sans colonnes `x`, `y` : les centres des pixels sont pris à
#' `x = i × taille_pixel`, `y = j × taille_pixel` (convention du jeu synthétique, voir
#' [ecrire_livrables()]). Pour de vraies données, donner `x`, `y` en Lambert-93.
#'
#' Ce qui reste en attente (arrêt net, message dit) :
#' - `aoi` en `sf` ou chemin de GeoPackage : la SER est localisée par
#'   `nemeton::localiser_ser()` (nemeton en Suggests), puis arrêt : la lecture des
#'   données ouvertes (LiDAR HD, Sentinel-2, BD Forêt v3, climat, sol) n'est pas écrite ;
#' - `placettes = NULL` : arrêt, les modèles de grande région ne sont pas disponibles ;
#' - `ser = NULL` avec un data.frame : arrêt, la SER ne se devine pas.
#'
#' La typologie est descriptive : la carte aide à décider, elle ne remplace pas le
#' diagnostic de terrain. Vérifier en priorité les pixels « entre deux types ».
#'
#' @param aoi Emprise : data.frame de pixels préparés, objet `sf` ou chemin de GeoPackage
#'   (Lambert-93).
#' @param placettes data.frame des placettes de calibration (voir [executer_chaine()]).
#' @param ser Nom de la SER dans la configuration.
#' @param configuration Chemin du fichier JSON de configuration ([lire_configuration()]).
#' @param sortie Dossier où écrire les livrables ([ecrire_livrables()]) ; `NULL` : rien
#'   n'est écrit.
#' @param graine Graine du hasard ; remplace celle de la configuration.
#' @param variables data.frame de pixels aux variables fournies
#'   ([lire_parametres_lidar()]) ; `NULL` : mode « pixels préparés ».
#' @param milieu En mode « variables fournies », data.frame des variables de milieu
#'   (une ligne par ligne de `variables`) pour la hauteur potentielle, par exemple le
#'   relief tiré du MNT de l'IGN ([milieu_pixels()]) ; ses attributs `variables_milieu`
#'   et `source` disent ce que voit la hauteur potentielle (sinon les
#'   `variables_milieu` de la configuration) ; `NULL` : hauteur potentielle vide et
#'   signalée partout.
#' @param strates En mode « variables fournies », couvert des strates du GSM pour la
#'   clé (colonnes `c1_<ref>` à `c4_<ref>`, `<ref>` étant `reference_strates`), calculé
#'   selon `methode_strates` :
#'   - `NULL` : pas de couvert ; une clé qui cite les strates les neutralise (groupe de
#'     types, drapeau `entre_deux`) et la fiche le dit ;
#'   - `list(tranches = ..., houppiers = ...)` : les deux sources du mode hybride ;
#'     `tranches` prend les formes ci-dessous (comptes, `.rds`, dalles) ; `houppiers` est
#'     une table de [couvert_houppiers()] (ou son `.rds`), une segmentation de
#'     [segmenter_houppiers()] (le couvert est alors calculé avec la référence de la
#'     chaîne), ou des dalles ;
#'   - une table de [couvert_houppiers()] ou une segmentation seule : source houppiers ;
#'   - un data.frame de [couvert_depuis_comptes()] (ou de [comptes_strates()] avec `x`,
#'     `y`), ou les chemins de fichiers `.rds` qui en contiennent (par exemple les
#'     comptes de [couvert_strates_dalle()], une dalle par fichier : ils sont
#'     additionnés) ; les lignes sont rattachées aux pixels par leurs coordonnées `x`,
#'     `y` (Lambert-93) ; ces couverts doivent avoir été calculés avec la même hauteur de
#'     référence que la chaîne (même milieu, même modèle de hauteur potentielle) ;
#'   - les chemins de dalles de nuage de points (`.las`, `.laz`, `.copc.laz`) : le couvert
#'     est calculé ici, avec la référence tirée de la chaîne (lasR requis ; choisir les
#'     dalles avec [dalles_sur_aoi()]) : tranches une dalle à la fois, houppiers en un
#'     seul `exec` avec tampon ([segmenter_houppiers()], paramètres par défaut) ; en
#'     hybride, la segmentation sert à retirer des tranches les retours des houppiers de
#'     la strate 1 ;
#'   - un data.frame de couverts déjà calculés (`c1_<ref>` à `c4_<ref>`, sans comptes
#'     ni `n_houppiers`) : pris tels quels, quelle que soit `methode_strates` (la fiche
#'     le dit).
#' @param methode_strates Méthode du couvert des strates (mission 013, plan validé par
#'   Pascal le 2026-11-23) : `"hybride"` (**par défaut**) : strate 1 par les houppiers,
#'   strates 2 à 4 par les tranches de hauteur corrigées de l'occlusion, sans les
#'   retours qui tombent dans les houppiers de la strate 1 (décision du 2026-11-23 ; il
#'   faut une segmentation unique et des tranches calculées depuis les dalles, ou des
#'   comptes de [couvert_strates_dalle()] avec `houppiers`), déclarées estimées
#'   (`part_retours_sous_s1`) ; `"houppiers"` : les quatre strates par les houppiers vus du dessus ;
#'   `"tranches"` : les quatre par les tranches (mission 008). Les colonnes
#'   `c1_<ref>` à `c4_<ref>` gardent leurs noms. Une source manquante pour la méthode
#'   arrête la chaîne.
#' @param reference_strates Hauteur de référence des strates : `"hpot"` (hauteur
#'   potentielle sans enveloppe, h_pot / k ; **par défaut, provisoire**, décision du
#'   2026-11-22), `"hpot_k"` (h_pot) ou `"h0"` (h_dom). Voir [references_strates()].
#' @param modele_hp En mode « variables fournies », modèle de hauteur potentielle déjà
#'   appris ([apprendre_hauteur_potentielle()]), par exemple sur tout le massif, appliqué
#'   aux pixels de l'emprise ; `NULL` : appris sur les pixels de l'emprise. Demande
#'   `milieu`.
#' @param nb_processus Nombre de processus pour calculer le couvert des strates depuis des
#'   dalles (mission 211) : une dalle par processus pour les tranches (chaque processus
#'   donne un seul fil à lasR). La segmentation des houppiers garde le réglage de lasR.
#'   Par défaut `min(4, cœurs - 1)` ; le **plafond de 4 est une valeur provisoire** qui
#'   protège la mémoire (un calcul de Léoncel seul monte à 14 Go, et chaque processus de
#'   plus en ajoute). Avec `1`, le calcul est séquentiel. Les couverts sont les mêmes quel
#'   que soit ce nombre, à l'écart près de lasR, qui ne rend pas deux fois les mêmes comptes
#'   (environ 2e-4 en relatif, mesuré sur Léoncel, même sans parallélisme).
#' @param cache_strates Environnement où mémoriser le couvert des strates et la segmentation,
#'   pour ne les calculer qu'une fois quand deux appels ont les mêmes entrées
#'   ([typer_srgs_gsm()] le fait) ; `NULL` : pas de partage.
#'
#' @section Variables passées à la clé:
#' Variables passées à la clé, en mode « variables fournies » : toute variable que la clé
#' cite et que la chaîne porte — celles du producteur (`G`, parts, `couvert`, `N`…), la
#' hauteur potentielle `h_pot` (avec l'enveloppe), `hpot` (sans l'enveloppe, h_pot / k),
#' `rapport_h`, et les couverts des strates. Une variable citée que la chaîne ne porte
#' pas est neutralisée (voir [executer_chaine_fournie()]).
#'
#' @return Objet `typo_resultat` (voir [executer_chaine()]), invisible si `sortie` est donné.
#' @examples
#' \donttest{
#' jeu <- generer_jeu_synthetique(30, 30, 200, graine = 1)
#' chemin <- system.file("extdata", "config", "exemple.json", package = "typopeuplement")
#' res <- typer_peuplements(jeu$pixels, jeu$placettes, "exemple-alpes-du-nord", chemin)
#' res
#' }
#' @export
typer_peuplements <- function(aoi, placettes = NULL, ser = NULL, configuration, sortie = NULL,
                              graine = 0, variables = NULL, milieu = NULL, strates = NULL,
                              reference_strates = "hpot", modele_hp = NULL,
                              methode_strates = "hybride", nb_processus = nb_processus_defaut(),
                              cache_strates = NULL) {
  if (!is.null(variables)) {
    if (is.null(ser)) arreter("SER non donn\u00e9e : en mode \u00ab variables fournies \u00bb, donner `ser`")
    conf <- lire_configuration(configuration, ser)
    conf$graine <- graine
    if (!is.null(aoi)) {
      garde <- pixels_dans_aoi(variables, aoi)
      variables <- garder_lignes(variables, garde)
      if (!is.null(milieu)) {
        a <- attributes(milieu)[c("variables_milieu", "source")]
        milieu <- milieu[garde, , drop = FALSE]
        for (k in names(a)) if (!is.null(a[[k]])) attr(milieu, k) <- a[[k]]
      }
    }
    res <- executer_chaine_fournie(variables, conf, milieu, strates = strates,
                                   reference_strates = reference_strates, modele_hp = modele_hp,
                                   methode_strates = methode_strates,
                                   nb_processus = nb_processus, cache_strates = cache_strates)
    if (!is.null(sortie)) {
      ecrire_livrables(res, sortie)
      return(invisible(res))
    }
    return(res)
  }
  if (is.character(aoi) || inherits(aoi, "sf")) {
    if (is.character(aoi)) aoi <- sf::st_read(aoi, quiet = TRUE)
    if (is.null(ser)) ser <- localiser_ser_aoi(aoi)
    arreter(sprintf(paste0("SER %s : lecture des donn\u00e9es ouvertes non \u00e9crite ",
                        "(LiDAR HD, Sentinel-2, BD For\u00eat, climat, sol) ; ",
                        "fournir un data.frame de pixels pr\u00e9par\u00e9s"), ser))
  }
  if (!is.data.frame(aoi)) {
    arreter("aoi doit \u00eatre un data.frame de pixels, un objet sf ou un chemin de GeoPackage")
  }
  if (is.null(ser)) {
    arreter("SER non donn\u00e9e : avec un data.frame de pixels, la SER ne se devine pas")
  }
  if (is.null(placettes)) {
    arreter(paste0("placettes absentes : mod\u00e8les de grande r\u00e9gion indisponibles ",
                "(calibration nationale ou par GRECO non \u00e9crite)"))
  }
  conf <- lire_configuration(configuration, ser)
  conf$graine <- graine
  res <- executer_chaine(placettes, aoi, conf)
  if (!is.null(sortie)) {
    ecrire_livrables(res, sortie)
    return(invisible(res))
  }
  res
}

# SER majoritaire d'une AOI, par nemeton::localiser_ser() (plus grande intersection).
localiser_ser_aoi <- function(aoi) {
  if (!requireNamespace("nemeton", quietly = TRUE)) {
    arreter("nemeton n'est pas install\u00e9 : la SER de l'AOI ne peut pas \u00eatre localis\u00e9e ; donner `ser`")
  }
  loc <- nemeton::localiser_ser(aoi)
  codes <- stats::na.omit(as.character(loc$ser))
  if (length(codes) == 0) arreter("AOI hors de toute SER")
  names(sort(effectifs_tries(codes), decreasing = TRUE))[1]
}

# Pixels de `variables` dont le centre (x, y, dans le système du gabarit, Lambert-93 par
# défaut) tombe dans l'AOI (objet sf ou sfc).
pixels_dans_aoi <- function(variables, aoi) {
  if (!inherits(aoi, c("sf", "sfc"))) arreter("en mode \u00ab variables fournies \u00bb, aoi doit \u00eatre NULL ou un objet sf")
  verifier_colonnes(variables, c("x", "y"), "les variables fournies")
  crs <- attr(variables, "gabarit")$crs %||% "EPSG:2154"
  pts <- sf::st_as_sf(data.frame(x = variables$x, y = variables$y), coords = c("x", "y"),
                      crs = sf::st_crs(crs))
  zone <- sf::st_union(sf::st_transform(sf::st_geometry(aoi), sf::st_crs(pts)))
  lengths(sf::st_intersects(pts, zone)) > 0
}

# Sous-ensemble de lignes qui garde les attributs de lecture (gabarit, couches, temps).
garder_lignes <- function(variables, garde) {
  a <- attributes(variables)[c("gabarit", "couches", "couches_absentes", "temps_lecture")]
  out <- variables[garde, , drop = FALSE]
  rownames(out) <- NULL
  for (k in names(a)) if (!is.null(a[[k]])) attr(out, k) <- a[[k]]
  out
}

# Coordonnées des centres de pixels : colonnes x, y de la carte si elles existent ; sinon
# x = i * taille_pixel, y = j * taille_pixel (convention du jeu synthétique).
centres_pixels <- function(carte, taille_pixel) {
  if (all(c("x", "y") %in% names(carte))) return(cbind(as.numeric(carte$x), as.numeric(carte$y)))
  cbind(as.numeric(carte$i) * taille_pixel, as.numeric(carte$j) * taille_pixel)
}

# Raster multicouche à partir de colonnes numériques de la carte. Avec un gabarit (grille
# du jeu d'entrée), le raster reprend exactement son emprise, sa résolution et son système.
raster_couches <- function(xy, valeurs, taille_pixel, crs, gabarit = NULL) {
  if (!is.null(gabarit)) {
    r <- terra::rast(xmin = gabarit$xmin, xmax = gabarit$xmax, ymin = gabarit$ymin,
                     ymax = gabarit$ymax, resolution = gabarit$resolution, crs = gabarit$crs,
                     nlyrs = ncol(valeurs))
  } else {
    demi <- taille_pixel / 2
    r <- terra::rast(
      xmin = min(xy[, 1]) - demi, xmax = max(xy[, 1]) + demi,
      ymin = min(xy[, 2]) - demi, ymax = max(xy[, 2]) + demi,
      resolution = taille_pixel, crs = crs, nlyrs = ncol(valeurs)
    )
  }
  cellules <- terra::cellFromXY(r, xy)
  m <- matrix(NA_real_, terra::ncell(r), ncol(valeurs))
  m[cellules, ] <- as.matrix(valeurs)
  terra::values(r) <- m
  names(r) <- colnames(valeurs)
  r
}

#' Table de correspondance des types
#'
#' Valeur entière de chaque type dans `type_peuplement.tif`, son code et son libellé dans la clé de
#' la SER. Avec `types` (la colonne `type` d'une carte), les **groupes de types** qu'elle
#' contient (codes réunis par `" | "`, voir [decider_type()]) sont ajoutés après les types
#' de la clé, avec une valeur propre, le libellé étant la réunion des libellés.
#'
#' @param cle La clé d'une SER (`lire_configuration(...)$cle`).
#' @param types Codes de types d'une carte, ou `NULL` (types de la clé seulement).
#' @return data.frame : `valeur`, `code`, `libelle`.
#' @export
correspondance_types <- function(cle, types = NULL) {
  codes <- codes_cle(cle)
  libelles <- libelles_cle(cle)
  corr <- data.frame(valeur = seq_along(codes), code = codes, libelle = libelles,
                     stringsAsFactors = FALSE)
  groupes <- trier(unique(stats::na.omit(as.character(types))))
  groupes <- groupes[!(groupes %in% codes)]
  if (length(groupes) > 0) {
    # Dans l'ordre de la clé, pour un ordre stable d'une carte à l'autre.
    ordre <- order(vapply(strsplit(groupes, " | ", fixed = TRUE),
                          function(g) min(match(g, codes), na.rm = TRUE), numeric(1)), groupes, method = "radix")
    groupes <- groupes[ordre]
    lib <- vapply(strsplit(groupes, " | ", fixed = TRUE),
                  function(g) paste(libelles[match(g, codes)], collapse = " | "), character(1))
    corr <- rbind(corr, data.frame(valeur = length(codes) + seq_along(groupes), code = groupes,
                                   libelle = lib, stringsAsFactors = FALSE))
  }
  corr
}

#' Écrire les livrables d'une emprise
#'
#' Écrit dans `dossier` :
#' - `type_peuplement.tif` : `type` (valeur entière, voir la table de correspondance : un groupe de
#'   types, quand une variable manque, a sa propre valeur), `proba`, `type_second`,
#'   `entre_deux` (0 ou 1) ;
#' - `composition.tif` (si la carte porte `composition`) : 1 feuillu, 2 conifère, 3 mixte, avec
#'   `correspondance_composition.csv` ;
#' - `variables.tif` : `G`, `part_resineux`, `part_pb`, `part_bm`, `part_gb`, `N` (si
#'   lue), `h_dom`, `h_pot`, `hpot` (h_pot sans l'enveloppe, mode « variables fournies »),
#'   `h_pot_sd`, `rapport_h`, les couverts des strates `c1_<ref>` à `c4_<ref>` s'ils
#'   ont été fournis, et `densite_houppiers` (tiges/ha) si les houppiers ont servi ;
#' - `confiance.tif` : `hp_incertaine`, `hors_cle` (0 ou 1), `niveau_modele` (0 :
#'   variables du producteur, 1 : SER, 2 : grande région *requise* — la bascule vers le
#'   modèle de grande région n'est pas encore écrite, c'est le modèle de la SER qui a
#'   servi) ; en mode « variables fournies », aussi `non_precomptable`, `part_pb_absente`
#'   `gb_interim` (0 ou 1) et, quand la chaîne les porte : `sans_onf` (les couches de l'ONF
#'   manquent, voir [variables_sans_onf()]), `hors_foret`, `sans_lidar`, `sans_structure` et
#'   `pres_du_seuil` (voir [variables_structure_ifn()]), et `part_retours_sous_s1` (de 0 à 1 : part des retours
#'   du pixel qui passent sous la strate 1 et servent aux strates 2 à 4, estimées ; vide
#'   sans comptes de retours) quand le couvert des strates a été calculé par la chaîne ;
#' - `fiche_validation.md` ; `carte_types.csv` (la carte, une ligne par pixel) ;
#' - `correspondance_types.csv` (`valeur`, `code`, `libelle`), groupes de types compris ;
#' - `correspondance_niveau_modele.csv` (`valeur`, `niveau`, `sens`) : les codes de
#'   `niveau_modele` de `confiance.tif` ;
#' - `temps_etages.csv` (`etage`, `secondes`, `pixels`), si la chaîne a chronométré ses
#'   étages ([executer_chaine_fournie()]) ; les étages `ecriture_rasters` (les trois
#'   GeoTIFF) et `ecriture_tables` (fiche et CSV) y sont ajoutés.
#'
#' Grille : si le résultat porte un `gabarit` (grille du jeu d'entrée, par exemple
#' [lire_parametres_lidar()]), les rasters reprennent exactement cette grille et se
#' superposent au jeu. Sinon la grille part des centres `x`, `y` de la carte ; **sans
#' `x`, `y`, les centres sont pris à `i × taille_pixel`, `j × taille_pixel`** (convention
#' du jeu synthétique), ce qui ne place pas les pixels sur le terrain.
#'
#' Les rasters sont des GeoTIFF : ils s'ouvrent dans QGIS et dans R (terra) sans
#' conversion. Les zones sans donnée (ZICAD, hors LiDAR) ne sont pas encore portées par
#' `confiance.tif` : la lecture des données ouvertes n'est pas écrite.
#'
#' @param resultat Objet `typo_resultat` ([typer_peuplements()], [executer_chaine()]).
#' @param dossier Dossier de sortie (créé au besoin).
#' @param taille_pixel Côté des pixels, en m. **Provisoire** : 25.
#' @param crs Système de coordonnées. Lambert-93 (`"EPSG:2154"`) par défaut.
#' @return Le chemin du dossier, invisible.
#' @export
ecrire_livrables <- function(resultat, dossier, taille_pixel = 25, crs = "EPSG:2154") {
  debut <- proc.time()[["elapsed"]]
  dir.create(dossier, recursive = TRUE, showWarnings = FALSE)
  gabarit <- resultat$gabarit
  carte <- resultat$carte
  corr <- correspondance_types(resultat$cle, c(carte$type, carte$type_second))
  xy <- centres_pixels(carte, taille_pixel)

  ifn <- !is.null(resultat$fiche_validation$description_chaine)
  if (ifn) carte$appartenance <- carte$proba  # C12 : « appartenance » ; `proba` reste dans la carte CSV (compatibilité)
  types <- data.frame(
    type = match(carte$type, corr$code),
    proba = carte$proba,
    type_second = match(carte$type_second, corr$code),
    entre_deux = as.numeric(carte$entre_deux)
  )
  noms_var <- c("G", "part_resineux", "part_pb", "part_bm", "part_gb", "N", "h_dom", "h_pot",
                "hpot", "h_pot_sd", "rapport_h", "couvert_absolu", "sous_etage_rel",
                grep("^c[1-4]_", names(carte), value = TRUE),
                "densite_houppiers")
  variables <- carte[, intersect(noms_var, names(carte)), drop = FALSE]
  confiance <- data.frame(
    hp_incertaine = as.numeric(carte$hp_incertaine),
    hors_cle = as.numeric(carte$hors_cle),
    niveau_modele = rep(code_niveau_modele(resultat$niveau_modele), nrow(carte))
  )
  for (drapeau in c("non_precomptable", "part_pb_absente", "gb_interim", "sans_onf",
                    "hors_foret", "sans_lidar", "sans_structure", "pres_du_seuil",
                    "couverture_partielle", "peupleraie", "part_retours_sous_s1")) {
    if (drapeau %in% names(carte)) confiance[[drapeau]] <- as.numeric(carte[[drapeau]])
  }
  # Chaîne IFN : la couche d'appartenance porte son vrai nom (arbitrage C12) ; la colonne `proba`
  # reste dans carte_types.csv pour tout lecteur existant.
  if (ifn) names(types)[names(types) == "proba"] <- "appartenance"
  # Chaîne IFN : les drapeaux propres au gabarit H10 n'ont pas d'objet dans confiance.tif.
  if (ifn) confiance <- confiance[, setdiff(names(confiance), c("non_precomptable", "part_pb_absente", "gb_interim")), drop = FALSE]
  couches <- list(type_peuplement.tif = types, variables.tif = variables, confiance.tif = confiance)
  titres <- c(type_peuplement.tif = "Type g\u00e9n\u00e9rique national (structure IFN)",
              variables.tif = "Variables de la cl\u00e9 g\u00e9n\u00e9rique (couvert absolu, sous-\u00e9tage relatif) et hauteur potentielle (prototype)",
              confiance.tif = "Couche de confiance : drapeaux (hors for\u00eat, sans LiDAR, sans structure, pr\u00e8s d'un seuil, peupleraie, hauteur potentielle incertaine)")
  for (f in names(couches)) {
    r <- raster_couches(xy, couches[[f]], taille_pixel, crs, gabarit)
    if (ifn) {
      terra::metags(r) <- c(TITRE = paste0(titres[[f]], ", non calibr\u00e9 pour la SER ", resultat$ser),
                            CALIBRATION = paste0("non calibr\u00e9 pour la SER ", resultat$ser),
                            APPARTENANCE = "l'appartenance n'est pas une probabilit\u00e9 (arbitrage C12)")
    }
    terra::writeRaster(r, file.path(dossier, f), overwrite = TRUE)
  }
  # Composition (IFN p. 32), classe lue dans la BD Forêt : couche à part, valeurs 1 à 3.
  if ("composition" %in% names(carte)) {
    comp <- data.frame(valeur = 1:3, code = c("feuillu", "conifere", "mixte"),
                       libelle = c("Peuplement feuillu", "Peuplement conif\u00e8re",
                                   "Peuplement de feuillus et conif\u00e8res"),
                       stringsAsFactors = FALSE)
    r <- raster_couches(xy, data.frame(composition = match(carte$composition, comp$code)),
                        taille_pixel, crs, gabarit)
    terra::writeRaster(r, file.path(dossier, "composition.tif"), overwrite = TRUE)
    ecrire_csv_utf8(comp, file.path(dossier, "correspondance_composition.csv"))
  }
  fin_rasters <- proc.time()[["elapsed"]]
  ecrire_lignes_utf8(fiche_en_markdown(resultat$fiche_validation),
                     file.path(dossier, "fiche_validation.md"))
  ecrire_csv_utf8(carte, file.path(dossier, "carte_types.csv"))
  ecrire_csv_utf8(corr, file.path(dossier, "correspondance_types.csv"))
  ecrire_csv_utf8(table_niveau_modele(resultat$fiche_validation$description_chaine),
                  file.path(dossier, "correspondance_niveau_modele.csv"))
  if (!is.null(resultat$temps)) {
    temps <- rbind(resultat$temps,
                   data.frame(etage = c("ecriture_rasters", "ecriture_tables"),
                              secondes = c(fin_rasters - debut,
                                           proc.time()[["elapsed"]] - fin_rasters),
                              pixels = nrow(carte), stringsAsFactors = FALSE))
    ecrire_csv_utf8(temps, file.path(dossier, "temps_etages.csv"))
  }
  invisible(dossier)
}

# Table des codes de niveau_modele (confiance.tif), livrée à côté de lui.
table_niveau_modele <- function(description = NULL) {
  data.frame(
    valeur = c(0, 1, 2),
    niveau = c("producteur", "ser", "grande_region"),
    sens = c(if (is.null(description)) "variables du producteur, pas de mod\u00e8le ajust\u00e9" else
               paste0("aucun mod\u00e8le ajust\u00e9 : ", description),
             "mod\u00e8le ajust\u00e9 sur la SER",
             paste0("grande r\u00e9gion requise (trop peu de placettes par type) ; la bascule n'est ",
                    "pas \u00e9crite, c'est le mod\u00e8le de la SER qui a servi")),
    stringsAsFactors = FALSE
  )
}

# Code du niveau de modèle dans confiance.tif : 0 producteur, 1 SER, 2 grande région requise.
code_niveau_modele <- function(niveau) {
  if (identical(niveau, "producteur")) return(0)
  if (identical(niveau, "ser")) return(1)
  2
}

#' Lancer la démonstration
#'
#' Fait tourner la chaîne sur un jeu synthétique ([generer_jeu_synthetique()]), écrit les
#' livrables dans `sortie` et affiche un résumé (précision et kappa à la placette et à la
#' grappe, part des pixels entre deux types, part de hauteur potentielle incertaine).
#' Le jeu n'imite aucune forêt réelle et la clé est celle de l'exemple.
#'
#' @param sortie Dossier des livrables.
#' @param configuration Chemin du JSON de configuration ; par défaut l'exemple du package.
#' @param ser Nom de la SER dans la configuration.
#' @param graine Graine du hasard (jeu synthétique et modèles).
#' @return Objet `typo_resultat`, invisible.
#' @examples
#' \donttest{
#' lancer_demo(file.path(tempdir(), "demo"))
#' }
#' @export
lancer_demo <- function(sortie = file.path(tempdir(), "typopeuplement_demo"),
                        configuration = system.file("extdata", "config", "exemple.json",
                                                    package = "typopeuplement"),
                        ser = "exemple-alpes-du-nord", graine = 0) {
  conf <- lire_configuration(configuration, ser)
  conf$graine <- graine
  jeu <- generer_jeu_synthetique(graine = graine)
  res <- executer_chaine(jeu$placettes, jeu$pixels, conf)
  ecrire_livrables(res, sortie)
  informer(paste(c(resume_resultat(res), paste0("  livrables : ", sortie)), collapse = "\n"))
  invisible(res)
}

#' Carte des types SRGS et des types GSM d'une emprise
#'
#' Branche la clé SRGS Auvergne-Rhône-Alpes (mission 016) dans la chaîne en « variables
#' fournies » et produit, sur une même emprise et avec les mêmes variables, les deux cartes
#' de l'AOI pilote (mission 018) : les **8 types SRGS** en légende prioritaire (forêts
#' privées, ADR 0008), puis les types de structure du GSM Alpes du Nord. Forêt publique et
#' forêt privée sont traitées de la même façon (arbitrage C14).
#'
#' Livrables dans `sortie` : ceux de la clé GSM ([ecrire_livrables()] : `type_peuplement.tif`,
#' `variables.tif`, `confiance.tif`, fiche, tables) ; pour la clé SRGS, `type_peuplement_srgs.tif`,
#' `confiance_srgs.tif`, `fiche_validation_srgs.md` et `correspondance_types_srgs.csv` (noms que lit
#' [legendes_livrables()]). Un pixel que la clé SRGS ne décrit pas (types GSM R, L, C, CH,
#' boisement de hauteur potentielle < 15 m) n'a pas de type SRGS : le drapeau `hors_cle`
#' de `confiance_srgs.tif` le porte, sans repli sur un autre type.
#'
#' @inheritParams typer_peuplements
#' @param configuration_srgs Chemin de la configuration de la clé SRGS ; par défaut
#'   `srgs-aura.json` du package.
#' @param configuration_gsm Chemin de la configuration de la clé GSM ; par défaut
#'   `vercors-h10.json` du package.
#' @return Liste `srgs` et `gsm` (objets `typo_resultat`), invisible si `sortie` est donné.
#' @details Le couvert des strates est calculé **une seule fois** pour les deux cartes (mission
#'   211) : il ne dépend pas de la clé, seulement des nuages et de la hauteur de référence,
#'   la même pour les deux. Si les deux typages donnaient des hauteurs de référence
#'   différentes, le couvert serait recalculé (jamais de résultat périmé).
#' @export
typer_srgs_gsm <- function(variables, ser = "H10", milieu = NULL, strates = NULL,
                           sortie = NULL, aoi = NULL, graine = 0,
                           configuration_srgs = system.file("extdata", "config", "srgs-aura.json",
                                                            package = "typopeuplement"),
                           configuration_gsm = system.file("extdata", "config", "vercors-h10.json",
                                                           package = "typopeuplement"),
                           reference_strates = "hpot", modele_hp = NULL,
                           methode_strates = "hybride", nb_processus = nb_processus_defaut()) {
  # Le couvert des strates (tranches, houppiers, segmentation) ne dépend pas de la clé : un
  # cache le partage entre les deux typages, il n'est calculé qu'une fois (mission 211).
  cache_strates <- new.env(parent = emptyenv())
  lancer <- function(configuration) {
    typer_peuplements(aoi, ser = ser, configuration = configuration, graine = graine,
                      variables = variables, milieu = milieu, strates = strates,
                      reference_strates = reference_strates, modele_hp = modele_hp,
                      methode_strates = methode_strates, nb_processus = nb_processus,
                      cache_strates = cache_strates)
  }
  res <- list(srgs = lancer(configuration_srgs), gsm = lancer(configuration_gsm))
  # Règle de Pascal du 2026-12-06 : la fiche SRGS le dit.
  res$srgs$fiche_validation$declarations <- c(res$srgs$fiche_validation$declarations, paste0(
    "Lissage et TNU (règle de Pascal, 2026-12-06) : les pixels que la clé range en TNU ",
    "(couvert < 0,1) échappent au lissage spatial et gardent le type TNU, quelle que soit la ",
    "majorité de la fenêtre 3 × 3 ; leur confiance est celle de la clé dure (aucune ",
    "probabilité inventée). Les autres types restent lissés ; les pixels hors clé restent sans type."))
  if (is.null(sortie)) return(res)
  ecrire_livrables(res$gsm, sortie)
  tmp <- tempfile("srgs_")
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  ecrire_livrables(res$srgs, tmp)
  copies <- c(type_peuplement.tif = "type_peuplement_srgs.tif", confiance.tif = "confiance_srgs.tif",
              correspondance_types.csv = "correspondance_types_srgs.csv",
              fiche_validation.md = "fiche_validation_srgs.md")
  ok <- file.copy(file.path(tmp, names(copies)), file.path(sortie, copies), overwrite = TRUE)
  if (!all(ok)) {
    arreter(sprintf("copie des livrables SRGS impossible vers %s : %s", sortie,
                    paste(copies[!ok], collapse = ", ")))
  }
  invisible(res)
}
