# Cellules de 1 m d'une dalle de nuage de points

Lit une dalle LiDAR HD (LAZ, COPC) avec lidR, garde les retours de
classes 2 (sol) et 3, 4, 5 (végétation) ; la classe 1 (non classé :
lignes électriques, bruit, objets) est exclue, comme les bâtiments,
l'eau et les ponts, les normalise avec le modèle de terrain `mnt` (0,5
m, IGN, même dalle) et rend, pour chaque cellule de 1 m qui porte un
retour d'au moins `bas_m` de hauteur : la hauteur maximale et deux
masques de bits (`lo`, `hi`) des classes de 1 m de hauteur où il y a au
moins un retour (classe `k` = hauteur de `k` à `k + 1` m ; 0 à 30 dans
`lo`, 31 à 61 dans `hi`, au-delà ramenés à 61). Tous les retours
comptent. Les masques ne servent pas à
[`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md)
(qui lit le couvert libre, vu du dessus, avec `zmax`) ; ils sont gardés
pour un calcul du sous-étage sous le houppier, non retenu (ADR 0018).

## Usage

``` r
cellules_dalle_lidar(
  fichier,
  mnt,
  bas_m = 2,
  classes = c(2L, 3L, 4L, 5L),
  bandes = 6L
)
```

## Arguments

- fichier:

  Chemin de la dalle.

- mnt:

  Chemin du modèle de terrain (GeoTIFF) ou `SpatRaster`.

- bas_m:

  Hauteur minimale d'un retour retenu. **Source** : strate basse « à
  partir de 2 mètres » (méthodologie IFN 2023, p. 28).

- classes:

  Classes de points gardées : 2 (sol), 3, 4, 5 (végétation) ; la 1 (non
  classé) est exclue (ADR 0018).

- bandes:

  Nombre de bandes en x où la dalle est lue (mémoire). **Provisoire** :
  6.

## Value

data.frame : `cx`, `cy` (coin sud-ouest de la cellule, m, Lambert-93,
entiers), `zmax`, `lo`, `hi`. Attribut `n_points`.
