# OUTIL D'ÉTUDE, non branché dans la chaîne de carte (décision de Pascal du 2026-11-30 : « pas de
# carte, garder l'outil ») : il servira à réapprendre le modèle sur les placettes Groma (ADR 0010).
#
# Placettes du PSDRF (premier cycle des réserves forestières) : surface terrière par classe de
# diamètre et par groupe d'essences, métriques du MNH LiDAR HD aux placettes, filtres de qualité,
# validation croisée spatiale par blocs (mission 020, ADR 0020 : dérogation provisoire à l'ADR 0010).
#
# Sources :
# - jeu : Cateau et al. 2024, Ecology 105(7) e4324, doi:10.1002/ecy.4324 ; Zenodo
#   doi:10.5281/zenodo.11064978 (CC BY 4.0), archive PSDRF_C1_2023 ;
# - protocole : notice PSDRF du 22/02/2012, § 1.3 (centres « connus à 5 m près »), § 4.3 (arbres
#   vivants de 30 cm et plus à angle fixe de 3 %), § 4.4 (arbres vivants de moins de 30 cm sur un
#   cercle de 10 m, origine taillis notée) ; remarque 2 du § 4.3 : l'angle peut être adapté par site.

# Genres de conifères (gymnospermes) présents dans la table des essences du PSDRF : classement
# botanique, pas un seuil. L'if et le genévrier sont des conifères : ils sont comptés résineux.
GENRES_RESINEUX <- c("Abies", "Calocedrus", "Cedrus", "Chamaecyparis", "Cupressus", "Juniperus",
                     "Larix", "Picea", "Pinus", "Pseudotsuga", "Sequoia", "Taxus", "Thuja", "Thuya",
                     "Tsuga")

#' Groupe d'essences (feuillus ou résineux) d'un nom latin
#'
#' Classement botanique par le genre (premier mot du nom latin) : conifères (gymnospermes) en
#' `"resineux"`, le reste en `"feuillus"`. L'if (*Taxus*) et le genévrier (*Juniperus*) sont des
#' conifères.
#'
#' @param nom_latin Noms latins (« Quercus petraea », « Pinus nigra »...).
#' @return `"feuillus"` ou `"resineux"` ; `NA` pour un nom absent.
#' @export
groupe_essence_psdrf <- function(nom_latin) {
  genre <- sub("[[:space:]].*$", "", trimws(as.character(nom_latin)))
  out <- ifelse(genre %in% GENRES_RESINEUX, "resineux", "feuillus")
  out[is.na(nom_latin) | !nzchar(genre)] <- NA_character_
  out
}

# Codes d'essence sans nom latin : `F.D`, `R.D`, `FRU`, `SAP` et `IND` sont dans SpeciesCode.csv mais
# sans nom latin (NA) ; `CORM` et `Het` sont absents de la table. Groupe lu dans l'abréviation
# française : HYPOTHÈSE PROVISOIRE de `dev` (mission 020), pas une table du jeu ni une source, à
# confirmer (notice ou détenteurs du jeu). « IND » (indéterminé) n'a pas de groupe.
# Autre défaut de la table : `COR` y figure deux fois (Sorbus domestica, puis Cornus sp) ; `match()`
# prend la première ligne. Les deux sont des feuillus : le groupe n'en dépend pas.
CODES_HORS_TABLE_PSDRF <- c("F.D" = "feuillus",  # feuillu divers
                            "R.D" = "resineux",  # résineux divers
                            "FRU" = "feuillus",  # fruitier
                            "CORM" = "feuillus", # cormier (Sorbus domestica)
                            "Het" = "feuillus",  # hêtre (code HET en minuscules)
                            "SAP" = "resineux")  # sapin

# Lit un CSV en ISO-8859-1 sans dépendre de la locale : les octets sont convertis en UTF-8 avant
# l'analyse (sous LC_ALL=C, `fileEncoding = "latin1"` arrête la lecture au premier caractère accentué
# et perd des lignes sans le dire). Le nombre de lignes lues est contrôlé.
lire_csv_latin1 <- function(fichier) {
  octets <- readBin(fichier, "raw", file.size(fichier))
  texte <- iconv(rawToChar(octets), from = "latin1", to = "UTF-8")
  lignes <- strsplit(texte, "\r?\n")[[1]]
  lignes <- lignes[nzchar(trimws(lignes))]
  out <- utils::read.csv(text = enc2utf8(lignes), stringsAsFactors = FALSE, encoding = "UTF-8")
  if (nrow(out) != length(lignes) - 1L) {
    arreter(sprintf("lecture incomplète de %s : %d lignes lues sur %d", basename(fichier), nrow(out), length(lignes) - 1L))
  }
  for (k in seq_along(out)) if (is.character(out[[k]])) Encoding(out[[k]]) <- "UTF-8"
  out
}

#' Lire le jeu PSDRF (premier cycle)
#'
#' Lit `Trees.csv` (arbres vivants précomptables), `Plots.csv` et `SpeciesCode.csv` de l'archive
#' publique `PSDRF_C1_2023` (Zenodo doi:10.5281/zenodo.11064978, CC BY 4.0), et ajoute à chaque
#' arbre son nom latin et son groupe ([groupe_essence_psdrf()]). Les codes sans nom latin dans la
#' table (`F.D`, `R.D`, `FRU`, `SAP`) ou absents de la table (`CORM`, `Het`) reçoivent le groupe lu
#' dans leur abréviation (**hypothèse provisoire**, non sourcée) ; `IND` (indéterminé) reste sans
#' groupe. `COR` est deux fois dans la table : la première ligne (Sorbus domestica) est prise.
#' La table des essences, en ISO-8859-1, est lue indépendamment de la locale ; une lecture
#' incomplète arrête la fonction.
#'
#' @param dossier Dossier qui contient les fichiers extraits de l'archive.
#' @return Liste : `arbres`, `placettes`, `essences`.
#' @export
lire_psdrf <- function(dossier) {
  f <- file.path(dossier, c("Trees.csv", "Plots.csv", "SpeciesCode.csv"))
  manque <- f[!file.exists(f)]
  if (length(manque) > 0) arreter(sprintf("fichiers PSDRF absents : %s", paste(basename(manque), collapse = ", ")))
  arbres <- utils::read.csv(f[1], stringsAsFactors = FALSE)
  placettes <- utils::read.csv(f[2], stringsAsFactors = FALSE)
  essences <- lire_csv_latin1(f[3])
  verifier_colonnes(arbres, c("NumSite", "NumPlot", "Species", "Diam1", "Dist", "Coppice", "Nha", "Gha"), "Trees.csv")
  arbres$NumPlot <- as.character(arbres$NumPlot)
  placettes$NumPlot <- as.character(placettes$NumPlot)
  arbres$nom_latin <- essences$SpName[match(arbres$Species, essences$Species)]
  arbres$groupe <- groupe_essence_psdrf(arbres$nom_latin)
  hors <- is.na(arbres$nom_latin) & arbres$Species %in% names(CODES_HORS_TABLE_PSDRF)
  arbres$groupe[hors] <- unname(CODES_HORS_TABLE_PSDRF[arbres$Species[hors]])
  list(arbres = arbres, placettes = placettes, essences = essences)
}

#' Vérifier les poids par tige du PSDRF contre la notice
#'
#' Recalcule le poids à l'hectare (`Nha`) de chaque tige à partir du plan de la notice et le
#' compare au poids publié :
#' - une tige de diamètre `D1` (cm) est vue dans un cercle de rayon `R = max(10 m si D1 < 30 cm,
#'   D1 / k)`, `k` étant l'angle fixe en % (notice, § 4.3 : « compté si son diamètre (cm) est
#'   supérieur à k fois la distance (m) ») ; le cercle de 10 m ne vaut que sous 30 cm (§ 4.4) ;
#' - `Nha = 10 000 / (π R²)`, et la surface terrière portée à l'hectare `Gha = Nha · π D1² / 40 000`.
#'
#' **Écart à la notice** : le § 4.4 réserve le cercle de 10 m aux tiges de moins de 30 cm ; or, sur
#' les sites à 2 % (sites 1 et 79 dans la GRECO C), le jeu compte les tiges de 20 à 30 cm avec
#' `R = max(10, D/2)`, donc au-delà de 10 m. La règle vérifiée ici est celle du jeu ; « conforme »
#' veut dire conforme au jeu ainsi lu, qui suit la notice sauf sur ce point.
#'
#' L'angle `k` n'est pas toujours 3 % : la notice permet de l'adapter par site (§ 4.3, remarque 2).
#' Il est relu sur les tiges à angle fixe : `Gha` y est le facteur de surface terrière, `k² / 4`.
#' Une placette dont les tiges à angle fixe ont plusieurs facteurs est signalée.
#'
#' @param arbres `arbres` de [lire_psdrf()].
#' @param rayon_cercle_m Rayon du cercle des petites tiges. **Source** : 10 m (notice, § 4.4).
#' @param seuil_cercle_cm Diamètre sous lequel le cercle s'applique. **Source** : 30 cm (§ 4.3, 4.4).
#' @param tolerance Écart relatif admis entre poids recalculé et publié. **Provisoire** : 1 %.
#' @return data.frame, une ligne par tige : `k` (angle, %), `nha_notice`, `ecart_rel`,
#'   `poids_conforme`, `angle_fixe` (la tige est vue par l'angle fixe). Attributs `n_conformes`,
#'   `n_tiges`, `angles` (table des angles par placette), `placettes_angles_multiples`.
#' @export
verifier_poids_psdrf <- function(arbres, rayon_cercle_m = 10, seuil_cercle_cm = 30, tolerance = 0.01) {
  verifier_colonnes(arbres, c("NumSite", "NumPlot", "Diam1", "Nha", "Gha"), "les arbres")
  D <- arbres$Diam1
  n_cercle <- 1e4 / (pi * rayon_cercle_m^2)
  # Tige à angle fixe : poids différent de celui du cercle (le cercle donne le plus grand poids).
  angle_fixe <- abs(arbres$Nha - n_cercle) / n_cercle > tolerance
  pl <- paste(arbres$NumSite, arbres$NumPlot)
  baf <- ifelse(angle_fixe, round(arbres$Gha, 4), NA_real_)
  # Facteur de la placette : le plus fréquent parmi ses tiges à angle fixe.
  par_pl <- tapply(baf, pl, function(v) {
    v <- v[!is.na(v)]
    if (length(v) == 0) NA_real_ else as.numeric(names(which.max(table(v))))
  })
  multiples <- tapply(baf, pl, function(v) length(unique(v[!is.na(v)])) > 1)
  k <- 2 * sqrt(par_pl[pl])
  # Sans tige à angle fixe sur la placette, l'angle n'est pas lisible : celui de la notice (3 %).
  k[is.na(k)] <- 3
  R <- pmax(ifelse(D < seuil_cercle_cm, rayon_cercle_m, 0), D / k)
  nha <- 1e4 / (pi * R^2)
  ecart <- abs(nha - arbres$Nha) / arbres$Nha
  out <- data.frame(k = unname(k), nha_notice = nha, ecart_rel = ecart,
                    poids_conforme = !is.na(ecart) & ecart <= tolerance, angle_fixe = angle_fixe)
  attr(out, "n_conformes") <- sum(out$poids_conforme)
  attr(out, "n_tiges") <- nrow(out)
  attr(out, "angles") <- table(round(2 * sqrt(par_pl), 2), useNA = "ifany")
  attr(out, "placettes_angles_multiples") <- names(multiples)[multiples %in% TRUE]
  out
}

#' Surface terrière par placette, par classe de diamètre et par groupe d'essences
#'
#' Somme, par placette, la surface terrière à l'hectare de chaque tige vivante (`Nha · π D1² /
#' 40 000`, le poids publié porte le plan cercle de 10 m et angle fixe, [verifier_poids_psdrf()])
#' par classe de diamètre de `largeur_cm` et par groupe (feuillus, résineux) ; rend aussi la part
#' de taillis (surface terrière des tiges notées rejet, `Coppice = "t"`, sur la surface terrière
#' totale). Le diamètre de classe est `Diam1` (seul relevé sous 30 cm, notice § 4.4).
#'
#' Classes : centrées sur `dmin + largeur/2`, `dmin + 3·largeur/2`... (10, 15, 20... pour 7,5 et
#' 5 cm) ; la dernière, `classe_max_cm`, prend tous les diamètres au-dessus.
#'
#' @param arbres data.frame des tiges : `NumSite`, `NumPlot`, `Diam1`, `Nha`, `groupe`, `Coppice`.
#' @param placettes Clés des placettes à rendre (data.frame `NumSite`, `NumPlot`) ; une placette
#'   sans tige rend des zéros. `NULL` : les placettes des tiges.
#' @param largeur_cm Largeur des classes. **Source** : 5 cm (ADR 0007).
#' @param dmin_cm Diamètre de précomptage. **Source** : 7,5 cm (notice PSDRF, § 4.4).
#' @param classe_max_cm Centre de la dernière classe (ouverte). **Provisoire** : 80.
#' @return data.frame, une ligne par placette : `NumSite`, `NumPlot`, `g_feu_<centre>`,
#'   `g_res_<centre>` (m²/ha), `g_total`, `g_feuillus`, `g_resineux`, `g_taillis`, `part_taillis`
#'   (`NA` si `g_total` est nul), `n_tiges`. Les tiges sans groupe (essence indéterminée) sont
#'   écartées et comptées dans les attributs `n_sans_groupe` et `g_sans_groupe` (somme des m²/ha).
#' @export
surface_terriere_psdrf <- function(arbres, placettes = NULL, largeur_cm = 5, dmin_cm = 7.5,
                                   classe_max_cm = 80) {
  verifier_colonnes(arbres, c("NumSite", "NumPlot", "Diam1", "Nha", "groupe", "Coppice"), "les arbres")
  a <- arbres[!is.na(arbres$Diam1) & arbres$Diam1 >= dmin_cm & !is.na(arbres$Nha), , drop = FALSE]
  sans <- is.na(a$groupe)
  n_sans <- sum(sans); g_sans <- sum(a$Nha[sans] * pi * (a$Diam1[sans] / 200)^2)
  a <- a[!sans, , drop = FALSE]
  centres <- seq(dmin_cm + largeur_cm / 2, classe_max_cm, by = largeur_cm)
  if (abs(utils::tail(centres, 1) - classe_max_cm) > 1e-9) arreter("classe_max_cm doit être un centre de classe")
  k <- pmin(floor((a$Diam1 - dmin_cm) / largeur_cm) + 1, length(centres))
  a$centre <- centres[k]
  a$g <- a$Nha * pi * (a$Diam1 / 200)^2
  if (is.null(placettes)) placettes <- unique(a[, c("NumSite", "NumPlot")])
  placettes <- data.frame(NumSite = placettes$NumSite, NumPlot = as.character(placettes$NumPlot),
                          stringsAsFactors = FALSE)
  cle_p <- paste(placettes$NumSite, placettes$NumPlot, sep = "_")
  cle_a <- paste(a$NumSite, a$NumPlot, sep = "_")
  out <- placettes
  for (grp in c("feuillus", "resineux")) {
    pre <- if (grp == "feuillus") "g_feu_" else "g_res_"
    for (cc in centres) {
      i <- a$groupe == grp & a$centre == cc
      s <- tapply(a$g[i], factor(cle_a[i], levels = cle_p), sum)
      s <- as.numeric(s); out[[paste0(pre, format(cc, trim = TRUE))]] <- ifelse(is.na(s), 0, s)
    }
  }
  somme <- function(i) {
    s <- as.numeric(tapply(a$g[i], factor(cle_a[i], levels = cle_p), sum))
    ifelse(is.na(s), 0, s)
  }
  out$g_feuillus <- somme(a$groupe == "feuillus")
  out$g_resineux <- somme(a$groupe == "resineux")
  out$g_total <- out$g_feuillus + out$g_resineux
  out$g_taillis <- somme(a$Coppice %in% "t")
  out$part_taillis <- ifelse(out$g_total > 0, out$g_taillis / out$g_total, NA_real_)
  out$n_tiges <- as.integer(table(factor(cle_a, levels = cle_p)))
  attr(out, "centres") <- centres
  attr(out, "n_sans_groupe") <- n_sans
  attr(out, "g_sans_groupe") <- g_sans
  out
}

#' Parts de petits, moyens et gros bois en surface terrière
#'
#' Additionne les classes de diamètre (colonnes `g_feu_<centre>` et `g_res_<centre>`) en
#' catégories, aux bornes du référentiel (ADR 0007 : un paramètre du référentiel, lu dans le JSON),
#' et rend leurs parts dans le capital (diamètres d'au moins `pb_min`). Les bornes doivent tomber
#' sur des limites de classes ; sinon, erreur.
#'
#' @param g data.frame avec les colonnes de classes ; les valeurs négatives sont ramenées à 0.
#' @param bornes Liste `feuillus` et `resineux`, chacune `pb_min`, `bm_min`, `gb_min` (cm).
#' @param largeur_cm,dmin_cm Classes (voir [surface_terriere_psdrf()]).
#' @return data.frame : `g_pb`, `g_bm`, `g_gb`, `g_capital` (m²/ha), `part_pb`, `part_bm`,
#'   `part_gb` (`NA` si le capital est nul).
#' @export
parts_pbbmgb <- function(g, bornes, largeur_cm = 5, dmin_cm = 7.5) {
  out <- data.frame(g_pb = numeric(nrow(g)), g_bm = 0, g_gb = 0)
  for (grp in c("feuillus", "resineux")) {
    pre <- if (grp == "feuillus") "g_feu_" else "g_res_"
    col <- grep(paste0("^", pre), names(g), value = TRUE)
    if (length(col) == 0) next
    b <- bornes[[grp]]
    if (is.null(b)) arreter(sprintf("bornes absentes pour le groupe %s", grp))
    lims <- c(b$pb_min, b$bm_min, b$gb_min)
    rel <- (lims - dmin_cm) / largeur_cm
    if (any(abs(rel - round(rel)) > 1e-9)) {
      arreter(sprintf("bornes du groupe %s hors des limites de classes de %s cm", grp, largeur_cm))
    }
    centres <- as.numeric(sub(pre, "", col))
    cat_ <- findInterval(centres, lims)  # 0 non classé, 1 PB, 2 BM, 3 GB
    v <- pmax(as.matrix(g[, col, drop = FALSE]), 0)
    for (k in 1:3) {
      j <- which(cat_ == k)
      if (length(j) > 0) out[[k]] <- out[[k]] + rowSums(v[, j, drop = FALSE])
    }
  }
  out$g_capital <- out$g_pb + out$g_bm + out$g_gb
  for (k in c("pb", "bm", "gb")) {
    out[[paste0("part_", k)]] <- ifelse(out$g_capital > 0, out[[paste0("g_", k)]] / out$g_capital, NA_real_)
  }
  out
}

#' Métriques de hauteur d'un ensemble de cellules de MNH
#'
#' Métriques classiques de l'approche surfacique sur les hauteurs du MNH (une valeur par
#' cellule) : moyenne, écart-type, quantiles, maximum, et parts de la surface au-dessus de
#' plusieurs hauteurs. Les hauteurs négatives sont ramenées à 0.
#'
#' @param h Hauteurs (m), sans `NA`.
#' @param quantiles Quantiles rendus.
#' @param seuils_couvert_m Hauteurs des parts de couvert.
#' @return Vecteur nommé : `h_moy`, `h_sd`, `h_q<…>`, `h_max`, `couvert_<seuil>`.
#' @export
metriques_mnh_placette <- function(h, quantiles = c(0.1, 0.25, 0.5, 0.75, 0.9, 0.95, 0.99),
                               seuils_couvert_m = c(2, 5, 10, 15, 20, 25)) {
  noms <- c("h_moy", "h_sd", sprintf("h_q%02d", round(100 * quantiles)), "h_max",
            sprintf("couvert_%d", seuils_couvert_m))
  if (length(h) == 0) return(stats::setNames(rep(NA_real_, length(noms)), noms))
  h <- pmax(h, 0)
  stats::setNames(c(mean(h), if (length(h) > 1) stats::sd(h) else 0,
                    stats::quantile(h, quantiles, names = FALSE, type = 7), max(h),
                    vapply(seuils_couvert_m, function(s) mean(h >= s), 0)), noms)
}

#' Métriques du MNH sur un disque, moyennées sur l'incertitude du centre
#'
#' Pour chaque point, calcule [metriques_mnh_placette()] sur les cellules du MNH dont le centre est
#' dans le disque de `rayon_m` centré sur le point, puis sur les disques centrés à `decalage_m`
#' du point dans `n_decalages` directions régulières, et rend la **moyenne** des `1 +
#' n_decalages` jeux de métriques. C'est l'espérance des métriques quand le centre est connu à
#' environ `decalage_m` près (PSDRF : « à 5 m près », notice § 1.3). Le même opérateur s'applique
#' au centre d'un pixel de la carte, pour que la variable ait la même définition à l'apprentissage
#' et à la prédiction (ADR 0020). Avec `decalage_m = 0`, seul le disque centré compte.
#'
#' Un disque dont moins de `part_min` des cellules ont une valeur rend des `NA` (pas de LiDAR) ;
#' la part vue du disque centré est rendue dans `part_vue`.
#'
#' @param mnh `SpatRaster` du MNH (une couche, en m) ou chemin.
#' @param x,y Coordonnées des points (m, même système que `mnh`).
#' @param rayon_m Rayon du disque. **Source** : 15 m (ADR 0006).
#' @param decalage_m Rayon de l'incertitude du centre. **Source** : 5 m (notice PSDRF, § 1.3).
#' @param n_decalages Nombre de directions. **Provisoire** : 8.
#' @param part_min Part minimale de cellules vues. **Provisoire** : 0,8.
#' @param ... Passés à [metriques_mnh_placette()].
#' @return data.frame, une ligne par point : les métriques et `part_vue`.
#' @export
metriques_mnh_disque <- function(mnh, x, y, rayon_m = 15, decalage_m = 5, n_decalages = 8L,
                                 part_min = 0.8, ...) {
  if (is.character(mnh)) mnh <- terra::rast(mnh)
  if (length(x) != length(y)) arreter("x et y n'ont pas la même longueur")
  res <- terra::res(mnh)
  if (abs(res[1] - res[2]) > 1e-9) arreter("le MNH doit avoir des cellules carrées")
  r <- res[1]
  m <- terra::as.matrix(mnh, wide = TRUE)
  ext <- terra::ext(mnh)
  nr <- nrow(m); nc <- ncol(m)
  # Décalages des centres : le point, puis n_decalages directions à decalage_m.
  ang <- if (decalage_m > 0 && n_decalages > 0) 2 * pi * (seq_len(n_decalages) - 1) / n_decalages else numeric(0)
  dx <- c(0, decalage_m * cos(ang)); dy <- c(0, decalage_m * sin(ang))
  noms <- names(metriques_mnh_placette(numeric(0), ...))
  out <- matrix(NA_real_, length(x), length(noms), dimnames = list(NULL, noms))
  part_vue <- rep(NA_real_, length(x))
  for (i in seq_along(x)) {
    acc <- NULL; nb <- 0L
    for (k in seq_along(dx)) {
      cx <- x[i] + dx[k]; cy <- y[i] + dy[k]
      c0 <- floor((cx - rayon_m - ext$xmin) / r) + 1; c1 <- floor((cx + rayon_m - ext$xmin) / r) + 1
      r0 <- floor((ext$ymax - (cy + rayon_m)) / r) + 1; r1 <- floor((ext$ymax - (cy - rayon_m)) / r) + 1
      cols <- max(1, c0):min(nc, c1); rows <- max(1, r0):min(nr, r1)
      if (c0 < 1 || c1 > nc || r0 < 1 || r1 > nr) next  # disque hors du MNH : non calculé
      xc <- ext$xmin + (cols - 0.5) * r; yc <- ext$ymax - (rows - 0.5) * r
      dedans <- outer((yc - cy)^2, (xc - cx)^2, "+") <= rayon_m^2
      v <- m[rows, cols][dedans]
      vu <- mean(!is.na(v))
      if (k == 1) part_vue[i] <- vu
      if (vu < part_min) next
      acc <- if (is.null(acc)) metriques_mnh_placette(v[!is.na(v)], ...) else acc + metriques_mnh_placette(v[!is.na(v)], ...)
      nb <- nb + 1L
    }
    # Le disque centré doit être vu, et tous les disques décalés aussi (sinon NA : bord de LiDAR).
    if (nb == length(dx)) out[i, ] <- acc / nb
  }
  out <- as.data.frame(out)
  out$part_vue <- part_vue
  out
}

#' Saison du vol LiDAR : hors feuilles, en feuilles ou mixte
#'
#' @param debut,fin Dates de début et de fin d'acquisition de la dalle (`Date` ou `AAAA-MM-JJ`).
#' @param mois_feuilles Mois où les feuillus portent leurs feuilles. **Provisoire** : mai à
#'   octobre (5 à 10), sans source pour la SER.
#' @return `"hors_feuilles"` (début et fin hors de ces mois, et durée de moins d'un an),
#'   `"en_feuilles"` (début et fin dans ces mois), `"mixte"`, ou `NA`.
#' @export
saison_vol <- function(debut, fin, mois_feuilles = 5:10) {
  debut <- as.Date(debut); fin <- as.Date(fin)
  m1 <- as.integer(format(debut, "%m")); m2 <- as.integer(format(fin, "%m"))
  duree <- as.numeric(fin - debut)
  out <- ifelse(!(m1 %in% mois_feuilles) & !(m2 %in% mois_feuilles) & duree < 180, "hors_feuilles",
                ifelse(m1 %in% mois_feuilles & m2 %in% mois_feuilles & duree < 180, "en_feuilles", "mixte"))
  out[is.na(debut) | is.na(fin)] <- NA_character_
  out
}

#' Filtres de qualité des placettes PSDRF (garde-fous de l'ADR 0020)
#'
#' Ajoute une colonne logique par filtre et compte les placettes qui restent après chacun, dans
#' l'ordre : dans la zone (SER puis GRECO) ; vol LiDAR daté ; écart entre le vol et le relevé
#' d'au plus `ecart_max_ans` ; MNH présent sur tous les disques ; pas de coupe suspectée.
#'
#' **Coupe suspectée** (relevé sans hauteur d'arbre : critère sur le couvert) : la placette porte
#' au moins `g_min_coupe` m²/ha au relevé, mais moins de `couvert_min_coupe` de la surface du
#' disque centré dépasse 5 m dans le MNH. Une coupe (ou un centre très décalé) fait tomber le
#' couvert ; la croissance ne le fait pas. Les deux seuils sont **provisoires**, sans source.
#'
#' @param p data.frame des placettes : `ser`, `annee_releve`, `lidar_debut`, `g_total`,
#'   `couvert_5_centre` (couvert ≥ 5 m du seul disque centré), `mnh_ok`.
#' @param ser Code de la SER (« C20 »).
#' @param ecart_max_ans Écart maximal vol − relevé, en années. **Provisoire** (ADR 0010 : « fixé
#'   au pilote »).
#' @param g_min_coupe,couvert_min_coupe Critère de coupe. **Provisoires** : 10 m²/ha et 0,3.
#' @return Liste : `placettes` (avec les colonnes `f_*` et `garde_ser`, `garde_greco`) et
#'   `comptes` (data.frame : filtre, effectif en SER, effectif en GRECO).
#' @export
filtrer_placettes_psdrf <- function(p, ser, ecart_max_ans, g_min_coupe = 10, couvert_min_coupe = 0.3) {
  verifier_colonnes(p, c("ser", "annee_releve", "lidar_debut", "g_total", "couvert_5_centre", "mnh_ok"), "les placettes")
  greco <- substr(ser, 1, 1)
  p$ecart_ans <- as.integer(format(as.Date(p$lidar_debut), "%Y")) - p$annee_releve
  p$f_greco <- substr(p$ser, 1, 1) %in% greco
  p$f_ser <- p$ser %in% ser
  p$f_date <- !is.na(p$ecart_ans)
  p$f_ecart <- p$f_date & p$ecart_ans >= 0 & p$ecart_ans <= ecart_max_ans
  p$f_mnh <- p$mnh_ok %in% TRUE
  p$coupe_suspectee <- !is.na(p$couvert_5_centre) & p$g_total >= g_min_coupe & p$couvert_5_centre < couvert_min_coupe
  p$f_coupe <- !p$coupe_suspectee
  etapes <- c(zone = "f_greco", vol_date = "f_date", ecart = "f_ecart", mnh = "f_mnh", sans_coupe = "f_coupe")
  garde <- rep(TRUE, nrow(p))
  comptes <- data.frame(filtre = names(etapes), ser = NA_integer_, greco = NA_integer_)
  for (k in seq_along(etapes)) {
    garde <- garde & p[[etapes[[k]]]]
    comptes$ser[k] <- sum(garde & p$f_ser)
    comptes$greco[k] <- sum(garde)
  }
  p$garde_greco <- garde
  p$garde_ser <- garde & p$f_ser
  list(placettes = p, comptes = comptes)
}

#' Blocs spatiaux pour la validation croisée
#'
#' Range chaque groupe de placettes (un site, par exemple) dans la maille carrée de `cote_m` qui
#' contient son centroïde : toutes les placettes d'un groupe tombent dans le même bloc, de sorte
#' qu'aucun pli ne mêle des placettes voisines d'un même site (ADR 0006, arbitrage C11).
#'
#' @param x,y Coordonnées (m).
#' @param groupe Groupe de chaque placette (site) ; `NULL` : chaque placette seule.
#' @param cote_m Côté de la maille. **Provisoire** : 20 000 m.
#' @return Entiers : numéro de bloc (1, 2, ...).
#' @export
blocs_spatiaux <- function(x, y, groupe = NULL, cote_m = 20000) {
  if (is.null(groupe)) groupe <- seq_along(x)
  gx <- tapply(x, groupe, mean); gy <- tapply(y, groupe, mean)
  cle <- paste(floor(gx / cote_m), floor(gy / cote_m))
  b <- as.integer(factor(cle))
  names(b) <- names(gx)
  unname(b[as.character(groupe)])
}

#' Validation croisée spatiale par blocs d'une forêt aléatoire, avec modèle nul
#'
#' Pour chaque bloc, apprend une forêt aléatoire de régression (ranger) par cible sur les autres
#' blocs et prédit le bloc ; le **modèle nul** prédit la moyenne de la cible sur les autres blocs.
#'
#' @param donnees data.frame des placettes.
#' @param predicteurs,cibles Noms de colonnes.
#' @param blocs Bloc de chaque ligne ([blocs_spatiaux()]).
#' @param nombre_arbres,feuille_min,graine Paramètres des forêts. **Provisoires** : 300, 5, 0.
#' @return Liste : `predit`, `nul` (data.frame des prédictions hors bloc, une colonne par cible).
#' @export
validation_croisee_blocs <- function(donnees, predicteurs, cibles, blocs, nombre_arbres = 300,
                                     feuille_min = 5, graine = 0) {
  verifier_colonnes(donnees, c(predicteurs, cibles), "les placettes")
  if (length(blocs) != nrow(donnees)) arreter("un bloc par placette")
  X <- matrice_num(donnees, predicteurs)
  pred <- nul <- as.data.frame(matrix(NA_real_, nrow(donnees), length(cibles), dimnames = list(NULL, cibles)))
  for (b in sort(unique(blocs))) {
    test <- blocs == b
    for (c in cibles) {
      y <- as.numeric(donnees[[c]])
      app <- !test & !is.na(y)
      if (sum(app) < 2) next
      f <- ranger::ranger(x = as.data.frame(X[app, , drop = FALSE]), y = y[app], num.trees = nombre_arbres,
                          min.bucket = feuille_min, seed = graine_ranger(graine), num.threads = 1)
      pred[test, c] <- stats::predict(f, data = as.data.frame(X[test, , drop = FALSE]), num.threads = 1)$predictions
      nul[test, c] <- mean(y[app])
    }
  }
  list(predit = pred, nul = nul)
}

#' Erreurs d'une prédiction continue : RMSE, biais, R²
#'
#' @param observe,predit Vecteurs ; les paires avec un `NA` sont écartées.
#' @return Vecteur nommé : `n`, `rmse`, `biais` (moyenne de prédit − observé), `r2` (1 − SCE /
#'   SCT, par rapport à la moyenne des observés : négatif si pire que la moyenne).
#' @export
erreurs_continues <- function(observe, predit) {
  ok <- !is.na(observe) & !is.na(predit)
  o <- observe[ok]; p <- predit[ok]
  if (length(o) == 0) return(c(n = 0, rmse = NA_real_, biais = NA_real_, r2 = NA_real_))
  sct <- sum((o - mean(o))^2)
  c(n = length(o), rmse = sqrt(mean((p - o)^2)), biais = mean(p - o),
    r2 = if (sct > 0) 1 - sum((p - o)^2) / sct else NA_real_)
}
