# Plafond de hauteur h_pot de Couchey sur la grille de 20 m de la carte de station (mission 212, meme modele que la mission 209).
# Usage : Rscript inst/scripts/couchey_hpot.R <dossier_sylvigenese_inputs> <dossier_de_sortie>
# Lecture seule sur les entrees ; rien n'est ecrit dans sylvigenese. Aucun telechargement. Logique : R/hpot_couchey.R.
args <- commandArgs(trailingOnly = TRUE)
pkgload::load_all(".", quiet = TRUE)
provenance <- paste(
  "archive `couchey-sylvostation-C20-2026-11-30.zip` (sylvostation : `gradients.tif`, `types.tif`), déposée par Pascal le 2026-11-30,",
  "posée dans `inputs/` de sylvigenese par la mission 103 de sylvigenese sous les noms `station_gradients.tif` et `station_type.tif` (journal de sylvigenese).",
  "Carte marquée « non validé » (accord de la clé 0,37, d'après ce journal). Ce n'est pas la station de Marsannay (missions 195 et 201).",
  "La mission 043 de sylvostation, citée par la relecture, n'a pas été retrouvée dans le journal de sylvostation (elle y traite de TAR_ASK) : non confirmée.")
t0 <- proc.time()[["elapsed"]]
res <- livrer_hpot_station(args[1], args[2], zone = "Couchey", provenance = provenance)
cat("duree (s) :", round(proc.time()[["elapsed"]] - t0), "\n")
str(res$chiffres)
