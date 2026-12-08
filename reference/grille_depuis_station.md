# Grille lue sur la carte de station (mission 209)

Reprend a l'identique l'origine, le pas et l'emprise d'un raster de la
station (par exemple `gradients.tif`, 20 m, aligne sur Sentinel-2, ADR
0007 de sylvostation). Rien n'est ecrit en dur. Arret net si le CRS
n'est pas EPSG:2154 ou si l'origine n'est pas un multiple du pas.

## Usage

``` r
grille_depuis_station(milieu)
```

## Arguments

- milieu:

  `SpatRaster` de la station.

## Value

`SpatRaster` vide, meme geometrie que `milieu`, une couche.
