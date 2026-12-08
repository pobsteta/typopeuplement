# Mission 208 (018, partie 2) : cartes SRGS et GSM de l'emprise de Léoncel (plan
# docs/plans/018-partie2-plan.md). Prototype non validé.
# Prérequis : inst/scripts/leoncel_dalles.R --telecharger (dalles COPC et MNT dans le cache) et les
# rasters ONF du Vercors drômois (CRAIG, 8 GeoTIFF de 1,4 Mo) dans <cache>/onf.
# Usage : Rscript inst/scripts/leoncel_carte.R [cache] [sortie]
# Paramètres de segmentation de la mission 013 repris tels quels (fenêtre 3 m, hauteur min 2 m ;
# valeur provisoire). Grille = celle des rasters ONF, 26,6 m (ADR 0005).
args <- commandArgs(trailingOnly = TRUE)
cache <- if (length(args) >= 1) args[1] else path.expand("~/.cache/R/typopeuplement/leoncel")
sortie <- if (length(args) >= 2) args[2] else file.path(cache, "sortie")
suppressMessages({pkgload::load_all(".", quiet = TRUE); library(sf)})
t0 <- proc.time()[["elapsed"]]
dalles <- readRDS(file.path(cache, "dalles_plan.rds"))
emprise <- sf::st_read("inst/extdata/config/leoncel-aoi-plan.gpkg", "emprise", quiet = TRUE)
npl <- file.path(cache, "npl", sub("\\?.*$", "", basename(dalles$url_npl)))
stopifnot(all(file.exists(npl)))
v <- lire_parametres_lidar(file.path(cache, "onf"), aoi = emprise)
cat("pixels ONF dans l'emprise :", nrow(v), "\n")
mnt <- mnt_lidar_hd(dalles, file.path(cache, "mnt"))
rel <- calculer_relief(mnt, attr(v, "gabarit"))
mil <- milieu_pixels(rel, v)
# Segmentation des houppiers une seule fois (partagée par les deux clés), tranches par clé.
fseg <- file.path(cache, "segmentation.rds")
if (file.exists(fseg)) seg <- readRDS(fseg) else {
  seg <- segmenter_houppiers(npl, file.path(cache, "houppiers"), fenetre_m = 3, hauteur_min_m = 2,
                             ncores = lasR::concurrent_points(4))
  saveRDS(seg, fseg)
}
cat("segmentation (s) :", round(seg$secondes), "\n")
res <- typer_srgs_gsm(v, "H10", milieu = mil, strates = list(tranches = npl, houppiers = seg),
                      sortie = sortie, aoi = emprise)
saveRDS(list(srgs = res$srgs$carte, gsm = res$gsm$carte), file.path(cache, "cartes.rds"))
cat("durée totale (s) :", round(proc.time()[["elapsed"]] - t0), "\n")
