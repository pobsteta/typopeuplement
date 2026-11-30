# Dalles LiDAR HD de l'IGN sur une AOI

Interroge l'index des dalles (Géoplateforme, WFS, couche
`IGNF_LIDAR-HD_METADONNEE:metadata`) sur le rectangle de l'AOI, garde
celles dont l'intérieur coupe son contour
([`dalles_sur_aoi()`](https://pobsteta.github.io/typopeuplement/reference/dalles_sur_aoi.md)).
Chaque dalle porte l'adresse de son modèle numérique de hauteur de
canopée (`url_mnh`, 0,5 m, Lambert-93) et de son nuage de points
(`url_npl`). Aucun téléchargement ici.

## Usage

``` r
dalles_lidar_hd(aoi, lire = lire_wfs_sf)
```

## Arguments

- aoi:

  `sf` ou `sfc`.

- lire:

  Voir
  [`contour_commune()`](https://pobsteta.github.io/typopeuplement/reference/contour_commune.md).

## Value

`sf` des dalles : `url_mnh`, `url_npl`, `coordonnees_nw` et leur
emprise.
