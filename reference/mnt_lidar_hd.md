# MNT du LiDAR HD d'une liste de dalles

Rassemble les modèles numériques de terrain de l'IGN (0,5 m, issus de la
classe sol du LiDAR HD, `url_mnt` de
[`dalles_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/dalles_lidar_hd.md))
en un seul raster, agrégé à `facteur` fois 0,5 m (moyenne) pour rester
léger. Les valeurs hors service (-99 999 ou moins) sont vides. Les
dalles déjà téléchargées (cache de
[`carte_commune()`](https://pobsteta.github.io/typopeuplement/reference/carte_commune.md))
ne sont pas retéléchargées.

## Usage

``` r
mnt_lidar_hd(
  dalles,
  dossier,
  facteur = 8L,
  telecharger = function(d, dossier, champ) telecharger_mnh_lidar_hd(d, dossier, champ =
    champ)
)
```

## Arguments

- dalles:

  `sf` de
  [`dalles_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/dalles_lidar_hd.md).

- dossier:

  Dossier de téléchargement (hors du dépôt).

- facteur:

  Facteur d'agrégation. **Provisoire** : 8 (pas de 4 m ;
  [`calculer_relief()`](https://pobsteta.github.io/typopeuplement/reference/calculer_relief.md)
  ramène ensuite le MNT sur la grille de 26,6 m).

- telecharger:

  `function(dalle, dossier, champ)` rendant le chemin du fichier.

## Value

`SpatRaster` d'une couche `altitude`, en Lambert-93.
