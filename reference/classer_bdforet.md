# Masque forêt et composition d'après la BD Forêt V2

Pour chaque point (centre de pixel), la formation végétale qui le
contient. Tout se lit **par le code du poste** (`code_tfv`) dans la
table de
[`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md)
(`"bdforet_v2"`), jamais par un libellé (mission 022) :

- `foret` : colonne `foret` de la table (forêt fermée, forêt ouverte et
  peupleraie ; landes et formations herbacées hors forêt, décision de
  Pascal du 2026-11-30, voir `source_foret`) ; faux hors BD Forêt et
  pour un code inconnu ;

- `composition` : `"feuillu"`, `"conifere"` ou `"mixte"` d'après la
  colonne `groupe` de la table (les trois classes à 75 % de l'IFN, p. 32
  : la BD Forêt V2 définit ses postes par les mêmes taux de couvert
  libre relatif) ; `NA` hors forêt et pour « sans couvert arboré » ;

- `ouverte_bdforet` : colonne `ouverte` de la table (postes « Forêt
  ouverte … ») ;

- `peupleraie` : vrai pour le poste `FP`. La peupleraie est de la forêt,
  composition feuillus (décision de Pascal du 2026-11-30).

## Usage

``` r
classer_bdforet(x, y, bdforet, table = table_essences("bdforet_v2"))
```

## Arguments

- x, y:

  Coordonnées des points (m, Lambert-93).

- bdforet:

  `sf` de
  [`lire_bdforet()`](https://pobsteta.github.io/typopeuplement/reference/lire_bdforet.md),
  avec la colonne `code_tfv` (sinon : erreur).

- table:

  Table des postes
  ([`table_essences()`](https://pobsteta.github.io/typopeuplement/reference/table_essences.md)
  `"bdforet_v2"`).

## Value

data.frame : `foret`, `composition`, `ouverte_bdforet`, `peupleraie`,
`tfv_g11` et `essence` (libellés, affichage seulement), `code_tfv` (code
du poste).

## Details

Un code absent de la table produit un avertissement qui le nomme ; ses
points sont hors forêt. Un `groupe` hors de `feuillus`, `resineux`,
`mixte` (ou vide), ou une colonne `foret` ou `ouverte` hors de
`TRUE`/`FALSE`, est une erreur.
