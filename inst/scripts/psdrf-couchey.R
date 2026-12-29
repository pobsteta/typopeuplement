# ÉTUDE, PAS UN LIVRABLE. Décision de Pascal du 2026-11-30 : « pas de carte, garder l'outil ». La
# carte des parts PB/BM/GB qu'il produit fait moins bien que la couche indicative de la mission 019
# (ADR 0019), qui reste la référence ; ses sorties restent hors du dépôt. Le script est gardé pour
# réapprendre le modèle sur les placettes Groma au protocole de l'ADR 0010.
#
# Mission 020 (ADR 0020, provisoire, hors protocole ADR 0010) : modèle de surface terrière par
# classe de diamètre et par groupe d'essences appris sur les placettes PSDRF de la GRECO C, avec
# les métriques du MNH LiDAR HD ; validation croisée spatiale par blocs ; carte de Couchey.
#
# Usage : Rscript inst/scripts/psdrf-couchey.R <dossier_psdrf> <dossier_travail> <dossier_carte_019> <sortie>
#   <dossier_psdrf>     fichiers extraits de PSDRF_C1_2023 (Zenodo doi:10.5281/zenodo.11064978, CC BY 4.0)
#   <dossier_travail>   contient psdrf_C.csv (placettes de la GRECO C et leur SER, jointure GeoData INRAE),
#                       psdrf_C_dates.csv (dates de vol de la dalle LiDAR HD), et reçoit les MNH (sous-dossier mnh/)
#   <dossier_carte_019> livrables de la carte de Couchey de la mission 019 (type_peuplement.tif, classe_diametre.tif)
#   <sortie>            dossier de la carte provisoire
# Il faut le réseau (data.geopf.fr, service WMS-Raster du MNH LiDAR HD).
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 4)
dossier_psdrf <- args[1]; travail <- args[2]; carte019 <- args[3]; sortie <- args[4]
if (requireNamespace("pkgload", quietly = TRUE) && file.exists("DESCRIPTION")) {
  pkgload::load_all(".", quiet = TRUE)
} else library(typopeuplement)
dir.create(sortie, recursive = TRUE, showWarnings = FALSE)
t0 <- Sys.time()
options(timeout = 300)
journal <- file(file.path(sortie, "journal_calcul.txt"), "w")
dire <- function(...) { m <- sprintf(...); cat(m, "\n"); writeLines(m, journal); flush(journal) }

conf <- jsonlite::fromJSON(system.file("extdata", "config", "generique-ifn.json", package = "typopeuplement"),
                           simplifyVector = TRUE, simplifyDataFrame = FALSE, simplifyMatrix = FALSE)
mp <- conf$national$modele_placettes
bornes <- conf$national$diametre_indicatif$bornes_cm
URL_WMS <- "https://data.geopf.fr/wms-r?SERVICE=WMS&VERSION=1.3.0&REQUEST=GetMap&LAYERS=IGNF_LIDAR-HD_MNH_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93&STYLES=&CRS=EPSG:2154&BBOX=%.1f,%.1f,%.1f,%.1f&WIDTH=%d&HEIGHT=%d&FORMAT=image/geotiff"
telecharger <- function(url, f) {
  if (file.exists(f) && file.size(f) > 0) return(invisible(TRUE))
  for (k in 1:3) {
    tmp <- paste0(f, ".part")
    ok <- tryCatch(utils::download.file(url, tmp, mode = "wb", quiet = TRUE), error = function(e) 1L,
                   warning = function(w) 1L)
    if (identical(ok, 0L)) return(invisible(file.rename(tmp, f)))
    unlink(tmp)
    Sys.sleep(2)
  }
  stop("téléchargement refusé : ", url)
}

# 1. Arbres, poids, surface terrière par classe ----------------------------------------------
ps <- lire_psdrf(dossier_psdrf)
v <- verifier_poids_psdrf(ps$arbres, rayon_cercle_m = mp$plan$rayon_cercle_m, seuil_cercle_cm = mp$plan$seuil_cercle_cm)
dire("Poids par tige conformes au jeu lu (notice, sauf R = max(10, D/2) sous 30 cm sur les sites à 2 %%) : %d sur %d (%.2f %%) ; angles relus (placettes) : %s",
     attr(v, "n_conformes"), attr(v, "n_tiges"), 100 * attr(v, "n_conformes") / attr(v, "n_tiges"),
     paste(sprintf("%s %% : %d", names(attr(v, "angles")), as.integer(attr(v, "angles"))), collapse = " ; "))
pl <- utils::read.csv(file.path(travail, "psdrf_C.csv"), stringsAsFactors = FALSE)
pl$NumPlot <- as.character(pl$NumPlot)
dt <- utils::read.csv(file.path(travail, "psdrf_C_dates.csv"), stringsAsFactors = FALSE)
dt$NumPlot <- as.character(dt$NumPlot)
pl <- merge(pl, dt[, c("NumSite", "NumPlot", "annee_releve", "lidar_debut", "lidar_fin")], by = c("NumSite", "NumPlot"))
pl$ser <- pl$codeser
arbres_c <- ps$arbres[paste(ps$arbres$NumSite, ps$arbres$NumPlot) %in% paste(pl$NumSite, pl$NumPlot), ]
vc <- verifier_poids_psdrf(arbres_c, rayon_cercle_m = mp$plan$rayon_cercle_m, seuil_cercle_cm = mp$plan$seuil_cercle_cm)
dire("GRECO C : poids conformes au jeu lu %d sur %d tiges", attr(vc, "n_conformes"), attr(vc, "n_tiges"))
g <- surface_terriere_psdrf(arbres_c, placettes = pl[, c("NumSite", "NumPlot")],
                            largeur_cm = mp$classes$largeur_cm, dmin_cm = mp$classes$dmin_cm,
                            classe_max_cm = mp$classes$classe_max_cm)
dire("Tiges sans groupe d'essences (indéterminées) écartées en GRECO C : %d (%.1f m²/ha cumulés sur toutes les placettes)",
     attr(g, "n_sans_groupe"), attr(g, "g_sans_groupe"))
pl <- merge(pl, g, by = c("NumSite", "NumPlot"))
pl <- cbind(pl, parts_pbbmgb(pl, bornes, mp$classes$largeur_cm, mp$classes$dmin_cm))
pl$saison <- saison_vol(pl$lidar_debut, pl$lidar_fin)

# 2. MNH LiDAR HD aux placettes (fenêtres de 50,5 m, service WMS-Raster) ------------------------
dir.create(file.path(travail, "mnh"), showWarnings = FALSE)
pl$fichier_mnh <- file.path(travail, "mnh", sprintf("%d_%s.tif", pl$NumSite, pl$NumPlot))
octets <- 0
for (i in seq_len(nrow(pl))) {
  x0 <- floor(pl$x[i] * 2) / 2 - 25; y0 <- floor(pl$y[i] * 2) / 2 - 25
  telecharger(sprintf(URL_WMS, x0, y0, x0 + 50.5, y0 + 50.5, 101L, 101L), pl$fichier_mnh[i])
  octets <- octets + file.size(pl$fichier_mnh[i])
}
dire("MNH aux placettes : %d fenêtres, %.1f Mo", nrow(pl), octets / 1e6)
met <- NULL; cent <- numeric(nrow(pl)); href <- numeric(nrow(pl))
for (i in seq_len(nrow(pl))) {
  r <- terra::rast(pl$fichier_mnh[i])
  terra::NAflag(r) <- -9999
  m <- metriques_mnh_disque(r, pl$x[i], pl$y[i], rayon_m = mp$disque$rayon_m, decalage_m = mp$disque$decalage_m,
                            n_decalages = mp$disque$n_decalages, part_min = mp$disque$part_min)
  m0 <- metriques_mnh_disque(r, pl$x[i], pl$y[i], rayon_m = mp$disque$rayon_m, decalage_m = 0, part_min = mp$disque$part_min)
  cent[i] <- m0$couvert_5
  # Hauteur de référence à la manière de la mission 019 (ADR 0018) : carré de 26,6 m centré, cellules de 1 m.
  r1 <- terra::aggregate(r, 2, fun = "max", na.rm = TRUE)
  e <- terra::ext(pl$x[i] - 13.3, pl$x[i] + 13.3, pl$y[i] - 13.3, pl$y[i] + 13.3)
  z <- sort(terra::values(terra::crop(r1, e), mat = FALSE), decreasing = TRUE)
  z <- z[!is.na(z) & z >= 2]
  z <- z[z >= 2 / 3 * if (length(z)) z[1] else 0]
  href[i] <- if (length(z)) mean(utils::head(z, 10)) else NA_real_
  met <- rbind(met, m)
}
pl <- cbind(pl, met)
pl$couvert_5_centre <- cent
pl$h_ref <- href
pl$mnh_ok <- !is.na(pl$h_moy)
predicteurs <- setdiff(names(met), "part_vue")
saveRDS(pl, file.path(sortie, "placettes_psdrf_C.rds"))

# 3. Filtres (garde-fous), pour 8 et 10 ans --------------------------------------------------
comptes <- NULL
for (N in mp$filtres$ecart_max_ans_essais) {
  f <- filtrer_placettes_psdrf(pl, mp$ser, N, mp$filtres$g_min_coupe, mp$filtres$couvert_min_coupe)
  comptes <- rbind(comptes, cbind(ecart_max_ans = N, f$comptes))
}
dire("Effectifs par filtre (SER %s, GRECO %s) :", mp$ser, substr(mp$ser, 1, 1))
for (k in seq_len(nrow(comptes))) dire("  N = %d, %s : %d en %s, %d en GRECO", comptes$ecart_max_ans[k], comptes$filtre[k],
                                       comptes$ser[k], mp$ser, comptes$greco[k])
utils::write.csv(comptes, file.path(sortie, "effectifs_filtres.csv"), row.names = FALSE)
f <- filtrer_placettes_psdrf(pl, mp$ser, mp$filtres$ecart_max_ans, mp$filtres$g_min_coupe, mp$filtres$couvert_min_coupe)
d <- f$placettes[f$placettes$garde_greco, ]
dire("Retenu : écart ≤ %d ans, %d placettes en GRECO, dont %d en %s ; saison du vol : %s",
     mp$filtres$ecart_max_ans, nrow(d), sum(d$garde_ser), mp$ser,
     paste(sprintf("%s %d", names(table(d$saison)), as.integer(table(d$saison))), collapse = ", "))
if (sum(d$garde_ser) < mp$filtres$effectif_min || nrow(d) < mp$filtres$effectif_min) {
  dire("ARRÊT : moins de %d placettes après filtres ; pas de modèle.", mp$filtres$effectif_min)
  quit(save = "no", status = 0)
}

# 4. Cibles et validation croisée spatiale par blocs -----------------------------------------
cl_feu <- grep("^g_feu_", names(d), value = TRUE)
cres <- as.numeric(sub("g_res_", "", grep("^g_res_", names(d), value = TRUE)))
br <- bornes$resineux
grp_res <- function(df) {
  m <- as.matrix(df[, paste0("g_res_", cres), drop = FALSE])
  data.frame(gr_sous_pb = rowSums(m[, cres < br$pb_min, drop = FALSE]),
             gr_pb = rowSums(m[, cres >= br$pb_min & cres < br$bm_min, drop = FALSE]),
             gr_bm = rowSums(m[, cres >= br$bm_min & cres < br$gb_min, drop = FALSE]),
             gr_gb = rowSums(m[, cres >= br$gb_min, drop = FALSE]))
}
d <- cbind(d, grp_res(d))
cibles <- c(cl_feu, "gr_sous_pb", "gr_pb", "gr_bm", "gr_gb", "part_taillis", "g_total")
# Somme des classes -> G et parts. Les résineux par catégorie sont rangés dans une classe représentative.
assembler <- function(pr) {
  out <- pr[, cl_feu, drop = FALSE]
  for (cc in cres) out[[paste0("g_res_", cc)]] <- 0
  rep_cl <- function(lo, hi) { k <- cres[cres >= lo & cres < hi]; paste0("g_res_", k[1]) }
  out[[rep_cl(0, br$pb_min)]] <- pr$gr_sous_pb
  out[[rep_cl(br$pb_min, br$bm_min)]] <- pr$gr_pb
  out[[rep_cl(br$bm_min, br$gb_min)]] <- pr$gr_bm
  out[[rep_cl(br$gb_min, Inf)]] <- pr$gr_gb
  p <- parts_pbbmgb(out, bornes, mp$classes$largeur_cm, mp$classes$dmin_cm)
  p$g_somme <- rowSums(pmax(as.matrix(out), 0))
  p$g_feu_somme <- rowSums(pmax(as.matrix(pr[, cl_feu]), 0))
  p
}
blocs <- blocs_spatiaux(d$x, d$y, groupe = d$NumSite, cote_m = mp$validation$cote_bloc_m)
dire("Validation croisée spatiale : %d blocs de %d km (un site entier par bloc), %d sites",
     length(unique(blocs)), mp$validation$cote_bloc_m / 1000, length(unique(d$NumSite)))
cv <- validation_croisee_blocs(d, predicteurs, cibles, blocs, mp$foret$nombre_arbres, mp$foret$feuille_min, mp$foret$graine)
obs_p <- parts_pbbmgb(d, bornes, mp$classes$largeur_cm, mp$classes$dmin_cm)
pr_p <- assembler(cv$predit); nu_p <- assembler(cv$nul)
ligne <- function(nom, o, p, n) {
  e <- erreurs_continues(o, p); e0 <- erreurs_continues(o, n)
  data.frame(variable = nom, n = e[["n"]], moyenne_obs = mean(o, na.rm = TRUE), rmse = e[["rmse"]], biais = e[["biais"]],
             r2 = e[["r2"]], rmse_nul = e0[["rmse"]], biais_nul = e0[["biais"]])
}
err <- rbind(
  do.call(rbind, lapply(cl_feu, function(c) ligne(c, d[[c]], cv$predit[[c]], cv$nul[[c]]))),
  do.call(rbind, lapply(c("gr_sous_pb", "gr_pb", "gr_bm", "gr_gb"), function(c) ligne(c, d[[c]], cv$predit[[c]], cv$nul[[c]]))),
  ligne("g_total (somme des classes)", d$g_total, pr_p$g_somme, nu_p$g_somme),
  ligne("g_total (modèle direct)", d$g_total, cv$predit$g_total, cv$nul$g_total),
  ligne("g_feuillus (somme des classes)", d$g_feuillus, pr_p$g_feu_somme, nu_p$g_feu_somme),
  ligne("g_pb", obs_p$g_pb, pr_p$g_pb, nu_p$g_pb), ligne("g_bm", obs_p$g_bm, pr_p$g_bm, nu_p$g_bm),
  ligne("g_gb", obs_p$g_gb, pr_p$g_gb, nu_p$g_gb), ligne("g_capital", obs_p$g_capital, pr_p$g_capital, nu_p$g_capital),
  ligne("part_pb", obs_p$part_pb, pr_p$part_pb, nu_p$part_pb), ligne("part_bm", obs_p$part_bm, pr_p$part_bm, nu_p$part_bm),
  ligne("part_gb", obs_p$part_gb, pr_p$part_gb, nu_p$part_gb),
  ligne("part_taillis", d$part_taillis, cv$predit$part_taillis, cv$nul$part_taillis))
err$gain_rmse <- 1 - err$rmse / err$rmse_nul
utils::write.csv(err, file.path(sortie, "erreurs_validation_croisee.csv"), row.names = FALSE)
dire("Erreurs de validation croisée spatiale (m²/ha ou part) : voir erreurs_validation_croisee.csv")
for (k in seq_len(nrow(err))) dire("  %-32s n=%3d moy=%6.2f RMSE=%6.2f biais=%6.2f R2=%5.2f | nul RMSE=%6.2f",
                                   err$variable[k], err$n[k], err$moyenne_obs[k], err$rmse[k], err$biais[k], err$r2[k], err$rmse_nul[k])
# Sous-ensembles : SER, saison du vol.
for (sous in list(list("SER", d$garde_ser), list("hors feuilles", d$saison %in% "hors_feuilles"),
                  list("en feuilles ou mixte", !(d$saison %in% "hors_feuilles")))) {
  i <- sous[[2]]
  if (sum(i) < 10) next
  e1 <- erreurs_continues(d$g_total[i], pr_p$g_somme[i]); e2 <- erreurs_continues(obs_p$part_gb[i], pr_p$part_gb[i])
  e3 <- erreurs_continues(obs_p$part_pb[i], pr_p$part_pb[i])
  dire("  sous-ensemble %s (n=%d) : G RMSE %.2f biais %.2f ; part PB RMSE %.3f ; part GB RMSE %.3f", sous[[1]], sum(i),
       e1[["rmse"]], e1[["biais"]], e3[["rmse"]], e2[["rmse"]])
}
# Essai de comparaison (revue de la mission 020) : corrélations dans les placettes, et modèle
# linéaire à quatre métriques en validation croisée par les mêmes blocs.
dire("Corrélations (placettes retenues) : %s", paste(unlist(lapply(c("g_capital", "part_pb", "part_gb"), function(y)
  sprintf("%s~%s %.2f", y, c("h_moy", "h_q95"), sapply(c("h_moy", "h_q95"), function(x) stats::cor(d[[y]], d[[x]], use = "pair"))))), collapse = ", "))
lin <- c("h_moy", "h_q95", "couvert_20", "h_sd")
for (y in c("g_total", "g_capital", "part_pb", "part_gb")) {
  p_lin <- rep(NA_real_, nrow(d))
  for (b in unique(blocs)) {
    t_ <- blocs == b
    m_ <- stats::lm(stats::reformulate(lin, y), data = d[!t_, ])
    p_lin[t_] <- stats::predict(m_, d[t_, ])
  }
  e <- erreurs_continues(d[[y]], p_lin)
  dire("  modèle linéaire (%s), %s : RMSE %.3f, R2 %.2f", paste(lin, collapse = " + "), y, e[["rmse"]], e[["r2"]])
}
# Incertitude des parts : RMSE de validation croisée par tercile de capital prédit.
bins <- stats::quantile(pr_p$g_capital, c(1 / 3, 2 / 3), na.rm = TRUE)
tb <- findInterval(pr_p$g_capital, bins) + 1
rmse_parts <- sapply(c("part_pb", "part_bm", "part_gb"), function(c) tapply(seq_along(tb), tb, function(j)
  erreurs_continues(obs_p[[c]][j], pr_p[[c]][j])[["rmse"]]))
rownames(rmse_parts) <- c("capital bas", "capital moyen", "capital haut")
dire("RMSE des parts par tercile de capital prédit (bornes %.1f et %.1f m²/ha) :", bins[1], bins[2])
for (k in 1:3) dire("  %s : PB %.3f, BM %.3f, GB %.3f", rownames(rmse_parts)[k], rmse_parts[k, 1], rmse_parts[k, 2], rmse_parts[k, 3])

# 5. Comparaison à la couche indicative de la mission 019, aux placettes -------------------------
cat_obs <- ifelse(obs_p$g_capital > 0, max.col(as.matrix(obs_p[, c("g_pb", "g_bm", "g_gb")]), "first"), 0L)
cat_mod <- ifelse(pr_p$g_capital > 0, max.col(as.matrix(pr_p[, c("g_pb", "g_bm", "g_gb")]), "first"), 0L)
d$composition <- ifelse(d$g_resineux > d$g_feuillus, "conifere", "feuillu")
d$essence <- ifelse(d$composition == "conifere", "Conifères", "Feuillus")
d$h_dom <- d$h_ref; d$hors_foret <- FALSE; d$sans_lidar <- is.na(d$h_ref); d$sans_structure <- FALSE
c019 <- rep(NA_integer_, nrow(d))
for (s in unique(d$NumSite)) {
  i <- which(d$NumSite == s)
  cd <- tryCatch(suppressWarnings(classe_diametre_indicative(d[i, ], conf$national)), error = function(e) NULL)
  if (!is.null(cd)) c019[i] <- cd$classe
}
ok <- !is.na(c019)
maj <- as.integer(names(which.max(table(cat_obs))))
dire("Catégorie dominante en surface terrière (0 sans capital, 1 PB, 2 BM, 3 GB), aux %d placettes où la couche 019 se calcule (climat à moins de 100 km) :", sum(ok))
dire("  accord modèle (validation croisée) : %.1f %% ; couche indicative 019 : %.1f %% ; base triviale (toujours la catégorie %d) : %.1f %%",
     100 * mean(cat_mod[ok] == cat_obs[ok]), 100 * mean(c019[ok] == cat_obs[ok]), maj, 100 * mean(cat_obs[ok] == maj))
tab019 <- table(observee = cat_obs[ok], couche_019 = c019[ok]); tabmod <- table(observee = cat_obs[ok], modele = cat_mod[ok])
utils::write.csv(as.data.frame(tab019), file.path(sortie, "comparaison_019_placettes.csv"), row.names = FALSE)
utils::write.csv(as.data.frame(tabmod), file.path(sortie, "comparaison_modele_placettes.csv"), row.names = FALSE)
saveRDS(list(d = d, cv = cv, pr_p = pr_p, obs_p = obs_p, c019 = c019), file.path(sortie, "validation.rds"))

# 6. Modèles finals et carte de Couchey -------------------------------------------------------
X <- as.data.frame(matrice_num(d, predicteurs))
finals <- lapply(cibles, function(c) {
  ok <- !is.na(d[[c]])  # part de taillis absente sans surface terrière
  ranger::ranger(x = X[ok, , drop = FALSE], y = d[[c]][ok], num.trees = mp$foret$nombre_arbres,
                 min.bucket = mp$foret$feuille_min, seed = graine_ranger(mp$foret$graine),
                 num.threads = 1, keep.inbag = (c == "g_total"))
})
names(finals) <- cibles
types <- terra::rast(file.path(carte019, "type_peuplement.tif"))[["type"]]
foret <- which(!is.na(terra::values(types, mat = FALSE)))
xy <- terra::xyFromCell(types, foret)
dire("Couchey : %d pixels typés (forêt) sur la grille de la mission 019", length(foret))
dmnh <- file.path(travail, "mnh_couchey"); dir.create(dmnh, showWarnings = FALSE)
e <- terra::ext(types)
bx <- seq(floor((e$xmin - 50) / 1000) * 1000, e$xmax + 50, by = 1000)
by <- seq(floor((e$ymin - 50) / 1000) * 1000, e$ymax + 50, by = 1000)
mc <- matrix(NA_real_, length(foret), length(predicteurs), dimnames = list(NULL, predicteurs))
oct <- 0
for (x0 in bx) for (y0 in by) {
  i <- which(xy[, 1] >= x0 & xy[, 1] < x0 + 1000 & xy[, 2] >= y0 & xy[, 2] < y0 + 1000)
  if (length(i) == 0) next
  f <- file.path(dmnh, sprintf("mnh_%d_%d.tif", x0, y0))
  telecharger(sprintf(URL_WMS, x0 - 25, y0 - 25, x0 + 1025, y0 + 1025, 2100L, 2100L), f)
  oct <- oct + file.size(f)
  r <- terra::rast(f); terra::NAflag(r) <- -9999
  m <- metriques_mnh_disque(r, xy[i, 1], xy[i, 2], rayon_m = mp$disque$rayon_m, decalage_m = mp$disque$decalage_m,
                            n_decalages = mp$disque$n_decalages, part_min = mp$disque$part_min)
  mc[i, ] <- as.matrix(m[, predicteurs])
}
dire("MNH de Couchey : %.1f Mo", oct / 1e6)
# Domaine d'apprentissage : part des pixels hors de l'intervalle 5-95 % des placettes, par métrique.
hors <- sapply(c("h_moy", "h_q95", "couvert_20"), function(k) {
  q <- stats::quantile(d[[k]], c(0.05, 0.95)); mean(mc[, k] < q[1] | mc[, k] > q[2], na.rm = TRUE)
})
dire("Couchey, médianes h_moy %.1f m, h_q95 %.1f m, couvert_20 %.2f (placettes : %.1f, %.1f, %.2f) ; pixels hors de l'intervalle 5-95 %% des placettes : %s",
     stats::median(mc[, "h_moy"], na.rm = TRUE), stats::median(mc[, "h_q95"], na.rm = TRUE), stats::median(mc[, "couvert_20"], na.rm = TRUE),
     stats::median(d$h_moy), stats::median(d$h_q95), stats::median(d$couvert_20),
     paste(sprintf("%s %.0f %%", names(hors), 100 * hors), collapse = ", "))
okp <- stats::complete.cases(mc)
pc <- as.data.frame(matrix(NA_real_, length(foret), length(cibles), dimnames = list(NULL, cibles)))
for (c in cibles) pc[okp, c] <- stats::predict(finals[[c]], data = as.data.frame(mc[okp, , drop = FALSE]), num.threads = 1)$predictions
se <- rep(NA_real_, length(foret))
# Écart-type par infinitesimal jackknife : NON reproductible d'une exécution à l'autre (moyenne sur
# Couchey de 2,714 à 2,787 m²/ha sur trois exécutions du 2026-11-30), cause non élucidée ; à ne pas citer
# comme une incertitude stable (la RMSE de validation croisée est le chiffre de référence).
se[okp] <- stats::predict(finals$g_total, data = as.data.frame(mc[okp, , drop = FALSE]), type = "se", se.method = "infjack",
                          num.threads = 1)$se
pp <- assembler(pc)
tbc <- findInterval(pp$g_capital, bins) + 1
couche <- function(v) { r <- terra::rast(types); terra::values(r) <- NA_real_; r[foret] <- v; r }
s <- c(couche(pp$part_pb), couche(pp$part_bm), couche(pp$part_gb), couche(pp$g_somme), couche(se), couche(pp$g_capital),
       couche(pmin(pmax(pc$part_taillis, 0), 1)),
       couche(rmse_parts[tbc, 1]), couche(rmse_parts[tbc, 2]), couche(rmse_parts[tbc, 3]))
names(s) <- c("part_pb", "part_bm", "part_gb", "g_total", "g_total_et", "g_capital", "part_taillis",
              "part_pb_rmse", "part_bm_rmse", "part_gb_rmse")
terra::metags(s) <- c(titre = mp$titre, source_placettes = "PSDRF premier cycle, Zenodo doi:10.5281/zenodo.11064978, CC BY 4.0",
                      adr = "ADR 0020 (proposée), dérogation provisoire à l'ADR 0010")
terra::writeRaster(s, file.path(sortie, "parts_pbbmgb.tif"), overwrite = TRUE)
res <- data.frame(statistique = c("pixels", "pixels prédits", "G total moyen (m2/ha)", "G capital moyen (m2/ha)",
                                  "part PB moyenne (pondérée G capital)", "part BM moyenne (pondérée)", "part GB moyenne (pondérée)",
                                  "part taillis moyenne", "écart-type G total moyen (infjack)"),
                  valeur = c(length(foret), sum(okp), mean(pp$g_somme, na.rm = TRUE), mean(pp$g_capital, na.rm = TRUE),
                             sum(pp$g_pb, na.rm = TRUE) / sum(pp$g_capital, na.rm = TRUE),
                             sum(pp$g_bm, na.rm = TRUE) / sum(pp$g_capital, na.rm = TRUE),
                             sum(pp$g_gb, na.rm = TRUE) / sum(pp$g_capital, na.rm = TRUE),
                             mean(pmin(pmax(pc$part_taillis, 0), 1), na.rm = TRUE), mean(se, na.rm = TRUE)))
utils::write.csv(res, file.path(sortie, "resume_couchey.csv"), row.names = FALSE)
for (k in seq_len(nrow(res))) dire("  Couchey, %s : %.3f", res$statistique[k], res$valeur[k])
dom <- ifelse(pp$g_capital > 0, max.col(as.matrix(pp[, c("g_pb", "g_bm", "g_gb")]), "first"), 0L)
c19 <- terra::values(terra::rast(file.path(carte019, "classe_diametre.tif"))[[1]], mat = FALSE)[foret]
dire("Couchey, catégorie dominante du modèle (0 à 3) : %s", paste(sprintf("%s %d", names(table(dom)), as.integer(table(dom))), collapse = ", "))
dire("Couchey, accord avec la couche indicative 019 (classe de l'arbre dominant) : %.1f %% des pixels prédits",
     100 * mean(dom[okp] == c19[okp], na.rm = TRUE))
utils::write.csv(as.data.frame(table(modele = dom[okp], couche_019 = c19[okp])), file.path(sortie, "comparaison_019_couchey.csv"), row.names = FALSE)
dire("Durée totale : %.1f min", as.numeric(difftime(Sys.time(), t0, units = "mins")))
close(journal)
