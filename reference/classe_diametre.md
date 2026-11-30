# Classe de grosseur d'un diamètre (PB, BM, GB)

Bornes du référentiel (`diametre_indicatif.bornes_cm` du JSON de la clé,
ADR 0007) : un diamètre sous `pb_min` est « non classé » (0), de
`pb_min` inclus à `bm_min` exclu PB (1), de `bm_min` inclus à `gb_min`
exclu BM (2), à partir de `gb_min` GB (3).

## Usage

``` r
classe_diametre(D, groupe, bornes)
```

## Arguments

- D:

  Diamètres à 1,30 m, en cm.

- groupe:

  `"feuillus"` ou `"resineux"` (un par diamètre, ou un seul).

- bornes:

  Liste `feuillus` et `resineux`, chacune `pb_min`, `bm_min`, `gb_min`.

## Value

Entiers 0 (non classé), 1 (PB), 2 (BM), 3 (GB).
