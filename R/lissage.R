# Lissage à l'échelle de lecture (lissage.py du prototype).

# Somme sur une fenêtre carrée de `fenetre` pixels, bords remplis de zéros, alignée
# comme uniform_filter de scipy (fenêtre de i - fenetre %/% 2 à i - fenetre %/% 2 + fenetre - 1).
somme_fenetre <- function(grille, fenetre) {
  ni <- nrow(grille)
  nj <- ncol(grille)
  d0 <- -(fenetre %/% 2)
  decalages <- d0:(d0 + fenetre - 1)
  out <- matrix(0, ni, nj)
  for (di in decalages) {
    for (dj in decalages) {
      li <- seq_len(ni) + di
      lj <- seq_len(nj) + dj
      oki <- li >= 1 & li <= ni
      okj <- lj >= 1 & lj <= nj
      out[oki, okj] <- out[oki, okj] + grille[li[oki], lj[okj]]
    }
  }
  out
}

#' Lisser les probabilités à l'échelle de lecture
#'
#' Moyenne les probabilités de chaque type sur une fenêtre carrée de pixels (3 × 3 pixels
#' de 25 m font 0,56 ha : lecture au quart ou au demi-hectare). Les pixels absents (hors
#' forêt) ne comptent pas dans la moyenne ; les lignes sont ramenées à une somme de 1.
#'
#' Avec `poids`, la moyenne est pondérée. Un pixel de **poids nul** (par exemple hors
#' clé, mission 012) ne compte pas dans la moyenne de ses voisins (ses probabilités ne
#' diluent pas les leurs) et n'emprunte rien à ses voisins : il garde ses probabilités.
#'
#' @param probas data.frame de probabilités, une colonne par type, une ligne par pixel.
#' @param i,j Indices entiers de ligne et de colonne de chaque pixel dans la grille.
#' @param fenetre Côté de la fenêtre, en pixels. **Provisoire** : 3, repris du prototype.
#' @param figes Logique, un par pixel : un pixel figé échappe au lissage (il garde ses
#'   probabilités) mais compte dans la moyenne de ses voisins ; `NULL` : aucun. Voir
#'   [pixels_tnu()].
#' @param poids Poids positifs ou nuls de chaque pixel ; `NULL` : 1 partout (lissage
#'   d'avant).
#'
#' @return data.frame de mêmes colonnes et de mêmes lignes que `probas`.
#' @export
lisser_probabilites <- function(probas, i, j, fenetre = 3, poids = NULL, figes = NULL) {
  if (fenetre <= 1) return(probas)
  i <- as.integer(i)
  j <- as.integer(j)
  if (is.null(poids)) poids <- rep(1, nrow(probas))
  poids <- as.numeric(poids)
  if (length(poids) != nrow(probas) || anyNA(poids) || any(poids < 0)) {
    arreter("poids : un nombre positif ou nul par pixel")
  }
  i0 <- i - min(i) + 1L
  j0 <- j - min(j) + 1L
  forme <- c(max(i0), max(j0))
  pos <- cbind(i0, j0)
  presence <- matrix(0, forme[1], forme[2])
  presence[pos] <- poids
  n <- somme_fenetre(presence, fenetre)[pos]
  out <- matrix(0, nrow(probas), ncol(probas))
  for (k in seq_len(ncol(probas))) {
    grille <- matrix(0, forme[1], forme[2])
    grille[pos] <- as.numeric(probas[[k]]) * poids
    out[, k] <- somme_fenetre(grille, fenetre)[pos] / n
  }
  # Poids nul : le pixel n'emprunte rien, il garde ses probabilités. Pixel figé : idem,
  # mais il compte dans la moyenne de ses voisins (ils sont lissés comme avant).
  nul <- poids <= 0
  if (!is.null(figes)) nul <- nul | (figes %in% TRUE)
  if (any(nul)) out[nul, ] <- as.matrix(probas)[nul, , drop = FALSE]
  out <- out / rowSums(out)
  res <- as.data.frame(out)
  names(res) <- names(probas)
  res
}

#' Pixels que la clé dure range en TNU
#'
#' Règle de Pascal (2026-12-06, mission 018) : un pixel que la clé range en TNU
#' (terrain nu, couvert < 0,1) échappe au lissage spatial et garde son type, quelle que
#' soit la majorité de la fenêtre. Sa confiance est celle de la clé dure : ses
#' probabilités ne sont pas modifiées, aucune probabilité n'est inventée. Les pixels hors
#' clé ne sont pas concernés (ils restent sans type).
#'
#' @param probas data.frame de probabilités avant lissage, une colonne par type.
#' @param hors_cle Logique, un par pixel, ou `NULL`.
#' @param code Code du type de terrain nu dans la clé.
#' @return Logique, un par ligne de `probas` ; tout `FALSE` si la clé n'a pas de type
#'   `code`.
#' @export
pixels_tnu <- function(probas, hors_cle = NULL, code = "TNU") {
  if (!code %in% names(probas)) return(rep(FALSE, nrow(probas)))
  p <- as.matrix(probas)
  haut <- p[, code]
  maxi <- suppressWarnings(apply(p, 1, max, na.rm = TRUE))
  tnu <- !is.na(haut) & haut > 0 & haut >= maxi
  if (is.null(hors_cle)) tnu else tnu & !(hors_cle %in% TRUE)
}
