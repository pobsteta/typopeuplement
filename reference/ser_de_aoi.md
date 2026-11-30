# SER d'une AOI, déduite de son contour

Croise le contour avec la couche des sylvoécorégions de l'INRAE
(GeoData, couche `inrae:ser_l93`, attributs `codeser` et `NomSER`) et
rend la part de chaque SER dans l'AOI. Un code qui n'est pas dans le
référentiel (`docs/referentiels/ser.md`) est une **erreur**, pas une
valeur manquante
([`greco_de_ser()`](https://pobsteta.github.io/typopeuplement/reference/greco_de_ser.md)).
La SER retenue est la plus étendue ; les autres sont rendues, pour que
la carte les dise.

## Usage

``` r
ser_de_aoi(aoi, lire = lire_wfs_sf)
```

## Arguments

- aoi:

  `sf` ou `sfc` (une AOI).

- lire:

  Voir
  [`contour_commune()`](https://pobsteta.github.io/typopeuplement/reference/contour_commune.md).
  Le code `-1` de la couche (hors SER) et les parties de l'AOI qu'aucune
  SER ne couvre sont rendus dans les attributs `hors_ser_ha` et
  `hors_ser_part` (part de l'AOI), pas écartés en silence ; les `part`
  des SER sont rapportées à la surface couverte par une SER.

## Value

data.frame, une ligne par SER, de la plus étendue à la moins étendue :
`code_ser`, `nom_ser`, `code_greco`, `ha`, `part` (0 à 1). Attribut
`source`.
