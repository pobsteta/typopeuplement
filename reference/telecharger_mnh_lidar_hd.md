# Télécharger les MNH LiDAR HD d'une liste de dalles

Télécharge `url_mnh` de chaque dalle (GeoTIFF flottant, 0,5 m, environ
16 Mo) dans `dossier` ; les fichiers déjà présents ne sont pas
retéléchargés. Un hôte qui refuse arrête la fonction.

## Usage

``` r
telecharger_mnh_lidar_hd(dalles, dossier, champ = "url_mnh")
```

## Arguments

- dalles:

  `sf` de
  [`dalles_lidar_hd()`](https://pobsteta.github.io/typopeuplement/reference/dalles_lidar_hd.md).

- dossier:

  Dossier de téléchargement, **hors du dépôt**.

- champ:

  Colonne d'adresses à télécharger : `"url_mnh"` (défaut), `"url_mnt"`
  (modèle de terrain 0,5 m) ou `"url_npl"` (nuage de points COPC,
  environ 100 Mo la dalle).

## Value

Chemins des fichiers, avec l'attribut `octets` (volume total) et
`hotes`.
