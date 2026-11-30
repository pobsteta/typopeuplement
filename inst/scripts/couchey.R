# Refait la carte de Couchey (Côte-d'Or, INSEE 21200) de bout en bout : contour, SER, LiDAR HD,
# structure IFN, BD Forêt V2, clé générique nationale non calibrée, livrables, rapport.
# Usage : Rscript inst/scripts/couchey.R [dossier_de_sortie]   (défaut : sorties/couchey)
# Il faut le réseau (data.geopf.fr, geodata.inrae.fr), lidR, quarto, et environ 8 Go de disque
# pour les dalles (supprimées une à une) ; environ une heure.
args <- commandArgs(trailingOnly = TRUE)
sortie <- if (length(args) >= 1) args[1] else "sorties/couchey"
if (requireNamespace("pkgload", quietly = TRUE) && file.exists("DESCRIPTION")) {
  pkgload::load_all(".", quiet = TRUE)
} else library(typopeuplement)
r <- carte_commune("21200", sortie)
print(r$surfaces)
cat("durée (s) :", round(r$temps), "\nrapport :", r$rapport, "\n")
