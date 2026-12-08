# Mission 208 (018, partie 2) : les dalles LiDAR HD de l'emprise de Léoncel (plan
# docs/plans/018-partie2-plan.md) : vérifie qu'elles sont publiées (WFS IGN) et, avec
# `--telecharger`, les télécharge dans le cache (hors dépôt), avec un contrôle de place
# (arrêt sous 40 Go libres) avant chaque lot de 7 dalles.
# Usage : Rscript inst/scripts/leoncel_dalles.R [--telecharger] [cache]
# Le cache par défaut est ~/.cache/R/typopeuplement/leoncel.
args <- commandArgs(trailingOnly = TRUE)
telecharger <- "--telecharger" %in% args
reste <- setdiff(args, "--telecharger")
cache <- if (length(reste)) reste[1] else path.expand("~/.cache/R/typopeuplement/leoncel")
suppressMessages({pkgload::load_all(".", quiet = TRUE); library(sf)})
plan <- strsplit(paste(
  "0873-6424 0874-6424 0875-6424 0876-6424 0872-6425 0873-6425 0874-6425 0875-6425 0876-6425 0877-6425",
  "0872-6426 0873-6426 0874-6426 0875-6426 0876-6426 0877-6426 0872-6427 0873-6427 0874-6427 0875-6427",
  "0876-6427 0877-6427 0878-6427 0872-6428 0873-6428 0874-6428 0875-6428 0876-6428 0877-6428 0878-6428",
  "0872-6429 0873-6429 0874-6429 0875-6429 0876-6429 0877-6429 0878-6429 0873-6430 0874-6430 0873-6431",
  "0874-6431 0873-6432"), " ")[[1]]
emprise <- sf::st_read("inst/extdata/config/leoncel-aoi-plan.gpkg", "emprise", quiet = TRUE)
d <- dalles_lidar_hd(emprise)
d$k <- sub(".*LHD_FXX_([0-9]{4})_([0-9]{4}).*", "\\1-\\2", d$url_npl)
cat("plan :", length(plan), "dalles ; WFS sur l'emprise :", nrow(d), "\n")
cat("du plan, absentes du WFS :", setdiff(plan, d$k), "\n")
cat("du WFS, hors plan (touchent l'emprise sans forêt) :", length(setdiff(d$k, plan)), "\n")
d <- d[d$k %in% plan, ]
saveRDS(d, file.path(cache, "dalles_plan.rds"))
if (telecharger) {
  libre_go <- function() as.numeric(system(paste("df --output=avail -BG", shQuote(cache), "| tail -1 | tr -dc 0-9"), intern = TRUE))
  lots <- split(seq_len(nrow(d)), ceiling(seq_len(nrow(d)) / 7))
  for (l in lots) {
    if (libre_go() < 40) stop("moins de 40 Go libres : arret (", libre_go(), " Go)")
    cat("lot", min(l), "-", max(l), ", libre :", libre_go(), "Go\n")
    for (champ in c("url_npl", "url_mnt")) {
      telecharger_mnh_lidar_hd(d[l, ], file.path(cache, sub("url_", "", champ)), champ = champ)
    }
  }
}
cat("fin\n")
