# Plafond de hauteur `h_pot` sur toute l'emprise

Apprend la hauteur dominante des adultes fermes de la foret (couvert \>=
0,7, hauteur \>= 15 m par defaut,
[`ajuster_hauteur_potentielle()`](https://pobsteta.github.io/typopeuplement/reference/ajuster_hauteur_potentielle.md))
en fonction du **milieu de la carte de station** (couches de `milieu`,
lues au centre de chaque cellule, sans interpolation), puis predit
`h_pot` sur **toutes** les cellules de l'emprise dont le milieu est
connu, forestieres ou non. Une cellule sans milieu reste `NA` : aucune
valeur n'est inventee ni comblee.

## Usage

``` r
hauteur_potentielle_aoi(chm, grille, milieu, foret, aoi, ...)
```

## Arguments

- chm, grille:

  Voir
  [`structure_chm_grille()`](https://pobsteta.github.io/typopeuplement/reference/structure_chm_grille.md).

- milieu:

  `SpatRaster` des variables de milieu (Lambert-93).

- foret, aoi:

  `sf` : masque de foret (apprentissage et comptage) et emprise a
  couvrir.

- ...:

  Passe a
  [`ajuster_hauteur_potentielle()`](https://pobsteta.github.io/typopeuplement/reference/ajuster_hauteur_potentielle.md).

## Value

Liste : `table` (une ligne par cellule : `x`, `y`, `h_dom`, `couvert`,
milieu, `en_foret`, `en_aoi`, `h_pot`, `h_pot_sd`, `hp_incertaine`,
`motif` : raison d'un `h_pot` vide), `modele`, `n_adultes`, `rmse_cv`.
