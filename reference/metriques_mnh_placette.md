# Métriques de hauteur d'un ensemble de cellules de MNH

Métriques classiques de l'approche surfacique sur les hauteurs du MNH
(une valeur par cellule) : moyenne, écart-type, quantiles, maximum, et
parts de la surface au-dessus de plusieurs hauteurs. Les hauteurs
négatives sont ramenées à 0.

## Usage

``` r
metriques_mnh_placette(
  h,
  quantiles = c(0.1, 0.25, 0.5, 0.75, 0.9, 0.95, 0.99),
  seuils_couvert_m = c(2, 5, 10, 15, 20, 25)
)
```

## Arguments

- h:

  Hauteurs (m), sans `NA`.

- quantiles:

  Quantiles rendus.

- seuils_couvert_m:

  Hauteurs des parts de couvert.

## Value

Vecteur nommé : `h_moy`, `h_sd`, `h_q<…>`, `h_max`, `couvert_<seuil>`.
