# Essence du modèle pour un pixel

Essence de la BD Forêt V2 (attribut `essence`) vers l'essence du modèle
; à défaut, l'essence par défaut de la composition ; `NA` sans
composition.

## Usage

``` r
essence_hd(essence, composition, conf)
```

## Arguments

- essence:

  Attribut `essence` de la BD Forêt (un par pixel).

- composition:

  `"feuillu"`, `"conifere"`, `"mixte"` ou `NA`.

- conf:

  Bloc `diametre_indicatif` de la configuration.

## Value

Vecteur de noms latins.
