# Masque forêt et composition d'après la BD Forêt V2

Pour chaque point (centre de pixel), la formation végétale qui le
contient :

- `foret` : vrai pour les postes « Forêt fermée … », « Forêt ouverte … »
  du `tfv_g11` ; faux ailleurs (peupleraie, lande, formation herbacée,
  hors BD Forêt) ;

- `composition` : `"feuillu"`, `"conifere"` ou `"mixte"` d'après le
  poste (les trois classes à 75 % de l'IFN, p. 32 : la BD Forêt V2
  définit ses postes par les mêmes taux de couvert libre relatif) ; `NA`
  pour « sans couvert arboré » ;

- `ouverte_bdforet` : vrai pour « Forêt ouverte … ».

## Usage

``` r
classer_bdforet(x, y, bdforet)
```

## Arguments

- x, y:

  Coordonnées des points (m, Lambert-93).

- bdforet:

  `sf` de
  [`lire_bdforet()`](https://pobsteta.github.io/typopeuplement/reference/lire_bdforet.md).

## Value

data.frame : `foret`, `composition`, `ouverte_bdforet`, `tfv_g11`,
`essence` (libellé, affichage seulement), `code_tfv` (code du poste ; si
la couche n'a pas la colonne : `NA` et un avertissement).
