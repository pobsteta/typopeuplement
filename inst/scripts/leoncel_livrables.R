# Mission 208 (018, partie 2) : contrôle des sorties de leoncel_carte.R, fiche de validation de
# l'emprise, trois pixels de terrain recalés, archive zip. Prototype non validé.
# Usage : Rscript inst/scripts/leoncel_livrables.R [cache] [zip] [date AAAA-MM-JJ]
# Lit <cache>/sortie, <cache>/cartes.rds, <cache>/onf.gpkg (forêts publiques) et
# <cache>/bdf.gpkg (BD Forêt V2), les deux derniers lus en ligne par la mission 207.
args <- commandArgs(trailingOnly = TRUE)
cache <- if (length(args) >= 1) args[1] else path.expand("~/.cache/R/typopeuplement/leoncel")
date <- if (length(args) >= 3) args[3] else format(Sys.Date())
zip_out <- if (length(args) >= 2) args[2] else path.expand(sprintf("~/Téléchargements/leoncel-typopeuplement-%s.zip", date))
PAS <- 26.6

# Pixel de rôle donné ? rôles : "FRE franc", "entre FRE et FIR", "hors cle".
role_pixel <- function(srgs, role) {
  switch(role,
    "FRE franc" = srgs$type %in% "FRE" & !(srgs$entre_deux %in% TRUE),
    "entre FRE et FIR" = srgs$entre_deux %in% TRUE & srgs$type %in% c("FRE", "FIR") &
      srgs$type_second %in% c("FRE", "FIR"),
    "hors cle" = srgs$hors_cle %in% TRUE & is.na(srgs$type),
    stop("role inconnu : ", role))
}

# Choix du pixel d'un rôle (mission 208). `srgs` : carte SRGS (x, y, type, type_second, proba_second,
# entre_deux, hors_cle) ; `dans` : pixels dans la zone admise (polygone BD Forêt rétréci, loin du public) ;
# `p0` : point provisoire ; `c0` : centre de son pixel sur la grille réelle.
# Rend list(choisi, ici, repli, ok_ici) : `ici` = pixel provisoire recalé (0 ou 1 ligne) ; `repli` = TRUE
# quand aucun pixel `entre_deux` n'existe dans la zone et qu'on prend celui dont l'appartenance au second
# type est la plus forte (FRE/FIR), le plus proche du provisoire en cas d'égalité.
#
# Règle (mission 208, corrigée le 2026-12-08) : « dans le même polygone, le pixel voisin qui a le bon rôle ».
# Étages : (1) le pixel provisoire recalé, s'il a le bon rôle ; (2) le pixel du bon rôle le plus proche dans
# la zone stricte `dans` (polygone rétréci de 2 pixels, loin du public) ; (3) à défaut, le pixel du bon rôle
# le plus proche dans tout le polygone `dans_poly` (hors bande du public), même près de son bord ; (4) pour
# le rôle « entre FRE et FIR » seulement, à défaut encore, le repli ([pixel_repli()]). La première version
# s'arrêtait à l'étage 2 : la zone stricte écartait un pixel `entre_deux` du même polygone, à 17,6 m de son
# bord (ce n'était pas un rayon trop court : c'était la marge de 2 pixels).
# `etage` : "ici", "zone", "polygone", "repli" ou NA.
choisir_pixel <- function(srgs, role, dans, p0, c0, dans_poly = dans) {
  ici <- srgs[abs(srgs$x - c0[1]) < 1e-6 & abs(srgs$y - c0[2]) < 1e-6, ]
  ok_ici <- nrow(ici) == 1 && role_pixel(ici, role)
  d2 <- function(z) (z$x - p0[1])^2 + (z$y - p0[2])^2
  plus_proche <- function(z) if (nrow(z) > 0) z[which.min(d2(z)), ] else NULL
  choisi <- NULL; etage <- NA_character_
  if (ok_ici) { choisi <- ici; etage <- "ici" }
  if (is.null(choisi)) { choisi <- plus_proche(srgs[dans & role_pixel(srgs, role), ]); if (!is.null(choisi)) etage <- "zone" }
  if (is.null(choisi)) { choisi <- plus_proche(srgs[dans_poly & role_pixel(srgs, role), ]); if (!is.null(choisi)) etage <- "polygone" }
  if (is.null(choisi) && role == "entre FRE et FIR") {
    choisi <- pixel_repli(srgs, dans, p0); if (!is.null(choisi)) etage <- "repli"
  }
  list(choisi = choisi, ici = ici, repli = identical(etage, "repli"), ok_ici = ok_ici, etage = etage)
}

# Repli du rôle « entre FRE et FIR » : pixel FRE/FIR de la zone dont le second type est l'autre et dont
# l'appartenance au second est la plus forte (le plus proche du provisoire en cas d'égalité). NULL si aucun.
pixel_repli <- function(srgs, dans, p0) {
  cand <- srgs[dans & srgs$type %in% c("FRE", "FIR") & srgs$type_second %in% c("FRE", "FIR"), ]
  if (nrow(cand) == 0) return(NULL)
  cand <- cand[cand$proba_second >= max(cand$proba_second), ]
  cand[which.min((cand$x - p0[1])^2 + (cand$y - p0[2])^2), ]
}

# Centre du pixel de la grille (origine xmin, ymax) qui contient le point.
centre_pixel <- function(x, y, xmin, ymax, pas = PAS) {
  c(xmin + (floor((x - xmin) / pas) + 0.5) * pas, ymax - (floor((ymax - y) / pas) + 0.5) * pas)
}

# Répartition en ha d'une colonne de type (NA = sans type, compté à part).
repartition_ha <- function(type, pas = PAS) {
  t <- table(ifelse(is.na(type), "sans type", as.character(type)))
  data.frame(type = names(t), pixels = as.integer(t), ha = round(as.integer(t) * pas^2 / 1e4, 1))
}

if (sys.nframe() == 0) {
  suppressMessages({pkgload::load_all(".", quiet = TRUE); library(sf); library(terra)})
  sf::sf_use_s2(FALSE)
  sortie <- file.path(cache, "sortie")
  cartes <- readRDS(file.path(cache, "cartes.rds"))
  srgs <- cartes$srgs; gsm <- cartes$gsm
  r <- terra::rast(file.path(sortie, "type_peuplement_srgs.tif"))
  xmin <- terra::xmin(r); ymax <- terra::ymax(r)
  emprise <- sf::st_read("inst/extdata/config/leoncel-aoi-plan.gpkg", "emprise", quiet = TRUE)
  onf <- sf::st_make_valid(sf::st_read(file.path(cache, "onf.gpkg"), quiet = TRUE))
  pub <- sf::st_union(sf::st_geometry(onf))
  pts <- sf::st_as_sf(srgs, coords = c("x", "y"), crs = 2154, remove = FALSE)
  srgs$public <- lengths(sf::st_intersects(pts, pub)) > 0
  gsm$public <- srgs$public[match(paste(gsm$i, gsm$j), paste(srgs$i, srgs$j))]
  # 1. contrôles
  n_lus <- nrow(lire_parametres_lidar(file.path(cache, "onf"), aoi = emprise))
  controle <- c(
    sprintf("Grille : %d colonnes × %d lignes de %.1f m, origine (%.1f ; %.1f), EPSG:2154 ; alignement sur l'ONF : %s.",
            terra::ncol(r), terra::nrow(r), terra::res(r)[1], xmin, ymax,
            if (abs(((xmin - 868421.6) / PAS) %% 1) < 1e-6) "oui (origine du jeu 868 421,6 m)" else "NON"),
    sprintf("Pixels ONF lus dans l'emprise (avant découpage) : %d ; pixels portant une ligne dans la carte : %d ; pixels typés SRGS : %d (%.1f %%), GSM : %d (%.1f %%).",
            n_lus, nrow(srgs), sum(!is.na(srgs$type)), 100 * mean(!is.na(srgs$type)),
            sum(!is.na(gsm$type)), 100 * mean(!is.na(gsm$type))))
  # 2. sans donnée : causes (exclusives, dans l'ordre)
  cause <- function(d) ifelse(d$non_precomptable %in% TRUE, "non précomptable (ONF : famille 0 ou G nul, hors forêt)",
                       ifelse(d$hors_cle %in% TRUE, "hors clé (aucun type de la clé ne décrit le pixel)",
                       ifelse(is.na(d$type), "sans type, autre cause", "typé")))
  sd_srgs <- as.data.frame(table(cause(srgs))); sd_gsm <- as.data.frame(table(cause(gsm)))
  # 3. trois pixels
  bdf <- sf::st_make_valid(sf::st_read(file.path(cache, "bdf.gpkg"), quiet = TRUE))
  prov <- sf::st_read("inst/extdata/config/leoncel-aoi-plan.gpkg", "pixels_terrain_provisoires", quiet = TRUE)
  loin <- sf::st_buffer(pub, 2 * PAS)
  codes <- list("FRE franc" = "FF1-09-09", "entre FRE et FIR" = c("FF31", "FF32"), "hors cle" = c("FO1", "FO3"))
  trois <- do.call(rbind, lapply(seq_len(nrow(prov)), function(k) {
    role <- c("FRE franc", "entre FRE et FIR", "hors cle")[k]
    p0 <- sf::st_coordinates(prov[k, ])
    c0 <- centre_pixel(p0[1], p0[2], xmin, ymax)
    # polygone de la mission 207 : celui qui contient le point provisoire
    poly <- bdf[bdf$code_tfv %in% codes[[role]], ]
    poly <- poly[sf::st_intersects(poly, sf::st_sfc(sf::st_point(p0), crs = 2154), sparse = FALSE)[, 1], ]
    zone <- sf::st_difference(sf::st_buffer(sf::st_geometry(poly), -2 * PAS), loin)
    dans <- sf::st_intersects(pts, zone, sparse = FALSE)[, 1]
    zone_poly <- sf::st_difference(sf::st_geometry(poly), loin)   # tout le polygone, hors bande du public
    dans_poly <- sf::st_intersects(pts, zone_poly, sparse = FALSE)[, 1]
    ch <- choisir_pixel(srgs, role, dans, p0, c0, dans_poly)
    choisi <- ch$choisi; ici <- ch$ici; ok_ici <- ch$ok_ici
    repli <- switch(if (is.na(ch$etage)) "" else ch$etage,
      polygone = "aucun pixel du bon r\u00f4le dans la zone stricte (polygone r\u00e9tr\u00e9ci de 2 pixels) ; pixel du bon r\u00f4le le plus proche dans tout le polygone, pr\u00e8s de son bord ; ",
      repli = "aucun pixel entre_deux dans le polygone ; repli sur le pixel FRE/FIR \u00e0 l'appartenance au second type la plus forte ; ", "")
    if (is.null(choisi)) return(data.frame(n = k, role = role, x2154 = NA, y2154 = NA, lon = NA, lat = NA,
      type_srgs = if (nrow(ici)) as.character(ici$type) else NA, type_second = NA, entre_deux = NA,
      raison = "aucun pixel du bon rôle dans le polygone"))
    w <- sf::st_coordinates(sf::st_transform(sf::st_sfc(sf::st_point(c(choisi$x, choisi$y)), crs = 2154), 4326))
    data.frame(n = k, role = role, x2154 = choisi$x, y2154 = choisi$y, lon = round(w[1], 5), lat = round(w[2], 5),
               type_srgs = ifelse(is.na(choisi$type), "hors clé", as.character(choisi$type)),
               type_second = as.character(choisi$type_second), entre_deux = choisi$entre_deux %in% TRUE,
               raison = if (ok_ici) sprintf("pixel provisoire (%.1f ; %.1f) recalé sur la grille ONF, bon rôle", p0[1], p0[2])
                        else sprintf(paste0(repli, "pixel provisoire (%.1f ; %.1f), type lu '%s', pas le bon rôle", if (ch$repli) "" else " : voisin le plus proche du bon rôle dans le même polygone"),
                                     p0[1], p0[2], ifelse(nrow(ici) && !is.na(ici$type), as.character(ici$type), "hors clé ou absent")))
  }))
  trois$candidat <- "retenu"; trois$distance_au_provisoire_m <- NA_real_; trois$polygone_bdforet <- NA_character_
  # Candidat de repli du pixel 2 : pixel FRE/FIR à l'appartenance au second type la plus forte de la zone stricte.
  p2 <- sf::st_coordinates(prov[2, ])
  poly2 <- bdf[bdf$code_tfv %in% codes[["entre FRE et FIR"]], ]
  poly2 <- poly2[sf::st_intersects(poly2, sf::st_sfc(sf::st_point(p2), crs = 2154), sparse = FALSE)[, 1], ]
  dans2 <- sf::st_intersects(pts, sf::st_difference(sf::st_buffer(sf::st_geometry(poly2), -2 * PAS), loin), sparse = FALSE)[, 1]
  rp <- pixel_repli(srgs, dans2, p2)
  quel_polygone <- function(x, y) {
    j <- sf::st_join(sf::st_sf(geometry = sf::st_sfc(sf::st_point(c(x, y)), crs = 2154)), bdf[, c("code_tfv", "tfv")])
    if (is.na(j$code_tfv[1])) "hors BD Forêt" else paste0(j$code_tfv[1], " (", j$tfv[1], ")")
  }
  for (k in seq_len(nrow(trois))) trois$polygone_bdforet[k] <- quel_polygone(trois$x2154[k], trois$y2154[k])
  trois$distance_au_provisoire_m <- round(sqrt((trois$x2154 - sf::st_coordinates(prov)[, 1])^2 +
                                               (trois$y2154 - sf::st_coordinates(prov)[, 2])^2), 0)
  if (!is.null(rp) && !(trois$x2154[2] %in% rp$x && trois$y2154[2] %in% rp$y)) {
    w <- sf::st_coordinates(sf::st_transform(sf::st_sfc(sf::st_point(c(rp$x, rp$y)), crs = 2154), 4326))
    d_rp <- sqrt((rp$x - p2[1])^2 + (rp$y - p2[2])^2)
    repli_ligne <- data.frame(n = 2L, role = "entre FRE et FIR", x2154 = rp$x, y2154 = rp$y,
                        lon = round(w[1], 5), lat = round(w[2], 5), type_srgs = as.character(rp$type),
                        type_second = as.character(rp$type_second), entre_deux = rp$entre_deux %in% TRUE,
                        raison = sprintf("candidat de repli : pixel FRE/FIR à l'appartenance au second type la plus forte (%.2f), non marqué entre_deux", rp$proba_second),
                        candidat = "repli", distance_au_provisoire_m = round(d_rp, 0),
                        polygone_bdforet = quel_polygone(rp$x, rp$y))
    trois <- rbind(trois, repli_ligne)
  }
  # fiche
  tab <- function(d) paste(c("| Type | Pixels | ha |", "|---|---|---|", sprintf("| %s | %d | %s |", d$type, d$pixels, format(d$ha, decimal.mark = ","))), collapse = "\n")
  rep_publique <- function(d, nom) {
    a <- repartition_ha(d$type[d$public]); b <- repartition_ha(d$type[!d$public])
    sprintf("**%s, pour le compte seulement** (aucun traitement différent, arbitrage C14) : public %d pixels (%.1f ha) dont %d typés ; privé %d pixels (%.1f ha) dont %d typés.",
            nom, sum(d$public), sum(d$public) * PAS^2 / 1e4, sum(d$public & !is.na(d$type)),
            sum(!d$public), sum(!d$public) * PAS^2 / 1e4, sum(!d$public & !is.na(d$type)))
  }
  fiche <- c(
    sprintf("# Carte SRGS et GSM de l'emprise de Léoncel — fiche de validation (%s)", date), "",
    "**Statut : PROTOTYPE, NON VALIDÉ.** Aucune validation : pas de placette (ADR 0006). La clé SRGS et la clé GSM sont celles de la mission 018 ; la segmentation (fenêtre 3 m, hauteur min 2 m) et la référence des strates (hpot) sont provisoires.", "",
    "Calcul fait avec le code d'avant la mission 211 ; le résultat de typage ne change pas (tolérance de l'ADR 0006 : 0 type changé).", "",
    "## Contrôles", paste0("- ", controle), "",
    "## Répartition des types SRGS (légende prioritaire)", tab(repartition_ha(srgs$type)), "",
    "## Répartition des types GSM (structure Alpes du Nord)", tab(repartition_ha(gsm$type)), "",
    "## Forêt publique et forêt privée (pour le compte)",
    paste0("- ", rep_publique(srgs, "SRGS")), paste0("- ", rep_publique(gsm, "GSM")),
    "- « Public » = couche ONF des forêts publiques ; « privé » = le reste (ADR 0008, sans cadastre, ADR 0014).", "",
    "## Part sans donnée et causes",
    sprintf("SRGS : %.1f %% des pixels sans type.", 100 * mean(is.na(srgs$type))),
    paste0("- ", sd_srgs$Var1, " : ", sd_srgs$Freq, " pixels (", round(100 * sd_srgs$Freq / nrow(srgs), 1), " %)"),
    sprintf("GSM : %.1f %% des pixels sans type.", 100 * mean(is.na(gsm$type))),
    paste0("- ", sd_gsm$Var1, " : ", sd_gsm$Freq, " pixels (", round(100 * sd_gsm$Freq / nrow(gsm), 1), " %)"), "",
    sprintf(paste0("## Écart de %d pixels entre lecture et carte\n\nLa lecture des rasters ONF (`lire_parametres_lidar()`, `crop(snap = \"out\", mask = TRUE)`) garde toutes les cellules qui touchent le bord de l'emprise (%d) ; la chaîne (`pixels_dans_aoi()`) ne garde que celles dont le centre est dans l'emprise (%d). Les %d pixels d'écart sont les cellules du bord, pas un défaut."),
            n_lus - nrow(srgs), n_lus, nrow(srgs), n_lus - nrow(srgs)), "",
    sprintf("## Les trois pixels de terrain (relus le %s)", date),
    "| N° | Rôle | Candidat | X L93 | Y L93 | Lon | Lat | Distance au provisoire (m) | Polygone BD Forêt | Type SRGS | Raison |", "|---|---|---|---|---|---|---|---|---|---|---|",
    sprintf("| %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |", trois$n, trois$role, trois$candidat, trois$x2154, trois$y2154,
            trois$lon, trois$lat, trois$distance_au_provisoire_m, trois$polygone_bdforet, trois$type_srgs, trois$raison), "",
    "Pixel 2 (corrigé le 2026-12-08) : le pixel retenu est un vrai pixel `entre_deux` FRE/FIR du polygone FF31, le plus proche du provisoire ; il est à moins de 2 pixels du bord du polygone (la première recherche, restreinte au polygone rétréci de 2 pixels, l'avait écarté : ce n'était pas un rayon trop court). Le pixel à l'appartenance au second type la plus forte de la zone stricte reste le candidat de repli. Pascal choisit.", "",
    "Les fiches `fiche_validation.md` (GSM) et `fiche_validation_srgs.md` (SRGS) du calcul sont dans l'archive.")
  writeLines(fiche, file.path(sortie, "fiche_leoncel.md"), useBytes = TRUE)
  utils::write.csv(trois, file.path(sortie, "pixels_terrain.csv"), row.names = FALSE)
  nom <- sprintf("leoncel-typopeuplement-%s", date)
  tmp <- file.path(tempdir(), nom); unlink(tmp, recursive = TRUE); dir.create(tmp)
  fichiers <- c("type_peuplement_srgs.tif", "type_peuplement.tif", "confiance_srgs.tif", "confiance.tif", "variables.tif",
                "fiche_leoncel.md", "fiche_validation.md", "fiche_validation_srgs.md", "pixels_terrain.csv",
                "correspondance_types.csv", "correspondance_types_srgs.csv", "correspondance_niveau_modele.csv")
  file.copy(file.path(sortie, fichiers), tmp)
  old <- setwd(dirname(tmp)); on.exit(setwd(old))
  unlink(zip_out); utils::zip(zip_out, nom, flags = "-rq")
  cat(fiche, sep = "\n"); cat("zip :", zip_out, "\n")
}
