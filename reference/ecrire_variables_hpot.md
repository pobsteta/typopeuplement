# Ecrire `variables.tif` (bande `h_pot`) et la liste des cellules de foret sans plafond

Ecrire `variables.tif` (bande `h_pot`) et la liste des cellules de foret
sans plafond

## Usage

``` r
ecrire_variables_hpot(res, grille, dossier)
```

## Arguments

- res:

  Resultat de
  [`hauteur_potentielle_aoi()`](https://pobsteta.github.io/typopeuplement/reference/hauteur_potentielle_aoi.md).

- grille:

  Grille modele.

- dossier:

  Dossier de sortie.

## Value

Liste : `chemin`, `sans_plafond` (cellules de foret sans `h_pot`, avec
motif).
