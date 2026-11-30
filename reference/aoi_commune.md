# AOI centrée sur une commune

Contour de la commune
([`contour_commune()`](https://pobsteta.github.io/typopeuplement/reference/contour_commune.md))
élargi d'un tampon, et SER déduite
([`ser_de_aoi()`](https://pobsteta.github.io/typopeuplement/reference/ser_de_aoi.md)).
C'est l'entrée de la chaîne pour une commune :
`aoi_commune("21200", 500)`.

## Usage

``` r
aoi_commune(code_insee, tampon_m = 0, lire = lire_wfs_sf)
```

## Arguments

- code_insee:

  Code INSEE (chaîne de cinq caractères).

- tampon_m:

  Tampon autour du contour, en m (0 : le contour seul). **Provisoire** :
  0.

- lire:

  Voir
  [`contour_commune()`](https://pobsteta.github.io/typopeuplement/reference/contour_commune.md).

## Value

`sf` d'une ligne : `code_insee`, `nom`, `tampon_m`, `ser` (la plus
étendue), `nom_ser`, `part_ser`, `autres_ser` (texte, vide s'il n'y en a
pas), `ha`, `source_contour`, `source_ser`. Attribut `parts_ser` : le
tableau de
[`ser_de_aoi()`](https://pobsteta.github.io/typopeuplement/reference/ser_de_aoi.md).
