# Comptes de hauteurs d'une dalle LiDAR HD

Lit une dalle (LAS, LAZ ou COPC), la normalise avec lasR (triangulation
des points de sol, classe 2) et rend les comptes de
[`comptes_hauteurs()`](https://pobsteta.github.io/typopeuplement/reference/comptes_hauteurs.md)
sur les pixels de `gabarit`. Une dalle à la fois, sans tampon (comme
[`couvert_strates_dalle()`](https://pobsteta.github.io/typopeuplement/reference/couvert_strates_dalle.md))
; lasR est en Suggests et il faut GDAL.

## Usage

``` r
hauteurs_dalle(
  fichier,
  gabarit,
  pas_m = 0.5,
  hmax_m = 60,
  classes = 1:5,
  ncores = NULL
)
```

## Arguments

- fichier:

  Chemin d'une dalle.

- gabarit:

  Grille des pixels
  ([`grille_aoi()`](https://pobsteta.github.io/typopeuplement/reference/grille_aoi.md)).

- pas_m:

  Largeur d'une classe de hauteur, en m. **Provisoire** : 0,5.

- hmax_m:

  Hauteur au-delà de laquelle les retours sont ramenés dans la dernière
  classe, en m. **Provisoire** : 60.

- classes:

  Classes de points gardées. **Provisoire** : 1 à 5 (sol compris : un
  pixel nu reste un pixel).

- ncores:

  Cœurs donnés à lasR ; `NULL` : réglage de lasR.

## Value

data.frame de
[`comptes_hauteurs()`](https://pobsteta.github.io/typopeuplement/reference/comptes_hauteurs.md).
