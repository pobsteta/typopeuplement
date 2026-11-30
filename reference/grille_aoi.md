# Grille de 26,6 m sur une AOI

Grille de pixels carrés en Lambert-93 qui couvre le rectangle englobant
de l'AOI (ADR 0005). Là où les rasters de l'ONF existent, la grille doit
être la leur
([`lire_parametres_lidar()`](https://pobsteta.github.io/typopeuplement/reference/lire_parametres_lidar.md))
; ailleurs l'origine n'est pas encore fixée par l'ADR : ici le point (0,
0) de Lambert-93, **provisoire**, donc des pixels aux multiples de 26,6
m.

## Usage

``` r
grille_aoi(aoi, resolution = 26.6, origine = c(0, 0))
```

## Arguments

- aoi:

  `sf` ou `sfc` (Lambert-93 après transformation).

- resolution:

  Côté du pixel, en m. **Provisoire** : 26,6 (ADR 0005).

- origine:

  Coin de la grille `c(x, y)`, en m. **Provisoire** : `c(0, 0)`.

## Value

Gabarit : liste `xmin`, `xmax`, `ymin`, `ymax`, `resolution` (deux
valeurs), `crs`, comme l'attribut `gabarit` de
[`lire_parametres_lidar()`](https://pobsteta.github.io/typopeuplement/reference/lire_parametres_lidar.md).
