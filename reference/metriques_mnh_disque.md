# Métriques du MNH sur un disque, moyennées sur l'incertitude du centre

Pour chaque point, calcule
[`metriques_mnh_placette()`](https://pobsteta.github.io/typopeuplement/reference/metriques_mnh_placette.md)
sur les cellules du MNH dont le centre est dans le disque de `rayon_m`
centré sur le point, puis sur les disques centrés à `decalage_m` du
point dans `n_decalages` directions régulières, et rend la **moyenne**
des `1 + n_decalages` jeux de métriques. C'est l'espérance des métriques
quand le centre est connu à environ `decalage_m` près (PSDRF : « à 5 m
près », notice § 1.3). Le même opérateur s'applique au centre d'un pixel
de la carte, pour que la variable ait la même définition à
l'apprentissage et à la prédiction (ADR 0020). Avec `decalage_m = 0`,
seul le disque centré compte.

## Usage

``` r
metriques_mnh_disque(
  mnh,
  x,
  y,
  rayon_m = 15,
  decalage_m = 5,
  n_decalages = 8L,
  part_min = 0.8,
  ...
)
```

## Arguments

- mnh:

  `SpatRaster` du MNH (une couche, en m) ou chemin.

- x, y:

  Coordonnées des points (m, même système que `mnh`).

- rayon_m:

  Rayon du disque. **Source** : 15 m (ADR 0006).

- decalage_m:

  Rayon de l'incertitude du centre. **Source** : 5 m (notice PSDRF, §
  1.3).

- n_decalages:

  Nombre de directions. **Provisoire** : 8.

- part_min:

  Part minimale de cellules vues. **Provisoire** : 0,8.

- ...:

  Passés à
  [`metriques_mnh_placette()`](https://pobsteta.github.io/typopeuplement/reference/metriques_mnh_placette.md).

## Value

data.frame, une ligne par point : les métriques et `part_vue`.

## Details

Un disque dont moins de `part_min` des cellules ont une valeur rend des
`NA` (pas de LiDAR) ; la part vue du disque centré est rendue dans
`part_vue`.
