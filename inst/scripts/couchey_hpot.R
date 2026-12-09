# Plafond de hauteur h_pot de Couchey sur la grille de 20 m de la carte de station (mission 212, meme modele que la mission 209).
# Usage : Rscript inst/scripts/couchey_hpot.R <dossier_sylvigenese_inputs> <dossier_de_sortie>
# Lecture seule sur les entrees ; rien n'est ecrit dans sylvigenese. Aucun telechargement. Logique : R/hpot_couchey.R.
args <- commandArgs(trailingOnly = TRUE)
pkgload::load_all(".", quiet = TRUE)
provenance <- paste(
  "sylvostation v2 de Couchey (commune + tampon de 1 km, 22 types), archive `couchey-sylvostation-v2-1-cartes.zip`, dossier `C20/` ;",
  "`gradients.tif` et `types.tif` sont posés dans `inputs/` de sylvigenese sous les noms `station_gradients.tif` et `station_type.tif`.",
  "sha256 de `station_gradients.tif` : 05c72649d240adac867e91bc642856ec98a142fe1caa0d66377a24bfa5263641 (identique à `C20/gradients.tif` de l'archive) ;",
  "sha256 de `station_type.tif` : 1bf3326ee1f7b3ed2c0177bce0e346c2905c1a9979b72a1debf7ec07e0807a2f (identique à `C20/types.tif`).",
  "Accord de la clé : 0,360 (ajusté) et 0,360 (validation croisée) contre un seuil de 0,7, non atteint (`C20/cle_resume.csv`, archive `couchey-sylvostation-v2-2-rapport-tables.zip`) : carte non validée.",
  "Journal de sylvigenese, 2026-11-30 : « sylvostation v2 déposé (commune + tampon de 1 km, 22 types, accord de la clé 0,36, non validé) », posé par l'assembleur (mission 103).",
  "Ce n'est pas la station de Marsannay (missions 195 et 201), ni la v1 `couchey-sylvostation-C20-2026-11-30.zip` (accord 0,37), remplacée par la v2.")
t0 <- proc.time()[["elapsed"]]
res <- livrer_hpot_station(args[1], args[2], zone = "Couchey", provenance = provenance)
cat("duree (s) :", round(proc.time()[["elapsed"]] - t0), "\n")
str(res$chiffres)
