# Grille alignee sur la regle de sylvigenese (`grid_template()`)

Emprise arrondie vers l'exterieur au multiple de `res` en x et en y
(Lambert-93), avec la meme petite marge contre les erreurs d'arrondi que
`grid_template()` de sylvigenese (`R/prepare_grid.R`). Calculee, jamais
ecrite en dur.

## Usage

``` r
grille_depuis_emprise(bbox, res = 25)
```

## Arguments

- bbox:

  `c(xmin, ymin, xmax, ymax)` (m), par exemple l'emprise du masque de
  foret.

- res:

  Pas (m).

## Value

`SpatRaster` vide, EPSG:2154.
