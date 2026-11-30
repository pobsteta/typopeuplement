# BD Forêt V2 de l'IGN sur une AOI

Formations végétales (WFS Géoplateforme, couche
`LANDCOVER.FORESTINVENTORY.V2:formation_vegetale`, attribut `tfv_g11`)
sur le rectangle de l'AOI.

## Usage

``` r
lire_bdforet(aoi, lire = lire_wfs_sf)
```

## Arguments

- aoi:

  `sf` ou `sfc`.

- lire:

  Voir
  [`contour_commune()`](https://pobsteta.github.io/typopeuplement/reference/contour_commune.md).

## Value

`sf` en Lambert-93 avec `code_tfv`, `tfv`, `tfv_g11`, `essence`.
