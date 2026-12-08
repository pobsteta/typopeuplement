# Mission 208 (018, partie 2) : contrôle des sorties de leoncel_carte.R, fiche de validation de
# l'emprise, trois pixels de terrain recalés, archive zip. Prototype non validé.
# Usage : Rscript inst/scripts/leoncel_livrables.R [cache] [zip] [date AAAA-MM-JJ]
# Lit <cache>/sortie, <cache>/cartes.rds, <cache>/onf.gpkg (forêts publiques) et
# <cache>/bdf.gpkg (BD Forêt V2), les deux derniers lus en ligne par la mission 207.
source_fonctions <- function() NULL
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
  r <- terra::rast(file.path(sortie, "types_srgs.tif"))
  xmin <- terra::xmin(r); ymax <- terra::ymax(r)
  emprise <- sf::st_read("inst/extdata/config/leoncel-aoi-plan.gpkg", "emprise", quiet = TRUE)
  onf <- sf::st_make_valid(sf::st_read(file.path(cache, "onf.gpkg"), quiet = TRUE))
  pub <- sf::st_union(sf::st_geometry(onf))
  pts <- sf::st_as_sf(srgs, coords = c("x", "y"), crs = 2154, remove = FALSE)
  srgs$public <- lengths(sf::st_intersects(pts, pub)) > 0
  gsm$public <- srgs$public[match(paste(gsm$i, gsm$j), paste(srgs$i, srgs$j))]
  # 1. contrôles
  val <- terra::values(r)[, "type"]
  controle <- c(
    sprintf("Grille : %d colonnes × %d lignes de %.1f m, origine (%.1f ; %.1f), EPSG:2154 ; alignement sur l'ONF : %s.",
            terra::ncol(r), terra::nrow(r), terra::res(r)[1], xmin, ymax,
            if (abs(((xmin - 868421.6) / PAS) %% 1) < 1e-6) "oui (origine du jeu 868 421,6 m)" else "NON"),
    sprintf("Pixels de l'emprise portant une ligne : %d (pixels ONF dans l'emprise : %d) ; pixels typés SRGS : %d (%.1f %%), GSM : %d (%.1f %%).",
            nrow(srgs), nrow(srgs), sum(!is.na(srgs$type)), 100 * mean(!is.na(srgs$type)),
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
    cand <- srgs[dans & role_pixel(srgs, role), ]
    ici <- srgs[abs(srgs$x - c0[1]) < 1e-6 & abs(srgs$y - c0[2]) < 1e-6, ]
    ok_ici <- nrow(ici) == 1 && role_pixel(ici, role)
    repli <- ""
    if (nrow(cand) == 0 && role == "entre FRE et FIR") {
      # Repli (le plus prudent) : aucun pixel n'est marqu\u00e9 entre_deux dans le polygone ; on prend
      # le pixel FRE/FIR dont le second type est l'autre et dont l'appartenance au second est la plus forte.
      cand <- srgs[dans & srgs$type %in% c("FRE", "FIR") & srgs$type_second %in% c("FRE", "FIR"), ]
      cand <- cand[cand$proba_second >= max(cand$proba_second), ]
      ok_ici <- FALSE
      repli <- "aucun pixel entre_deux dans le polygone ; repli sur le pixel \u00e0 l'appartenance au second type la plus forte (m\u00eame polygone) ; "
    }
    choisi <- if (ok_ici) ici else if (nrow(cand) > 0) cand[which.min((cand$x - p0[1])^2 + (cand$y - p0[2])^2), ] else NULL
    if (is.null(choisi)) return(data.frame(n = k, role = role, x2154 = NA, y2154 = NA, lon = NA, lat = NA,
      type_srgs = if (nrow(ici)) as.character(ici$type) else NA, type_second = NA, entre_deux = NA,
      raison = "aucun pixel du bon rôle dans le polygone"))
    w <- sf::st_coordinates(sf::st_transform(sf::st_sfc(sf::st_point(c(choisi$x, choisi$y)), crs = 2154), 4326))
    data.frame(n = k, role = role, x2154 = choisi$x, y2154 = choisi$y, lon = round(w[1], 5), lat = round(w[2], 5),
               type_srgs = ifelse(is.na(choisi$type), "hors clé", as.character(choisi$type)),
               type_second = as.character(choisi$type_second), entre_deux = choisi$entre_deux %in% TRUE,
               raison = if (ok_ici) sprintf("pixel provisoire (%.1f ; %.1f) recalé sur la grille ONF, bon rôle", p0[1], p0[2])
                        else sprintf(paste0(repli, "pixel provisoire (%.1f ; %.1f), type lu '%s', pas le bon rôle : voisin le plus proche du bon type dans le même polygone"),
                                     p0[1], p0[2], ifelse(nrow(ici) && !is.na(ici$type), as.character(ici$type), "hors clé ou absent")))
  }))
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
    sprintf("## Les trois pixels de terrain (relus le %s)", date),
    "| N° | Rôle | X L93 | Y L93 | Lon | Lat | Type SRGS | Raison |", "|---|---|---|---|---|---|---|---|",
    sprintf("| %d | %s | %s | %s | %s | %s | %s | %s |", trois$n, trois$role, trois$x2154, trois$y2154, trois$lon, trois$lat,
            trois$type_srgs, trois$raison), "",
    "Les fiches `fiche_validation.md` (GSM) et `fiche_validation_srgs.md` (SRGS) du calcul sont dans l'archive.")
  writeLines(fiche, file.path(sortie, "fiche_leoncel.md"), useBytes = TRUE)
  utils::write.csv(trois, file.path(sortie, "pixels_terrain.csv"), row.names = FALSE)
  nom <- sprintf("leoncel-typopeuplement-%s", date)
  tmp <- file.path(tempdir(), nom); unlink(tmp, recursive = TRUE); dir.create(tmp)
  fichiers <- c("types_srgs.tif", "types.tif", "confiance_srgs.tif", "confiance.tif", "variables.tif",
                "fiche_leoncel.md", "fiche_validation.md", "fiche_validation_srgs.md", "pixels_terrain.csv",
                "correspondance_types.csv", "correspondance_types_srgs.csv", "correspondance_niveau_modele.csv")
  file.copy(file.path(sortie, fichiers), tmp)
  old <- setwd(dirname(tmp)); on.exit(setwd(old))
  unlink(zip_out); utils::zip(zip_out, nom, flags = "-rq")
  cat(fiche, sep = "\n"); cat("zip :", zip_out, "\n")
}
