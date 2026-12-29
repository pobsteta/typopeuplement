# Classe de diamètre indicative de l'arbre dominant (mission 019, ADR 0019 proposée).
#
# Relation hauteur-diamètre de Fortin et al. (2019, Annals of Forest Science 76:1, éq. 1-2) :
#   h = 1,3 + A·ln(D+1) + B·ln²(D+1)
# où A et B sont des fonctions linéaires de covariables (surface terrière des autres arbres,
# pente, indice social, coupe, température et précipitations de mars à septembre). Coefficients
# de la bibliothèque des auteurs (LGPL-3.0), copiés dans inst/extdata/hd_fortin2019/.
# La relation est inversée à partir de la hauteur dominante LiDAR du pixel : le résultat est le
# diamètre d'un arbre de l'étage dominant, pas la répartition PB/BM/GB du peuplement.

dossier_hd <- function() {
  d <- system.file("extdata", "hd_fortin2019", package = "typopeuplement")
  if (!nzchar(d)) arreter("coefficients hauteur-diam\u00e8tre introuvables (inst/extdata/hd_fortin2019)")
  d
}

#' Coefficients de la relation hauteur-diamètre de Fortin et al. (2019)
#'
#' Lit les fichiers de la bibliothèque `lerfobforesttools` (copiés dans le paquet) : une liste
#' d'effets et de coefficients par essence, et les variances (placette, résidu).
#'
#' @param dossier Dossier des fichiers (par défaut celui du paquet).
#' @return Liste nommée par essence (nom latin) : `i` (indice de l'essence), `groupe`
#'   (`"feuillu"` ou `"conifere"`), `effets` (noms), `beta` (coefficients), `sigma2_placette`,
#'   `sigma2_residu`.
#' @export
coefficients_hd <- function(dossier = dossier_hd()) {
  lire <- function(f) utils::read.csv(file.path(dossier, f), stringsAsFactors = FALSE, encoding = "UTF-8")
  beta <- lire("0_beta.csv"); liste <- lire("0_effectlist.csv"); indice <- lire("0_effectindex.csv")
  cov <- lire("0_covparms.csv"); esp <- lire("especes.csv")
  if (nrow(beta) != nrow(liste)) arreter("coefficients hauteur-diam\u00e8tre : effets et coefficients de longueurs diff\u00e9rentes")
  out <- list()
  for (k in seq_len(nrow(esp))) {
    i <- esp$i[k]
    sel <- which(liste$i == i)
    if (!identical(beta$i[sel], rep(i, length(sel)))) arreter("coefficients hauteur-diam\u00e8tre : ordre des essences incoh\u00e9rent")
    v <- cov$Estimate[cov$i == i]
    out[[esp$espece[k]]] <- list(i = i, groupe = esp$groupe[k],
                                 effets = indice$Effect[match(liste$n[sel], indice$n)],
                                 beta = beta$Estimate[sel], sigma2_placette = v[1], sigma2_residu = v[2])
  }
  out
}

# Terme de chaque effet : fonction de L = ln(D+1) et des covariables.
terme_effet <- function(effet, L, cv) {
  switch(effet,
    "logdhp" = L, "logdhp2" = L^2,
    "logdhp*GotherThanSub" = cv$G_autres * L, "GotherThanSu*logdhp2" = cv$G_autres * L^2,
    "logdhp*pent2" = cv$pente * L,
    "logdhp*socialIndex" = cv$indice_social * L, "logdhp*socialIndex2" = cv$indice_social^2 * L,
    "socialIndex*logdhp2" = cv$indice_social * L^2,
    "logdhp*coupe" = cv$coupe * L,
    "logdhp*meanTMoy" = cv$temperature * L, "logdhp*meanTM*meanTM" = cv$temperature^2 * L,
    "logdhp*meanPrec" = cv$precipitations * L,
    arreter(sprintf("effet inconnu de la relation hauteur-diam\u00e8tre : %s", effet)))
}

#' Hauteur d'un arbre de diamètre D (relation de Fortin et al., 2019)
#'
#' @param D Diamètre à 1,30 m, en cm (7,5 à 150 : domaine des données).
#' @param essence Nom latin d'une essence de [coefficients_hd()].
#' @param covariables Liste : `G_autres` (m²/ha), `pente` (%), `indice_social`, `coupe` (0 ou 1),
#'   `temperature` (°C, mars à septembre), `precipitations` (mm, mars à septembre).
#' @param coef Coefficients ([coefficients_hd()]).
#' @return Hauteur en m (effet aléatoire de placette nul).
#' @export
hauteur_hd <- function(D, essence, covariables, coef = coefficients_hd()) {
  e <- coef[[essence]]
  if (is.null(e)) arreter(sprintf("essence absente de la relation hauteur-diam\u00e8tre : %s", essence))
  L <- log(D + 1)
  h <- rep(1.3, length(D))
  for (k in seq_along(e$beta)) h <- h + e$beta[k] * terme_effet(e$effets[k], L, covariables)
  h
}

#' Diamètre d'un arbre de hauteur H : inversion de la relation de Fortin et al. (2019)
#'
#' Bissection sur le diamètre entre `dmin` et `dmax` (la courbe est croissante sur ce domaine).
#' Une hauteur sous celle de `dmin` rend `dmin` avec `hors_domaine = "bas"` ; une hauteur au-dessus
#' de celle de `dmax` rend `dmax` avec `"haut"`. L'inversion est mal conditionnée en haut de courbe :
#' quelques mètres de hauteur valent 10 à 20 cm de diamètre au-delà de 25 m.
#'
#' @param H Hauteurs, en m.
#' @inheritParams hauteur_hd
#' @param dmin,dmax Bornes du domaine, en cm. **Source** : 7,5 (diamètre minimal mesuré) et 150
#'   (Fortin et al., tableau 1 : 149,6 cm pour *Quercus petraea*).
#' @return data.frame : `d` (cm), `hors_domaine` (`NA`, `"bas"` ou `"haut"`). Erreur si la courbe n'est pas croissante.
#' @export
diametre_hd <- function(H, essence, covariables, coef = coefficients_hd(), dmin = 7.5, dmax = 150) {
  h_min <- hauteur_hd(dmin, essence, covariables, coef)
  h_max <- hauteur_hd(dmax, essence, covariables, coef)
  # La bissection suppose une courbe croissante sur [dmin, dmax] : on le v\u00e9rifie, l'inversion serait fausse sinon.
  grille <- seq(dmin, dmax, length.out = 300)
  if (any(diff(hauteur_hd(grille, essence, covariables, coef)) < -1e-9)) {
    arreter(sprintf("relation hauteur-diam\u00e8tre non croissante sur %s \u00e0 %s cm pour %s avec ces covariables : inversion impossible",
                    format(dmin), format(dmax), essence))
  }
  lo <- rep(dmin, length(H)); hi <- rep(dmax, length(H))
  for (it in 1:60) {
    mid <- (lo + hi) / 2
    h <- hauteur_hd(mid, essence, covariables, coef)
    haut <- h > H
    hi[haut & !is.na(haut)] <- mid[haut & !is.na(haut)]
    lo[!haut & !is.na(haut)] <- mid[!haut & !is.na(haut)]
  }
  d <- (lo + hi) / 2
  hors <- ifelse(H <= h_min, "bas", ifelse(H >= h_max, "haut", NA_character_))
  d[!is.na(hors) & hors == "bas"] <- dmin
  d[!is.na(hors) & hors == "haut"] <- dmax
  d[is.na(H)] <- NA_real_
  data.frame(d = d, hors_domaine = hors, stringsAsFactors = FALSE)
}

#' Écart-type de prédiction de la hauteur (Fortin et al., 2019, éq. 3)
#'
#' `sqrt(sigma2_residu + sigma2_placette * ln(D+1)^2)`, en m.
#'
#' @inheritParams hauteur_hd
#' @return Écart-type, en m.
#' @export
sigma_hauteur_hd <- function(D, essence, coef = coefficients_hd()) {
  e <- coef[[essence]]
  sqrt(e$sigma2_residu + e$sigma2_placette * log(D + 1)^2)
}

#' Classe de grosseur d'un diamètre (PB, BM, GB)
#'
#' Bornes du référentiel (`diametre_indicatif.bornes_cm` du JSON de la clé, ADR 0007) : un
#' diamètre sous `pb_min` est « non classé » (0), de `pb_min` inclus à `bm_min` exclu PB (1), de
#' `bm_min` inclus à `gb_min` exclu BM (2), à partir de `gb_min` GB (3).
#'
#' @param D Diamètres à 1,30 m, en cm.
#' @param groupe `"feuillus"` ou `"resineux"` (un par diamètre, ou un seul).
#' @param bornes Liste `feuillus` et `resineux`, chacune `pb_min`, `bm_min`, `gb_min`.
#' @return Entiers 0 (non classé), 1 (PB), 2 (BM), 3 (GB).
#' @export
classe_diametre <- function(D, groupe, bornes) {
  groupe <- rep_len(groupe, length(D))
  out <- rep(NA_integer_, length(D))
  for (g in unique(stats::na.omit(groupe))) {
    b <- bornes[[g]]
    if (is.null(b)) arreter(sprintf("bornes de classes absentes pour le groupe %s", g))
    i <- which(groupe == g & !is.na(D))
    out[i] <- findInterval(D[i], c(b$pb_min, b$bm_min, b$gb_min))
  }
  out
}

#' Température et précipitations de mars à septembre au point climatique le plus proche
#'
#' Lit le fichier de points climatiques de la bibliothèque de Fortin et al. (1961-1990, Piedallu
#' et al. 2013) et rend le point le plus proche (distance sur la sphère). Rien n'est supposé : une
#' AOI plus loin que `distance_max_km` d'un point du fichier est une erreur.
#'
#' @param lon,lat Position, en degrés (WGS84).
#' @param fichier Chemin du CSV (colonnes `XCOORD`, `YCOORD`, `meanTMoy`, `meanPrec`, `ser`).
#' @param distance_max_km Distance maximale au point. **Provisoire** : 100.
#' @return Liste : `temperature`, `precipitations`, `idp`, `ser`, `lon`, `lat`, `distance_km`.
#' @export
climat_hd <- function(lon, lat, fichier = file.path(dossier_hd(), "climat_points_bourgogne.csv"),
                      distance_max_km = 100) {
  d <- utils::read.csv(fichier, stringsAsFactors = FALSE)
  rad <- pi / 180
  a <- sin((d$YCOORD - lat) * rad / 2)^2 + cos(lat * rad) * cos(d$YCOORD * rad) * sin((d$XCOORD - lon) * rad / 2)^2
  km <- 2 * 6371 * asin(sqrt(a))
  k <- which.min(km)
  if (km[k] > distance_max_km) {
    arreter(sprintf("aucun point climatique \u00e0 moins de %s km (le plus proche : %.0f km) : donner `fichier`",
                    distance_max_km, km[k]))
  }
  list(temperature = d$meanTMoy[k], precipitations = d$meanPrec[k], idp = d$idp[k], ser = d$ser[k],
       lon = d$XCOORD[k], lat = d$YCOORD[k], distance_km = km[k])
}

#' Essence du modèle pour un pixel
#'
#' Passe par des **codes**, jamais par un libellé (mission 021) : poste `CODE_TFV` de la BD Forêt V2
#' → `cd_ref` TAXREF v18 → essence de Fortin et al. (2019) de même `cd_ref`. Pour chaque pixel :
#' 1. le `cd_ref` de substitution du code s'il y en a un (`essences_substitution`, par code ;
#'    hypothèse, pas une mesure), sinon le `cd_ref` du code dans la table de la BD Forêt
#'    ([table_essences()]) ;
#' 2. l'essence de la relation qui a ce `cd_ref`, si ses covariables sont dans la configuration
#'    (`covariables.par_essence`) ;
#' 3. à défaut, l'essence par défaut de la composition (`essence_par_composition`, un `cd_ref`).
#'
#' Rien n'est remplacé en silence : un code absent de la table de la BD Forêt, ou un code connu
#' sans essence du modèle utilisable, produit un avertissement qui le nomme avec ses effectifs. Un
#' code vide (`NA`) prend l'essence par défaut de la composition, sans avertissement.
#'
#' @param code_tfv Code `CODE_TFV` de la BD Forêt V2 (un par pixel).
#' @param composition `"feuillu"`, `"conifere"`, `"mixte"` ou `NA`.
#' @param conf Bloc `diametre_indicatif` de la configuration.
#' @param bdforet Table de correspondance de la BD Forêt ([table_essences()] `"bdforet_v2"`).
#' @param fortin Table de correspondance des essences de la relation ([table_essences()] `"fortin2019"`).
#' @return Vecteur de noms latins de la relation (ceux de [coefficients_hd()]). Attributs
#'   `inconnus` (table des codes absents de la table de la BD Forêt) et `sans_essence_modele`
#'   (codes connus sans essence du modèle utilisable), avec leurs effectifs.
#' @export
essence_hd <- function(code_tfv, composition, conf, bdforet = table_essences("bdforet_v2"),
                       fortin = table_essences("fortin2019")) {
  code <- as.character(code_tfv)
  sub <- conf$essences_substitution
  sub <- unlist(sub[names(sub) != "note"])
  utilisables <- setdiff(names(conf$covariables$par_essence), "note")
  # cd_ref -> essence de la relation, seulement si ses covariables sont connues.
  vers_essence <- function(cd) {
    e <- fortin$libelle_source[match(as.character(cd), fortin$cd_ref)]
    e[!(e %in% utilisables)] <- NA_character_
    e
  }
  connu <- !is.na(code) & code %in% bdforet$code_source
  cd <- ifelse(!is.na(code) & code %in% names(sub), unname(sub[code]),
               bdforet$cd_ref[match(code, bdforet$code_source)])
  e <- vers_essence(cd)
  def_cd <- vapply(as.character(composition), function(x) {
    if (is.na(x) || is.null(conf$essence_par_composition[[x]])) NA_character_ else as.character(conf$essence_par_composition[[x]])
  }, "")
  defaut <- vers_essence(def_cd)
  if (any(!is.na(def_cd) & is.na(defaut))) {
    arreter("essence_par_composition : cd_ref sans essence de la relation ni covariables")
  }
  out <- unname(ifelse(is.na(e), defaut, e))
  out[is.na(composition)] <- NA_character_
  a_dire <- !is.na(composition)
  inc <- effectifs_codes(code[a_dire & !is.na(code) & !connu])
  sans <- effectifs_codes(code[a_dire & connu & is.na(e)])
  attr(out, "inconnus") <- inc$table
  attr(out, "sans_essence_modele") <- sans$table
  if (length(inc$table) > 0) {
    warning(sprintf("essence_hd : codes absents de la table de la BD For\u00eat V2, remplac\u00e9s par l'essence par d\u00e9faut de la composition : %s",
                    inc$texte), call. = FALSE)
  }
  if (length(sans$table) > 0) {
    warning(sprintf("essence_hd : codes de la BD For\u00eat sans essence du mod\u00e8le, remplac\u00e9s par l'essence par d\u00e9faut de la composition : %s",
                    sans$texte), call. = FALSE)
  }
  out
}

#' Classe de diamètre indicative de l'arbre dominant, par pixel
#'
#' Inverse la relation de Fortin et al. (2019) à partir de `h_dom` (hauteur de référence LiDAR du
#' pixel, [structure_ifn_pixels()]) avec l'essence de substitution de la BD Forêt, les covariables
#' documentées du JSON et le climat du point le plus proche du centre de l'AOI. Rend, par pixel : le
#' diamètre estimé, sa classe (0 non classé, 1 PB, 2 BM, 3 GB) et l'**appartenance à la classe**
#' (arbitrage C12 : pas une probabilité tant qu'elle n'est pas calibrée) compte tenu de l'écart-type de prédiction de la hauteur : `P(h(D) ∈ [h(borne basse),
#' h(borne haute)[)` avec `H ~ N(h_dom, sigma)`, `sigma` de [sigma_hauteur_hd()] au diamètre estimé.
#' Elle plafonne pour une classe étroite : PB couvre environ 4,6 m de hauteur pour un écart-type d'environ 3,6 m, son maximum est d'environ 0,58 ; une valeur faible ne dit « près d'une borne » que pour les classes larges (non classé, BM, GB).
#'
#' **Indicatif, non validé.** C'est la classe de l'arbre dominant, pas la répartition PB/BM/GB du
#' peuplement : les petits bois sous couvert restent invisibles. La limite BM/GB est très
#' incertaine. Ne change pas le type de peuplement.
#'
#' @param v data.frame de [variables_structure_ifn()] (colonnes `x`, `y`, `h_dom`, `composition`,
#'   `code_tfv`, `hors_foret`, `sans_lidar`, `sans_structure`).
#' @param conf Configuration effective ([lire_configuration()] de `generique-ifn.json`).
#' @param climat Liste de [climat_hd()] ; `NULL` : lue au point le plus proche du centre de `v`.
#' @param coef Coefficients ([coefficients_hd()]).
#' @return data.frame, une ligne par ligne de `v` : `essence_hd`, `d_est`, `classe`, `appartenance_classe`,
#'   `hors_domaine`. Attributs `climat`, `declarations` (les hypothèses, pour la fiche), `n_peupleraie` (pixels
#'   de peupleraie exclus), `inconnus` et `sans_essence_modele` (codes et effectifs, voir [essence_hd()]).
#' @export
classe_diametre_indicative <- function(v, conf, climat = NULL, coef = coefficients_hd()) {
  verifier_colonnes(v, c("x", "y", "h_dom", "composition", "code_tfv"), "les variables")
  di <- conf$diametre_indicatif
  if (is.null(di)) arreter("configuration sans bloc diametre_indicatif")
  if (is.null(climat)) {
    ctr <- sf::st_transform(sf::st_sfc(sf::st_point(c(mean(range(v$x)), mean(range(v$y)))), crs = 2154), 4326)
    xy <- sf::st_coordinates(ctr)
    climat <- climat_hd(xy[1], xy[2], file.path(dossier_hd(), basename(di$covariables$climat$fichier)),
                        di$covariables$climat$distance_max_km)
  }
  eligible <- !is.na(v$h_dom) & !is.na(v$composition) & !(v$hors_foret %in% TRUE) &
    !(v$sans_lidar %in% TRUE) & !(v$sans_structure %in% TRUE)
  # Peupleraies (poste FP) : exclues, faute de relation hauteur-diamètre pour Populus dans la
  # configuration (décision de Pascal du 2026-11-30) ; leur type de peuplement reste calculé.
  peupleraie <- as.character(v$code_tfv) %in% "FP"
  if ("peupleraie" %in% names(v)) peupleraie <- peupleraie | (v$peupleraie %in% TRUE)
  n_peupleraie <- sum(eligible & peupleraie)
  eligible <- eligible & !peupleraie
  ver <- conf$essences$taxref_version %||% VERSION_TAXREF
  # L'essence n'est cherchée que pour les pixels classés : les codes signalés sont ceux qui comptent.
  esp <- rep(NA_character_, nrow(v))
  vide <- table(character(0))
  inconnus <- vide; sans_modele <- vide
  if (any(eligible)) {
    e_el <- essence_hd(v$code_tfv[eligible], v$composition[eligible], di, table_essences("bdforet_v2", ver),
                       table_essences("fortin2019", ver))
    esp[eligible] <- e_el
    inconnus <- attr(e_el, "inconnus"); sans_modele <- attr(e_el, "sans_essence_modele")
  }
  n <- nrow(v)
  out <- data.frame(essence_hd = ifelse(eligible, esp, NA_character_), d_est = NA_real_, classe = NA_integer_,
                    appartenance_classe = NA_real_, hors_domaine = NA_character_, stringsAsFactors = FALSE)
  grp <- unlist(di$groupe_de_bornes)
  b <- di$bornes_cm
  for (e in unique(stats::na.omit(out$essence_hd))) {
    i <- which(out$essence_hd == e)
    par <- di$covariables$par_essence[[e]]
    if (is.null(par)) arreter(sprintf("covariables absentes pour l'essence %s (diametre_indicatif.covariables.par_essence)", e))
    cv <- list(G_autres = par$G_autres, pente = par$pente, indice_social = di$covariables$indice_social$valeur,
               coupe = di$covariables$coupe$valeur, temperature = climat$temperature,
               precipitations = climat$precipitations)
    r <- diametre_hd(v$h_dom[i], e, cv, coef, di$relation$diametre_min_cm, di$relation$diametre_max_cm)
    groupe <- unname(grp[v$composition[i]])
    cl <- classe_diametre(r$d, groupe, b)
    sg <- sigma_hauteur_hd(r$d, e, coef)
    # Probabilité de rester dans la classe : bornes de diamètre portées en hauteur par la relation.
    p <- vapply(seq_along(i), function(k) {
      bg <- b[[groupe[k]]]
      lims <- c(-Inf, bg$pb_min, bg$bm_min, bg$gb_min, Inf)
      lo <- lims[cl[k] + 1]; hi <- lims[cl[k] + 2]
      hl <- if (is.finite(lo)) hauteur_hd(lo, e, cv, coef) else -Inf
      hh <- if (is.finite(hi)) hauteur_hd(hi, e, cv, coef) else Inf
      stats::pnorm(hh, v$h_dom[i[k]], sg[k]) - stats::pnorm(hl, v$h_dom[i[k]], sg[k])
    }, 0)
    out$d_est[i] <- r$d; out$classe[i] <- cl; out$appartenance_classe[i] <- p; out$hors_domaine[i] <- r$hors_domaine
  }
  attr(out, "climat") <- climat
  attr(out, "n_sans_composition") <- sum(!is.na(v$h_dom) & is.na(v$composition) & !(v$hors_foret %in% TRUE) &
                                          !(v$sans_lidar %in% TRUE) & !(v$sans_structure %in% TRUE))
  attr(out, "n_peupleraie") <- n_peupleraie
  attr(out, "inconnus") <- inconnus
  attr(out, "sans_essence_modele") <- sans_modele
  attr(out, "declarations") <- declarations_diametre(out, di, climat)
  out
}

# « FF2-63-63 (12), ZZZ (1) » d'une table d'effectifs ; « aucun » si elle est vide.
texte_effectifs <- function(tab) {
  if (is.null(tab) || length(tab) == 0) return("aucun")
  paste(sprintf("%s (%d)", names(tab), as.integer(tab)), collapse = ", ")
}

# Phrases de la fiche : méthode, hypothèses, limites (une par hypothèse).
declarations_diametre <- function(cd, di, climat) {
  b <- di$bornes_cm
  fmt <- function(x) format(x, decimal.mark = ",")
  c(paste0("Classe de diam\u00e8tre INDICATIVE, non valid\u00e9e : ", di$titre, ". ", di$avertissement),
    paste0("Relation : Fortin et al. (2019), Annals of Forest Science 76:1, doi:10.1007/s13595-018-0784-9, \u00e9q. 1 et 2 (IFN 2005-2015, 44 essences), ",
           "inverse\u0301e \u00e0 partir de h_dom (hauteur de r\u00e9f\u00e9rence LiDAR du pixel). Coefficients de la biblioth\u00e8que lerfobforesttools ",
           "(LGPL-3.0, compatible avec la GPL-3 du paquet), non compar\u00e9s aux tableaux SM1 et SM2."),
    sprintf("Bornes (cm, \u00e0 1,30 m) : feuillus PB %s \u00e0 %s, BM %s \u00e0 %s, GB \u2265 %s ; r\u00e9sineux GB \u2265 %s ; dessous %s (CRPF Bourgogne et AFI 2006, p. 61 ; d\u00e9cision de Pascal du 2026-11-30).",
            fmt(b$feuillus$pb_min), fmt(b$feuillus$bm_min), fmt(b$feuillus$bm_min), fmt(b$feuillus$gb_min), fmt(b$feuillus$gb_min),
            fmt(b$resineux$gb_min), "non class\u00e9"),
    sprintf("Essences de substitution (hypoth\u00e8se) : feuillus et mixtes, ch\u00eane sessile (Quercus petraea) sauf essence plus pr\u00e9cise de la BD For\u00eat (h\u00eatre, pins) ; conif\u00e8res, pin sylvestre par d\u00e9faut. Pixels class\u00e9s par essence : %s.",
            paste(sprintf("%s %d", names(effectifs_tries(cd$essence_hd)), as.integer(effectifs_tries(cd$essence_hd))), collapse = ", ")),
    sprintf("Pixels de for\u00eat sans composition (types NC-\u2026) : %d, sans classe de diam\u00e8tre (%s ha) ; la surface class\u00e9e est donc plus petite que la surface typ\u00e9e.",
            attr(cd, "n_sans_composition") %||% 0L, format(round((attr(cd, "n_sans_composition") %||% 0L) * 26.6^2 / 1e4, 1), decimal.mark = ",")),
    sprintf(paste0("Peupleraies (poste FP de la BD For\u00eat V2) : %d pixels exclus de la classe de diam\u00e8tre (classe vide), ",
                   "faute de relation hauteur-diam\u00e8tre pour Populus dans la configuration (d\u00e9cision de Pascal du 2026-11-30) ; ",
                   "leur type de peuplement reste calcul\u00e9."), attr(cd, "n_peupleraie") %||% 0L),
    sprintf(paste0("Codes de poste absents de la table de la BD For\u00eat V2, pixels class\u00e9s avec l'essence par d\u00e9faut ",
                   "de leur composition : %s."), texte_effectifs(attr(cd, "inconnus"))),
    sprintf(paste0("Codes de poste sans essence du mod\u00e8le utilisable, pixels class\u00e9s avec l'essence par d\u00e9faut ",
                   "de leur composition : %s."), texte_effectifs(attr(cd, "sans_essence_modele"))),
    sprintf(paste0("Covariables (hypoth\u00e8ses) : indice social %s (arbre dominant), pas de coupe, effet al\u00e9atoire de placette nul, surface terri\u00e8re et pente moyennes de l'essence ",
                   "(tableau 2 de Fortin et al., p. 4), non mesur\u00e9es \u00e0 Couchey ; la surface terri\u00e8re de ce tableau est celle de la placette, arbre compris, prise ici pour G des autres arbres."),
            fmt(di$covariables$indice_social$valeur)),
    "Les peuplements mixtes prennent les bornes de classes des feuillus et l'essence de substitution du ch\u00eane sessile (hypoth\u00e8se).",
    sprintf("Climat lu dans le fichier de la biblioth\u00e8que (mars \u00e0 septembre, 1961-1990) : point %s (SER %s), %s \u00b0C et %s mm, \u00e0 %s km du centre de l'AOI.",
            climat$idp, climat$ser, fmt(round(climat$temperature, 1)), fmt(round(climat$precipitations)), fmt(round(climat$distance_km, 1))),
    paste0("Incertitude : l'appartenance \u00e0 la classe (non calibr\u00e9e, ce n'est pas une probabilit\u00e9, arbitrage C12) vient de l'\u00e9cart-type de pr\u00e9diction de la hauteur (environ 3 \u00e0 4 m, \u00e9q. 3). ",
           "Elle plafonne pour une classe \u00e9troite : PB couvre environ 4,6 m de hauteur pour un \u00e9cart-type d'environ 3,6 m, son maximum est d'environ 0,58 ; ",
           "une valeur faible ne dit \u00ab pr\u00e8s d'une borne \u00bb que pour les classes larges. La limite BM/GB est tr\u00e8s incertaine (l'inversion est mal conditionn\u00e9e en haut de courbe)."),
    sprintf("Pixels hors du domaine de la relation (hauteur sous celle de 7,5 cm ou au-dessus de celle de 150 cm) : %s des pixels class\u00e9s.",
            fmt_pourcent(mean(!is.na(cd$hors_domaine[!is.na(cd$classe)])))))
}

#' Écrire la couche de classe de diamètre indicative
#'
#' Écrit dans `dossier` : `classe_diametre.tif` (couches `classe`, 0 non classé, 1 PB, 2 BM, 3 GB,
#' et `appartenance_classe`, l'incertitude, non calibrée), `correspondance_classe_diametre.csv`,
#' `surface_classe_diametre.csv` (pixels et hectares par classe). Le titre « indicatif, non validé »
#' est dans les métadonnées. Ne touche ni `type_peuplement.tif` ni `confiance.tif`.
#'
#' @param cd data.frame de [classe_diametre_indicative()] (une ligne par ligne de `carte`).
#' @param resultat `typo_resultat` ([executer_chaine_fournie()]).
#' @param dossier Dossier des livrables.
#' @param titre Titre porté par les métadonnées et la légende.
#' @return Table des surfaces, invisible.
#' @export
ecrire_classe_diametre <- function(cd, resultat, dossier,
                                   titre = "classe de diam\u00e8tre estim\u00e9e de l'arbre dominant, indicative, non valid\u00e9e") {
  carte <- resultat$carte
  if (nrow(cd) != nrow(carte)) arreter("cd et carte n'ont pas le m\u00eame nombre de lignes")
  xy <- cbind(as.numeric(carte$x), as.numeric(carte$y))
  r <- raster_couches(xy, data.frame(classe = cd$classe, appartenance_classe = cd$appartenance_classe), 26.6, "EPSG:2154", resultat$gabarit)
  terra::metags(r) <- c(TITRE = titre, STATUT = "indicatif, non valid\u00e9",
                        LIMITE = "arbres dominants seuls ; ce n'est pas la r\u00e9partition PB/BM/GB du peuplement",
                        APPARTENANCE_CLASSE = "non calibr\u00e9e, pas une probabilit\u00e9 (arbitrage C12) ; plafonne pour une classe \u00e9troite (PB, environ 0,58)")
  terra::writeRaster(r, file.path(dossier, "classe_diametre.tif"), overwrite = TRUE)
  corr <- data.frame(valeur = 0:3, code = c("NC", "PB", "BM", "GB"),
                     libelle = c("non class\u00e9 (< 17,5 cm), arbre dominant", "petit bois, arbre dominant", "bois moyen, arbre dominant", "gros bois, arbre dominant"), stringsAsFactors = FALSE)
  ecrire_csv_utf8(corr, file.path(dossier, "correspondance_classe_diametre.csv"))
  n <- vapply(corr$valeur, function(k) sum(cd$classe == k, na.rm = TRUE), numeric(1))
  tot <- sum(n)
  surf <- data.frame(code = corr$code, libelle = corr$libelle, pixels = n, ha = n * 26.6^2 / 1e4,
                     part = if (tot > 0) n / tot else NA_real_, stringsAsFactors = FALSE)
  ecrire_csv_utf8(surf, file.path(dossier, "surface_classe_diametre.csv"))
  invisible(surf)
}
