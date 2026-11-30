# Coefficients de la relation hauteur-diamètre de Fortin et al. (2019)

Lit les fichiers de la bibliothèque `lerfobforesttools` (copiés dans le
paquet) : une liste d'effets et de coefficients par essence, et les
variances (placette, résidu).

## Usage

``` r
coefficients_hd(dossier = dossier_hd())
```

## Arguments

- dossier:

  Dossier des fichiers (par défaut celui du paquet).

## Value

Liste nommée par essence (nom latin) : `i` (indice de l'essence),
`groupe` (`"feuillu"` ou `"conifere"`), `effets` (noms), `beta`
(coefficients), `sigma2_placette`, `sigma2_residu`.
