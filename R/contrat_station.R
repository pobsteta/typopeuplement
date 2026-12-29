# Contrat `station-gradients-v1` (schéma de nemeton) d'un livrable de typopeuplement
# (mission 381). Rien n'est deviné : ce qui n'est pas lu dans le raster est donné par
# l'appelant, et un champ inconnu arrête le calcul en le nommant.

# tools::sha256sum() date de R 4.5.0 ; NULL avant.
fonction_sha256 <- function() get0("sha256sum", envir = asNamespace("tools"), mode = "function")

# Sens et unité des bandes de variables.tif. Une bande absente d'ici arrête l'écriture.
bandes_contrat <- function() {
  b <- function(sens, unite) list(sens = sens, unite = unite)
  part <- "part (0 \u00e0 1)"
  list(
    h_pot = b("Hauteur potentielle : plafond de hauteur dominante mod\u00e9lis\u00e9 (prototype non valid\u00e9)", "m"),
    hpot = b("Hauteur potentielle sans l'enveloppe", "m"),
    h_pot_sd = b("Incertitude (\u00e9cart-type) de la hauteur potentielle", "m"),
    hp_incertaine = b("Drapeau : hauteur potentielle incertaine (1) ou non (0)", "0/1"),
    h_dom = b("Hauteur dominante", "m"),
    rapport_h = b("Rapport de la hauteur dominante \u00e0 la hauteur potentielle", "rapport"),
    G = b("Surface terri\u00e8re", "m2/ha"),
    N = b("Nombre de tiges \u00e0 l'hectare", "tiges/ha"),
    part_resineux = b("Part des r\u00e9sineux dans la surface terri\u00e8re", part),
    part_pb = b("Part des petits bois", part),
    part_bm = b("Part des bois moyens", part),
    part_gb = b("Part des gros bois", part),
    couvert_absolu = b("Couvert absolu", part),
    sous_etage_rel = b("Sous-\u00e9tage relatif", part),
    densite_houppiers = b("Densit\u00e9 des houppiers d\u00e9tect\u00e9s", "tiges/ha")
  )
}

# Sens et unité d'une bande, couverts des strates `c1_<ref>` à `c4_<ref>` compris.
decrire_bande <- function(nom) {
  d <- bandes_contrat()[[nom]]
  if (is.null(d) && grepl("^c[1-4]_.+$", nom)) {
    d <- list(sens = paste0("Couvert de la strate ", substr(nom, 2, 2), " (r\u00e9f\u00e9rentiel ",
                            sub("^c[1-4]_", "", nom), ")"), unite = "part (0 \u00e0 1)")
  }
  if (is.null(d)) {
    stop("Contrat non \u00e9crit : sens et unit\u00e9 inconnus pour la bande \u00ab ", nom, " \u00bb.", call. = FALSE)
  }
  c(list(nom = nom), d, list(avant_traitement = "non"))
}

#' Ajouter le contrat `station-gradients-v1` à un livrable
#'
#' Écrit `station-gradients.json` à côté de `variables.tif`, au schéma
#' `station-gradients-v1` de nemeton. Aucun recalcul : le raster est seulement lu, ce qui
#' vaut aussi pour un livrable déjà calculé. La grille, l'emprise et les bandes viennent
#' du raster ; le reste est donné par l'appelant. **Rien n'est deviné** : un champ
#' obligatoire absent ou mal formé arrête la fonction, qui le nomme, et aucun fichier
#' n'est écrit.
#'
#' Aucune clé de types n'est validée : `accord_cle` vaut `null`, avec sa raison, et le
#' statut est `non_valide`. Toutes les bandes portent `avant_traitement: "non"`.
#'
#' L'empreinte du masque demande R 4.5.0 ou plus récent (`tools::sha256sum()`).
#'
#' @param dossier Dossier du livrable (décompressé), qui contient `variables.tif`.
#' @param ser Code de la sylvoécorégion (un seul, par exemple `"C20"`).
#' @param masque Chemin du fichier masque utilisé au calcul ; son empreinte SHA-256 est
#'   calculée ici.
#' @param part_extrapolee Part des cellules extrapolées, de 0 à 1, mesurée par l'appelant.
#' @param version,commit Version et commit (7 à 40 caractères hexadécimaux) de
#'   typopeuplement **qui a calculé** le raster.
#' @param date_calcul Date du calcul, UTC, `"AAAA-MM-JJTHH:MM:SSZ"`.
#' @return Le chemin du contrat, invisible.
#' @export
ajouter_contrat_station <- function(dossier, ser = NULL, masque = NULL, part_extrapolee = NULL,
                                    version = NULL, commit = NULL, date_calcul = NULL) {
  sha256 <- fonction_sha256()
  if (is.null(sha256)) {
    stop("Contrat non \u00e9crit : l'empreinte SHA-256 du masque demande R 4.5.0 ou plus r\u00e9cent ",
         "(tools::sha256sum), R ", as.character(getRversion()), " ici.", call. = FALSE)
  }
  texte <- function(x, motif) is.character(x) && length(x) == 1 && !is.na(x) && grepl(motif, x)
  manque <- c(
    if (!texte(ser, "^[A-Z][0-9]{2}$")) "ser (un code de SER, par exemple C20)",
    if (!(texte(masque, ".") && file.exists(masque) && !dir.exists(masque))) "masque.empreinte (fichier masque introuvable)",
    if (!(is.numeric(part_extrapolee) && length(part_extrapolee) == 1 &&
          isTRUE(part_extrapolee >= 0 && part_extrapolee <= 1))) "validation.part_extrapolee (de 0 \u00e0 1)",
    if (!texte(version, "\\S")) "producteur.version",
    if (!texte(commit, "^[0-9a-f]{7,40}$")) "producteur.commit",
    if (!texte(date_calcul, "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$")) "date_calcul (UTC)"
  )
  if (length(manque)) {
    stop("Contrat non \u00e9crit, champ(s) obligatoire(s) inconnu(s) : ", paste(manque, collapse = " ; "), ".",
         call. = FALSE)
  }
  tif <- file.path(dossier, "variables.tif")
  if (!file.exists(tif)) stop("Contrat non \u00e9crit : pas de variables.tif dans ", dossier, ".", call. = FALSE)
  r <- terra::rast(tif)
  crs <- terra::crs(r, describe = TRUE)
  if (!identical(crs$authority, "EPSG") || is.na(crs$code)) {
    stop("Contrat non \u00e9crit : grille.crs inconnu (variables.tif sans code EPSG).", call. = FALSE)
  }
  if (!isTRUE(all.equal(terra::xres(r), terra::yres(r)))) {
    stop("Contrat non \u00e9crit : grille.resolution_m, les cellules ne sont pas carr\u00e9es.", call. = FALSE)
  }
  e <- as.vector(terra::ext(r))
  contrat <- list(
    version_schema = 1L,
    fichier = "variables.tif",
    ser = ser,
    emprise = list(xmin = e[["xmin"]], ymin = e[["ymin"]], xmax = e[["xmax"]], ymax = e[["ymax"]]),
    masque = list(fichier = basename(masque), empreinte = unname(sha256(masque))),
    grille = list(crs = paste0("EPSG:", crs$code), resolution_m = terra::xres(r),
                  nb_colonnes = terra::ncol(r), nb_lignes = terra::nrow(r),
                  xmin = e[["xmin"]], ymax = e[["ymax"]]),
    producteur = list(nom = "typopeuplement", version = version, commit = commit),
    date_calcul = date_calcul,
    validation = list(statut = "non_valide", accord_cle = NULL,
                      accord_cle_raison = "Aucune cl\u00e9 de types n'est valid\u00e9e pour ces bandes.",
                      part_extrapolee = part_extrapolee),
    bandes = lapply(names(r), decrire_bande)
  )
  chemin <- file.path(dossier, "station-gradients.json")
  jsonlite::write_json(contrat, chemin, auto_unbox = TRUE, null = "null", digits = NA, pretty = TRUE)
  invisible(chemin)
}
