# Structure d'un MHC sur une grille : hauteur de reference et couvert

Meme regle que
[`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md)
: hauteur de reference = moyenne des `n_arbres` plus hautes cellules de
1 m (celles qui atteignent `ratio` fois la plus haute), couvert = part
des cellules de 1 m de hauteur \>= `bas_m`. Le MHC (0,5 m) est ramene a
1 m par le maximum. Une cellule de la grille sans aucune valeur de MHC
reste `NA` (jamais un couvert de 0 invente).

## Usage

``` r
structure_chm_grille(chm, grille, n_arbres = 10L, ratio = 2/3, bas_m = 2)
```

## Arguments

- chm:

  `SpatRaster` du MHC (m). S'il n'est pas aligne sur la grille, il est
  ramene a 1 m puis a la grille de 1 m par plus proche voisin (decalage
  de 0,5 m au plus) ; hors du MHC, `NA`.

- grille:

  `SpatRaster` modele (voir
  [`grille_hpot()`](https://pobsteta.github.io/typopeuplement/reference/grille_hpot.md)),
  pas multiple de 1 m.

- n_arbres, ratio, bas_m:

  Regles de
  [`structure_ifn_pixels()`](https://pobsteta.github.io/typopeuplement/reference/structure_ifn_pixels.md).

## Value

data.frame, une ligne par cellule de la grille (ordre de
[`terra::values`](https://rspatial.github.io/terra/reference/values.html))
: `x`, `y`, `h_dom`, `couvert`.
